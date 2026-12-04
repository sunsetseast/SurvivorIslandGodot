class_name ConversationMemoryWorkload
extends RefCounted
## SYNTHETIC 18-contestant x 39-day memory workload (Phase 5E.1 M3). Systems
## that do not exist yet (votes, tallies, immunity) are represented by
## synthetic rows tagged source "synthetic"; this is a load and retention
## measurement, not a playable season. Deterministic for a given seed.
const PER_DAY := {"chatter":12, "pairing":4, "opinion":2}

## Fills `memory` for `owners` and returns measurements plus the ids of the
## Day-1 significant rows each owner must still retrieve on the last day.
static func run(memory: Dictionary, owners: Array, days := 39, seed := 5, first := 1) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed
    var early := {}
    var writes := 0
    var write_usec := 0
    var compact_usec := 0
    var start := Time.get_ticks_usec()
    for day in range(first, days + 1):
        for owner: String in owners:
            var others: Array = owners.filter(func(o: String) -> bool: return o != owner)
            var t0 := Time.get_ticks_usec()
            for i in PER_DAY.chatter:
                ConversationMemory.remember(memory, owner, {"kind":"opinion", "channel":"firsthand", "counterparty":others[rng.randi() % others.size()], "day":day, "tick":day * 1440 + i, "sig":1, "source":"synthetic", "prop":{"pred":"small_talk", "args":[rng.randi() % 4]}})
            for i in PER_DAY.pairing:
                var a: String = others[rng.randi() % others.size()]
                var b: String = others[(others.find(a) + 1 + rng.randi() % (others.size() - 1)) % others.size()]
                ConversationMemory.remember(memory, owner, {"kind":"observation", "channel":"firsthand", "counterparty":a, "subject":b, "witnesses":[a, b], "place":["well", "beach", "shelter", "forest"][rng.randi() % 4], "day":day, "tick":day * 1440 + 100 + i, "sig":2, "source":"synthetic", "prop":{"pred":"seen_together", "args":[a, b]}})
            for i in PER_DAY.opinion:
                ConversationMemory.remember(memory, owner, {"kind":"opinion", "channel":"told", "chain":[others[i]], "counterparty":others[i], "subject":others[(i + day) % others.size()], "day":day, "tick":day * 1440 + 200 + i, "sig":3, "source":"synthetic", "prop":{"pred":"assessment", "args":[rng.randi() % 3]}})
            if day == first or rng.randf() < 0.3:
                var id := ConversationMemory.remember(memory, owner, {"kind":"commitment", "class":"commitment", "channel":"told", "counterparty":others[day % others.size()], "day":day, "tick":day * 1440 + 300, "sig":4, "source":"synthetic", "prop":{"pred":"vote_with", "args":[owner]}})
                if day == first: early[owner] = {"commitment":id, "partner":others[day % others.size()]}
            if rng.randf() < 0.3:
                ConversationMemory.remember(memory, owner, {"kind":"disclosure_personal", "class":"disclosure_personal", "channel":"told", "counterparty":others[(day * 3) % others.size()], "day":day, "tick":day * 1440 + 400, "sig":4, "source":"synthetic", "prop":{"pred":"family", "args":[]}})
            if day % 3 == 0:
                ConversationMemory.remember(memory, owner, {"kind":"vote", "class":"vote", "channel":"firsthand", "prov":"objective_event", "subject":others[day % others.size()], "day":day, "tick":day * 1440 + 1300, "sig":5, "source":"synthetic", "prop":{"pred":"tally", "args":[day]}})
            writes += PER_DAY.chatter + PER_DAY.pairing + PER_DAY.opinion
            write_usec += Time.get_ticks_usec() - t0
            var t1 := Time.get_ticks_usec()
            ConversationMemory.compact_day(memory, owner, day)
            compact_usec += Time.get_ticks_usec() - t1
    var total_usec := Time.get_ticks_usec() - start
    # Recall latency: guaranteed + scored lookups for every owner on the last day.
    var r0 := Time.get_ticks_usec()
    var recalls := 0
    var retained := 0
    for owner: String in owners:
        var row: Dictionary = early.get(owner, {})
        var got := ConversationMemory.recall(memory, owner, {"partner":str(row.get("partner", ""))}, days)
        recalls += 1
        if got.any(func(x: Dictionary) -> bool: return int(x.id) == int(row.get("commitment", -1))): retained += 1
    var recall_usec := (Time.get_ticks_usec() - r0) / maxi(1, recalls)
    var x0 := Time.get_ticks_usec()
    ConversationMemory.reindex(memory)
    var reindex_usec := Time.get_ticks_usec() - x0
    var counts := {"ledger":0, "ring":0, "digests":0, "digest_events":0}
    for owner: String in owners:
        counts.ledger += memory.ledger.get(owner, []).size()
        counts.ring += memory.ring.get(owner, []).size()
        counts.digests += memory.digests.get(owner, []).size()
        for d: Dictionary in memory.digests.get(owner, []): counts.digest_events += int(d.count)
    var bytes := JSON.stringify(ConversationMemory.saved(memory)).length()
    return {"synthetic":true, "owners":owners.size(), "days":days, "records_written":int(memory.seq), "counts":counts, "memory_bytes":bytes, "bytes_per_day":bytes / days,
        "early_retained":retained, "early_expected":early.size(), "write_usec_avg":write_usec / maxi(1, writes), "compact_usec_total":compact_usec,
        "recall_usec_avg":recall_usec, "reindex_usec":reindex_usec, "total_usec":total_usec}
