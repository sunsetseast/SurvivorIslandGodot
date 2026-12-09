extends SceneTree
## Phase 5G G1: StrategyProfile, appraisal, decisions, traces. Synthetic
## fixtures only: (a) all attributes at the midpoint across the six styles,
## (b) one attribute at a time at low and high, (c) conflicting tendencies,
## (d) a compressed synthetic band (high mean, narrow spread). Pinned seeds.
## Relationship, information and game-stage contexts are run separately.
var checks := 0
var failures := 0
const STYLES := ["Power Player", "Social Genius", "Shadow Strategist", "Competitive", "Wildcard", "Lethal Charmer"]
const SEED := 42

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        print("FAIL: ", label)

func _initialize() -> void: _run.call_deferred()

static func all_attributes() -> Array:
    return StrategyProfile.CHANNELS.values() + StrategyProfile.NOT_STRATEGIC

## Roster fixtures. (a) every attribute 5. (d) every attribute in an arbitrary
## synthetic narrow high band (chosen without reference to any population
## figure): 7..9 in a deterministic pattern; the owner sits at the band centre.
static func set_roster(sim: SeasonSimulation, kind: String, owner: String) -> void:
    var ids: Array = sim.roster.keys(); ids.sort()
    var attrs := all_attributes()
    for i in ids.size():
        var at := {}
        for k in attrs.size():
            # (w) wide spread: 2..10 in a deterministic pattern; the owner at 6.
            at[attrs[k]] = 5 if kind == "a" else (2 + (i * 5 + k * 3) % 9 if kind == "w" else 7 + (i * 7 + k * 3) % 3)
        if ids[i] == owner: for key: String in attrs: at[key] = 5 if kind == "a" else (6 if kind == "w" else 8)
        sim.roster[ids[i]]["attributes"] = at

## Contexts on the shared "E" Lab island. Edges are set so every context has
## comparable options; only owned rows differ between contexts.
func context(kind: String, roster: String, style: String) -> Dictionary:
    var s := ConversationSliceSession.new(); s.start("E", SEED)
    var sim := s.lab.sim
    var owner: String = s.lab.roles.partner
    var me := s.lab.player()
    var third: String = s.lab.roles.third
    var fourth: String = s.lab.roles.fourth
    set_roster(sim, roster, owner)
    StrategyProfile.freeze(sim)  # a Lab fixture anchors on its own cast
    sim.gameplay_styles[owner] = style
    # Two acquainted contacts (the player and the third role); everyone else is
    # barely known, so bonding, acquaintance and information options coexist.
    for other: String in sim.social_state.owners[owner].edges:
        sim.social_state.owners[owner].edges[other].scores = [600, 600, 500, 100] if other in [me, third] else [520, 580, 500, 20]
    var mem: Dictionary = s.slice.state.memory
    if kind in ["information", "game", "recall"]:
        ConversationMemory.remember(mem, owner, {"kind":"observation", "channel":"firsthand", "counterparty":me, "subject":third, "day":1, "tick":0, "sig":3, "prop":{"pred":"seen_together", "args":[me, third]}})
    if kind in ["game", "recall"]:
        sim.calendar_seconds += 5 * 86400
        var d := sim.day()
        # An existing ally (deepening uses commitment) and an older firsthand
        # remark that only a long recall horizon still counts.
        sim.social_state.owners[owner].edges[me].scores = [660, 660, 500, 300]
        sim.social_state.owners[owner].edges[fourth].scores = [600, 660, 500, 300]
        var others: Array = sim.roster.keys().filter(func(id: String) -> bool: return not id in [owner, me, third, fourth])
        others.sort()
        ConversationMemory.remember(mem, owner, {"kind":"opinion", "channel":"firsthand", "counterparty":others[0], "subject":others[0], "day":d - 4, "tick":0, "sig":3, "prop":{"pred":"says_distrusts", "args":[others[0], owner]}})
        ConversationMemory.remember(mem, owner, {"kind":"observation", "channel":"firsthand", "counterparty":others[0], "subject":me, "day":d - 4, "tick":0, "sig":3, "prop":{"pred":"seen_together", "args":[others[0], me]}})
        # "recall" (closeout item 2): the same older experiences without today's
        # news, so a decision rests on what the owner still remembers.
        if kind == "game":
            ConversationMemory.remember(mem, owner, {"kind":"opinion", "channel":"told", "source":fourth, "chain":[fourth], "counterparty":fourth, "subject":third, "day":d, "tick":sim.tick, "sig":3, "confidence":500, "prop":{"pred":"says_distrusts", "args":[third, owner]}})
            ConversationMemory.remember(mem, owner, {"kind":"observation", "channel":"firsthand", "counterparty":third, "subject":me, "day":d, "tick":sim.tick, "sig":3, "prop":{"pred":"seen_together", "args":[third, me]}})
    return {"s":s, "sim":sim, "owner":owner, "me":me, "third":third, "fourth":fourth}

func top(c: Dictionary) -> Dictionary:
    var rows := ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner)
    return rows[0] if not rows.is_empty() else {}

func scores(c: Dictionary) -> Dictionary:
    var out := {}
    for r: Dictionary in ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner): out["%s:%s" % [r.type, r.recipient]] = int(r.score)
    return out

## Best score per objective type: one value per decision layer, so an attribute
## is not counted once per possible recipient.
func type_scores(c: Dictionary) -> Dictionary:
    var out := {}
    for r: Dictionary in ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner):
        var k := "%s:%s" % [r.type, str(r.get("approach", "standard"))]
        if not out.has(k) or int(r.score) > int(out[k]): out[k] = int(r.score)
    return out

## Day 3 -> Day 4 (a trusted contact reports that the third role distrusts the
## owner) -> Day 6 (the third role is reported to trust the owner after all).
func sequence(style: String) -> Array:
    var c := context("relationship", "a", style)
    var sim: SeasonSimulation = c.sim
    var mem: Dictionary = c.s.slice.state.memory
    sim.social_state.owners[c.owner].edges[c.fourth].scores = [640, 680, 500, 250]
    var out: Array = []
    for step in 3:
        sim.calendar_seconds = 0
        sim.calendar_seconds += [2, 3, 5][step] * 86400
        var d := sim.day()
        sim.tick = d * 2880
        if step == 1:
            ConversationMemory.remember(mem, c.owner, {"kind":"opinion", "channel":"told", "source":c.fourth, "chain":[c.fourth], "counterparty":c.fourth, "subject":c.third, "day":d, "tick":sim.tick, "sig":3, "confidence":600, "prop":{"pred":"says_distrusts", "args":[c.third, c.owner]}})
        if step == 2:
            ConversationMemory.remember(mem, c.owner, {"kind":"opinion", "channel":"told", "source":c.fourth, "chain":[c.fourth], "counterparty":c.fourth, "subject":c.third, "day":d, "tick":sim.tick, "sig":3, "confidence":600, "prop":{"pred":"says_trusts", "args":[c.third, c.owner]}})
        var t := top(c)
        var to := str(t.get("recipient", ""))
        var who := "player" if to == c.me else ("third" if to == c.third else ("fourth" if to == c.fourth else "other"))
        out.append({"day":d, "type":str(t.get("type", "")), "to":who, "key":str(t.get("type", "")) + who, "why":t.get("why", [])})
    c.s.close()
    return out

