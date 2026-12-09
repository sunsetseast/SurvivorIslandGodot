extends "conversation_group_test.gd"
## G2a closeout evidence (synthetic M2 venue, seed 42): short transcripts of
## NPC-to-NPC replies, a listen chain to a natural lull, a memory callback, an
## inconsistency, privacy-seeking and overheard vs direct weighting.
## Markdown between G2A_CLOSEOUT_MD_BEGIN/END.
func _show(title: String, s: ConversationSliceSession, from := 0) -> void:
    print("\n## %s\n" % title)
    var v: Dictionary = s.group_view()
    var events: Array = v.events if not v.is_empty() else s.slice.state.group_archive.back().events
    for e: Dictionary in events.slice(from):
        var to := (" → " + s.slice.name_of(str(e.to))) if not str(e.to).is_empty() else ""
        var note := (" _(%s)_" % e.privacy_note) if e.has("privacy_note") else ""
        print("- `%s` u%d **%s**%s: %s%s" % [e.kind, int(e.update), e.name, to, str(e.text) if not str(e.text).is_empty() else "(leaves)", note])
func _memory_pair(t: Dictionary, change: bool) -> ConversationSliceSession:
    var s: ConversationSliceSession = t.s
    for m: String in [t.me, t.a]: edge(s, t.b, m, 800, 750)
    edge(s, t.a, t.b, 800, 750); edge(s, t.a, t.me, 800, 750); edge(s, t.a, t.x, 650, 760)
    s.group_invite(t.b)
    s.group_say("ask_view", "", t.x)
    s.group_leave()
    s.lab.sim.tick += 3000
    if change: edge(s, t.a, t.x, 300, 250)
    open_with(s, t.a)
    s.lab.sim.gathering_state.positions[t.b] = [0.0, 0.0, 1.5]
    s.attach_presence()
    s.group_invite(t.b)
    s.group_say("ask_view", "", t.x)
    return s
func _run() -> void:
    print("G2A_CLOSEOUT_MD_BEGIN")
    print("# G2a closeout transcripts (synthetic cast, seed 42)\n\n`u` = the player action (update) that produced the line; follow-on lines are capped at 3 per action.")
    var t := scene()
    var s: ConversationSliceSession = t.s
    for m: String in [t.me, t.a]: edge(s, t.b, m, 800, 700); edge(s, t.c, m, 800, 700)
    s.group_invite(t.b)
    s.lab.sim.gathering_state.positions[t.c] = [1.0, 0.0, -1.0]
    s.attach_presence()
    s.group_invite(t.c)
    edge(s, t.a, t.x, 650, 760); edge(s, t.b, t.x, 300, 200); edge(s, t.c, t.x, 650, 760)
    s.group_say("praise", "", t.x)
    var n := 0
    while n < 20 and ConversationGroup.active(s.slice) and not s.group_view().lull:
        s.group_listen(); n += 1
    _show("1. NPC-to-NPC replies, then Listen until a natural lull (%d listen rounds; lull=%s, Listen no longer offered)" % [n, str(s.group_view().get("lull", true))], s)
    s.close()
    s = _memory_pair(scene(), false)
    _show("2. Memory callback (second conversation, days later; Lena heard Theo's view before)", s)
    s.close()
    s = _memory_pair(scene(), true)
    _show("3. Inconsistency raised with the person who made the earlier claim", s)
    s.close()
    t = scene(); s = t.s
    s.group_invite(t.b)
    inject_row(s, t.b, "rivals_circle", t.x)
    s.group_say("chat", "")
    _show("4. Privacy-seeking: a contestant with a private plan asks for a word (no new effect)", s)
    s.close()
    t = scene(); s = t.s
    s.group_invite(t.b)
    s.lab.sim.gathering_state.positions[t.c] = [2.0, 0.0, -1.5]
    s.attach_presence()
    edge(s, t.c, t.me, 900, 900)
    s.group_say("praise", "", t.x)
    var gid := int(s.slice.state.group.id)
    var over: Array = told(s, t.c, gid).filter(func(r: Dictionary) -> bool: return r.prop.pred == "says_trusts" and r.source == t.me)
    s.group_invite(t.c)
    s.group_say("praise", "", t.x)
    var direct: Array = told(s, t.c, gid).filter(func(r: Dictionary) -> bool: return r.prop.pred == "says_trusts" and r.source == t.me and r.prop.heard_as == "participant")
    _show("5. Overheard vs direct (Kip overhears, then joins and hears the same claim)", s)
    print("\nKip's memory (lab only): overheard confidence %s, direct confidence %s (overheard = min(direct-1, 70%% of direct)).\n" % [str(over.map(func(r: Dictionary) -> int: return int(r.confidence))), str(direct.map(func(r: Dictionary) -> int: return int(r.confidence)))])
    s.close()
    print("G2A_CLOSEOUT_MD_END")
    quit(0)
