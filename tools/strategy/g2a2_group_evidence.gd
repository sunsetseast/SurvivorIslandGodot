extends "conversation_group_test.gd"
## Phase 5G G2a-2 group conversation evidence. Prints a markdown review pack
## (synthetic M2 venue, seed 42): the visible stream exactly as the player's UI
## receives it, then each listener's private interpretation and memory
## ("lab only", never shown in play). Lines between G2A2_MD_BEGIN/END.

func _n(s: ConversationSliceSession, id: String) -> String:
    return s.slice.name_of(id)

func _args(s: ConversationSliceSession, r: Dictionary) -> String:
    return ",".join(r.prop.get("args", []).map(func(v: Variant) -> String: return _n(s, str(v))))

func _lab(s: ConversationSliceSession, gid: int, ids: Array, why: Dictionary) -> void:
    print("\n*Private (lab only, never shown to the player):*")
    for id: String in ids:
        var heard: Array = told(s, id, gid).map(func(r: Dictionary) -> String: return "%s(%s) %s, confidence %d" % [r.prop.pred, _args(s, r), str(r.prop.get("heard_as", "")), int(r.confidence)])
        var bel: Array = s.slice.state.memory.get("beliefs", {}).get(id, []).filter(func(b: Dictionary) -> bool: return str(b.prop.get("pred", "")) in ["possible_pretext", "possible_false_view", "conflicting_claims"]).map(func(b: Dictionary) -> String: return "%s about %s" % [b.prop.pred, _n(s, str(b.subject))])
        var seen: Array = (s.slice.state.memory.ring.get(id, []) + s.slice.state.memory.ledger.get(id, [])).filter(func(r: Dictionary) -> bool: return r.prop.get("pred", "") == "seen_group_talking")
        var held := "heard: " + ("; ".join(heard) if not heard.is_empty() else "nothing") + (" | suspects: " + "; ".join(bel) if not bel.is_empty() else "") + (" | remembers only that the group met" if not seen.is_empty() and heard.is_empty() else "")
        print("- **%s** (%s): %s" % [_n(s, id), why.get(id, ""), held])

func _show(title: String, intro: String, s: ConversationSliceSession) -> void:
    print("\n## %s\n\n%s\n" % [title, intro])
    var events: Array = s.group_view().events if not s.group_view().is_empty() else s.slice.state.group_archive.back().events
    for e: Dictionary in events:
        var to := (" → " + _n(s, str(e.to))) if not str(e.to).is_empty() else (" → everyone" if e.kind in ["statement", "question"] and e.speaker == s.lab.player() else "")
        var text := str(e.text) if not str(e.text).is_empty() else "(leaves the group)"
        print("- `%s` **%s**%s: %s" % [e.kind, e.name, to, text])

func _run() -> void:
    print("G2A2_MD_BEGIN")
    print("# Group conversation transcripts for authenticity review (Phase 5G G2a-2)\n")
    print("Synthetic fixture cast, seed 42, produced by tools/strategy/g2a2_group_evidence.gd on the real conversation slice. Each transcript shows the dialogue the player sees (kind, speaker, addressee, line), then a short note on what each listener privately holds. Private notes are lab-only: the player never sees credibility, suspicion or memory. Names are synthetic. Web and physical iPhone behaviour are not covered.\n")
    # A: whole-group address, a join request, an overhearer, disagreement.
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
    var req: Array = s.group_view().join_requests
    if not req.is_empty(): s.group_answer_join(str(req[0].id), true)
    s.group_say("ask_view", "", t.x)
    var gid := int(s.slice.state.group.id)
    _show("1. Addressing the whole group; a join; different readings of one person", "The player (Sam) speaks to everyone. Theo trusts Dana and Lena distrusts her, so they answer differently. Kip stood within earshot, asks to join, and is let in. Rosa can see the group from further away but cannot hear it.", s)
    _lab(s, gid, [t.a, t.b, t.c, t.d], {t.a:"trusts Dana", t.b:"distrusts Dana", t.c:"overheard the first line, then joined", t.d:"visual observer"})
    s.close()
    # B: deception assessed independently per listener.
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
    _show("2. A false claim to the whole group, assessed by each listener", "The player claims to have seen Kip scheming. The player did not see this (recorded as false in host truth only). Theo is highly aware; Lena is not. The player's deception skill is low.", s)
    _lab(s, gid, [t.a, t.b], {t.a:"awareness 10, sees through it", t.b:"awareness 1, takes it at face value"})
    s.close()
    # C: a criticised member leaves independently.
    t = scene()
    s = t.s
    s.group_invite(t.b)
    s.lab.sim.gathering_state.positions[t.c] = [1.5, 0.0, -1.0]
    s.attach_presence()
    for m: String in [t.me, t.a, t.b]: edge(s, t.c, m, 900, 700)
    s.group_say("chat", "")
    req = s.group_view().join_requests
    if not req.is_empty(): s.group_answer_join(str(req[0].id), true)
    set_ch(s, t.b, "fortitude", 1)
    set_ch(s, t.b, "aggression", 1)
    s.group_say("doubt", t.b, t.b)
    gid = int(s.slice.state.group.id) if ConversationGroup.active(s.slice) else int(s.slice.state.group_archive.back().id)
    _show("3. Joining, then a departure", "A nearby NPC (Kip) asks to join and is accepted. Later the player says they can't count on Lena, who is thin-skinned and not confrontational, so she leaves on her own; the others stay.", s)
    _lab(s, gid, [t.a, t.b, t.c], {t.a:"stays", t.b:"criticised, low resilience, leaves", t.c:"joined mid-conversation, holds only what came after"})
    s.close()
    # D: an NPC's own offer in company, then the player leaves.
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
    _show("4. A player-targeted offer made in company, then the player leaves", "Lena's stored plan toward the player is a work-praise teamwork offer, which can happen in company. Theo's stored plan needs privacy, so it never runs in a group.", s)
    for owner: String in [t.b, t.a]:
        for r: Dictionary in ConversationObjectives.current(s.slice.state, owner).filter(func(r2: Dictionary) -> bool: return r2.recipient == t.me):
            print("- *Lab:* %s's plan [%s] ended as %s (%s)" % [_n(s, owner), r.approach, r.status, str(r.get("outcome", r.note))])
    s.close()
    print("G2A2_MD_END")
    quit(0)