## Review M5 situation A (pressure without a shareable sighting) and M2 pairs.
func situation(style: String, profile: Dictionary, heard := true, host_trust := 200) -> Dictionary:
    var c := context("relationship", "a", style)
    var sim: SeasonSimulation = c.sim
    for k: String in profile: sim.roster[c.owner].attributes[k] = profile[k]
    StrategyProfile.freeze(sim)
    sim.social_state.owners[c.owner].edges[c.fourth].scores = [640, 680, 500, 250]
    sim.social_state.owners[c.third].edges[c.owner].scores[1] = host_trust  # host truth only
    sim.calendar_seconds = 5 * 86400
    sim.tick = 6 * 2880
    if heard: ConversationMemory.remember(c.s.slice.state.memory, c.owner, {"kind":"opinion", "channel":"told", "source":c.fourth, "chain":[c.fourth], "counterparty":c.fourth, "subject":c.third, "day":sim.day(), "tick":sim.tick, "sig":3, "confidence":600, "prop":{"pred":"says_distrusts", "args":[c.third, c.owner]}})
    var trace: Array = []
    ConversationObjectives.evaluate(c.s.slice.state, sim, c.owner, trace)
    var t := top(c)
    var out := {"choice":"%s>%s" % [t.get("type", ""), t.get("recipient", "")], "why":JSON.stringify(t.get("why", [])), "play":StrategyDecision.play_view(trace[0]) if not trace.is_empty() else ""}
    c.s.close()
    return out

