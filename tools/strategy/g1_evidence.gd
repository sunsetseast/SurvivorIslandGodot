extends SceneTree
## G1 evidence: readable decision traces for the review package. Synthetic
## fixtures and pinned seeds only. Prints EVID_* lines (Lab view with numbers,
## Play view in plain words).
const STYLES := ["Power Player", "Social Genius", "Shadow Strategist", "Competitive", "Wildcard", "Lethal Charmer"]
func _initialize() -> void: _run.call_deferred()

func _ctx(style: String, band: bool) -> Dictionary:
    var s := ConversationSliceSession.new(); s.start("E", 42)
    var sim := s.lab.sim
    var owner: String = s.lab.roles.partner
    var me := s.lab.player()
    var third: String = s.lab.roles.third
    var fourth: String = s.lab.roles.fourth
    var ids: Array = sim.roster.keys(); ids.sort()
    var attrs: Array = StrategyProfile.CHANNELS.values() + StrategyProfile.NOT_STRATEGIC
    for i in ids.size():
        var at := {}
        for k in attrs.size(): at[attrs[k]] = (8 if ids[i] == owner else 7 + (i * 7 + k * 3) % 3) if band else 5
        sim.roster[ids[i]]["attributes"] = at
    StrategyProfile.freeze(sim)
    sim.gameplay_styles[owner] = style
    for other: String in sim.social_state.owners[owner].edges:
        sim.social_state.owners[owner].edges[other].scores = [600, 600, 500, 100] if other in [me, third] else [520, 580, 500, 20]
    sim.calendar_seconds += 5 * 86400
    var d := sim.day()
    var mem: Dictionary = s.slice.state.memory
    ConversationMemory.remember(mem, owner, {"kind":"observation", "channel":"firsthand", "counterparty":me, "subject":third, "day":1, "tick":0, "sig":3, "prop":{"pred":"seen_together", "args":[me, third]}})
    ConversationMemory.remember(mem, owner, {"kind":"opinion", "channel":"told", "source":fourth, "chain":[fourth], "counterparty":fourth, "subject":third, "day":d, "tick":sim.tick, "sig":3, "confidence":500, "prop":{"pred":"says_distrusts", "args":[third, owner]}})
    ConversationMemory.remember(mem, owner, {"kind":"observation", "channel":"firsthand", "counterparty":third, "subject":me, "day":d, "tick":sim.tick, "sig":3, "prop":{"pred":"seen_together", "args":[third, me]}})
    return {"s":s, "sim":sim, "owner":owner}

func _run() -> void:
    for band: bool in [false, true]:
        for style: String in STYLES:
            var c := _ctx(style, band)
            var trace: Array = []
            ConversationObjectives.evaluate(c.s.slice.state, c.sim, c.owner, trace)
            if not trace.is_empty():
                var e: Dictionary = trace[0]
                print("EVID_GAME ", JSON.stringify({"roster":"band" if band else "all5", "style":style, "lab":StrategyDecision.lab_line(e, c.sim), "play":StrategyDecision.play_view(e),
                    "alternatives":e.alternatives.slice(0, 4), "hypothetical_target":str(c.sim.roster[e.hypothetical_target.target].name) if not e.hypothetical_target.is_empty() else "", "status":str(e.hypothetical_target.get("status", ""))}))
            c.s.close()
    var s := ConversationSliceSession.new(); s.start("E", 42)
    s.later(2880 * 3)
    var by_style := {}
    var shown := {}
    for e: Dictionary in s.slice.strategy_trace:
        var style := str(s.lab.sim.gameplay_styles.get(e.owner, ""))
        if not by_style.has(style): by_style[style] = {}
        by_style[style][e.type] = int(by_style[style].get(e.type, 0)) + 1
        var key := style + str(e.type)
        if not shown.has(key) and shown.size() < 14 and e.recipient != s.lab.player():
            shown[key] = true
            print("EVID_AUTO ", JSON.stringify({"style":style, "lab":StrategyDecision.lab_line(e, s.lab.sim), "play":StrategyDecision.play_view(e)}))
    print("EVID_AUTO_COUNTS ", JSON.stringify(by_style))
    var lines: Array = s.slice.line_log.filter(func(l: Variant) -> bool: return l is Dictionary and str(l.get("speaker", "")) != s.lab.player()).slice(0, 0)
    s.close()
    quit(0)
