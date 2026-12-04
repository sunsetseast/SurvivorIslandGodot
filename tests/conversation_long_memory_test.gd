extends SceneTree
## Phase 5E.1 M3.3: late-season retrieval through the real slice (Day 1
## statement, unrelated real exchanges, SYNTHETIC competing memory, Day 39
## reconnect, save/reload/continue) and Oracle's decision-info cases O1-O5.
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        failures += 1
        printerr("FAIL: ", label)
func r(kind: String, day: int, extra := {}) -> Dictionary:
    var base := {"kind":kind, "channel":"firsthand", "day":day, "tick":day * 1440, "place":"camp", "sig":2}
    base.merge(extra, true)
    return base
func ids(rows: Array) -> Array: return rows.map(func(x: Dictionary) -> int: return int(x.id))
func lines(s: ConversationSliceSession, exchange: int) -> Array:
    return s.slice.line_log.filter(func(l: Dictionary) -> bool: return int(l.exchange) == exchange).map(func(l: Dictionary) -> String: return "%s: %s" % [l.name, l.text])
func _run() -> void:
    _late_season()
    _oracle_cases()
    print("conversation_long_memory_test: %d checks, %d failures" % [checks, failures])
    quit(1 if failures else 0)

func _late_season() -> void:
    var s := ConversationSliceSession.new()
    s.start("C")
    var sim := s.lab.sim
    var me := s.lab.player()
    var partner: String = s.lab.roles.partner
    # The demo partner's own attributes (warm: likeability 8, connections 6)
    # value personal bonds; nothing is overridden for the test.
    check(s.begin().ok, "L1 Day 1 conversation opens")
    var first := int(s.slice.state.live.id)
    check(s.choose("share_why_here").ok, "L2 player makes a personal statement (Day 1)")
    var disclosure: Dictionary = {}
    for row: Dictionary in s.slice.state.memory.ledger.get(partner, []):
        if row.kind == "disclosure_personal" and row.source == me: disclosure = row
    check(not disclosure.is_empty() and int(disclosure.day) == 1, "L2 the partner holds a Day-1 told disclosure")
    s.choose("leave")
    if s.slice.active(): s.slice.leave()
    var owners: Array = sim.roster.keys()
    var unrelated := 0
    for day in range(2, 39):
        s.lab.apply({"op":"advance", "ticks":2880})
        # Competing activity: synthetic rows for every owner (tagged synthetic).
        ConversationMemoryWorkload.run(s.slice.state.memory, owners, day, 100 + day, day)
        if day % 9 == 0:
            s.selected = "third"
            if s.begin().ok:
                unrelated += 1
                s.choose("leave")
                if s.slice.active(): s.slice.leave()
            s.selected = "partner"
    check(sim.day() >= 38 and unrelated >= 2, "L3 time advanced to day %d with %d unrelated real exchanges" % [sim.day(), unrelated])
    var competing: int = s.slice.state.memory.ledger.get(partner, []).size() + s.slice.state.memory.ring.get(partner, []).size()
    for d: Dictionary in s.slice.state.memory.digests.get(partner, []): competing += int(d.count)
    check(competing > 300, "L3 substantial competing records for the partner (%d)" % competing)
    s.lab.apply({"op":"advance", "ticks":2880})
    var before: Array = sim.social_state.owners[partner].edges[me].scores.duplicate()
    check(s.begin().ok, "L4 Day %d reconnect opens" % sim.day())
    var late := int(s.slice.state.live.id)
    var after: Array = sim.social_state.owners[partner].edges[me].scores.duplicate()
    var recalled := false
    for row: Dictionary in s.slice.state.memory.ring.get(partner, []) + s.slice.state.memory.ledger.get(partner, []):
        if row.kind == "callback_used" and row.prop.get("args", []) == [int(disclosure.id)] and int(row.day) == sim.day(): recalled = true
    check(recalled, "L5 the NPC callback cites the Day-1 record through recall")
    check(int(after[0]) > int(before[0]) and int(after[1]) == int(before[1]), "O2 personal callback raised affinity only (affinity %d->%d, trust %d->%d)" % [before[0], after[0], before[1], after[1]])
    var transcript_late := lines(s, late)
    # Save, reload and continue without losing history.
    var root := "user://m3-long-%d" % Time.get_ticks_usec()
    var raw := ConversationSliceSave.encode(s)
    check(ConversationSeasonStore.write(raw, root).ok, "L6 kept with full history (%d bytes)" % raw.length())
    var decoded := ConversationSliceSave.decode(str(ConversationSeasonStore.load(root).get("raw", "")))
    check(decoded.ok, "L6 reload validates " + str(decoded.get("reason", "")))
    if decoded.ok:
        var back: ConversationSliceSession = decoded.session
        var row := back.slice.record_for("disclosure_personal")
        check(int(row.get("id", 0)) == int(disclosure.id), "L6 the Day-1 disclosure is still guaranteed after reload")
        var keys := func(x: ConversationSliceSession) -> Array: return x.slice.selection().primary.map(func(o: Dictionary) -> String: return str(o.key))
        check(keys.call(back) == keys.call(s), "L6 continuation offers identical memory-driven options")
        check(back.choose(str(back.slice.selection().primary[0].key)).ok, "L6 the conversation continues after reload")
        back.close()
    for name: String in DirAccess.get_files_at(root): DirAccess.remove_absolute(root + "/" + name)
    DirAccess.remove_absolute(root)
    print("TRANSCRIPT day1: ", JSON.stringify(lines(s, first)))
    print("TRANSCRIPT day%d: " % sim.day(), JSON.stringify(transcript_late))
    s.close()