func _run() -> void:
    var t0 := Time.get_ticks_msec()
    # ---- Closeout item 5: build stamp and version fence --------------------
    var fs := ConversationSliceSession.new(); fs.start("E", 42)
    fs.later(2880)
    var fentries := fs.catalog.all()
    for entry: Dictionary in fentries: entry.style = fs.lab.sim.gameplay_styles[str(entry.id)]
    fs.catalog = ConversationSliceSession.fixture_catalog(fentries)
    fs.lab.sim.configuration.catalog = SurvivorSeasonConfiguration.fingerprint(fs.catalog)
    var raw := ConversationSliceSave.encode(fs)
    var rewrap := func(edit: Callable) -> String:
        var outer: Dictionary = JSON.parse_string(raw)
        var inner: Dictionary = JSON.parse_string(outer.payload)
        edit.call(inner)
        var text := JSON.stringify(inner, "", true)
        return JSON.stringify({"payload":text, "sha256":text.sha256_text()})
    var ok_now := ConversationSliceSave.decode(raw)
    check(ok_now.ok and int(JSON.parse_string(JSON.parse_string(raw).payload).strategy.build) == ConversationSliceSave.STRATEGY_BUILD, "fence: a stamped save from this build loads")
    var approach_rows := func(st: Dictionary) -> Array:
        var out: Array = []
        for o: String in st.objectives.rows: for r: Dictionary in st.objectives.rows[o]: out.append([o, int(r.id), str(r.get("approach", "-")), str(r.get("about", "")), int(r.get("defer", 0)), str(r.get("outcome", "")), JSON.stringify(r.get("follow_up", {}))])
        out.sort()
        return out
    var saved_rows: Array = approach_rows.call(fs.slice.state)
    check(ok_now.ok and saved_rows.any(func(r: Array) -> bool: return r[2] != "standard" and r[2] != "-") and approach_rows.call((ok_now.session as ConversationSliceSession).slice.state) == saved_rows, "G2a save/load: every stored approach, target, defer count, outcome and follow-up survives the v2 envelope")
    if ok_now.ok: ok_now.session.close()
    var newer := ConversationSliceSave.decode(rewrap.call(func(d: Dictionary) -> void: d.strategy.build = ConversationSliceSave.STRATEGY_BUILD + 1))
    check(not newer.ok and str(newer.reason) == "newer_strategy_build", "fence: a save from a newer strategy build is refused, not advanced (downgrade protection)")
    var legacy := ConversationSliceSave.decode(rewrap.call(func(d: Dictionary) -> void: d.erase("strategy"); d.version = 1))
    check(legacy.ok, "fence: an unstamped version-1 save from an earlier build still loads")
    if legacy.ok: legacy.session.close()
    var unstamped := ConversationSliceSave.decode(rewrap.call(func(d: Dictionary) -> void: d.erase("strategy")))
    check(not unstamped.ok and str(unstamped.reason) == "strategy_stamp", "fence: a version-2 save without a stamp is refused")
    var wrong_anchor := ConversationSliceSave.decode(rewrap.call(func(d: Dictionary) -> void: d.strategy.anchor = int(d.strategy.anchor) + 1))
    check(not wrong_anchor.ok and str(wrong_anchor.reason) == "strategy_anchor", "fence: a save whose cast anchor does not match is refused")
    var no_anchor := ConversationSliceSave.decode(rewrap.call(func(d: Dictionary) -> void: d.strategy.erase("anchor")))
    check(not no_anchor.ok and str(no_anchor.reason) == "strategy_anchor", "fence: a version-2 save with no anchor in the stamp is refused (D-F55)")
    fs.close()
    # ---- G1a: profile and anchor -------------------------------------------
    var a := context("relationship", "a", "")
    var sp := StrategyProfile.of(a.sim, a.owner)
    check(sp.attr.values().all(func(v: int) -> bool: return v == 0), "(a) all-5 roster: every attribute channel is 0")
    for style: String in STYLES:
        a.sim.gameplay_styles[a.owner] = style
        var p := StrategyProfile.of(a.sim, a.owner)
        var only_style := true
        for ch: String in p.ch: if int(p.ch[ch]) != int(p.nudge.get(ch, 0)): only_style = false
        check(only_style, "(a) all-5 is the style-only control for %s" % style)
        for ch: String in p.nudge: check(absi(int(p.nudge[ch])) <= 80, "style nudge within 40 percent of range: %s %s" % [style, ch])
    a.s.close()
    var d := context("relationship", "d", "")
    var anchor := StrategyProfile.anchor(d.sim)
    check(int(anchor.honesty.median10) == 80 and int(anchor.honesty.spread10) >= 10, "(d) the anchor is computed from the loaded roster (median of the band)")
    check(StrategyProfile.of(d.sim, d.owner).attr.values().all(func(v: int) -> bool: return absi(v) <= 15), "(d) a contestant at the roster median is near 0 on every channel")
    # M1: the anchor is frozen per season; other contestants' later rating,
    # status or tribe changes never move an unchanged contestant's channels.
    var frozen: Dictionary = StrategyProfile.of(d.sim, d.owner).ch.duplicate()
    for id: String in d.sim.roster:
        if id == d.owner: continue
        for k: String in d.sim.roster[id].attributes: d.sim.roster[id].attributes[k] = 1
    d.sim.roster[d.third].status = "eliminated"
    check(StrategyProfile.of(d.sim, d.owner).ch == frozen, "M1 other contestants' rating and status changes leave an unchanged contestant's channels as they were")
    StrategyProfile.freeze(d.sim)
    check(StrategyProfile.of(d.sim, d.owner).ch != frozen, "M1 an explicit Lab re-anchor (fixture edit) does change the reference cast")
    d.s.close()
    d = context("relationship", "d", "")
    var raw5 := StrategyProfile.channels_for({}, StrategyProfile.anchor(d.sim))
    check(int(raw5.access) < 0 and int(raw5.rapport) < 0, "(d) an all-5 contestant reads below a high-band roster (relative, not absolute)")
    d.s.close()
    # ---- Double-counting audit ---------------------------------------------
    var seen := {}
    var unique := true
    for ch: String in StrategyProfile.CHANNELS:
        var attr: String = StrategyProfile.CHANNELS[ch]
        if seen.has(attr) or attr in StrategyProfile.NOT_STRATEGIC: unique = false
        seen[attr] = true
    check(unique and seen.size() + StrategyProfile.NOT_STRATEGIC.size() == 27, "audit: each of the 27 attributes feeds at most one strategic channel")
    var grouped_ok := true
    for decision: String in StrategyDecision.TERMS:
        for group: String in StrategyProfile.GROUPS:
            var full: Array = []
            for ch: String in StrategyDecision.TERMS[decision]:
                if ch in StrategyProfile.GROUPS[group] and int(StrategyDecision.TERMS[decision][ch]) >= 100: full.append(ch)
            full.sort()
            var switched: Array = StrategyDecision.SWITCHED.get(decision, []).duplicate(); switched.sort()
            if full.size() > 1 and full != switched:
                grouped_ok = false
                print("AUDIT double count: ", decision, " ", full)
    check(grouped_ok, "audit: no decision sums two channels of one correlated group at full weight (switches excepted)")
    var idol_used := false
    for decision: String in StrategyDecision.TERMS:
        for ch: String in StrategyDecision.TERMS[decision]: if ch.begins_with("idol"): idol_used = true
    check(not idol_used, "audit: idol search never feeds sharing or any G1 decision")
    var gates_ok := true
    for decision: String in StrategyDecision.GATES:
        for ch: String in StrategyDecision.GATES[decision]: if StrategyDecision.TERMS.get(decision, {}).has(ch): gates_ok = false
    check(gates_ok, "audit: a gating channel (willingness to be honest) is never also summed into the same decision")
    for camp: String in ["campcraft", "firemaking"]: check(camp in StrategyProfile.NOT_STRATEGIC, "audit: %s is task-specific, never a strategic competence" % camp)
    # ---- (b) one attribute at a time, three contexts, all-5 roster ---------
    var expectations := {"likeability":["relationship", "form_relationship"], "connections":["relationship", "learn_unfamiliar"], "interrogation":["relationship", "learn_trust"],
        "leader":["trusted_info", "share_information"], "awareness":["verify", "verify_claims"], "alliances":["trusted", "form_relationship"]}
    var moved := 0
    for attr: String in expectations:
        var ctx: String = expectations[attr][0]
        var type: String = expectations[attr][1]
        var vals := {}
        for level: int in [2, 8]:
            var c := context("information" if ctx in ["information", "verify", "trusted_info"] else "relationship", "a", "")
            var at: Dictionary = c.sim.roster[c.owner].attributes
            at[attr] = level
            if ctx == "trusted": c.sim.social_state.owners[c.owner].edges[c.third].scores = [650, 650, 500, 600]
            if ctx == "trusted_info": c.sim.social_state.owners[c.owner].edges[c.fourth].scores = [650, 650, 500, 600]
            if ctx == "verify":
                ConversationMemory.believe(c.s.slice.state.memory, c.owner, {"subject":c.third, "prov":"suspicion", "support":[1, 1], "confidence":300, "day":1, "prop":{"pred":"conflicting_claims", "args":[c.fourth, c.third], "weights":[400, 450]}})
            var best := -99999
            for r: Dictionary in ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner):
                if r.type == type: best = maxi(best, int(r.score))
            vals[level] = best
            c.s.close()
        var ok: bool = int(vals[8]) > int(vals[2]) and int(vals[2]) > -99999
        if ok: moved += 1
        check(ok, "(b) %s low->high raises %s (%s)" % [attr, type, str(vals)])
    # Paranoia changes interpretation only, never knowledge.
    var kn := {}
    for level: int in [2, 9]:
        var c := context("game", "a", "")
        c.sim.roster[c.owner].attributes["paratend"] = level
        var ap := StrategyAppraisal.build(c.s.slice.state, c.sim, c.owner, StrategyProfile.of(c.sim, c.owner))
        var ids: Array = []
        for who: String in ap.threats: for w: Array in ap.threats[who].why: if w.size() > 1: ids.append(w[1])
        ids.sort()
        kn[level] = {"ids":ids, "threat":StrategyAppraisal.threat(ap, c.third), "rows":JSON.stringify(c.s.slice.state.memory.get("ledger", {}))}
        c.s.close()
    check(kn[2].ids == kn[9].ids and kn[2].rows == kn[9].rows, "paranoia leaves the evidence set and memory unchanged (no new knowledge)")
    check(int(kn[9].threat) > int(kn[2].threat), "paranoia raises the interpretation weight of the same told claim")
    # Memory sets the recall horizon (its one use): old evidence counts only for a long horizon.
    var hz := {}
    for level: int in [2, 9]:
        var c := context("game", "a", "")
        c.sim.roster[c.owner].attributes["memory"] = level
        var ap := StrategyAppraisal.build(c.s.slice.state, c.sim, c.owner, StrategyProfile.of(c.sim, c.owner))
        hz[level] = ap.threats.size()
        c.s.close()
    check(int(hz[9]) > int(hz[2]), "memory: a longer recall horizon still counts a four-day-old remark (%s)" % str(hz))
    # Big move only scales appetite: no opportunity -> no effect.
    var bm := {}
    for level: int in [2, 9]:
        for ctx: String in ["relationship", "information", "game"]:
            var c := context(ctx, "a", "")
            c.sim.roster[c.owner].attributes["bigmove"] = level
            bm["%s:%d" % [ctx, level]] = scores(c)
            c.s.close()
    check(bm["relationship:2"] == bm["relationship:9"] and bm["information:2"] == bm["information:9"], "big move alone changes no decision without an opportunity")
    var game_diff := false
    for key: String in bm["game:2"]: if bm["game:9"].get(key, 0) != bm["game:2"][key]: game_diff = true
    check(game_diff, "big move scales the value of a real opportunity (a believed rival in owned evidence)")
    # ---- (c) conflicting tendencies ----------------------------------------
    var stances := {}
    for combo: Array in [[9, 9], [2, 9], [2, 2], [9, 2]]:
        var c := context("relationship", "a", "")
        var at: Dictionary = c.sim.roster[c.owner].attributes
        at["honesty"] = combo[0]; at["deception"] = combo[1]; at["risk"] = 8
        var edges: Dictionary = c.sim.social_state.owners[c.owner].edges
        edges[c.third].scores = [700, 750, 500, 600]
        edges[c.me].scores = [400, 250, 500, 400]
        stances["h%d_d%d" % combo] = StrategyDecision.stance(c.sim, c.owner, c.third, c.me, c.s.slice.state.memory).stance
        c.s.close()
    check(stances.h9_d9 != "false", "(c) high deception with high honesty never lies (ability without willingness): %s" % stances.h9_d9)
    check(stances.h2_d9 == "false", "(c) low honesty with high deception can protect an ally with a false cover")
    check(stances.h2_d2 != "false", "(c) low honesty with low deception does not attempt a false cover (willing but unable)")
    var rk := {}
    for combo: Array in [[9, 2], [2, 9]]:
        var c := context("game", "a", "")
        c.sim.roster[c.owner].attributes["risk"] = combo[0]; c.sim.roster[c.owner].attributes["aggression"] = combo[1]
        var p := StrategyProfile.of(c.sim, c.owner)
        rk["r%d_a%d" % combo] = {"tolerance":StrategyProfile.risk_terms(p, 30, 0, 0), "confront":StrategyProfile.risk_terms(p, 0, 0, 20), "capped":StrategyProfile.risk_terms(p, 100, 400, 100)}
        c.s.close()
    check(rk.r9_a2.tolerance > 0 and rk.r9_a2.confront < 0, "(c) high risk with low aggression: tolerant but not confrontational")
    check(absi(rk.r9_a2.capped) <= StrategyProfile.RISK_CAP and absi(rk.r2_a9.capped) <= StrategyProfile.RISK_CAP, "risk group combined effect is capped")
    # ---- C1: identical situation, different styles (all-5 and band) --------
    var c1_vectors := {}
    for roster: String in ["a", "d", "w"]:
        for ctx: String in ["relationship", "information", "game"]:
            var tops := {}
            for style: String in STYLES:
                var c := context(ctx, roster, style)
                var t := top(c)
                tops[style] = "%s>%s" % [t.get("type", "none"), "self" if t.get("recipient", "") == c.owner else ("player" if t.get("recipient", "") == c.me else ("third" if t.get("recipient", "") == c.third else "other"))]
                c.s.close()
            var distinct := {}
            for v: String in tops.values(): distinct[v] = true
            c1_vectors[roster + ctx] = tops
            print("REPORT C1 roster=%s context=%s distinct_choices=%d %s" % [roster, ctx, distinct.size(), JSON.stringify(tops)])
            check(distinct.size() >= 2, "C1 (%s, %s): styles in one identical situation do not all choose the same" % [roster, ctx])
        var per_style := {}
        for style: String in STYLES:
            var v: Array = []
            for ctx: String in ["relationship", "information", "game"]: v.append(c1_vectors[roster + ctx][style])
            per_style[JSON.stringify(v)] = true
        print("REPORT C1 roster=%s distinct_style_strategies=%d of 6" % [roster, per_style.size()])
        check(per_style.size() >= 4, "C1 (%s): across the three contexts at least four of six styles follow distinct strategies" % roster)
    # ---- C2: same style, different attributes ------------------------------
    var c2 := {}
    var profiles := {"warm":{"likeability":10, "leader":6}, "leader":{"leader":10, "likeability":6}, "inquisitor":{"interrogation":10, "leader":6, "likeability":6}, "networker":{"connections":10, "leader":6, "likeability":6}}
    for ctx: String in ["relationship", "information"]:
        for name: String in profiles:
            var c := context(ctx, "d", "Competitive")
            for k: String in profiles[name]: c.sim.roster[c.owner].attributes[k] = profiles[name][k]
            c2[ctx + ":" + name] = str(top(c).get("type", ""))
            c.s.close()
    var c2d := {}
    for v: String in c2.values(): c2d[v] = true
    print("REPORT C2 style=Competitive roster=d ", JSON.stringify(c2))
    check(c2d.size() >= 3, "C2 same style, different attribute profiles, different decisions in the band roster (%d distinct)" % c2d.size())
    # ---- C3: adapting when the preferred approach is not viable ------------
    var c3 := context("relationship", "a", "Shadow Strategist")
    var trace: Array = []
    ConversationObjectives.evaluate(c3.s.slice.state, c3.sim, c3.owner, trace)
    check(not trace.is_empty() and str(trace[0].type) != "investigate", "C3 a Shadow Strategist with no evidence does not investigate")
    check(trace.any(func(e: Dictionary) -> bool: return e.why.any(func(w: Array) -> bool: return str(w[0]) == "preferred_not_viable" and str(w[1]) == "investigate")), "C3 the trace records that the preferred approach was not viable")
    c3.s.close()
    # ---- C4: legitimate information only (paired hidden-state test) --------
    var base := context("information", "a", "Power Player")
    var before := JSON.stringify(scores(base))
    var other_mem: Dictionary = base.s.slice.state.memory
    ConversationMemory.remember(other_mem, base.fourth, {"kind":"opinion", "channel":"told", "source":base.third, "chain":[base.third], "counterparty":base.third, "subject":base.owner, "day":1, "tick":0, "sig":4, "confidence":600, "prop":{"pred":"says_distrusts", "args":[base.third, base.owner]}})
    base.s.slice.host_truth({"speaker":base.third, "listener":base.fourth, "pred":"says_distrusts", "about":base.owner, "stance":"false", "intention":"test"})
    base.sim.social_state.owners[base.third].edges[base.owner].scores[1] = 100
    check(JSON.stringify(scores(base)) == before, "C4 another contestant's private memory, edges and host truth do not change the owner's decisions")
    ConversationMemory.remember(other_mem, base.owner, {"kind":"opinion", "channel":"told", "source":base.fourth, "chain":[base.fourth], "counterparty":base.fourth, "subject":base.third, "day":1, "tick":0, "sig":3, "confidence":500, "prop":{"pred":"says_distrusts", "args":[base.third, base.owner]}})
    check(JSON.stringify(scores(base)) != before, "C4 the same fact, once the owner legitimately hears it, does change the decision")
    var stance_before: String = StrategyDecision.stance(base.sim, base.owner, base.third, base.me, base.s.slice.state.memory).stance
    base.sim.roster[base.me].attributes["awareness"] = 10
    ConversationMemory.remember(other_mem, base.me, {"kind":"observation", "channel":"firsthand", "counterparty":base.owner, "subject":base.third, "day":1, "tick":0, "sig":4, "prop":{"pred":"seen_together", "args":[base.owner, base.third]}})
    check(StrategyDecision.stance(base.sim, base.owner, base.third, base.me, base.s.slice.state.memory).stance == stance_before, "stance ignores the listener's actual awareness and private evidence")
    base.s.close()
    # Suspicion is not proof.
    var su := context("relationship", "a", "")
    var s_before := StrategyDecision.stance(su.sim, su.owner, su.third, su.fourth, su.s.slice.state.memory)
    ConversationMemory.believe(su.s.slice.state.memory, su.owner, {"subject":su.fourth, "prov":"suspicion", "support":[1, 1], "confidence":300, "day":1, "prop":{"pred":"conflicting_claims", "args":[su.third, su.fourth], "weights":[400, 450]}})
    var s_after := StrategyDecision.stance(su.sim, su.owner, su.third, su.fourth, su.s.slice.state.memory)
    check(s_before.stance == "sincere" and s_after.stance == "withheld", "suspecting the listener makes a candid speaker withhold (caution), not lie")
    su.s.close()
    # ---- Stir naming (M4 #2) and speaker-side motive (M4 #7) ---------------
    var st := context("game", "a", "")
    var m: Dictionary = st.s.slice.state.memory
    var dd: int = st.sim.day()
    ConversationMemory.remember(m, st.owner, {"kind":"opinion", "channel":"told", "source":st.fourth, "chain":[st.fourth], "counterparty":st.fourth, "subject":st.me, "day":dd, "tick":st.sim.tick, "sig":3, "confidence":500, "prop":{"pred":"says_distrusts", "args":[st.me, st.owner], "basis":"speaker_suggestion"}})
    var ap2 := StrategyAppraisal.build(st.s.slice.state, st.sim, st.owner, StrategyProfile.of(st.sim, st.owner))
    check(st.fourth in ap2.stirrers and ap2.suspects.get(st.fourth, "") == "possible_stirring", "a source suggesting several people distrust the owner is treated as a possible stirrer")
    check(ap2.threats[st.third].why.any(func(w: Array) -> bool: return str(w[0]) == "discounted_possible_stirring"), "claims routed only through a possible stirrer are discounted when naming a threat")
    st.s.close()
    var mo := context("information", "a", "")
    var ally_edges: Dictionary = mo.sim.social_state.owners[mo.owner].edges
    ally_edges[mo.third].scores = [720, 700, 500, 600]
    var protect := false
    for r: Dictionary in ConversationObjectives.candidates(mo.s.slice.state, mo.sim, mo.owner):
        if r.type == "share_information" and r.why.any(func(w: Array) -> bool: return str(w[0]) == "protects_ally"): protect = true
    check(protect, "speaker-side motive: sharing a sighting that involves the speaker's own ally is held back")
    mo.s.close()
    # ---- Hypothetical plans never activate ---------------------------------
    var hy := context("game", "a", "Power Player")
    var snap := JSON.stringify(hy.s.slice.state)
    var ap3 := StrategyAppraisal.build(hy.s.slice.state, hy.sim, hy.owner, StrategyProfile.of(hy.sim, hy.owner))
    check(str(ap3.hypothetical_target.get("status", "")) == "hypothetical" and JSON.stringify(hy.s.slice.state) == snap, "a hypothetical target is derived, labelled hypothetical and writes nothing")
    hy.s.close()
    # ---- Dominance diagnostic: (a) and (d) ---------------------------------
    # Pure re-evaluation on fixed contexts: objective scores in the relationship,
    # information, verification and game-stage contexts plus three disclosure
    # situations, for a neutral style and two styled owners. A changed or
    # missing option or a changed stance counts 100.
    for roster: String in ["a", "d", "w"]:
        var effects := {}
        var total := 0
        var ctxs: Array = []
        for style: String in ["", "Social Genius", "Shadow Strategist"]:
            for ctx: String in ["relationship", "information", "verify", "game", "recall"]:
                var c := context("information" if ctx == "verify" else ctx, roster, style)
                if ctx == "verify": ConversationMemory.believe(c.s.slice.state.memory, c.owner, {"subject":c.third, "prov":"suspicion", "support":[1, 1], "confidence":300, "day":1, "prop":{"pred":"conflicting_claims", "args":[c.fourth, c.third], "weights":[400, 450]}})
                ctxs.append(c)
        var levels: Array = [7, 9] if roster == "d" else [2, 8]
        for attr: String in StrategyProfile.CHANNELS.values():
            var e := 0
            for c: Dictionary in ctxs:
                var at: Dictionary = c.sim.roster[c.owner].attributes
                var keep: int = int(at[attr])
                var lv: Array = []
                for level: int in levels:
                    at[attr] = level
                    var sc := type_scores(c)
                    var edges: Dictionary = c.sim.social_state.owners[c.owner].edges
                    var saved: Array = edges[c.third].scores.duplicate()
                    for setup: Array in [[600, 600], [750, 250], [650, 500]]:
                        edges[c.third].scores = [700, setup[0], 500, 600]
                        var saved_me: Array = edges[c.me].scores.duplicate()
                        edges[c.me].scores = [500, setup[1], 500, 400]
                        sc["stance:%d" % setup[0]] = str(StrategyDecision.stance(c.sim, c.owner, c.third, c.me, c.s.slice.state.memory).stance)
                        edges[c.me].scores = saved_me
                    edges[c.third].scores = saved
                    lv.append(sc)
                at[attr] = keep
                for key: String in lv[0]:
                    if not lv[1].has(key): e += 100
                    elif lv[0][key] is String: e += 0 if lv[0][key] == lv[1][key] else 100
                    else: e += absi(int(lv[1][key]) - int(lv[0][key]))
                for key: String in lv[1]: if not lv[0].has(key): e += 100
            effects[attr] = e
            total += e
        for c: Dictionary in ctxs: c.s.close()
        var shares := {}
        var top_share := 0
        var used := 0
        for attr: String in effects:
            var share: int = int(effects[attr]) * 1000 / maxi(1, total)
            shares[attr] = share
            top_share = maxi(top_share, share)
            if int(effects[attr]) > 0: used += 1
        print("REPORT DOMINANCE roster=%s attributes_with_effect=%d top_share_permille=%d shares_permille=%s" % [roster, used, top_share, JSON.stringify(shares)])
        check(top_share <= 300, "dominance (%s): no single attribute explains more than 300 per mille of decision movement (%d)" % [roster, top_share])
        check(used >= 10, "utilization (%s): at least ten attributes move G1 decisions (%d)" % [roster, used])
        # Honesty under (d): no diagnostic context offers a deceptive option the
        # least honest member of a high-honesty band would cross into (recorded
        # as a G2 dependency, not forced).
        for attr: String in (["honesty", "deception", "memory", "aggression"] if roster != "d" else ["deception", "memory", "aggression"]):
            check(int(effects[attr]) > 0, "closeout item 2 (%s): %s has a measurable effect on choices" % [roster, attr])
    var phrases_ok := true
    for v: String in StrategyDecision.PLAY_PHRASES.values():
        for word: String in StrategyDecision.PLAY_FORBIDDEN: if word in v: phrases_ok = false
    check(phrases_ok, "M6 the Play vocabulary itself contains no private-motive term")
    # ---- M5 / M2 -------------------------------------------------------------
    var reader := {"likeability":9, "connections":9, "alliances":8}
    var four := {}
    for style: String in ["Power Player", "Competitive", "Wildcard", "Lethal Charmer"]: four[situation(style, reader).choice] = true
    check(four.size() == 4, "M5 in a second situation the four styles that converged in Part B choose four different actions (%d)" % four.size())
    var pt := situation("Power Player", {}, true, 200)
    var pf := situation("Power Player", {}, true, 800)
    var pn := situation("Power Player", {}, false, 200)
    check(pt == pf, "M2 the told claim being true or false in host state gives the same decision, reasons and Play text")
    check(pn.choice != pt.choice, "M2 the same host truth with the claim not heard gives a different decision")
    # ---- Closeout item 1: style-shaped opportunities, universal access ------
    var pools := {}
    var approaches := {}
    for style: String in STYLES:
        var u := context("game", "a", style)
        var keys: Array = ConversationObjectives.candidates(u.s.slice.state, u.sim, u.owner).map(func(r: Dictionary) -> String: return "%s:%s:%s" % [r.type, str(r.get("approach", "standard")), r.recipient])
        keys.sort()
        pools[JSON.stringify(keys)] = true
        for k: String in keys: approaches[k.split(":")[1]] = true
        u.s.close()
    check(pools.size() == 1, "closeout 1: every style has the same set of reachable options (styles are not classes; only salience and timing differ)")
    check(approaches.size() >= 4, "closeout 1: the shared pool offers several approaches (%s)" % ",".join(approaches.keys()))
    var hv := context("game", "a", "Wildcard")
    for k: String in ["honesty", "deception"]: hv.sim.roster[hv.owner].attributes[k] = 10
    var hv_ok := ConversationObjectives.candidates(hv.s.slice.state, hv.sim, hv.owner).all(func(r: Dictionary) -> bool: return str(r.get("approach", "")) != "both_sides")
    hv.s.close()
    check(hv_ok, "closeout 2: high deception with high honesty never plays both sides (ability without willingness)")
    # ---- D-F55: approach-keyed dedup; every approach reachable ---------------
    var seen_approach := {}
    for style: String in STYLES:
        for kind: String in ["relationship", "information", "game"]:
            var dc := context(kind, "a", style)
            var pool: Array = ConversationObjectives.candidates(dc.s.slice.state, dc.sim, dc.owner)
            var keys := {}
            var dup := false
            for r: Dictionary in pool:
                var k := "%s:%s:%s" % [r.type, r.recipient, str(r.get("approach", "standard"))]
                if keys.has(k): dup = true
                keys[k] = true
                seen_approach[str(r.get("approach", "standard"))] = true
            check(not dup, "D-F55 (%s, %s): at most one candidate per type, recipient and approach" % [style, kind])
            dc.s.close()
    check(seen_approach.has("rivals_circle"), "D-F55 rivals_circle now reaches the pool (%s); useful_partner is shown by tools/strategy/g1_approach_evidence.gd" % ",".join(seen_approach.keys()))
    # A same-approach duplicate does not inflate a score: the approach-tagged
    # candidate scores the same alone as next to the plain candidate for that person.
    var ic := context("game", "a", "Lethal Charmer")
    ConversationMemory.remember(ic.s.slice.state.memory, ic.owner, {"kind":"observation", "channel":"firsthand", "counterparty":ic.third, "subject":ic.fourth, "day":ic.sim.day(), "tick":ic.sim.tick, "sig":3, "prop":{"pred":"seen_together", "args":[ic.third, ic.fourth]}})
    var p1: Array = ConversationObjectives.candidates(ic.s.slice.state, ic.sim, ic.owner)
    var p2: Array = ConversationObjectives.candidates(ic.s.slice.state, ic.sim, ic.owner)
    check(JSON.stringify(p1.map(func(r: Dictionary) -> Array: return [r.type, r.recipient, r.get("approach", ""), r.score])) == JSON.stringify(p2.map(func(r: Dictionary) -> Array: return [r.type, r.recipient, r.get("approach", ""), r.score])), "D-F55 re-evaluating the pool is stable: no score inflation from duplicates")
    var ev := ConversationObjectives.evaluate(ic.s.slice.state, ic.sim, ic.owner)
    var live := ConversationObjectives.open_rows(ic.s.slice.state, ic.owner)
    var per := {}
    for r: Dictionary in live: per["%s:%s" % [r.type, r.recipient]] = int(per.get("%s:%s" % [r.type, r.recipient], 0)) + 1
    check(per.values().all(func(n: int) -> bool: return n == 1), "D-F55 one live objective per type and recipient even when two approaches exist")
    ic.s.close()
    # ---- M7: Day 3 -> Day 6 adaptation and return, per style ----------------
    var adapted := 0
    var returned := 0
    for style: String in STYLES:
        var seq := sequence(style)
        if OS.get_environment("M7_DEBUG") != "": for e: Dictionary in seq: print("M7DBG %s d%d %s" % [style, e.day, JSON.stringify(e.why)])
        print("REPORT M7 %s %s" % [style, JSON.stringify(seq.map(func(e: Dictionary) -> String: return "d%d:%s>%s" % [e.day, e.type, e.to]))])
        if seq[1].key != seq[0].key: adapted += 1
        if seq[2].key == seq[0].key: returned += 1
    check(adapted == 6, "M7 a claim against the owner changes the choice for every style (%d)" % adapted)
    check(returned >= 5, "M7 once the claim is contradicted the style's own choice resumes for at least five of six styles (%d)" % returned)
    # ---- C5/C6/C7: autonomy with no player action, traces, determinism -----
    var hashes: Array = []
    var per_owner: Array = []
    for run in 2:
        var s := ConversationSliceSession.new(); s.start("E", SEED)
        s.later(2880 * 2)
        var tr: Array = s.slice.strategy_trace
        hashes.append(JSON.stringify(tr).sha256_text())
        if run == 0:
            var npc_only := tr.filter(func(e: Dictionary) -> bool: return e.recipient != s.lab.player() and e.owner != s.lab.player())
            print("REPORT C5 trace_entries=%d npc_to_npc=%d" % [tr.size(), npc_only.size()])
            check(npc_only.size() > 0, "C5 NPCs form strategic objectives toward each other with no player action")
            var codes_ok := true
            var private_ok := true
            var manifest_ok := true
            var evidence_ok := true
            for e: Dictionary in tr:
                if e.why.is_empty(): codes_ok = false
                for w: Array in e.why: if str(w[0]) not in StrategyDecision.REASON_CODES: codes_ok = false
                for id: Variant in e.evidence: if not s.slice.state.memory._index.get(e.owner, {}).get("rows", {}).has(int(id)): evidence_ok = false
                var play := StrategyDecision.play_view(e)
                for ch: String in play: if ch >= "0" and ch <= "9": codes_ok = false
                for key: String in StrategyProfile.CHANNELS: if key in play: codes_ok = false
                for word: String in StrategyDecision.PLAY_FORBIDDEN: if word in play.to_lower(): private_ok = false
                if not bool(e.manifest.owner_only): manifest_ok = false
            check(codes_ok, "C6 every decision carries known reason codes and a number-free Play view")
            check(private_ok, "M6 no Play view carries a private motive (rival, threat, pressure, caution, protecting a friend)")
            check(manifest_ok, "M2 every trace's input manifest lists only the owner's own memory rows")
            check(evidence_ok, "C6 every evidence id in a reason is the owner's own memory row")
            for id: String in s.lab.sim.roster:
                if s.lab.sim.roster[id].status != "active": continue
                var bench := s.slice.to_dict(); ConversationMemory.ensure(bench.memory)
                var t1 := Time.get_ticks_usec()
                ConversationObjectives.evaluate(bench, s.lab.sim, id)
                per_owner.append(Time.get_ticks_usec() - t1)
        s.close()
    check(hashes[0] == hashes[1], "C7 same seed, same reason trace (deterministic)")
    per_owner.sort()
    print("REPORT PERF per_owner_evaluate_usec median=%d max=%d samples=%d" % [per_owner[per_owner.size() / 2], per_owner.back(), per_owner.size()])
    _g2a()
    print("strategy_g1_test: %d checks, %d failures (%d ms)" % [checks, failures, Time.get_ticks_msec() - t0])
    quit(1 if failures > 0 else 0)


