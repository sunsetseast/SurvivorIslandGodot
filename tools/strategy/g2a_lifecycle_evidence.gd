extends "g1_approach_evidence.gd"
## Phase 5G G2a-1 lifecycle evidence: Competitive useful_partner and Lethal
## Charmer rivals_circle between CO-LOCATED contestants, end to end through the
## real slice boundary (recognition -> selection -> physical availability ->
## conversation -> execution -> outcome -> memory -> follow-up), plus the
## deception (discretion vs cover story) and memory (contradiction within the
## recall horizon) contexts. Synthetic fixtures, seed 42; prints G2A_* lines.

## Put the owner and `x` within talking distance, and either one bystander
## within earshot (`crowd`) or everyone else far away.
func _place(c: Dictionary, x: String, crowd: bool) -> void:
    var pos: Dictionary = c.sim.gathering_state.positions
    var base: Array = pos[c.owner]
    pos[x] = [float(base[0]) + 1.0, float(base[1]), float(base[2])]
    var i := 0
    var ids: Array = c.sim.roster.keys(); ids.sort()
    for id: String in ids:
        if id in [c.owner, x]: continue
        i += 1
        pos[id] = [float(base[0]) + 2.0, float(base[1]), float(base[2]) + 1.0] if crowd and i == 1 else [float(base[0]) + 400.0 + 30.0 * i, float(base[1]), float(base[2]) + 400.0]

func _mem_preds(c: Dictionary, owner: String, after: int) -> Array:
    var out: Array = []
    for r: Dictionary in c.s.slice.state.memory.ledger.get(owner, []) + c.s.slice.state.memory.ring.get(owner, []):
        if int(r.id) > after: out.append("#%d %s/%s %s(%s)%s" % [int(r.id), str(r.kind), str(r.channel), str(r.prop.get("pred", "")), ",".join(r.prop.get("args", []).map(func(v: Variant) -> String: return who.call(str(v)))), (" via " + who.call(str(r.source))) if not str(r.get("source", "")).is_empty() else ""])
    out.sort()
    return out

func _beliefs(c: Dictionary, owner: String) -> Array:
    return c.s.slice.state.memory.get("beliefs", {}).get(owner, []).map(func(b: Dictionary) -> String: return "%s(%s) %s" % [str(b.prop.pred), ",".join(b.prop.get("args", []).map(func(v: Variant) -> String: return who.call(str(v)))), str(b.prop.get("interpretation", b.prov))])

func _latest(c: Dictionary, x: String, type: String) -> Dictionary:
    var rows: Array = ConversationObjectives.current(c.s.slice.state, c.owner).filter(func(r: Dictionary) -> bool: return r.recipient == x and r.type == type)
    return rows.back() if not rows.is_empty() else {}

func _row_text(r: Dictionary) -> String:
    if r.is_empty(): return "none"
    return "#%d %s>%s [%s about=%s why=%s] status=%s note=%s defer=%d outcome=%s follow_up=%s" % [int(r.id), r.type, who.call(str(r.recipient)), str(r.get("approach", "")), who.call(str(r.get("about", ""))), str(r.get("why_code", "")), r.status, r.note, int(r.get("defer", 0)), str(r.get("outcome", "")), JSON.stringify(r.get("follow_up", {}))]

func _named(c: Dictionary) -> void:
    var base: Callable = who
    who = func(id: String) -> String: return "owner" if id == c.owner else base.call(id)