func _oracle_cases() -> void:
    var m := ConversationMemory.initial()
    # O1 pairing: Day 2 A sees B and C return from the well; Day 14 tally shows them voting together.
    var seen := ConversationMemory.remember(m, "A", r("observation", 2, {"counterparty":"B", "subject":"C", "place":"well", "witnesses":["B", "C"], "prop":{"pred":"seen_together", "args":["B", "C"]}}))
    for i in 60: ConversationMemory.remember(m, "A", r("opinion", 3 + i % 10, {"counterparty":"B", "sig":1, "source":"synthetic"}))
    var claim_b := ConversationMemory.remember(m, "A", r("vote", 13, {"class":"vote", "channel":"told", "prov":"claim", "counterparty":"B", "subject":"X", "prop":{"pred":"claimed_vote", "args":["B", "X"]}, "sig":4}))
    var tally := ConversationMemory.remember(m, "A", r("outcome", 14, {"class":"vote", "prov":"objective_event", "counterparty":"B", "subject":"C", "prop":{"pred":"voted_together", "args":["B", "C", "Y"]}, "sig":5, "links":[claim_b]}))
    var promoted: int = int(m._index.A.promoted.get(seen, 0))
    check(promoted > 0 and promoted in ids(ConversationMemory.recall(m, "A", {"partner":"B"}, 14)), "O1 Day-14 guaranteed recall includes the promoted Day-2 pairing")
    check(tally in ids(ConversationMemory.recall(m, "A", {"partner":"B"}, 14)) and m._index.A.rows[tally].prov == "objective_event", "O1 tally is kept as an objective event, claim stays a claim")
    # O3 moot deal.
    var d1 := ConversationMemory.remember(m, "A", r("commitment", 2, {"class":"commitment", "channel":"told", "counterparty":"D", "prop":{"pred":"safe_tonight", "args":["A"]}, "sig":4}))
    ConversationMemory.correct(m, "A", d1, r("outcome", 2, {"class":"commitment", "prov":"outcome", "counterparty":"D", "status":"moot", "sig":4, "prop":{"pred":"tribe_won_immunity", "args":[]}}))
    var d2 := ConversationMemory.remember(m, "A", r("commitment", 14, {"class":"commitment", "channel":"told", "counterparty":"D", "prop":{"pred":"safe_tonight", "args":["A"]}, "sig":4}))
    var got := ConversationMemory.recall(m, "A", {"partner":"D", "prop":{"pred":"safe_tonight", "args":["A"]}}, 14)
    check(d1 in ids(got) and d2 in ids(got) and ConversationMemory.status_of(m, "A", d1) == "moot" and m._index.A.by_class.get("betrayal", []).is_empty(), "O3 first offer recalled as moot context, not a betrayal")
    # O4 leak.
    var confide := ConversationMemory.remember(m, "A", r("disclosure_strategic", 3, {"class":"confidence", "channel":"own_statement", "counterparty":"E", "subject":"T", "confidential":true, "sig":5, "prop":{"pred":"target", "args":["T"]}}))
    var confront := ConversationMemory.remember(m, "A", r("disagreement", 4, {"class":"conflict", "counterparty":"T", "subject":"A", "sig":5, "prop":{"pred":"confronted_about_target", "args":["T", "A"]}}))
    var leak := ConversationMemory.believe(m, "A", {"subject":"E", "prov":"suspicion", "support":[confide, confront], "confidence":700, "day":4, "prop":{"pred":"leaked", "args":["E", confide]}})
    var e14 := ConversationMemory.recall(m, "A", {"partner":"E"}, 14)
    var suspicion := ConversationMemory.beliefs_about(m, "A", "E")
    check(confide in ids(e14) and suspicion.size() == 1 and int(suspicion[0].id) == leak and suspicion[0].support == [confide, confront], "O4 Day 14: the confidence and the supported leak suspicion are available to decline E")
    check(ConversationMemory.recall(m, "E", {"partner":"A"}, 14).is_empty(), "O4 E cannot see A's suspicion or confidence (owner-scoped)")
    # O5 juror bond vs betrayal.
    var bond := ConversationMemory.remember(m, "A", r("bond", 2, {"class":"bond", "counterparty":"F", "sig":4, "prop":{"pred":"helped_alone", "args":["F"]}}))
    var promise := ConversationMemory.remember(m, "A", r("commitment", 20, {"class":"commitment", "channel":"told", "counterparty":"F", "sig":4, "prop":{"pred":"final_three", "args":["A", "F"]}}))
    var betrayal := ConversationMemory.remember(m, "A", r("betrayal", 30, {"class":"betrayal", "prov":"outcome", "counterparty":"F", "sig":6, "links":[promise], "prop":{"pred":"voted_out_by", "args":["F", "A"]}}))
    var juror := ConversationMemory.recall(m, "A", {"partner":"F"}, 36)
    var w := ConversationMemory.style_weights({"honesty":9, "paratend":8, "connections":7, "likeability":7})
    check(bond in ids(juror) and betrayal in ids(juror) and promise in ids(juror), "O5 Day-36 juror keeps both the kindness and the betrayal in T3")
    check(m._index.A.rows[bond]["class"] != m._index.A.rows[betrayal]["class"] and int(w.betrayal) != int(w.bond), "O5 weighted separately by class and personal style")