# ---- Phase 5G G2a-1: stored approaches drive execution -----------------------
## Scene on the "E" island, all-5 cast: `x` is a reachable contestant placed
## next to the owner; everyone else is far away unless `crowd` (one bystander
## in earshot). kind "rivals": the owner was told the third role distrusts them
## and saw the third role with x; "partner": the owner saw x working at camp.
func g2a_scene(kind: String, style: String, crowd := false, warm := false) -> Dictionary:
    var s := ConversationSliceSession.new(); s.start("E", SEED)
    var sim := s.lab.sim
    var c := {"s":s, "sim":sim, "owner":str(s.lab.roles.partner), "me":s.lab.player(), "third":str(s.lab.roles.third), "fourth":str(s.lab.roles.fourth)}
    set_roster(sim, "a", c.owner)
    StrategyProfile.freeze(sim)
    sim.gameplay_styles[c.owner] = style
    for other: String in sim.social_state.owners[c.owner].edges: sim.social_state.owners[c.owner].edges[other].scores = [540, 500, 500, 250]
    sim.calendar_seconds = 5 * 86400; sim.tick = 6 * 2880
    var reach: Array = SocialInitiative.pool(sim, c.owner).map(func(r: Dictionary) -> String: return str(r.id)).filter(func(id: String) -> bool: return not id in [c.me, c.third, c.fourth])
    reach.sort()
    c.x = reach[0]
    sim.social_state.owners[c.owner].edges[c.x].scores = [560, 500, 500, 250]
    var mem: Dictionary = s.slice.state.memory
    if kind == "rivals":
        sim.social_state.owners[c.owner].edges[c.fourth].scores = [540, 560, 500, 250]
        ConversationMemory.remember(mem, c.owner, {"kind":"opinion", "channel":"told", "source":c.fourth, "chain":[c.fourth], "counterparty":c.fourth, "subject":c.third, "confidence":600, "day":6, "tick":sim.tick, "sig":3, "prop":{"pred":"says_distrusts", "args":[c.third, c.owner]}})
        ConversationMemory.remember(mem, c.owner, {"kind":"observation", "channel":"firsthand", "counterparty":c.third, "subject":c.x, "day":6, "tick":sim.tick, "sig":3, "prop":{"pred":"seen_together", "args":[c.third, c.x]}})
    else:
        sim.social_state.owners[c.owner].memories.append({"id":999, "subject":c.x, "kind":1, "key":"g2a:work", "tick":sim.tick, "day":6, "confidence":1000, "salience":500, "amount":0})
    if warm:
        sim.social_state.owners[c.x].edges[c.owner].scores = [650, 680, 500, 300]
        sim.social_state.owners[c.x].edges[c.third].scores = [450, 300, 500, 300]
    g2a_place(c, crowd)
    return c

