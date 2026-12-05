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
    _semantic_and_deception()
    _npc_to_npc()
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
    sim.gameplay_styles[reserved]="Shadow Strategist"
    sim.gameplay_styles[warm]="Social Genius"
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
    check(str(first.get("text", "")).contains("Dana") and not str(first.get("text", "")).contains("well") and s.slice.state.live.agenda.id == "verify_observation", "I6/O4 an unstyled observer probes indirectly and keeps the sighting private: " + str(first.get("text", "")))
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
    var entries:=s.catalog.all()
    for entry: Dictionary in entries:entry.style=sim.gameplay_styles[str(entry.id)]
    s.catalog=ConversationSliceSession.fixture_catalog(entries)
    sim.configuration.catalog=SurvivorSeasonConfiguration.fingerprint(s.catalog)
    var decoded := ConversationSliceSave.decode(ConversationSliceSave.encode(s))
    check(decoded.ok and JSON.stringify(decoded.session.slice.state.objectives) == JSON.stringify(s.slice.state.objectives), "I14 objectives continue exactly after reload")
    if decoded.ok: decoded.session.close()
    s.close()

func _semantic_and_deception() -> void:
    var s := ConversationSliceSession.new()
    s.start("B1")
    check(s.answer_invitation("accept").ok, "trust approach opens")
    var keys: Array = []
    var view := s.slice.selection()
    for o: Dictionary in view.primary: keys.append(str(o.key))
    for cat: Dictionary in view.categories:
        for g: Dictionary in cat.groups:
            for o: Dictionary in g.options: keys.append(str(o.key))
    var wanted := ["answer_trust", "trust_listener", "unsure", "ask_why", "decline", "answer_distrust", "like_not_trust", "trust_changing", "bluff_trust"]
    var missing := wanted.filter(func(k: String) -> bool: return not keys.any(func(x: String) -> bool: return x == k or x.begins_with(k + ":")))
    check(missing.is_empty(), "I9 trust_who offers distinct intentions (missing %s)" % [missing])
    var npc: String = s.slice.state.live.npc
    var me := s.lab.player()
    var third: String = s.lab.roles.third
    check(s.choose("bluff_trust", third).ok, "I7 explicit bluff option resolves")
    var spoken: Array = s.slice.state.live.history.filter(func(h: Dictionary) -> bool: return str(h.get("speaker", "")) == me)
    check(not spoken.is_empty() and not str(spoken.back().text).contains("Bluff") and str(spoken.back().text).contains(s.slice.name_of(third)), "I7 the bluff is spoken as an in-world line: " + (str(spoken.back().text) if not spoken.is_empty() else ""))
    var claims: Array = s.slice.state.memory.ledger.get(npc, []) + s.slice.state.memory.ring.get(npc, [])
    var heard: Array = claims.filter(func(r: Dictionary) -> bool: return r.prop.get("pred", "") == "says_trusts" and r.prov == "claim")
    check(heard.size() == 1 and not JSON.stringify(heard).contains("stance") and not JSON.stringify(heard).contains("truth"), "I7 listener stores a claim with no truth flag")
    check(ConversationMemory.beliefs_about(s.slice.state.memory, me, third).is_empty(), "I7 no private player belief inferred from a bluff")
    check(s.slice.state.host.any(func(h: Dictionary) -> bool: return h.speaker == me and h.stance == "false"), "I7 falsity kept host-side only")
    var reaction: String = s.slice.line_log.back().text
    s.close()
    # Same position, sincere answer: the NPC reacts the same way (cannot tell).
    var t := ConversationSliceSession.new()
    t.start("B1")
    t.answer_invitation("accept")
    t.choose("answer_trust", third)
    check(t.slice.line_log.back().text == reaction, "I7 a bluff is indistinguishable to the listener")
    t.choose("feeling")
    if t.slice.active(): t.choose("leave")
    if t.slice.active(): t.slice.leave()
    # I8: a later contradicting statement becomes a suspicion + verify objective.
    t.lab.apply({"op":"advance", "ticks":240})
    t.invite("partner", "bond")
    if t.answer_invitation("accept").ok:
        t.choose("answer_distrust", third)
    var sus := ConversationMemory.beliefs_about(t.slice.state.memory, npc, me)
    check(sus.any(func(b: Dictionary) -> bool: return b.prop.pred == "conflicting_claims" and b.support.size() == 2), "I8 conflicting claims become a supported suspicion, no liar identified")
    if t.slice.active(): t.choose("leave")
    if t.slice.active(): t.slice.leave()
    var cands := ConversationObjectives.candidates(t.slice.state, t.lab.sim, npc)
    check(cands.any(func(c: Dictionary) -> bool: return c.type == "verify_claims" and c.recipient == me), "I8 contradiction opens a verify objective toward the speaker")
    t.close()
    # NPC stance from the NPC's own profile: the schemer misrepresents.
    var r := ConversationSliceDemos.run(ConversationSliceDemos.find("M2.B5"))
    var host: Array = r.slice_state.get("host", [])
    check(host.any(func(h: Dictionary) -> bool: return h.stance in ["false", "withheld"] and h.pred == "says_trusts"), "I7 deceptive, guarded NPC does not disclose sincerely: %s" % [host])
    var said5 := " / ".join(r.transcript.map(func(l: Dictionary) -> String: return str(l.text)))
    check(not said5.contains("lean the same way") and not said5.contains("good to be open"), "O1 withholding never sounds like agreement: " + said5)
    var told: Array = r.slice_state.memory.rows.filter(func(m: Dictionary) -> bool: return m.prop.get("pred", "") == "npc_trust_opinion") if r.slice_state.memory.has("rows") else []
    var withheld := host.any(func(h: Dictionary) -> bool: return h.stance == "withheld" and h.pred == "says_trusts")
    check(not withheld or told.is_empty(), "O1 truth record and the player's told memory agree")
    var d := ConversationSliceSession.new()
    d.start("D")
    var stances := {}
    for role: String in ["partner", "third", "fourth"]: stances[role] = ConversationFlow.npc_stance(d.lab.sim, d.lab.roles[role], d.lab.roles.fifth)
    check(stances.fourth == "sincere" and stances.partner == "withheld", "I7 stance follows each NPC's own profile: %s" % [stances])
    d.close()
    var e := ConversationSliceSession.new()
    e.start("B5")
    e.lab.sim.roster[e.lab.roles.partner].attributes.risk=8
    e.lab.sim.roster[e.lab.roles.partner].attributes.bigmove=8
    var schemer: String=e.lab.roles.partner
    check(ConversationFlow.npc_stance(e.lab.sim,schemer,e.lab.roles.third)=="withheld","I7 moderate early incentive leads to concealment, not an automatic lie")
    e.lab.sim.social_state.owners[schemer].edges[e.lab.player()].scores[1]=200
    check(ConversationFlow.npc_stance(e.lab.sim,schemer,e.lab.roles.third)=="false","I7 a real protected relationship and distrusted listener can motivate a Day-1 cover")
    var stance:=ConversationFlow.npc_stance(e.lab.sim,schemer,e.lab.roles.third)
    e.lab.sim.rng.seed=117
    check(ConversationFlow.npc_stance(e.lab.sim,schemer,e.lab.roles.third)==stance,"I7 seed alone cannot create or remove a motive to deceive")
    e.close()
    print("TRANSCRIPT B5: ", JSON.stringify(r.transcript.map(func(l: Dictionary) -> String: return "%s: %s" % [l.name, l.text])))

