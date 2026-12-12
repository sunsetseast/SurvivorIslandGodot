extends SceneTree
## G1 review evidence (M1-M7). Synthetic fixtures and pinned seeds only; no
## population figures. Prints REV_* lines for the gate report.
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

## Minimal consequence of the day's choice, because pure evaluation has no
## executed-objective loop: a social move raises familiarity with that person,
## and a sighting that was passed on is no longer news (older than the 2-day
## sharing window; it stays in memory for other uses).
func _act(c: Dictionary, r: Dictionary) -> void:
    var e: Dictionary = r.entry
    var top: Array = ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner)
    if top.is_empty(): return
    var t: Dictionary = top[0]
    var edge: Array = c.sim.social_state.owners[c.owner].edges[str(t.recipient)].scores
    edge[3] = mini(1000, int(edge[3]) + 80)
    if str(t.type) == "form_relationship": edge[0] = mini(1000, int(edge[0]) + 15)
    if str(t.type) == "share_information":
        for id: Variant in t.evidence:
            var row: Dictionary = c.s.slice.state.memory._index[c.owner].rows.get(int(id), {})
            if not row.is_empty(): row.day = int(row.day) - 3

func _run() -> void:
    # ---- M1: one contestant in two casts; frozen anchor ---------------------
    var same := {}
    for k: String in StrategyProfile.CHANNELS.values(): same[k] = 7
    var ca := _ctx("Competitive", same, false)
    var cd := _ctx("Competitive", same, true)
    print("REV_M1 ", JSON.stringify({"same_ratings_all5_cast":StrategyProfile.of(ca.sim, ca.owner).ch, "same_ratings_band_cast":StrategyProfile.of(cd.sim, cd.owner).ch,
        "anchor_hash_all5":StrategyProfile.anchor_hash(ca.sim), "anchor_hash_band":StrategyProfile.anchor_hash(cd.sim)}))
    ca.s.close(); cd.s.close()
    # ---- M2: paired traces (Part B situation: Day 6, claim via fourth) ------
    for variant: String in ["claim_true", "claim_false", "not_heard", "stirrer_source"]:
        var c := _ctx("Power Player")
        _day(c, 6)
        _seen(c, c.third, c.me)
        if variant != "not_heard": _claim(c, c.third, c.fourth)
        if variant == "stirrer_source": _claim(c, c.others[0], c.fourth)  # the same source names two holders
        # Host truth only: does the third role actually distrust the owner?
        c.sim.social_state.owners[c.third].edges[c.owner].scores[1] = 200 if variant != "claim_false" else 800
        var r := _decide(c)
        var ap := StrategyAppraisal.build(c.s.slice.state, c.sim, c.owner, StrategyProfile.of(c.sim, c.owner))
        print("REV_M2 ", JSON.stringify({"variant":variant, "choice":r.choice, "score":r.score, "threat_third":StrategyAppraisal.threat(ap, c.third), "lab":r.lab, "play":r.play}))
        c.s.close()
    for variant: String in ["no_sighting_not_heard", "no_sighting_heard"]:
        var c := _ctx("Power Player")
        _day(c, 6)
        if variant == "no_sighting_heard": _claim(c, c.third, c.fourth)
        var r := _decide(c)
        print("REV_M2 ", JSON.stringify({"variant":variant, "choice":r.choice, "score":r.score, "lab":r.lab, "play":r.play}))
        c.s.close()
    # ---- M3: stance traces --------------------------------------------------
    var stance_cases := [
        ["baseline (all 5, trusts both)", {}, 600, 600, false, false],
        ["listener truly aware of the subject (host truth)", {}, 600, 600, false, true],
        ["listener suspected by speaker", {}, 600, 600, true, false],
        ["speaker distrusts the subject", {"honesty":1, "deception":10}, 400, 600, false, false],
        ["low honesty, high deception, trusted subject, wary of listener", {"honesty":1, "deception":10}, 750, 450, false, false],
        ["low honesty, average deception, trusted subject", {"honesty":1}, 750, 450, false, false],
        ["average honesty, high deception, trusted subject", {"deception":10}, 750, 450, false, false],
    ]
    for sc: Array in stance_cases:
        var c := _ctx("", sc[1])
        _day(c, 4)
        var edges: Dictionary = c.sim.social_state.owners[c.owner].edges
        edges[c.third].scores[1] = sc[2]
        edges[c.me].scores[1] = sc[3]
        var mem: Dictionary = c.s.slice.state.memory
        if sc[4]: mem.beliefs[c.owner] = [{"prop":{"pred":"possible_sharer_interest", "args":[c.me]}, "subject":c.me, "prov":"suspicion", "support":[], "day":4}]
        if sc[5]: ConversationMemory.remember(mem, c.me, {"kind":"opinion", "channel":"firsthand", "counterparty":c.owner, "subject":c.third, "day":4, "tick":c.sim.tick, "sig":3, "prop":{"pred":"says_trusts", "args":[c.owner, c.third]}})
        var st: Dictionary = StrategyDecision.stance(c.sim, c.owner, c.third, c.me, mem)
        var family: String = {"sincere":"reciprocate", "false":"reciprocate", "withheld":"reciprocate_withheld"}[st.stance]
        var named := "Dana" if st.stance == "sincere" else ("<a plausible low-cost cover>" if st.stance == "false" else "")
        var line: String = ConversationSliceLines.render(str(ConversationSliceLines.variants(family, "any")[0]), {"other":named})
        print("REV_M3 ", JSON.stringify({"case":sc[0], "stance":st.stance, "why":st.why, "line":line}))
        c.s.close()
    # ---- M4/M5: one style, four attribute profiles, 7 days, 4 situations ----
    var profiles := {"midpoint":{}, "people-reader":{"likeability":9, "connections":9, "alliances":8}, "interrogator":{"interrogation":9, "awareness":9, "likeability":3},
        "paranoid schemer":{"paratend":9, "honesty":2, "deception":9, "bigmove":9}}
    for style: String in STYLES:
        for pname: String in profiles:
            var c := _ctx(style, profiles[pname])
            var days: Array = []
            for d in range(1, 8):
                _day(c, d)
                if d == 2: _seen(c, c.third, c.me)                    # a shareable sighting
                if d == 4: _claim(c, c.third, c.fourth)               # pressure: a claim against the owner
                if d == 5: _seen(c, c.others[0], c.third)             # a new sighting while under pressure
                if d == 6: _claim(c, c.third, c.fourth, "says_trusts") # the claim is contradicted
                var r := _decide(c)
                days.append("d%d:%s" % [d, r.choice])
                _act(c, r)
            print("REV_M4 ", JSON.stringify({"style":style, "profile":pname, "days":days}))
            c.s.close()
    # ---- M5: second situations. A: pressure without a shareable sighting.
    # B: a claim passed on by a source that names two people (a possible
    # stirrer, so the threat is discounted but the owner still feels named),
    # plus a fresh sighting of two other contestants.
    for situation: String in ["A", "B", "C"]:
        for style: String in STYLES:
            for pname: String in ["midpoint", "people-reader", "interrogator", "paranoid schemer"]:
                var c := _ctx(style, profiles[pname])
                _day(c, 6)
                if situation == "A":
                    _claim(c, c.third, c.fourth)
                elif situation == "B":
                    _claim(c, c.third, c.others[1])
                    _claim(c, c.others[2], c.others[1])
                    _seen(c, c.others[3], c.others[4])
                else:
                    # C: the owner was told the third role distrusts them (yesterday),
                    # then saw the third role with someone today; a fellow
                    # contestant was seen doing camp work.
                    c.sim.social_state.owners[c.owner].edges[c.fourth].scores = [560, 590, 500, 250]
                    _day(c, 5); _claim(c, c.third, c.fourth); _day(c, 6)
                    _seen(c, c.third, c.others[0])
                    c.sim.social_state.owners[c.owner].memories.append({"id":999, "subject":c.others[1], "kind":1, "key":"closeout:work", "tick":c.sim.tick, "day":6, "confidence":1000, "salience":500, "amount":0})
                var r := _decide(c)
                print("REV_M5 ", JSON.stringify({"situation":situation, "style":style, "profile":pname, "alts":r.alts, "choice":r.choice, "why":r.why, "play":r.play, "lab":r.lab}))
                c.s.close()
    # ---- Closeout: wide-spread fixture (w) for situations A, B, C ----------
    for situation: String in ["A", "B", "C"]:
        for style: String in STYLES:
            var c := _ctx(style, {}, false, "wide")
            _day(c, 6)
            if situation == "A":
                _claim(c, c.third, c.fourth)
            elif situation == "B":
                _claim(c, c.third, c.others[1])
                _claim(c, c.others[2], c.others[1])
                _seen(c, c.others[3], c.others[4])
            else:
                c.sim.social_state.owners[c.owner].edges[c.fourth].scores = [560, 590, 500, 250]
                _day(c, 5); _claim(c, c.third, c.fourth); _day(c, 6)
                _seen(c, c.third, c.others[0])
                c.sim.social_state.owners[c.owner].memories.append({"id":999, "subject":c.others[1], "kind":1, "key":"closeout:work", "tick":c.sim.tick, "day":6, "confidence":1000, "salience":500, "amount":0})
            var r := _decide(c)
            print("REV_WIDE ", JSON.stringify({"situation":situation, "style":style, "choice":r.choice, "why":r.why}))
            c.s.close()
    # ---- M7: Day 3 -> 4 -> 6 per style --------------------------------------
    for style: String in STYLES:
        var c := _ctx(style)
        var seq: Array = []
        for d: int in [3, 4, 6]:
            _day(c, d)
            if d == 4: _claim(c, c.third, c.fourth)
            if d == 6: _claim(c, c.third, c.fourth, "says_trusts")
            var r := _decide(c)
            seq.append({"day":d, "choice":r.choice, "why":r.why})
        print("REV_M7 ", JSON.stringify({"style":style, "sequence":seq}))
        c.s.close()
    quit(0)