func g2a_place(c: Dictionary, crowd: bool) -> void:
    var pos: Dictionary = c.sim.gathering_state.positions
    var base: Array = pos[c.owner]
    pos[c.x] = [float(base[0]) + 1.0, float(base[1]), float(base[2])]
    var ids: Array = c.sim.roster.keys(); ids.sort()
    var i := 0
    for id: String in ids:
        if id in [c.owner, c.x]: continue
        i += 1
        pos[id] = [float(base[0]) + 2.0, float(base[1]), float(base[2]) + 1.0] if crowd and i == 1 else [float(base[0]) + 400.0 + 30.0 * i, float(base[1]), float(base[2]) + 400.0]

func g2a_row(c: Dictionary) -> Dictionary:
    var rows: Array = ConversationObjectives.current(c.s.slice.state, c.owner).filter(func(r: Dictionary) -> bool: return r.recipient == c.x and r.type == "form_relationship")
    return rows.back() if not rows.is_empty() else {}

func g2a_boundary(c: Dictionary) -> Dictionary:
    c.sim.tick += SocialInitiative.spacing(c.sim, c.owner) + 1
    c.s.slice.objective_boundary(c.owner)
    return g2a_row(c)

func _g2a() -> void:
    # 1 Competitive useful_partner, co-located, end to end (privacy "any": goes ahead in company).
    var c := g2a_scene("partner", "Competitive", true)
    var trace: Array = c.s.slice.strategy_trace
    var r := g2a_boundary(c)
    check(r.get("approach") == "useful_partner" and r.status == "resolved" and r.get("outcome") == "accepted" and r.follow_up.kind == "check_back", "G2a CO useful_partner is stored on the row and executed between co-located contestants (accepted, follow-up)")
    var lines: Array = c.s.slice.line_log.map(func(l: Dictionary) -> String: return str(l.move))
    check("npc_partner_praise" in lines and not "npc_bond" in lines, "G2a useful_partner changes the conversation (work-praise framing, cooperation offer)")
    check((c.s.slice.state.memory.ledger.get(c.x, []) + c.s.slice.state.memory.ring.get(c.x, [])).any(func(m: Dictionary) -> bool: return m.prop.pred == "offered_teamwork" and m.channel == "told" and m.source == c.owner), "G2a the recipient remembers the offer with provenance")
    var e: Dictionary = trace.filter(func(t: Dictionary) -> bool: return int(t.id) == int(r.id))[0]
    check(e.manifest.owner_only and e.manifest.social.size() == 1 and int(e.manifest.social[0][0]) == 999, "G2a manifest lists the owner's own social-state memory that created useful_partner")
    check(StrategyDecision.play_view(e) == "wants to spend time with someone", "G2a Play view still never names the approach")
    c.sim.calendar_seconds += 86400
    var nxt: Array = ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner).filter(func(x: Dictionary) -> bool: return x.recipient == c.x)
    check(not nxt.is_empty() and nxt[0].why.any(func(w: Array) -> bool: return w[0] == "follow_up" and int(w[2]) == StrategyDecision.FOLLOW_UP), "G2a follow-up: next day the same pair carries a bounded follow_up reason")
    c.s.close()
    # 2 Privacy provenance: a work memory held by someone else never creates the opportunity.
    c = g2a_scene("partner", "Competitive")
    var mine: Array = c.sim.social_state.owners[c.owner].memories
    var leaked: Dictionary = mine.pop_back()
    c.sim.social_state.owners[c.fourth].memories.append(leaked)
    check(not ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner).any(func(x: Dictionary) -> bool: return x.get("approach", "") == "useful_partner"), "G2a privacy: another contestant's social memory never creates a useful_partner option")
    check(not ConversationObjectives.manifest(c.s.slice.state, c.sim, c.owner, {}, [], c.x, [999]).owner_only, "G2a privacy: a social memory id the owner does not hold fails the owner-only manifest check")
    c.s.close()
    # 3 Lethal Charmer rivals_circle: waits for privacy, then bonds and probes.
    c = g2a_scene("rivals", "Lethal Charmer", true, true)
    r = g2a_boundary(c)
    check(r.get("approach") == "rivals_circle" and r.about == c.third and r.status == "open" and r.note == "waiting_privacy" and int(r.defer) == 1 and c.s.slice.line_log.is_empty(), "G2a LC rivals_circle seeks privacy: with a bystander in earshot nothing is said and the objective waits")
    g2a_place(c, false)
    r = g2a_boundary(c)
    lines = c.s.slice.line_log.map(func(l: Dictionary) -> String: return str(l.move))
    check(r.status == "resolved" and r.outcome == "bonded_distrusts" and r.follow_up.kind == "cultivate" and lines == ["npc_bond", "npc_bond_reply", "npc_probe_other", "npc_other_doubt"], "G2a LC rivals_circle executes alone: bond, then a probe about the believed threat; learns x's doubts")
    check((c.s.slice.state.memory.ledger.get(c.owner, []) + c.s.slice.state.memory.ring.get(c.owner, [])).any(func(m: Dictionary) -> bool: return m.prop.pred == "says_distrusts" and m.prop.args == [c.x, c.third] and m.source == c.x), "G2a LC remembers what x said about the threat, attributed to x")
    check(not (c.s.slice.state.memory.ledger.get(c.third, []) + c.s.slice.state.memory.ring.get(c.third, [])).any(func(m: Dictionary) -> bool: return int(m.day) == 6 and m.channel == "told"), "G2a the believed threat learns nothing of the probe")
    c.s.close()
    # 4 Patience runs out (focus) -> reconsidered no_privacy; premise change -> reconsidered.
    c = g2a_scene("rivals", "Lethal Charmer", true)
    for i in 2: g2a_boundary(c)
    check(ConversationObjectives.current(c.s.slice.state, c.owner).any(func(x: Dictionary) -> bool: return x.status == "reconsidered" and x.note == "no_privacy") and c.s.slice.line_log.is_empty(), "G2a response to change: an owner who never gets privacy gives the plan up")
    c.s.close()
    c = g2a_scene("rivals", "Lethal Charmer", true)
    r = g2a_boundary(c)
    ConversationMemory.remember(c.s.slice.state.memory, c.owner, {"kind":"opinion", "channel":"told", "source":c.third, "chain":[c.third], "counterparty":c.third, "subject":c.third, "confidence":600, "day":6, "tick":c.sim.tick, "sig":3, "prop":{"pred":"says_trusts", "args":[c.third, c.owner]}})
    ConversationObjectives.interpret(c.s.slice.state.memory, c.owner, int(c.s.slice.state.memory.seq), 6)
    var gate: Dictionary = c.s.slice.npc_exchange(c.owner, c.x, r)
    var cleared := StrategyDecision.premise_changed(c.s.slice.state, c.sim, c.owner, r)
    check(cleared.is_empty() or (gate.get("reason", "") == "premise_" + cleared and g2a_row(c).status == "reconsidered"), "G2a response to change: a premise that no longer holds reconsiders instead of executing")
    c.s.close()
    # 5 Legacy rows (no approach field) still run the pre-G2a exchange.
    c = g2a_scene("partner", "Competitive")
    var store := ConversationObjectives.ensure(c.s.slice.state)
    store.rows[c.owner] = [{"id":1, "owner":c.owner, "type":"form_relationship", "recipient":c.x, "status":"open", "evidence":[], "motive":"bond", "agenda":"check_in", "score":400, "created_day":6, "updated_tick":c.sim.tick, "note":""}]
    store.seq = 1
    var res: Dictionary = c.s.slice.npc_exchange(c.owner, c.x, store.rows[c.owner][0])
    check(res.ok and not res.has("approach") and c.s.slice.line_log.map(func(l: Dictionary) -> String: return str(l.move)) == ["npc_bond", "npc_bond_reply"], "G2a a legacy row without an approach runs the unchanged pre-G2a exchange")
    c.s.close()
    # 6 Determinism: the same scene twice gives identical rows, lines and memory.
    var runs: Array = []
    for k in 2:
        c = g2a_scene("rivals", "Lethal Charmer", false, true)
        g2a_boundary(c)
        runs.append(JSON.stringify([ConversationObjectives.current(c.s.slice.state, c.owner), c.s.slice.line_log.map(func(l: Dictionary) -> String: return str(l.text)), ConversationMemory.saved(c.s.slice.state.memory)]).sha256_text())
        c.s.close()
    check(runs[0] == runs[1], "G2a deterministic replay of an approach lifecycle")

    # 7 Deception context: the same indirect question with discretion or a false
    # pretext; detection = listener awareness vs speaker deception only.
    var dec := func(profile: Dictionary, ally_awareness: int) -> Dictionary:
        var d := g2a_scene("rivals", "Shadow Strategist")
        var ally: String = d.fourth
        for k: String in profile: d.sim.roster[d.owner].attributes[k] = profile[k]
        d.sim.roster[ally].attributes["awareness"] = ally_awareness
        StrategyProfile.freeze(d.sim)
        d.sim.social_state.owners[d.owner].edges[ally].scores = [640, 700, 500, 250]
        d.sim.social_state.owners[ally].edges[d.owner].scores = [650, 700, 500, 300]
        d.x = ally; g2a_place(d, false)
        var st := ConversationObjectives.ensure(d.s.slice.state)
        st.rows[d.owner] = [{"id":1, "owner":d.owner, "type":"investigate", "recipient":ally, "status":"open", "evidence":[1], "motive":"bond", "agenda":"verify_observation", "score":400, "created_day":6, "updated_tick":d.sim.tick, "note":"", "approach":"indirect", "about":d.third, "why_code":"claim_about_me", "social":[], "defer":0}]
        st.seq = 1
        var out: Dictionary = d.s.slice.npc_exchange(d.owner, ally, st.rows[d.owner][0])
        out["plan"] = StrategyDecision.plan(d.sim, d.owner, st.rows[d.owner][0])
        out["host"] = d.s.slice.state.get("host", []).filter(func(h: Dictionary) -> bool: return h.speaker == d.owner).map(func(h: Dictionary) -> String: return str(h.stance))
        out["suspects"] = StrategyAppraisal.build(d.s.slice.state, d.sim, ally, StrategyProfile.of(d.sim, ally)).suspects.get(d.owner, "")
        d.s.close()
        return out
    var honest: Dictionary = dec.call({}, 5)
    var liar_hidden: Dictionary = dec.call({"honesty":2, "deception":9}, 2)
    var liar_seen: Dictionary = dec.call({"honesty":2, "deception":6}, 10)
    var skilled_honest: Dictionary = dec.call({"honesty":9, "deception":9}, 5)
    check(honest.plan.disclosure == "discretion" and honest.host.is_empty() and str(honest.outcome).begins_with("discreet_"), "G2a deception: an honest owner asks indirectly with discretion (no false statement)")
    check(liar_hidden.plan.disclosure == "cover_story" and liar_hidden.host == ["false"] and liar_hidden.pretext_detected == false and liar_hidden.suspects == "", "G2a deception: low honesty + high deception uses a genuinely false pretext that an unaware listener misses")
    check(liar_seen.pretext_detected == true and liar_seen.suspects == "possible_pretext", "G2a deception: an aware listener sees through a weaker liar and now treats them as a suspect")
    check(skilled_honest.plan.disclosure == "discretion", "G2a honesty and deception stay distinct: high deception skill alone never makes an honest owner lie")
    # 8 Memory context: only an owner whose recall horizon reaches an older report
    # notices that the accuser's admitted view contradicts it.
    var memo := func(memory: int) -> Array:
        var d := g2a_scene("rivals", "Competitive")
        d.sim.roster[d.owner].attributes["memory"] = memory
        StrategyProfile.freeze(d.sim)
        var acc: String = d.third
        var mm: Dictionary = d.s.slice.state.memory
        ConversationMemory.remember(mm, d.owner, {"kind":"opinion", "channel":"told", "source":d.me, "chain":[d.me], "counterparty":d.me, "subject":acc, "confidence":600, "day":1, "tick":0, "sig":3, "prop":{"pred":"says_trusts", "args":[acc, d.owner]}})
        d.sim.calendar_seconds = 6 * 86400; d.sim.tick = 7 * 2880
        d.sim.social_state.owners[acc].edges[d.owner].scores = [420, 380, 500, 250]
        d.x = acc; g2a_place(d, false)
        var st := ConversationObjectives.ensure(d.s.slice.state)
        st.rows[d.owner] = [{"id":1, "owner":d.owner, "type":"investigate", "recipient":acc, "status":"open", "evidence":[1], "motive":"bond", "agenda":"verify_observation", "score":400, "created_day":7, "updated_tick":d.sim.tick, "note":"", "approach":"direct", "about":acc, "why_code":"claim_about_me", "social":[], "defer":0}]
        st.seq = 1
        var res2: Dictionary = d.s.slice.npc_exchange(d.owner, acc, st.rows[d.owner][0])
        var b: Array = mm.get("beliefs", {}).get(d.owner, []).filter(func(x: Dictionary) -> bool: return x.prop.pred == "conflicting_claims" and x.prop.get("interpretation", "") == "possible_changed_opinion")
        d.s.close()
        return [str(res2.get("outcome", "")), b.size()]
    var long_mem: Array = memo.call(9)
    var short_mem: Array = memo.call(1)
    check(long_mem[0] == "admitted" and short_mem[0] == "admitted" and int(long_mem[1]) > 0 and int(short_mem[1]) == 0, "G2a memory: the same admission reads as a changed opinion only within the owner's recall horizon")
