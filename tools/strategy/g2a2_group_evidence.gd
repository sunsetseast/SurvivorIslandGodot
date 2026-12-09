extends "conversation_group_test.gd"
## Phase 5G G2a-2 group conversation evidence: three short representative
## transcripts on the real slice (synthetic M2 venue, seed 42). The stream is
## exactly what the player's UI receives; the "lab:" lines below each are
## owner-only memory and host truth, never shown in play.

func _lab(s: ConversationSliceSession, gid: int, ids: Array) -> void:
    for id: String in ids:
        var heard: Array = told(s, id, gid).map(func(r: Dictionary) -> String: return "%s(%s) conf=%d %s" % [r.prop.pred, ",".join(r.prop.args.map(func(v: Variant) -> String: return s.slice.name_of(str(v)))), int(r.confidence), str(r.prop.get("heard_as", ""))])
        var bel: Array = s.slice.state.memory.get("beliefs", {}).get(id, []).filter(func(b: Dictionary) -> bool: return str(b.prop.get("pred", "")) in ["possible_pretext", "possible_false_view", "conflicting_claims"]).map(func(b: Dictionary) -> String: return "%s(%s)" % [b.prop.pred, s.slice.name_of(str(b.subject))])
        var seen: Array = (s.slice.state.memory.ring.get(id, []) + s.slice.state.memory.ledger.get(id, [])).filter(func(r: Dictionary) -> bool: return r.prop.get("pred", "") == "seen_group_talking").map(func(_r: Dictionary) -> String: return "seen_group_talking")
        print("    lab: %s heard=%s beliefs=%s %s" % [s.slice.name_of(id), heard, bel, seen])

func _show(title: String, s: ConversationSliceSession) -> void:
    print("G2A2_TRANSCRIPT ", title)
    var v: Dictionary = s.group_view() if not s.group_view().is_empty() else {"events":s.slice.state.group_archive.back().events}
    for line: String in transcript(v): print("  ", line)

func _run() -> void:
    # 1. Join mid-conversation, an overhearer, a disagreement.
    var t := scene()
    var s: ConversationSliceSession = t.s
    edge(s, t.a, t.x, 650, 720)
    edge(s, t.b, t.x, 300, 250)
    s.group_invite(t.b)
    s.lab.sim.gathering_state.positions[t.c] = [2.0, 0.0, -1.5]
    s.lab.sim.gathering_state.positions[t.d] = [10.0, 0.0, 0.0]
    s.attach_presence()
    for m: String in [t.me, t.a, t.b]: edge(s, t.c, m, 900, 700)
    s.group_say("praise", "", t.x)
    print("  nearby=", s.group_view().nearby, " privacy=", s.group_view().privacy)
    var req: Array = s.group_view().join_requests
    if not req.is_empty(): s.group_answer_join(str(req[0].id), true)
    s.group_say("ask_view", "", t.x)
    var gid := int(s.slice.state.group.id)
    _show("1 join + overhearer + disagreement", s)
    _lab(s, gid, [t.a, t.b, t.c, t.d])
    s.close()
    # 2. A false claim: detected by an aware listener, missed by another.
    t = scene()
    s = t.s
    set_ch(s, t.me, "deception", 2)
    set_ch(s, t.a, "awareness", 10)
    set_ch(s, t.b, "awareness", 1)
    edge(s, t.a, t.me, 600, 600)
    edge(s, t.b, t.me, 600, 600)
    s.group_invite(t.b)
    s.group_say("claim_seen", "", t.c)
    gid = int(s.slice.state.group.id)
    _show("2 deception detected by one listener", s)
    print("    host: ", s.slice.state.host.filter(func(h: Dictionary) -> bool: return str(h.listener) == "group:%d" % gid).map(func(h: Dictionary) -> String: return "%s %s(%s)=%s" % [s.slice.name_of(str(h.speaker)), h.pred, s.slice.name_of(str(h.about)), h.stance]))
    _lab(s, gid, [t.a, t.b])
    s.close()
    # 3. A player-targeted useful_partner offer in company, then leaving.
    t = scene()
    s = t.s
    set_ch(s, t.b, "leader", 10)
    edge(s, t.b, t.me, 700, 600)
    inject_row(s, t.b, "useful_partner")
    inject_row(s, t.a, "rivals_circle", t.x)
    s.group_invite(t.b)
    for i in 4:
        s.group_say("chat", "")
        if not (s.slice.state.group.offer as Dictionary).is_empty(): break
    if not (s.slice.state.group.offer as Dictionary).is_empty(): s.group_say("offer_yes")
    gid = int(s.slice.state.group.id)
    s.group_leave()
    _show("3 player-targeted offer in company; a privacy-seeking plan never runs in company", s)
    for owner: String in [t.b, t.a]:
        var rows: Array = ConversationObjectives.current(s.slice.state, owner).filter(func(r: Dictionary) -> bool: return r.recipient == t.me)
        for r: Dictionary in rows: print("    lab: %s row [%s] status=%s note=%s outcome=%s" % [s.slice.name_of(owner), r.approach, r.status, r.note, str(r.get("outcome", ""))])
    s.close()
    quit(0)
