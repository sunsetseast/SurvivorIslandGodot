extends SceneTree
## Phase 5E.1 M4 independent objectives, disclosure/deception and NPC-to-NPC
## exchange (contract §7 I-series, subset per checkpoint).
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        failures += 1
        printerr("FAIL: ", label)
func seen(s: ConversationSliceSession, owner: String, a: String, b: String, channel := "firsthand", source := "") -> int:
    return ConversationMemory.remember(s.slice.state.memory, owner, {"kind":"observation", "channel":channel, "source":source, "chain":[source] if not source.is_empty() else [],
        "counterparty":a, "subject":b, "witnesses":[a, b], "place":"well", "day":s.lab.sim.day(), "tick":s.lab.sim.tick, "sig":3, "prop":{"pred":"seen_together", "args":[a, b]}})
func _run() -> void:
    _objectives()
    print("conversation_objectives_test: %d checks, %d failures" % [checks, failures])
    quit(1 if failures else 0)

func _objectives() -> void:
    var s := ConversationSliceSession.new()
    s.start("D")
    var sim := s.lab.sim
    var me := s.lab.player()
    var reserved: String = s.lab.roles.partner
    var warm: String = s.lab.roles.fourth
    var third: String = s.lab.roles.third
    # I1: identical evidence, different profiles -> different rankings.
    seen(s, reserved, me, third)
    seen(s, warm, me, third)
    var pr := ConversationObjectives.profile(sim, reserved)
    var pw := ConversationObjectives.profile(sim, warm)
    check(int(pr.guard) > int(pw.guard) and int(pw.social) > int(pr.social), "I1 profiles differ from attributes (guard %d/%d social %d/%d)" % [pr.guard, pw.guard, pr.social, pw.social])
    var cr := ConversationObjectives.candidates(s.slice.state, sim, reserved).map(func(c: Dictionary) -> String: return "%s>%s:%d" % [c.type, c.recipient, c.score])
    var cw := ConversationObjectives.candidates(s.slice.state, sim, warm).map(func(c: Dictionary) -> String: return "%s>%s:%d" % [c.type, c.recipient, c.score])
    check(cr != cw and not cr.is_empty(), "I1 same evidence, different objective rankings\n  reserved %s\n  warm %s" % [cr.slice(0, 3), cw.slice(0, 3)])
    print("RANK reserved ", cr.slice(0, 3), " warm ", cw.slice(0, 3))
    # I3/I6: the reserved NPC forms an investigate objective from its own evidence.
    var intention := s.slice.objective_boundary(reserved)
    var obj := ConversationObjectives.pursuing_for(s.slice.state, reserved, me)
    check(not intention.is_empty() and intention.to == me and SocialInitiative.valid_intention(intention, reserved, sim.roster, sim.tick, sim.day()), "I3 objective becomes a valid seek intention for the existing initiative")
    check(obj.get("type", "") == "investigate" and not obj.evidence.is_empty(), "I6 investigate objective grounded in owned evidence ids %s" % [obj.get("evidence", [])])
    # Real invitation through the engine, then the agenda cites the evidence.
    sim.social_exchange.intentions[reserved] = intention
    check(sim._intention_try(reserved), "engine offers the objective-driven approach")
    s.selected = "partner"
    check(s.answer_invitation("accept").ok, "player accepts")
    var first: Dictionary = s.slice.line_log.back() if not s.slice.line_log.is_empty() else {}
    check(str(first.get("text", "")).contains("well") and s.slice.state.live.agenda.id == "verify_observation", "I6 talk cites the owned observation: " + str(first.get("text", "")))
    print("TRANSCRIPT investigate: ", first.get("name", ""), ": ", first.get("text", ""))
    check(s.slice.open_expectation().get("kind", "") == "confirm_observation", "the citation opens an answerable expectation")
    s.choose("qualify_seen")
    if s.slice.active(): s.choose("leave")
    if s.slice.active(): s.slice.leave()
    var after: Array = ConversationObjectives.current(s.slice.state, reserved).filter(func(r: Dictionary) -> bool: return int(r.id) == int(obj.id))
    var history: Array = ConversationObjectives.rows(s.slice.state, reserved).filter(func(r: Dictionary) -> bool: return int(r.id) == int(obj.id)).map(func(r: Dictionary) -> String: return r.status)
    check(after.size() == 1 and after[0].status in ["resolved", "reconsidered"] and history.slice(0, 3) == ["open", "seeking", "pursuing"], "I3 status appended, not rewritten: %s" % [history])
    # Dawn reconsideration: stale objectives are abandoned, never resolved by fiat.
    var live_before := ConversationObjectives.open_rows(s.slice.state, warm).size()
    ConversationObjectives.evaluate(s.slice.state, sim, warm)
    for i in 5: s.lab.apply({"op":"advance", "ticks":2880})
    ConversationObjectives.evaluate(s.slice.state, sim, warm)
    var notes: Array = ConversationObjectives.rows(s.slice.state, warm).map(func(r: Dictionary) -> String: return str(r.note))
    check(notes.has("stale") or live_before == 0 and ConversationObjectives.open_rows(s.slice.state, warm).size() <= ConversationObjectives.MAX_OPEN, "dawn reconsideration abandons stale objectives")
    # I14: objectives survive save/reload exactly.
    var decoded := ConversationSliceSave.decode(ConversationSliceSave.encode(s))
    check(decoded.ok and JSON.stringify(decoded.session.slice.state.objectives) == JSON.stringify(s.slice.state.objectives), "I14 objectives continue exactly after reload")
    if decoded.ok: decoded.session.close()
    s.close()