func lifecycle(kind: String, style: String, cast := "", warm := false) -> Dictionary:
    var c := _scene(kind, style, cast)
    _named(c)
    var x: String = c.x
    if warm:
        # x likes and trusts the owner and has doubts about the believed threat
        c.sim.social_state.owners[x].edges[c.owner].scores = [650, 680, 500, 300]
        c.sim.social_state.owners[x].edges[c.third].scores = [450, 300, 500, 300]
    var out := {"style":style, "kind":kind + ("_warm" if warm else ""), "cast":cast if cast != "" else "all5", "x":who.call(x)}
    # 1 recognition: the shared pool for this owner (approach-tagged options)
    out["recognition"] = _pool(c)
    # 2 physical availability with one bystander in earshot, then alone
    _place(c, x, true)
    out["available"] = {"owner":SocialInitiative.available(c.sim, c.owner), "x":SocialInitiative.available(c.sim, x), "near":SocialInitiative.sees(c.sim, c.owner, x, true), "audience_with_bystander":c.sim._audience(c.owner, x).size()}
    var mem_owner := int(c.s.slice.state.memory.seq)
    var lines_before: int = c.s.slice.line_log.size()
    var tr0: int = c.s.slice.strategy_trace.size()
    c.s.slice.objective_boundary(c.owner)
    var type := "form_relationship"
    var row1 := _latest(c, x, type)
    out["selection"] = _row_text(row1)
    var tr: Array = c.s.slice.strategy_trace.slice(tr0).filter(func(e: Dictionary) -> bool: return int(e.id) == int(row1.get("id", -1)))
    if not tr.is_empty():
        out["plan"] = tr[0].plan
        out["manifest"] = tr[0].manifest
        out["why"] = tr[0].why
    out["attempt_with_bystander"] = _row_text(row1)
    if row1.get("status", "") != "resolved":
        _place(c, x, false)
        out["audience_alone"] = c.sim._audience(c.owner, x).size()
        c.sim.tick += SocialInitiative.spacing(c.sim, c.owner) + 1
        c.s.slice.objective_boundary(c.owner)
    var row2 := _latest(c, x, type)
    out["outcome"] = _row_text(row2)
    out["conversation"] = c.s.slice.line_log.slice(lines_before).map(func(l: Dictionary) -> String: return "%s: %s [%s]" % [who.call(str(l.speaker)), str(l.text), str(l.move)])
    out["memory_owner"] = _mem_preds(c, c.owner, mem_owner)
    out["memory_x"] = _mem_preds(c, x, mem_owner)
    out["beliefs_owner"] = _beliefs(c, c.owner)
    out["host_truth"] = c.s.slice.state.get("host", []).map(func(h: Dictionary) -> String: return "%s->%s %s %s" % [who.call(str(h.speaker)), who.call(str(h.listener)), str(h.pred), str(h.stance)])
    # follow-up: next day the same pair carries a bounded follow_up reason
    _day(c, 7)
    var fu: Array = ConversationObjectives.candidates(c.s.slice.state, c.sim, c.owner).filter(func(r: Dictionary) -> bool: return r.recipient == x and r.type == type)
    out["next_day"] = fu.map(func(r: Dictionary) -> String: return "%s[%s]:%d follow_up=%s" % [r.type, str(r.get("approach", "standard")), int(r.score), str(r.why.filter(func(w: Array) -> bool: return w[0] == "follow_up"))])
    # save/reload: the stored approach and outcome survive the v2 envelope
    c.s.close()
    return out

## Save/reload on a clean fixture (the evidence scenes edit attributes, which
## the engine validation rightly refuses): autonomous play creates approach
## rows; the v2 envelope must bring every stored approach back unchanged.
func save_roundtrip() -> Dictionary:
    var fs := ConversationSliceSession.new(); fs.start("E", 42)
    fs.later(2880)
    var entries := fs.catalog.all()
    for entry: Dictionary in entries: entry.style = fs.lab.sim.gameplay_styles[str(entry.id)]
    fs.catalog = ConversationSliceSession.fixture_catalog(entries)
    fs.lab.sim.configuration.catalog = SurvivorSeasonConfiguration.fingerprint(fs.catalog)
    var before := _approach_rows(fs.slice.state)
    var raw := ConversationSliceSave.encode(fs)
    var back := ConversationSliceSave.decode(raw)
    var out := {"ok":back.ok, "reason":back.get("reason", ""), "rows_with_approach":before.size(), "approaches":{}, "bytes":raw.length()}
    for r: Array in before: out.approaches[r[1]] = int(out.approaches.get(r[1], 0)) + 1
    if back.ok:
        out["identical_after_reload"] = _approach_rows((back.session as ConversationSliceSession).slice.state) == before
        (back.session as ConversationSliceSession).close()
    fs.close()
    return out

func _approach_rows(state: Dictionary) -> Array:
    var out: Array = []
    var owners: Array = state.get("objectives", {}).get("rows", {}).keys(); owners.sort()
    for o: String in owners:
        for r: Dictionary in state.objectives.rows[o]: out.append([int(r.id), str(r.get("approach", "")), str(r.get("about", "")), str(r.status), str(r.get("outcome", ""))])
    return out

