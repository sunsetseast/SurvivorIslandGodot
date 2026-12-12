extends SceneTree
## G1 closeout approach evidence (D-F55): generation, selection and execution of
## rivals_circle (Lethal Charmer) and useful_partner (Competitive), plus a real
## convergence trace. Synthetic fixtures, seed 42; prints APP_* lines.
const STYLES := ["Power Player", "Social Genius", "Shadow Strategist", "Competitive", "Wildcard", "Lethal Charmer"]
var who: Callable
func _initialize() -> void: _run.call_deferred()

## cast: "" all-5, "band" compressed band (d), "wide" wide spread (w: 2..10).
func _ctx(style: String, profile: Dictionary = {}, cast_band := false, cast := "") -> Dictionary:
    if cast_band: cast = "band"
    var s := ConversationSliceSession.new(); s.start("E", 42)
    var sim := s.lab.sim
    var c := {"s":s, "sim":sim, "owner":str(s.lab.roles.partner), "me":s.lab.player(), "third":str(s.lab.roles.third), "fourth":str(s.lab.roles.fourth)}
    var ids: Array = sim.roster.keys(); ids.sort()
    var attrs: Array = StrategyProfile.CHANNELS.values() + StrategyProfile.NOT_STRATEGIC
    for i in ids.size():
        var at := {}
        for k in attrs.size(): at[attrs[k]] = 7 + (i * 7 + k * 3) % 3 if cast == "band" else (2 + (i * 5 + k * 3) % 9 if cast == "wide" else 5)
        if ids[i] == c.owner:
            for key: String in attrs: at[key] = 5 if cast == "" else (6 if cast == "wide" else 8)
            for key: String in profile: at[key] = profile[key]
        sim.roster[ids[i]]["attributes"] = at
    StrategyProfile.freeze(sim)
    sim.gameplay_styles[c.owner] = style
    for other: String in sim.social_state.owners[c.owner].edges:
        sim.social_state.owners[c.owner].edges[other].scores = [600, 600, 500, 100] if other in [c.me, c.third] else [520, 580, 500, 20]
    sim.social_state.owners[c.owner].edges[c.fourth].scores = [640, 680, 500, 250]
    var others: Array = ids.filter(func(id: String) -> bool: return not id in [c.owner, c.me, c.third, c.fourth])
    c.others = others
    who = func(id: String) -> String: return "player" if id == c.me else ("third" if id == c.third else ("fourth" if id == c.fourth else ("other%d" % others.find(id) if id in others else id)))
    return c

func _day(c: Dictionary, d: int) -> void:
    c.sim.calendar_seconds = (d - 1) * 86400
    c.sim.tick = d * 2880

func _row(c: Dictionary, row: Dictionary) -> void:
    row.merge({"day":c.sim.day(), "tick":c.sim.tick, "sig":3})
    ConversationMemory.remember(c.s.slice.state.memory, c.owner, row)

func _claim(c: Dictionary, holder: String, source: String, pred := "says_distrusts") -> void:
    _row(c, {"kind":"opinion", "channel":"told", "source":source, "chain":[source], "counterparty":source, "subject":holder, "confidence":600, "prop":{"pred":pred, "args":[holder, c.owner]}})

func _seen(c: Dictionary, a: String, b: String) -> void:
    _row(c, {"kind":"observation", "channel":"firsthand", "counterparty":a, "subject":b, "prop":{"pred":"seen_together", "args":[a, b]}})

func _decide(c: Dictionary) -> Dictionary:
    var trace: Array = []
    ConversationObjectives.evaluate(c.s.slice.state, c.sim, c.owner, trace)
    var rows := ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner)
    var t: Dictionary = rows[0] if not rows.is_empty() else {}
    var e: Dictionary = trace[0] if not trace.is_empty() else {}
    var lab := StrategyDecision.lab_line(e, c.sim) if not e.is_empty() else ""
    var alts: Array = []
    for i in mini(4, rows.size()): alts.append("%s>%s%s:%d" % [rows[i].type, who.call(str(rows[i].recipient)), "" if str(rows[i].get("approach", "standard")) == "standard" else "[%s]" % rows[i].approach, int(rows[i].score)])
    return {"alts":alts, "choice":"%s>%s%s" % [t.get("type", ""), who.call(str(t.get("recipient", ""))), "" if str(t.get("approach", "standard")) == "standard" else "[%s]" % t.approach], "score":int(t.get("score", 0)), "why":t.get("why", []), "lab":lab, "play":StrategyDecision.play_view(e) if not e.is_empty() else "", "entry":e}


