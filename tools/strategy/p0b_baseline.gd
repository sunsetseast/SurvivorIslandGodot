extends SceneTree
## P0b: performance and persistence baseline for the conversation systems.
## Measurement only; no gameplay input, no engine mutation. Synthetic fixtures.
## Environment: P0B_SEED (default 42), P0B_DAYS (comma list, default "4,14,39"),
## P0B_OUT (optional path for the JSON results). Figures are desktop headless
## timings, not iPhone or Web-export measurements.
const TICKS_PER_DAY := 2880
class Measured extends ConversationSlice:
    var boundary_usec: Array = []
    var exchange_usec: Array = []
    func _init(engine: SeasonSimulation, saved: Dictionary) -> void: super(engine, saved)
    func objective_boundary(npc: String) -> Dictionary:
        var t := Time.get_ticks_usec()
        var result := super.objective_boundary(npc)
        boundary_usec.append(Time.get_ticks_usec() - t)
        return result
    func npc_exchange(a: String, b: String, row: Dictionary) -> Dictionary:
        var t := Time.get_ticks_usec()
        var result := super.npc_exchange(a, b, row)
        exchange_usec.append(Time.get_ticks_usec() - t)
        return result
func _initialize() -> void: _run.call_deferred()
func _stats(samples: Array) -> Dictionary:
    if samples.is_empty(): return {"samples":0}
    var sorted := samples.duplicate(); sorted.sort()
    var total := 0
    for n: int in sorted: total += n
    return {"samples":sorted.size(), "mean_usec":snappedf(float(total) / sorted.size(), 0.1), "p95_usec":sorted[ceili(sorted.size() * 0.95) - 1], "max_usec":sorted.back()}
func _row_counts(memory: Dictionary) -> Dictionary:
    var ring := 0; var ledger := 0
    for owner: String in memory.get("ring", {}): ring += memory.ring[owner].size()
    for owner: String in memory.get("ledger", {}): ledger += memory.ledger[owner].size()
    return {"ring_rows":ring, "ledger_rows":ledger}
func _run() -> void:
    var seed_value := int(OS.get_environment("P0B_SEED")) if not OS.get_environment("P0B_SEED").is_empty() else 42
    var days_text := OS.get_environment("P0B_DAYS") if not OS.get_environment("P0B_DAYS").is_empty() else "4,14,39"
    var targets: Array = []
    for part: String in days_text.split(","): targets.append(int(part))
    var s := ConversationSliceSession.new(); s.start("E", seed_value)
    var measured := Measured.new(s.lab.sim, s.slice.to_dict()); s.slice = measured
    var results: Array = []
    var sim_usec_total := 0
    var ticks_total := 0
    for target_day: int in targets:
        var need := (target_day - 1) * TICKS_PER_DAY - s.lab.sim.tick
        var chunk_usec: Array = []
        while need > 0:
            var step := mini(need, TICKS_PER_DAY)
            var t := Time.get_ticks_usec()
            s.later(step)
            var elapsed := Time.get_ticks_usec() - t
            chunk_usec.append(elapsed); sim_usec_total += elapsed; ticks_total += step
            need -= step
        # evaluation of all 18 owners on a copy (as the M4 report does)
        var batch: Array = []
        for sample in 5:
            var bench := s.slice.to_dict()
            ConversationMemory.ensure(bench.memory)
            var t2 := Time.get_ticks_usec()
            for owner: String in s.lab.sim.roster: ConversationObjectives.evaluate(bench, s.lab.sim, owner)
            batch.append(Time.get_ticks_usec() - t2)
        var t3 := Time.get_ticks_usec()
        var raw := ConversationSliceSave.encode(s)
        var encode_ms := float(Time.get_ticks_usec() - t3) / 1000.0
        var t4 := Time.get_ticks_usec()
        var restored := ConversationSliceSave.decode(raw)
        var decode_ms := float(Time.get_ticks_usec() - t4) / 1000.0
        var restored_ok: bool = restored.ok
        if restored_ok: restored.session.close()
        var mem_copy: Dictionary = s.slice.state.memory.duplicate(true)
        mem_copy.erase("_index")
        var t5 := Time.get_ticks_usec()
        ConversationMemory.reindex(mem_copy)
        var reindex_usec := Time.get_ticks_usec() - t5
        var t6 := Time.get_ticks_usec()
        for owner: String in s.lab.sim.roster: ConversationMemory.compact_day(mem_copy, owner, s.lab.sim.day())
        var compact_usec := Time.get_ticks_usec() - t6
        var engine_bytes := JSON.stringify(s.lab.sim.snapshot()).length()
        var row := {"day":s.lab.sim.day(), "tick":s.lab.sim.tick, "cast":s.lab.sim.roster.size(),
            "sim_usec_per_tick_mean":snappedf(float(sim_usec_total) / maxi(1, ticks_total), 0.1),
            "sim_usec_per_day_last":chunk_usec.back() if not chunk_usec.is_empty() else 0,
            "evaluate_18_owners":_stats(batch), "boundary_cumulative":_stats(measured.boundary_usec), "npc_exchange_cumulative":_stats(measured.exchange_usec),
            "slice_envelope_bytes":raw.length(), "encode_ms":snappedf(encode_ms, 0.1), "decode_ms":snappedf(decode_ms, 0.1), "roundtrip_ok":restored_ok,
            "engine_snapshot_bytes":engine_bytes, "memory_reindex_usec":reindex_usec, "compact_day_18_owners_usec":compact_usec, "memory":_row_counts(s.slice.state.memory),
            "under_16mib_cap":raw.length() < ConversationSliceSave.MAX_BYTES}
        results.append(row)
        print("P0B_ROW ", JSON.stringify(row))
    var out := OS.get_environment("P0B_OUT")
    if not out.is_empty():
        var file := FileAccess.open(out, FileAccess.WRITE); file.store_string(JSON.stringify({"seed":seed_value, "rows":results, "godot":Engine.get_version_info().string}, "  ")); file.close()
    s.close()
    quit(0)
