extends SceneTree
## P0a evidence: prints tagged JSON lines for a before/after comparison.
## Runs unchanged on any checkout that has the M4 conversation systems.
## Synthetic fixtures only; no private catalog data.
const ATTR_SETS := {
    "neutral_all5": {},
    "even_keel_h6_d6_p6": {"honesty":6, "deception":6, "paratend":6},
    "honest_h8": {"honesty":8},
    "reserved_p9_h6": {"paratend":9, "honesty":6, "connections":4},
    "schemer_h3_d8_p7": {"honesty":3, "deception":8, "paratend":7},
}
func _initialize() -> void: _run.call_deferred()
func _attrs(sim: SeasonSimulation, id: String, overrides: Dictionary) -> void:
    for key: String in sim.roster[id].attributes: sim.roster[id].attributes[key] = 5
    for key: String in overrides: sim.roster[id].attributes[key] = overrides[key]
func _run() -> void:
    # A. profile and stance by attribute set (Day 1, default edges)
    for name: String in ATTR_SETS:
        var s := ConversationSliceSession.new(); s.start("B5")
        var npc: String = s.lab.roles.partner
        _attrs(s.lab.sim, npc, ATTR_SETS[name])
        var p := ConversationObjectives.profile(s.lab.sim, npc)
        var stance := ConversationFlow.npc_stance(s.lab.sim, npc, s.lab.roles.third)
        print("EVID_PROFILE ", JSON.stringify({"set":name, "candor":p.candor, "guard":p.guard, "info":p.info, "social":p.social, "risk":p.risk, "stance":stance}))
        s.close()
    # B. style ranking, all attributes 5 (same fixture as the M4 style test)
    var s2 := ConversationSliceSession.new(); s2.start("E")
    var sim := s2.lab.sim
    var owner: String = s2.lab.roles.partner
    var me := s2.lab.player(); var third: String = s2.lab.roles.third
    for key: String in sim.roster[owner].attributes: sim.roster[owner].attributes[key] = 5
    for other: String in sim.social_state.owners[owner].edges: sim.social_state.owners[owner].edges[other].scores = [600, 600, 500, 100]
    ConversationMemory.remember(s2.slice.state.memory, owner, {"kind":"observation", "channel":"firsthand", "counterparty":me, "subject":third, "day":1, "tick":0, "sig":3, "prop":{"pred":"seen_together", "args":[me, third]}})
    for style: String in ConversationObjectives.OBJECTIVE_BIAS:
        sim.gameplay_styles[owner] = style
        var rows := ConversationObjectives.candidates(s2.slice.state, sim, owner)
        var share := rows.filter(func(r: Dictionary) -> bool: return r.type == "share_information")
        print("EVID_STYLE ", JSON.stringify({"style":style, "top3":rows.slice(0, 3).map(func(r: Dictionary) -> String: return r.type + ":" + str(r.score)), "share_information_best":int(share[0].score) if not share.is_empty() else null}))
    s2.close()
    # C. player-visible transcript: NPC-led trust conversation (demo B flow) per attribute set
    for name: String in ["neutral_all5", "even_keel_h6_d6_p6", "reserved_p9_h6"]:
        var s3 := ConversationSliceSession.new(); s3.start("B1")
        var npc3: String = s3.lab.roles.partner
        _attrs(s3.lab.sim, npc3, ATTR_SETS[name])
        s3.answer_invitation("accept")
        s3.choose("answer_trust", s3.lab.roles.third)
        var lines: Array = []
        for h: Dictionary in s3.slice.state.live.history: lines.append(("NPC: " if bool(h.get("npc", false)) else "You: ") + str(h.text))
        print("EVID_TRANSCRIPT ", JSON.stringify({"set":name, "lines":lines}))
        s3.close()
    # D. autonomous NPC-to-NPC activity, three days, no player input
    for seed_value: int in [42, 99, 117]:
        var s4 := ConversationSliceSession.new(); s4.start("E", seed_value)
        s4.later(8640)
        var types: Dictionary = {}; var resolved: Dictionary = {}
        for owner4: String in s4.lab.sim.roster:
            for row: Dictionary in ConversationObjectives.current(s4.slice.state, owner4):
                types[row.type] = int(types.get(row.type, 0)) + 1
                if row.status == "resolved": resolved[row.type] = int(resolved.get(row.type, 0)) + 1
        var shared: Array = []
        for line: Dictionary in s4.slice.npc_log:
            if str(line.move).begins_with("npc_share") or str(line.move).contains("share") or str(line.move).contains("withhold"): shared.append(str(line.name) + ": " + str(line.text))
        print("EVID_AUTONOMY ", JSON.stringify({"seed":seed_value, "day":s4.lab.sim.day(), "objectives_by_type":types, "resolved_by_type":resolved, "npc_lines":s4.slice.npc_log.size(), "share_lines":shared.slice(0, 4)}))
        s4.close()
    quit(0)
