extends SceneTree
## Oracle's seven M2 authenticity fixes, checked on the real demo scripts.
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        failures += 1
        printerr("FAIL: ", label)
func texts(id: String) -> Array:
    var report := ConversationSliceDemos.run(ConversationSliceDemos.find(id))
    return report.transcript
func npc_run_after(lines: Array, player_text: String) -> Array:
    var result: Array = []
    var on := false
    for l: Dictionary in lines:
        if on and l.name == "Sam": break
        if on: result.append(l.text)
        if l.name == "Sam" and str(l.text).contains(player_text): on = true
    return result
func _run() -> void:
    var b1 := texts("M2.B1")
    var b2 := texts("M2.B2")
    var b3 := texts("M2.B3")
    var b4 := texts("M2.B4")
    var a := texts("M2.A")
    var c := texts("M2.C")
    var all_text := func(rows: Array) -> String: return "\n".join(rows.map(func(l: Dictionary) -> String: return str(l.text)))
    # 1 one reaction beat per trust answer.
    for rows: Array in [b1, b3]:
        var reaction := npc_run_after(rows, "Dana.")
        check(reaction.size() == 1, "F1 exactly one NPC beat answers the trust answer: %s" % [reaction])
    # 2 no 'I trust you' on Day 1 first acquaintance or after a refusal.
    for rows: Array in [b1, b2]:
        check(not all_text.call(rows).contains("trust you more than most"), "F2 no early 'I trust you more than most'")
    # 3 the NPC's view of Dana is the same in every branch.
    var b1t: String = all_text.call(b1)
    var b4t: String = all_text.call(b4)
    check(not (b1t.contains("well enough") and b4t.contains("I trust Dana")), "F3 no cross-branch contradiction about Dana")
    # 4 backstories differ per character and are not offered on a first meeting.
    check(not all_text.call(a).contains("looking after other people") and not all_text.call(a).contains("chose for myself"), "F4 no unprompted backstory on first meeting (A)")
    var stories := {}
    for id in range(1, 19): stories[ConversationFlow.backstory(str(id), "42")] = true
    check(stories.size() == 18, "F4 backstory is per character across the cast")
    # 5 Day-1 target fishing is remembered through real memory; no coconut deflection.
    var d := ConversationSliceSession.new()
    d.start("D")
    check(d.begin().ok, "D opens")
    d.choose("strategy_probe_early")
    var npc: String = d.slice.state.live.npc
    var me := d.lab.player()
    var lines: String = "\n".join(d.slice.line_log.map(func(l: Dictionary) -> String: return str(l.text)))
    check(not lines.contains("coconut") and (lines.contains("shelter") or d.slice.npc_style() != "reserved"), "F5 deflection is 'shelter first', not coconuts")
    if d.slice.active(): d.slice.leave()
    d.lab.apply({"op":"advance", "ticks":2880})
    var got := ConversationMemory.recall(d.slice.state.memory, npc, {"partner":me, "prop":{"pred":"fished_for_targets", "args":[me]}}, d.lab.sim.day())
    check(got.any(func(r: Dictionary) -> bool: return r.prop.get("pred") == "fished_for_targets" and r.counterparty == me), "F5 NPC retrieves the Day-1 fishing observation a day later")
    check(ConversationMemory.recall(d.slice.state.memory, me, {"partner":npc}, d.lab.sim.day()).all(func(r: Dictionary) -> bool: return r.prop.get("pred") != "fished_for_targets"), "F5 observation is owner-private")
    var sus := ConversationMemory.beliefs_about(d.slice.state.memory, npc, me)
    check(sus.size() == 1 and sus[0].prov == "suspicion" and int(sus[0].confidence) == clampi((int(d.lab.sim.roster[npc].attributes.paratend) + int(d.lab.sim.roster[npc].attributes.awareness)) * 50, 100, 900), "F5 suspicion weighted by the NPC's own attributes")
    d.close()
    # 6 no role inversion when the player asks back.
    check(not all_text.call(b3).contains("hoping to figure out"), "F6 guarded partner answers softly instead of interrogating")
    # 7 no night lines before a night has passed.
    for rows: Array in [a, b1, b2, b3, b4, c]:
        for l: Dictionary in rows:
            if str(l.text).to_lower().contains("night") and int(l.tick) < 2880: check(false, "F7 night line on Day 1: " + str(l.text))
    check(true, "F7 checked")
    print("conversation_authenticity_test: %d checks, %d failures" % [checks, failures])
    quit(1 if failures else 0)
