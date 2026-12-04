extends SceneTree
## Phase 5E.1 M3 season-long memory: tiers, indexed owner-scoped retrieval,
## promotion, compaction and status history (contract §8, S-series).
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        failures += 1
        printerr("FAIL: ", label)
func r(kind: String, day: int, extra := {}) -> Dictionary:
    var base := {"kind":kind, "channel":"firsthand", "day":day, "tick":day * 100, "place":"camp", "sig":2}
    base.merge(extra, true)
    return base
func ids(rows: Array) -> Array: return rows.map(func(x: Dictionary) -> int: return int(x.id))
## Synthetic routine pressure for one owner (labelled synthetic in metrics).
func chatter(m: Dictionary, owner: String, day: int, n: int) -> void:
    for i in n: ConversationMemory.remember(m, owner, r("opinion", day, {"counterparty":"c%d" % (2 + i % 17), "prop":{"pred":"small_talk", "args":[i % 3]}, "sig":1, "source":"synthetic"}))
func _run() -> void:
    var m := ConversationMemory.initial()
    # S1: Day-1 commitment and confidence stay guaranteed on Day 39 under pressure.
    var promise := ConversationMemory.remember(m, "c1", r("commitment", 1, {"class":"commitment", "counterparty":"c2", "channel":"told", "prop":{"pred":"safe", "args":["c1"]}, "sig":4}))
    var confide := ConversationMemory.remember(m, "c1", r("disclosure_strategic", 1, {"class":"confidence", "counterparty":"c3", "subject":"c9", "channel":"own_statement", "confidential":true, "sig":5}))
    var day2_seen := ConversationMemory.remember(m, "c1", r("observation", 2, {"counterparty":"c4", "subject":"c5", "place":"well", "witnesses":["c4", "c5"], "prop":{"pred":"seen_together", "args":["c4", "c5"]}}))
    var routine_ids: Array = []
    for day in range(1, 40):
        chatter(m, "c1", day, 12)
        ConversationMemory.compact_day(m, "c1", day)
    check(not m.ring.c1.is_empty() and m.ring.c1.size() <= ConversationMemory.RING + 2, "S2 T1 stays bounded by compacting routine chatter only")
    check(m.digests.c1.size() > 0 and m.digests.c1.size() <= 17 * 3, "S2 T2 digests are tiny and keyed by (counterparty, topic, valence)")
    var digest_total := 0
    for d: Dictionary in m.digests.c1: digest_total += int(d.count)
    check(digest_total + m.ring.c1.filter(func(x: Dictionary) -> bool: return x.prop.get("pred", "") == "small_talk").size() == 39 * 12, "S2 lossy chatter is counted, not silently dropped")
    var day39 := ConversationMemory.recall(m, "c1", {"partner":"c2"}, 39)
    check(promise in ids(day39), "S1 Day-1 commitment is recall-guaranteed on Day 39")
    check(confide in ids(ConversationMemory.recall(m, "c1", {"subject":"c9"}, 39)), "S1 Day-1 confidence is recall-guaranteed on Day 39")
    check(m.ledger.c1.size() == 2 and m.ring.c1.any(func(x: Dictionary) -> bool: return int(x.id) == day2_seen), "S2 T3 intact and the Day-2 pairing (non-chatter) never compacted")
    # S3: later evidence promotes the Day-2 observation; source intact.
    var before: Dictionary = m._index.c1.rows[day2_seen].duplicate(true)
    var tally := ConversationMemory.remember(m, "c1", r("vote", 14, {"class":"vote", "prov":"objective_event", "subject":"c5", "counterparty":"c4", "prop":{"pred":"seen_together", "args":["c4", "c5"]}, "sig":5}))
    var promoted: int = int(m._index.c1.promoted.get(day2_seen, 0))
    check(promoted > tally, "S3 a Day-2 observation becomes T3 when later evidence lands")
    var prow: Dictionary = m._index.c1.rows.get(promoted, {})
    check(m._index.c1.lane.get(promoted) == "ledger" and prow.links == [day2_seen] and prow.day == 2 and prow.place == "well" and prow.witnesses == ["c4", "c5"], "S3 promotion keeps identities, day, place, witnesses and links the source")
    check(JSON.stringify(m._index.c1.rows[day2_seen]) == JSON.stringify(before), "S3 the source row is not rewritten")
    check(ConversationMemory.promote(m, "c1", day2_seen, "again") == promoted, "S3 promotion is idempotent")
    check(promoted in ids(ConversationMemory.recall(m, "c1", {"partner":"c4"}, 39)), "O1-core promoted pairing is guaranteed for the pair")
    # S9: guaranteed rows survive beyond SCORED_TOP newer scored rows.
    for i in 10: ConversationMemory.remember(m, "c1", r("opinion", 30 + i % 9, {"counterparty":"c2", "subject":"c2", "sig":3}))
    var p2 := ConversationMemory.recall(m, "c1", {"partner":"c2"}, 39)
    check(promise in ids(p2) and p2.size() == 1 + ConversationMemory.SCORED_TOP, "S9 a guaranteed row is returned beyond top-k newer scored rows")
    # S5: owner-scoped knowledge.
    check(ConversationMemory.recall(m, "c2", {"partner":"c1"}, 39).is_empty() and ConversationMemory.recall(m, "c3", {"subject":"c9"}, 39).is_empty(), "S5 other owners cannot retrieve c1's private records")
    # S6: provenance distinct; confidential flag kept; rumor from hop>=2.
    var rumor := ConversationMemory.remember(m, "c6", r("opinion", 5, {"channel":"told", "chain":["c7", "c8"], "subject":"c1"}))
    var claim := ConversationMemory.remember(m, "c6", r("opinion", 5, {"channel":"told", "chain":["c7"], "subject":"c1"}))
    check(m._index.c6.rows[rumor].prov == "rumor" and m._index.c6.rows[claim].prov == "claim" and m._index.c1.rows[day2_seen].prov == "observation", "S6 prov kinds stay distinct")
    check(m._index.c1.rows[confide].confidential and ConversationMemory.beliefs_about(m, "c1", "c9").is_empty(), "S6 confidential row kept; no belief auto-inferred from a statement")
    check(ConversationMemory.believe(m, "c1", {"subject":"c4", "prov":"suspicion", "support":[]}) == 0, "S6 a belief needs a support set")
    var belief := ConversationMemory.believe(m, "c1", {"subject":"c4", "prov":"suspicion", "support":[promoted, tally], "confidence":400, "day":14})
    check(belief > 0 and not belief in ids(ConversationMemory.recall(m, "c1", {"partner":"c4"}, 39)), "S6 T4 beliefs are never in the fact lanes")
    # S7: correction appends; original preserved.
    var orig_text: String = m._index.c1.rows[promise].text_ref
    var fix := ConversationMemory.correct(m, "c1", promise, r("commitment", 3, {"class":"commitment", "counterparty":"c2", "status":"corrected", "sig":4, "text_ref":"fix"}))
    check(m._index.c1.rows[promise].status == "open" and m._index.c1.rows[promise].text_ref == orig_text and m._index.c1.rows[promise].corrections == [fix] and m._index.c1.rows[fix].links == [promise], "S7 correct appends and preserves the original")
    # S8: commitment transitions; pre-immunity hypothetical becomes moot, not broken.
    var safe := ConversationMemory.remember(m, "c1", r("commitment", 2, {"class":"commitment", "counterparty":"c10", "channel":"told", "prop":{"pred":"safe_tonight", "args":["c1"]}, "sig":4}))
    check(ConversationMemory.status_of(m, "c1", safe) == "open" and safe in ids(m._index.c1.open_commitments), "S8 new commitment is open")
    ConversationMemory.correct(m, "c1", safe, r("outcome", 2, {"class":"commitment", "prov":"outcome", "counterparty":"c10", "status":"moot", "sig":4, "prop":{"pred":"immunity_won", "args":["tribe"]}}))
    check(ConversationMemory.status_of(m, "c1", safe) == "moot" and m._index.c1.rows[safe].status == "open", "S8 transition appends: hypothetical is moot, original row untouched")
    # S15: deterministic replay (ids, promotions, recall sets) and reindex parity.
    var snap := JSON.stringify(ConversationMemory.saved(m))
    var copy: Dictionary = JSON.parse_string(snap)
    ConversationMemory.ensure(copy)
    check(ids(ConversationMemory.recall(copy, "c1", {"partner":"c4"}, 39)) == ids(ConversationMemory.recall(m, "c1", {"partner":"c4"}, 39)), "S15 reindex after reload yields the same recall set")
    check(not snap.contains("_index"), "indexes are never saved")
    # Index cost: guaranteed lookup touches only matching rows.
    var touched: int = m._index.c1.by_counterparty.get("c2", []).size() + m._index.c1.by_subject.get("c2", []).size()
    check(touched < 40, "guaranteed lookup grows with matching rows, not season length (%d)" % touched)
    # Style weights are tendencies from the owner's own attributes.
    var schemer := ConversationMemory.style_weights({"paratend":9, "awareness":9, "alliances":8})
    check(int(schemer.observation) > int(ConversationMemory.style_weights({}).observation), "style weights scale contextual scores")
    print("conversation_memory_test: %d checks, %d failures" % [checks, failures])
    quit(1 if failures else 0)