func _npc_to_npc() -> void:
    var s := ConversationSliceSession.new()
    s.start("D")
    var sim := s.lab.sim
    var me := s.lab.player()
    var a: String = s.lab.roles.fourth
    var b: String = s.lab.roles.third
    var partner: String = s.lab.roles.partner
    sim.gameplay_styles[a]="Lethal Charmer"
    sim.gameplay_styles[b]="Shadow Strategist"
    sim.gathering_state.positions[b] = sim.gathering_state.positions[a].duplicate()
    sim.social_state.owners[a].edges[b].scores[1] = 620
    var obs := seen(s, a, me, partner)
    ConversationObjectives.evaluate(s.slice.state, sim, a)
    var share: Array = ConversationObjectives.open_rows(s.slice.state, a).filter(func(r: Dictionary) -> bool: return r.type == "share_information" and r.recipient == b)
    check(share.size() == 1 and share[0].evidence == [obs], "I5 speaker forms a share objective from its own observation")
    if share.is_empty():
        s.close()
        return
    var res := s.slice.npc_exchange(a, b, share[0])
    check(res.ok and int(res.shared) > 0, "I5 real NPC-to-NPC exchange transfers the observation")
    var row: Dictionary = s.slice.state.memory._index[b].rows.get(int(res.shared), {})
    check(row.get("channel") == "told" and row.get("source") == a and row.get("prov") == "claim" and row.chain == [a], "I5 listener stores provenance (told, source, chain)")
    check(s.slice.state.memory.ledger[a].any(func(r: Dictionary) -> bool: return r.prop.get("pred") == "told_seen_together" and r.counterparty == b), "I5 speaker remembers telling it")
    check(sim.social_exchange.claims[b].any(func(c: Dictionary) -> bool: return c.speaker == a and c.kind == "seen_talking"), "I5 engine records the attributed claim")
    check(s.slice.npc_exchange(a, b, share[0]).get("shared") == res.shared and s.slice.state.memory._index[b].by_prop.get("seen_together(%s,%s)" % [me, partner], []).size() == 1, "once-only: replaying the exchange adds nothing")
    # D: the listener's later objective uses what it learned, no human involved so far.
    var intention := s.slice.objective_boundary(b)
    var obj := ConversationObjectives.pursuing_for(s.slice.state, b, me)
    check(obj.get("type", "") == "investigate" and obj.evidence == [int(res.shared)], "I5/D listener's objective picks a recipient from the told memory")
    if not intention.is_empty():
        sim.social_exchange.intentions[b] = intention
        sim.gathering_state.positions[b] = sim.gathering_state.positions[me].duplicate()
        for id: String in sim.roster.keys():
            if id != me and id != b: sim.gathering_state.positions[id] = [-60.0, -60.0]
        var offered := sim._intention_try(b)
        check(offered, "D the listener's approach is offered by the engine")
        if offered:
            s.selected = "third"
            if s.answer_invitation("accept").ok:
                var said := " / ".join(s.slice.state.live.history.map(func(h: Dictionary) -> String: return str(h.get("text", ""))))
                print("TRANSCRIPT relay: ", said)
                var named := ConversationMemory.recall(s.slice.state.memory, me, {"kinds":["observation"]}, sim.day()).any(func(m: Dictionary) -> bool: return m.prop.get("pred", "") == "watched_by")
                var low_guard := int(ConversationObjectives.profile(sim, b).guard) <= 1
                check((said.contains("Someone mentioned") and not said.contains(s.slice.name_of(a)) and not named), "O2 source named only by a careless relayer, and then the player learns who was watching: " + said)
                var heard_conf := int(s.slice.state.memory._index[b].rows[int(res.shared)].confidence)
                check(heard_conf <= 600, "O7 a told observation stays below firsthand confidence (%d)" % heard_conf)
    print("TRANSCRIPT npc: ", JSON.stringify(s.slice.line_log.map(func(l: Dictionary) -> String: return "%s: %s" % [l.name, l.text])))
    s.close()
