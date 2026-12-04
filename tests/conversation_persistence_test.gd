extends SceneTree
## Phase 5E.1 M3.2 persistence, recovery, export/import and migration
## (S10-S14) plus the synthetic 18x39 storage measurement. Test saves live in
## a temporary user:// folder that is removed afterwards; no cloud, no v9 slot.
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        failures += 1
        printerr("FAIL: ", label)
func equal(a: Variant, b: Variant) -> bool: return JSON.stringify(ConversationLab.canonical(a), "", true) == JSON.stringify(ConversationLab.canonical(b), "", true)
func fresh() -> ConversationSliceSession:
    var s := ConversationSliceSession.new()
    s.start("B1")
    check(s.answer_invitation("accept").ok, "real consented approach opens")
    return s
func edges(s: ConversationSliceSession) -> String: return JSON.stringify(s.lab.sim.social_state.owners)
func tamper(path: String, from: String, to: String) -> void:
    var text := FileAccess.get_file_as_string(path)
    var f := FileAccess.open(path, FileAccess.WRITE)
    f.store_string(text.replacen(from, to) if text.contains(from) else text.substr(0, text.length() - 2))
    f.close()
func clean(root: String) -> void:
    if not DirAccess.dir_exists_absolute(root): return
    for name: String in DirAccess.get_files_at(root): DirAccess.remove_absolute(root + "/" + name)
    DirAccess.remove_absolute(root)