func _quiet(c: Dictionary) -> void:
    # Nobody the owner could share a sighting with (trust below the sharing bar),
    # so only bonding-type options compete.
    for other: String in c.sim.social_state.owners[c.owner].edges:
        c.sim.social_state.owners[c.owner].edges[other].scores = [540, 500, 500, 250]

func _scene(kind: String, style: String, cast: String) -> Dictionary:
    var c := _ctx(style, {}, false, cast)
    _quiet(c)
    _day(c, 6)
    # the person the owner can actually reach today (initiative pool), other than the named roles
    var reach: Array = SocialInitiative.pool(c.sim, c.owner).map(func(r: Dictionary) -> String: return str(r.id))
    reach = reach.filter(func(id: String) -> bool: return not id in [c.me, c.third, c.fourth])
    reach.sort()
    c.x = reach[0] if not reach.is_empty() else c.others[0]
    c.sim.social_state.owners[c.owner].edges[c.x].scores = [560, 500, 500, 250]
    if kind == "rivals":
        # the owner was told the third role distrusts them, then saw the third role with someone
        c.sim.social_state.owners[c.owner].edges[c.fourth].scores = [540, 560, 500, 250]
        _claim(c, c.third, c.fourth)
        _seen(c, c.third, c.x)
    elif kind == "partner":
        c.sim.social_state.owners[c.owner].memories.append({"id":999, "subject":c.x, "kind":1, "key":"closeout:work", "tick":c.sim.tick, "day":6, "confidence":1000, "salience":500, "amount":0})
    return c

func _pool(c: Dictionary) -> Array:
    return ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner).slice(0, 5).map(func(r: Dictionary) -> String: return "%s>%s[%s]:%d" % [r.type, who.call(str(r.recipient)), str(r.get("approach", "standard")), int(r.score)])

func _run() -> void:
    for cast: String in ["", "band", "wide"]:
        for kind: String in ["rivals", "partner"]:
            for style: String in STYLES:
                var c := _scene(kind, style, cast)
                var pool := _pool(c)
                var d := _decide(c)
                # execution: the real slice boundary creates the objective row and, for an
                # NPC recipient, runs the exchange; then read the owner's rows and the archive
                var trace_before: int = c.s.slice.strategy_trace.size()
                var res: Dictionary = c.s.slice.objective_boundary(c.owner)
                var want: Array = d.choice.split(">")
                var rows: Array = ConversationObjectives.current(c.s.slice.state, c.owner)
                var mine: Array = rows.filter(func(r: Dictionary) -> bool: return str(r.type) == want[0] and who.call(str(r.recipient)) == str(want[1]).split("[")[0])
                var tr: Array = c.s.slice.strategy_trace.slice(trace_before)
                var row: Dictionary = mine.back() if not mine.is_empty() else {}
                var tr_row: Array = tr.filter(func(e: Dictionary) -> bool: return int(e.id) == int(row.get("id", -1)))
                var exch := {}
                if not row.is_empty():
                    exch = c.s.slice.npc_exchange(c.owner, str(row.recipient), row)
                    row = ConversationObjectives.current(c.s.slice.state, c.owner).filter(func(r: Dictionary) -> bool: return int(r.id) == int(row.id)).back()
                var ran := {"row_created":not row.is_empty(), "status_after_exchange":str(row.get("status", "")), "note":str(row.get("note", "")), "approach_in_trace":str(tr_row.back().approach) if not tr_row.is_empty() else "", "exchange_result":exch, "boundary_returned_intention":not res.is_empty(), "x":who.call(c.x)}
                print("APP_", kind.to_upper(), " ", JSON.stringify({"cast":cast if cast != "" else "all5", "style":style, "pool":pool, "choice":d.choice, "executed":ran}))
                c.s.close()
    # Convergence: situation B (stirrer-routed claim + a fresh sighting) on the corrected build
    for style: String in STYLES:
        var c := _ctx(style)
        _day(c, 6)
        _claim(c, c.third, c.others[1]); _claim(c, c.others[2], c.others[1]); _seen(c, c.others[3], c.others[4])
        var d := _decide(c)
        print("APP_CONVERGE ", JSON.stringify({"style":style, "choice":d.choice, "lab":d.lab}))
        c.s.close()
    quit(0)
