class_name StrategyAppraisal
extends RefCounted
## Phase 5G G1b: the owner's believed situation, built only from the owner's own
## knowledge view: their own edges, their own memory rows and their own beliefs.
## Derived on demand per owner at a boundary, never saved, never a global view.
## Suspicion is kept apart from proof: a suspicion raises caution and threat
## weight but is never treated as an established fact.

## Day-bucketed scan of the owner's own memory within their recall horizon
## (bounded: no season-length scan). `p` is a StrategyProfile.of() result.
static func build(state: Dictionary, sim: SeasonSimulation, owner: String, p: Dictionary) -> Dictionary:
    var memory: Dictionary = state.memory
    ConversationMemory.ensure(memory)
    var today := sim.day()
    var index: Dictionary = memory._index.get(owner, {})
    var ch: Dictionary = p.ch
    var interp := 100 + int(ch.suspicion) / 2  # paranoia: interpretation weight only
    var threats := {}
    var negative_sources := {}
    var partners := {}
    var told_only := {}
    var inputs: Array = []
    var claims: Array = []
    var reassured := {}
    for day in range(maxi(1, today - int(p.horizon)), today + 1):
        for row: Dictionary in index.get("by_day", {}).get(day, []):
            var prop: Dictionary = row.get("prop", {})
            var pred := str(prop.get("pred", ""))
            var args: Array = prop.get("args", [])
            if pred == "says_trusts" and args.size() >= 2 and str(args[1]) == owner and row.channel in ["told", "firsthand"]:
                var h2 := str(args[0])
                reassured[h2] = maxi(int(reassured.get(h2, 0)), int(row.tick) + 1)
                inputs.append([int(row.id), str(row.channel), str(row.get("source", "")), int(row.day)])
            if pred == "says_distrusts" and args.size() >= 2 and str(args[1]) == owner and str(args[0]) != owner and row.channel in ["told", "firsthand"]:
                var holder := str(args[0])
                inputs.append([int(row.id), str(row.channel), str(row.get("source", "")), int(row.day)])
                claims.append([holder, int(row.tick), int(row.id)])
                var weight := ConversationObjectives.effective_weight(memory, owner, row, today)
                if str(prop.get("basis", "")) == "speaker_suggestion": weight = weight / 2
                if row.channel == "told":
                    var src := str(row.get("source", ""))
                    if not negative_sources.has(src): negative_sources[src] = {}
                    negative_sources[src][holder] = true
                    weight = weight * interp / 100
                _add(threats, holder, weight / 3, "own_name_heard", int(row.id), str(row.get("source", "")))
                if row.channel == "told": told_only[holder] = told_only.get(holder, true)
                else: told_only[holder] = false
            elif pred == "seen_together" and args.size() >= 2 and row.channel in ["firsthand", "told"]:
                for pair: Array in [[str(args[0]), str(args[1])], [str(args[1]), str(args[0])]]:
                    if pair[0] == owner: continue
                    if not partners.has(pair[0]): partners[pair[0]] = {}
                    partners[pair[0]][pair[1]] = int(row.id)
                inputs.append([int(row.id), str(row.channel), str(row.get("source", "")), int(row.day)])
    # Naming-side stir handling (carried over M4 #2): a source who suggests that
    # several different people distrust the owner, or whose interest the owner
    # already has a reason to suspect, is a possible stirrer. Claims routed only
    # through that source are discounted, and the source itself draws caution.
    # A later statement that the same person trusts the owner contradicts the
    # claim: it no longer counts as a threat or as pressure (review M7). The rows
    # stay in memory as a conflicting report.
    var contradicted := {}
    for c: Array in claims:
        if int(reassured.get(c[0], 0)) > int(c[1]): contradicted[c[0]] = true
    for holder: String in contradicted:
        if threats.has(holder):
            threats[holder].score = 0
            threats[holder].why.append(["claim_contradicted"])
    var stirrers := {}
    for src: String in negative_sources:
        if src.is_empty(): continue
        var flagged: bool = negative_sources[src].size() >= 2
        for b: Dictionary in memory.get("beliefs", {}).get(owner, []):
            if str(b.get("subject", "")) == src and str(b.prop.get("pred", "")) == "possible_sharer_interest": flagged = true
        if flagged: stirrers[src] = true
    for holder: String in threats.keys():
        var t: Dictionary = threats[holder]
        if not t.sources.is_empty() and t.sources.keys().all(func(s: String) -> bool: return stirrers.has(s)):
            t.score = int(t.score) / 4
            t.why.append(["discounted_possible_stirring", t.sources.keys()[0]])
    for src: String in stirrers:
        _add(threats, src, 40 * interp / 100, "possible_stirring", 0, "")
    for subject: String in partners:
        var count: int = partners[subject].size()
        if count >= 3: _add(threats, subject, 30 * (count - 2), "central_in_sightings", int(partners[subject].values()[0]), "")
    var stage := 50 if today <= 2 else 100 if today <= 5 else 130
    var suspects := {}
    for b: Dictionary in memory.get("beliefs", {}).get(owner, []):
        var pred2 := str(b.get("prop", {}).get("pred", ""))
        if b.get("prov", "") == "suspicion" and pred2 == "conflicting_claims": suspects[str(b.prop.args[1])] = "conflicting_claims"
        elif pred2 == "possible_sharer_interest": suspects[str(b.get("subject", ""))] = "possible_sharer_interest"
        # G2a-1: a pretext this owner saw through (own detection, D-G2A3).
        elif pred2 == "possible_pretext": suspects[str(b.get("subject", ""))] = "possible_pretext"
    for src: String in stirrers: suspects[src] = "possible_stirring"
    var edges: Dictionary = sim.social_state.owners[owner].edges
    var allies: Array = []
    var target := {}
    for id: String in threats.keys():
        threats[id].score = int(threats[id].score) * stage / 100
    for id: String in sim.roster:
        if id == owner or sim.roster[id].status != "active" or not edges.has(id): continue
        var e: Array = edges[id].scores
        if int(e[1]) >= 650: allies.append(id)
        if threats.has(id) and sim.roster[id].tribe == sim.roster[owner].tribe:
            var protect := maxi(0, int(e[0]) - 500) / 2
            var value := int(threats[id].score) - protect
            if value > 0 and (target.is_empty() or value > int(target.value) or value == int(target.value) and id < str(target.target)):
                target = {"target":id, "value":value, "status":"hypothetical", "why":threats[id].why.duplicate(true)}
    allies.sort()
    var pressure := 0
    var pressure_from: Array = []
    for id: String in threats:
        if contradicted.has(id): continue
        for w: Array in threats[id].why:
            if str(w[0]) == "own_name_heard":
                pressure += 1
                if not id in pressure_from: pressure_from.append(id)
    pressure_from.sort()
    for b: Dictionary in memory.get("beliefs", {}).get(owner, []):
        for sid: Variant in b.get("support", []): inputs.append([int(sid), "belief:" + str(b.get("prop", {}).get("pred", "")), str(b.get("subject", "")), int(b.get("day", 0))])
    return {"owner":owner, "day":today, "threats":threats, "allies":allies, "suspects":suspects, "stirrers":stirrers.keys(),
        "under_pressure":pressure > 0, "pressure_from":pressure_from, "told_only":told_only, "hypothetical_target":target, "stage":stage, "inputs":inputs}

static func _add(threats: Dictionary, who: String, amount: int, code: String, evidence: int, source: String) -> void:
    if not threats.has(who): threats[who] = {"score":0, "why":[], "sources":{}}
    threats[who].score = int(threats[who].score) + amount
    threats[who].why.append([code, evidence] if evidence != 0 else [code])
    if not source.is_empty(): threats[who].sources[source] = true

static func threat(appraisal: Dictionary, who: String) -> int:
    return int(appraisal.threats.get(who, {}).get("score", 0))