func _run() -> void:
    var root := "user://m3-test-%d" % Time.get_ticks_usec()
    var other := root + "-import"
    var s := fresh()
    var request: Dictionary = {"id":"m3-once", "exchange":s.slice.state.live.id, "step":0, "key":"unsure", "subject":""}
    check(s.slice.command(request).ok, "identified command resolves")
    # Season-scale memory for every roster member (SYNTHETIC rows).
    var owners: Array = s.lab.sim.roster.keys()
    var metrics := ConversationMemoryWorkload.run(s.slice.state.memory, owners, 39)
    check(metrics.early_retained == metrics.early_expected and metrics.early_expected == 18, "S1/S2 every owner's Day-1 commitment retrievable on Day 39 (18x39 synthetic)")
    var anchor: int = int(s.slice.state.memory.ledger[owners[0]][0].id)
    var belief := ConversationMemory.believe(s.slice.state.memory, owners[0], {"subject":owners[1], "prov":"suspicion", "support":[anchor], "day":39})
    check(belief > 0, "T4 belief stored with support")
    # Storage measurement on the real envelope.
    var t0 := Time.get_ticks_usec()
    var raw := ConversationSliceSave.encode(s)
    var encode_ms := (Time.get_ticks_usec() - t0) / 1000.0
    t0 = Time.get_ticks_usec()
    var w1 := ConversationSeasonStore.write(raw, root)
    var write_ms := (Time.get_ticks_usec() - t0) / 1000.0
    check(w1.ok and w1.gen == 1, "S11 generation 1 written and verified")
    t0 = Time.get_ticks_usec()
    var loaded := ConversationSeasonStore.load(root)
    var decoded := ConversationSliceSave.decode(str(loaded.get("raw", "")))
    var load_ms := (Time.get_ticks_usec() - t0) / 1000.0
    check(loaded.ok and decoded.ok, "S11 active generation loads and fully validates %s %s" % [loaded.get("reason", ""), decoded.get("reason", "")])
    if decoded.ok:
        var back: ConversationSliceSession = decoded.session
        check(equal(s.slice.to_dict(), back.slice.to_dict()) and equal(s.lab.sim.snapshot(), back.lab.sim.snapshot()), "S11 memory tiers, statuses and engine state continue exactly")
        var r1 := ConversationMemory.recall(s.slice.state.memory, owners[3], {"partner":owners[4]}, 39)
        var r2 := ConversationMemory.recall(back.slice.state.memory, owners[3], {"partner":owners[4]}, 39)
        check(equal(r1, r2) and not r1.is_empty(), "S11/S15 recall sets identical after reload (indexes rebuilt)")
        var before := edges(back)
        check(back.slice.command(request).ok and edges(back) == before, "S10 receipt holds after reload: no second social effect")
        var keys: Array = back.slice.selection().primary.map(func(o: Dictionary) -> String: return str(o.key))
        var keys0: Array = s.slice.selection().primary.map(func(o: Dictionary) -> String: return str(o.key))
        check(keys == keys0, "S11 continuation offers identical options")
        back.close()
    # Second generation; then damage it and require explicit recovery.
    var w2 := ConversationSeasonStore.write(raw, root)
    if not w2.ok: print(w2)
    check(w2.ok and w2.gen == 2 and FileAccess.file_exists(root + "/gen-1.json"), "previous generation retained")
    var w3 := ConversationSeasonStore.write(raw, root)
    check(w3.ok and not FileAccess.file_exists(root + "/gen-1.json") and FileAccess.file_exists(root + "/gen-2.json"), "only active + previous generations kept")
    tamper(root + "/gen-3.json", "disclosure_personal", "disclosure_personaX")
    var bad := ConversationSeasonStore.load(root)
    check(not bad.ok and bad.reason == "corrupt" and bad.recovery == [{"gen":2, "state":"verified"}], "S12 corrupt active generation detected; verified previous offered, not loaded")
    var rec := ConversationSeasonStore.recover(2, root)
    var recovered := ConversationSliceSave.decode(str(rec.get("raw", "")))
    check(rec.ok and recovered.ok, "S12 explicit recovery of the previous generation")
    if recovered.ok: recovered.session.close()
    DirAccess.remove_absolute(root + "/gen-3.json")
    var missing := ConversationSeasonStore.load(root)
    check(not missing.ok and missing.reason == "missing", "S12 missing archive detected")
    tamper(root + "/manifest.json", "active", "activX")
    var nomanifest := ConversationSeasonStore.load(root)
    check(not nomanifest.ok and nomanifest.reason == "corrupt_manifest" and nomanifest.recovery.size() == 1, "S12 corrupt manifest detected; intact generations listed for explicit choice")
    # Internally inconsistent memory with a valid checksum is still refused.
    var broken := s.slice.to_dict()
    broken.memory.ledger[owners[0]][0].links = [999999]
    var parser := JSON.new()
    parser.parse(raw)
    var payload: Dictionary = JSON.parse_string(parser.data.payload)
    payload.slice = broken
    var text := JSON.stringify(payload, "", true)
    var resealed := JSON.stringify({"payload":text, "sha256":text.sha256_text()})
    check(ConversationSliceSave.decode(resealed).get("reason", "") == "memory_links", "S12 inconsistent memory (dangling link) refused")
    var missing_rows := s.slice.to_dict()
    missing_rows.memory.ledger[owners[0]].pop_back()
    payload.slice = missing_rows
    text = JSON.stringify(payload, "", true)
    var w4 := ConversationSeasonStore.write(raw, root)
    tamper(root + "/gen-%d.json" % int(w4.gen), raw, JSON.stringify({"payload":text, "sha256":text.sha256_text()}))
    check(ConversationSeasonStore.load(root).get("reason", "") in ["corrupt", "incomplete"], "S12 a re-sealed archive missing a record is not loaded silently")
    # S13 complete export/import round trip.
    var exported := ConversationSeasonStore.export_text(raw)
    var imported := ConversationSeasonStore.import_text(exported, other)
    var again := ConversationSeasonStore.load(other)
    var restored := ConversationSliceSave.decode(str(again.get("raw", "")))
    check(imported.ok and restored.ok, "S13 export imports into a fresh store")
    if restored.ok:
        var m1: Dictionary = ConversationMemory.saved(s.slice.state.memory)
        var m2: Dictionary = ConversationMemory.saved(restored.session.slice.state.memory)
        check(equal(m1, m2) and m2.digests.size() == 18 and m2.beliefs.size() == 1, "S13 T1-T4, digests, beliefs and links round-trip")
        restored.session.close()
    check(not ConversationSeasonStore.import_text(exported.replace("ledger", "ledgeX"), other).ok, "S13 damaged export rejected")
    # S14 published M2 envelope (no M3 keys) loads additively; nothing fabricated.
    var m2s := fresh()
    m2s.choose("unsure")
    var m2_state := m2s.slice.to_dict()
    m2_state.memory.erase("digests")
    m2_state.memory.erase("beliefs")
    for owner: String in m2_state.memory.ledger:
        for row: Dictionary in m2_state.memory.ledger[owner]:
            for k: String in ["class", "prov", "confidence", "witnesses", "confidential"]: row.erase(k)
    var raw_m2 := ConversationSliceSave.encode(m2s)
    parser.parse(raw_m2)
    var p2: Dictionary = JSON.parse_string(parser.data.payload)
    p2.slice = m2_state
    var t2 := JSON.stringify(p2, "", true)
    var old_save := JSON.stringify({"payload":t2, "sha256":t2.sha256_text()})
    var up := ConversationSliceSave.decode(old_save)
    check(up.ok, "S14 published M2 save decodes")
    if up.ok:
        var mem: Dictionary = up.session.slice.state.memory
        check(mem.digests.is_empty() and mem.beliefs.is_empty() and mem.seq == m2_state.memory.seq and mem.ledger.size() == m2_state.memory.ledger.size(), "S14 M2 rows kept; tiers added empty; no rows fabricated")
        up.session.close()
    # S14 v9 -> v10: only genuine claims and sightings; v9 save untouched.
    m2s.later(240)
    var sim := m2s.lab.sim
    # Genuine v9 history produced by the engine's own claim path.
    var ids: Array = sim.roster.keys().filter(func(id: String) -> bool: return sim.roster[id].tribe == sim.roster[sim.contestant_for(sim.player_id)].tribe)
    sim._claim(ids[1], ids[2], ids[3], "help_seen", "m3-test:1", 0, "", 600)
    sim._claim(ids[4], ids[5], ids[1], "work_seen", "m3-test:2", 0, "", 500)
    var v9 := SaveCodec.encode(sim.snapshot(), maxi(1, sim.revision), maxi(1, sim.tick))
    var restored9 := SaveCodec.decode(v9, m2s.catalog)
    check(restored9.get("status") == "valid", "v9 envelope valid")
    var sim9 := SeasonSimulation.restore(restored9.state, false, 9, m2s.catalog)
    var claims := 0
    var sightings := 0
    for owner: String in sim9.social_exchange.claims: claims += sim9.social_exchange.claims[owner].size()
    for owner: String in sim9.social_exchange.sightings: sightings += sim9.social_exchange.sightings[owner].size()
    var state := ConversationV9Migration.migrate(sim9)
    check(state.migration.counts == {"claims":claims, "sightings":sightings} and claims + sightings > 0, "S14 v9 migration copies exactly the existing claims (%d) and sightings (%d)" % [claims, sightings])
    var fabricated := 0
    for lane: String in ["ledger", "ring"]:
        for owner: String in state.memory[lane]:
            for row: Dictionary in state.memory[lane][owner]:
                if row.kind in ["commitment", "disclosure_personal", "disclosure_strategic", "intro"]: fabricated += 1
    check(fabricated == 0 and ConversationMemory.validate(state.memory).is_empty(), "S14 migration fabricates no conversation history")
    check(SaveCodec.encode(sim9.snapshot(), maxi(1, sim.revision), maxi(1, sim.tick)) == v9, "S14 the v9 save is not modified by migration")
    m2s.close()
    s.close()
    clean(root)
    clean(other)
    print("M3 storage (synthetic 18x39): ", JSON.stringify(metrics))
    print("M3 envelope: bytes=%d encode_ms=%.1f write_ms=%.1f load_decode_ms=%.1f" % [raw.length(), encode_ms, write_ms, load_ms])
    print("conversation_persistence_test: %d checks, %d failures" % [checks, failures])
    quit(1 if failures else 0)