## Deception context: the same indirect question asked with discretion
## (honest owner) or with a false pretext (low honesty, high deception), and
## whether the ally sees through it (ally awareness vs owner deception).
func deception(profile: Dictionary, ally_awareness: int) -> Dictionary:
    var c := _ctx("Shadow Strategist", profile)
    _named(c)
    _day(c, 6)
    var ally := str(c.fourth)
    c.sim.social_state.owners[c.owner].edges[ally].scores = [640, 700, 500, 250]
    c.sim.roster[ally].attributes["awareness"] = ally_awareness
    StrategyProfile.freeze(c.sim)
    # the ally trusts the owner and has doubts about the person asked about
    c.sim.social_state.owners[ally].edges[c.owner].scores = [650, 700, 500, 300]
    c.sim.social_state.owners[ally].edges[c.third].scores = [450, 320, 500, 300]
    _claim(c, c.third, c.others[1])
    _place(c, ally, false)
    var store := ConversationObjectives.ensure(c.s.slice.state)
    if not store.rows.has(c.owner): store.rows[c.owner] = []
    var ev: Array = c.s.slice.state.memory._index[c.owner].by_prop.get(ConversationMemory.prop_key({"pred":"says_distrusts", "args":[c.third, c.owner]}), [])
    # Execution evidence only: the row is the one evaluate creates for an
    # indirect approach (same fields); built directly so both profiles run the
    # same question to the same ally.
    store.seq = int(store.seq) + 1
    var row := {"id":int(store.seq), "owner":c.owner, "type":"investigate", "recipient":ally, "status":"open", "evidence":[int(ev[0].id)], "motive":"bond", "agenda":"verify_observation", "score":400, "created_day":6, "updated_tick":c.sim.tick, "note":"", "approach":"indirect", "about":c.third, "why_code":"claim_about_me", "social":[], "defer":0}
    store.rows[c.owner].append(row)
    var plan := StrategyDecision.plan(c.sim, c.owner, row)
    var lines_before: int = c.s.slice.line_log.size()
    var res: Dictionary = c.s.slice.npc_exchange(c.owner, ally, row)
    var out := {"profile":profile, "ally_awareness":ally_awareness, "disclosure":plan.disclosure, "owner_honest":int(StrategyProfile.of(c.sim, c.owner).ch.honest), "owner_deceit_skill":int(StrategyProfile.of(c.sim, c.owner).ch.deceit_skill), "ally_accuracy":int(StrategyProfile.of(c.sim, ally).ch.accuracy), "result":{"ok":res.ok, "outcome":res.get("outcome", ""), "pretext_detected":res.get("pretext_detected", null)},
        "conversation":c.s.slice.line_log.slice(lines_before).map(func(l: Dictionary) -> String: return "%s: %s" % [who.call(str(l.speaker)), str(l.text)]),
        "ally_beliefs":_beliefs(c, ally), "host_truth":c.s.slice.state.get("host", []).map(func(h: Dictionary) -> String: return "%s->%s %s(%s) %s" % [who.call(str(h.speaker)), who.call(str(h.listener)), str(h.pred), who.call(str(h.about)), str(h.stance)]),
        "ally_suspects_owner":StrategyAppraisal.build(c.s.slice.state, c.sim, ally, StrategyProfile.of(c.sim, ally)).suspects.get(c.owner, "")}
    c.s.close()
    return out

## Memory context: the owner confronts the accuser, who admits doubts. An
## older report (day 1) said the accuser trusted the owner; only an owner whose
## recall horizon reaches day 1 notices the change of opinion.
func memory_context(memory: int) -> Dictionary:
    var c := _ctx("Competitive", {"memory":memory, "aggression":8})
    _named(c)
    var acc := str(c.third)
    _day(c, 1)
    _claim(c, acc, c.others[2], "says_trusts")
    _day(c, 7)
    _claim(c, acc, c.fourth)
    c.sim.social_state.owners[acc].edges[c.owner].scores = [420, 380, 500, 250]
    _place(c, acc, false)
    var store := ConversationObjectives.ensure(c.s.slice.state)
    if not store.rows.has(c.owner): store.rows[c.owner] = []
    var ev: Array = c.s.slice.state.memory._index[c.owner].by_prop.get(ConversationMemory.prop_key({"pred":"says_distrusts", "args":[acc, c.owner]}), [])
    store.seq = int(store.seq) + 1
    var row := {"id":int(store.seq), "owner":c.owner, "type":"investigate", "recipient":acc, "status":"open", "evidence":[int(ev[0].id)], "motive":"bond", "agenda":"verify_observation", "score":400, "created_day":7, "updated_tick":c.sim.tick, "note":"", "approach":"direct", "about":acc, "why_code":"claim_about_me", "social":[], "defer":0}
    store.rows[c.owner].append(row)
    var lines_before: int = c.s.slice.line_log.size()
    var res: Dictionary = c.s.slice.npc_exchange(c.owner, acc, row)
    var out := {"memory":memory, "horizon_days":int(StrategyProfile.of(c.sim, c.owner).horizon), "outcome":res.get("outcome", res.get("reason", "")),
        "conversation":c.s.slice.line_log.slice(lines_before).map(func(l: Dictionary) -> String: return "%s: %s" % [who.call(str(l.speaker)), str(l.text)]), "owner_beliefs":_beliefs(c, c.owner)}
    c.s.close()
    return out

func _run() -> void:
    for kind: String in ["partner", "rivals"]:
        var style := "Competitive" if kind == "partner" else "Lethal Charmer"
        for cast: String in ["", "band", "wide"]:
            print("G2A_LIFECYCLE ", JSON.stringify(lifecycle(kind, style, cast)))
    print("G2A_LIFECYCLE ", JSON.stringify(lifecycle("rivals", "Lethal Charmer", "", true)))
    print("G2A_SAVE ", JSON.stringify(save_roundtrip()))
    for pair: Array in [[{}, 5], [{"honesty":2, "deception":9}, 2], [{"honesty":2, "deception":6}, 10]]:
        print("G2A_DECEPTION ", JSON.stringify(deception(pair[0], pair[1])))
    for m: int in [9, 1]:
        print("G2A_MEMORY ", JSON.stringify(memory_context(m)))
    quit(0)
