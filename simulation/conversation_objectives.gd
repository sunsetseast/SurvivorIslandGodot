class_name ConversationObjectives
extends RefCounted
## Phase 5E.1 M4 independent objectives (v10 slice state `objectives`, never a
## SocialExchange key). Pure, deterministic and bounded: each evaluation looks
## only at the owner's own memory, edges and SocialInitiative.pool (<= 6
## candidates). Objectives feed the existing initiative (motive + intention)
## and ConversationFlow agendas; they are not a second initiative engine.
## Rows are append-only: a status change appends a new row with the same id.
const MAX_OPEN := 3
const LIVE := ["open", "seeking", "pursuing"]
const STALE_DAYS := 3
const TYPES := {
    "learn_unfamiliar":{"motive":"get_acquainted", "agenda":"get_acquainted", "base":300},
    "form_relationship":{"motive":"bond", "agenda":"check_in", "base":280},
    "learn_trust":{"motive":"bond", "agenda":"probe_trust_map", "base":300},
    "investigate":{"motive":"bond", "agenda":"verify_observation", "base":280},
    "verify_claims":{"motive":"bond", "agenda":"verify_observation", "base":280},
    # P0a: 356 = the former 380 minus the 24 points the miscentred candor term
    # (-4 at all-5) used to subtract. G1 (D-F46) sets 340 together with the
    # capped style preferences; all values are starting hypotheses.
    "share_information":{"motive":"share_news", "agenda":"check_in", "base":340},
}
## Phase 5G P0a: every profile term is centred so an all-5 contestant scores 0
## (candor included). Candor at or above CANDID_OPEN means openly candid even
## when guarded. The value 4 is the threshold the pre-centring formula used
## implicitly (its constant offset was -7 instead of -3, a uniform +4 shift), so
## disclosure behavior and every objective score at every attribute set are
## unchanged (see the `share_information` base below).
const CANDID_OPEN := 4

## Verbatim catalog style strings (directive §4); tendencies, not scripts.
const STYLE_BIAS := {"Power Player":{"info":3, "risk":3}, "Social Genius":{"social":4}, "Shadow Strategist":{"info":4, "guard":3},
    "Competitive":{"risk":2}, "Wildcard":{"risk":4}, "Lethal Charmer":{"social":3, "guard":2, "candor":-3}}

# G1: style objective preferences moved to StrategyProfile.STYLE_OBJECTIVE
# (kept under the old name for callers that list the styles).
const OBJECTIVE_BIAS := StrategyProfile.STYLE_OBJECTIVE

static func initial() -> Dictionary: return {"seq":0, "rows":{}, "seen_day":{}}

static func ensure(state: Dictionary) -> Dictionary:
    if not state.has("objectives"): state["objectives"] = initial()
    return state.objectives

## Bounded tendencies from catalog style + the 27 attributes (never key names).
static func profile(sim: SeasonSimulation, id: String) -> Dictionary:
    var at: Dictionary = sim.roster[id].get("attributes", {})
    var a := func(k: String) -> int: return clampi(int(at.get(k, 5)), 1, 10)
    var p := {"info":a.call("interrogation") + a.call("awareness") + a.call("paratend") - 15, "social":a.call("connections") + a.call("likeability") + a.call("alliances") - 15,
        "candor":a.call("honesty") * 2 - a.call("deception") - a.call("paratend") / 2 - 3, "guard":a.call("paratend") + a.call("deception") - a.call("connections") - 5,
        "risk":a.call("risk") + a.call("bigmove") - a.call("paratend") - 5}
    var bias: Dictionary = STYLE_BIAS.get(str(sim.gameplay_styles.get(id,"")), {})
    for k: String in bias: p[k] = int(p[k]) + int(bias[k])
    return p

static func rows(state: Dictionary, owner: String) -> Array: return ensure(state).rows.get(owner, [])

## Latest row per objective id.
## Phase 5G G1 closeout (item 4): status index. Rows are append-only, so the
## latest row per id and the live set are maintained incrementally in a
## transient cache (never saved). The cache is bound to the exact rows Array
## (identity, first row and processed count); any other array (a load, a copy,
## a different session) rebuilds it, so results are identical to a full scan.
static var _index: Dictionary = {}

static func _indexed(state: Dictionary, owner: String) -> Dictionary:
    var list: Array = rows(state, owner)
    var c: Dictionary = _index.get(owner, {})
    if c.is_empty() or not is_same(c.list, list) or list.size() < int(c.n) or (int(c.n) > 0 and not is_same(c.first, list[0])):
        if _index.size() > 256: _index.clear()
        c = {"list":list, "n":0, "first":null, "latest":{}, "live":{}, "sorted":[], "live_sorted":[], "dirty":true}
        _index[owner] = c
    var n := list.size()
    if int(c.n) < n:
        for i in range(int(c.n), n):
            var row: Dictionary = list[i]
            var id := int(row.id)
            c.latest[id] = row
            if row.status in LIVE: c.live[id] = row
            else: c.live.erase(id)
        c.n = n
        c.first = list[0]
        c.dirty = true
    if c.dirty:
        var ids: Array = c.latest.keys(); ids.sort()
        c.sorted = ids.map(func(i: int) -> Dictionary: return c.latest[i])
        var live_ids: Array = c.live.keys(); live_ids.sort()
        c.live_sorted = live_ids.map(func(i: int) -> Dictionary: return c.live[i])
        c.dirty = false
    return c

static func current(state: Dictionary, owner: String) -> Array:
    return (_indexed(state, owner).sorted as Array).duplicate()

static func open_rows(state: Dictionary, owner: String) -> Array:
    return (_indexed(state, owner).live_sorted as Array).duplicate()

static func set_status(state: Dictionary, sim: SeasonSimulation, row: Dictionary, status: String, note := "") -> Dictionary:
    var next := row.duplicate(true)
    next.status = status
    next.updated_tick = sim.tick
    next.note = note
    ensure(state).rows[str(row.owner)].append(next)
    return next

## Candidate objectives for one owner from owned facts only.
static func candidates(state: Dictionary, sim: SeasonSimulation, owner: String) -> Array:
    var memory: Dictionary = state.memory
    # Phase 5G G1: StrategyProfile channels and the owner's appraisal replace the
    # former profile terms and OBJECTIVE_BIAS in scoring. Candidate generation
    # (which facts make an objective possible) is unchanged.
    var sp := StrategyProfile.of(sim, owner)
    var appraisal := StrategyAppraisal.build(state, sim, owner, sp)
    var today := sim.day()
    var result: Array = []
    for c: Dictionary in SocialInitiative.pool(sim, owner):
        var other: String = c.id
        var e: Array = sim.social_state.owners[owner].edges[other].scores
        if int(e[3]) < ConversationTuning.ACQUAINTED_FAMILIARITY:
            result.append(_cand("learn_unfamiliar", owner, other, 0, []))
        elif int(e[1]) >= 420 and int(e[1]) <= 600:
            result.append(_cand("learn_trust", owner, other, 0, []))
        if int(e[0]) >= 500:
            result.append(_cand("form_relationship", owner, other, 0, []))
        # Evidence-driven objectives (owned recall only; guaranteed lane first).
        for row: Dictionary in ConversationMemory.recall(memory, owner, {"partner":other, "kinds":["observation","opinion"]}, today):
            if today - int(row.day) > int(sp.horizon): continue
            if row.prop.get("pred","") not in ["seen_together","says_trusts","says_distrusts"] or row.channel not in ["firsthand","told"]:continue
            if row.counterparty == other or row.subject == other:
                var caution:=40 if source_interest(memory,owner,int(row.id)) else 0
                result.append(_cand("investigate", owner, other, int(row.sig) * 10 + 30+caution, [int(row.id)]))
                break
        if int(e[1]) >= 560:
            for row: Dictionary in ConversationMemory.recall(memory, owner, {"kinds":["observation"]}, today):
                if row.channel == "firsthand" and row.counterparty != other and row.subject != other and today - int(row.day) <= 2:
                    result.append(_cand("share_information", owner, other, 0, [int(row.id)]))
                    break
    for s: Dictionary in _suspicions(memory, owner):
        if str(s.get("prop", {}).get("pred", "")) == "conflicting_claims" and sim.roster.has(str(s.prop.args[1])) and str(s.prop.args[1]) != owner:
            var weights: Array=s.prop.get("weights",[500,500])
            var ambiguity:=maxi(0,100-absi(int(weights[0])-int(weights[1]))/4)
            result.append(_cand("verify_claims", owner, str(s.prop.args[1]), ambiguity, s.support.duplicate()))
    # G1 closeout: base candidates that take a claim up with the person it is
    # about are the direct approach; style-shaped opportunities add the others.
    for candidate: Dictionary in result:
        if candidate.type == "investigate" and (candidate.recipient in appraisal.pressure_from or StrategyAppraisal.threat(appraisal, str(candidate.recipient)) > 0): candidate["approach"] = "direct"; candidate["about"] = str(candidate.recipient)
        elif candidate.type == "investigate" and not candidate.evidence.is_empty():
            var ev: Dictionary = memory._index.get(owner, {}).get("rows", {}).get(int(candidate.evidence[0]), {})
            var args: Array = ev.get("prop", {}).get("args", [])
            if str(ev.get("channel", "")) == "told" and args.size() >= 2 and str(args[1]) == owner and str(candidate.recipient) != str(args[0]): candidate["approach"] = "indirect"; candidate["about"] = str(args[0])
        elif candidate.type == "share_information":
            var tr: int = int(sim.social_state.owners[owner].edges[candidate.recipient].scores[1])
            if StrategyAppraisal.threat(appraisal, str(candidate.recipient)) > 0 and int(sp.ch.honest) < StrategyDecision.BOTH_SIDES_VETO: candidate["approach"] = "both_sides"
            elif tr < 650: candidate["approach"] = "open"
    result.append_array(StrategyDecision.opportunities(state, sim, owner, sp, appraisal, result))
    for candidate: Dictionary in result:
        var style: String=str(sim.gameplay_styles.get(owner,""))
        var u := StrategyDecision.utility(candidate, sp, appraisal, sim, owner, state)
        candidate.score+=int(u.delta)
        candidate["why"]=u.why
        var edge: Array=sim.social_state.owners[owner].edges[candidate.recipient].scores
        if candidate.type in ["investigate","verify_claims"]:
            candidate.score+=maxi(0,500-int(edge[1]))/3
            if today==1:candidate.score-=35;candidate.why.append(["day1_lone_sighting",-35]) # a sighting alone is weak strategic urgency
        elif candidate.type=="share_information":
            candidate.score+=maxi(0,int(edge[1])-500)
        elif candidate.type=="form_relationship":
            candidate.score+=maxi(0,int(edge[0])-500)/3
            candidate.score+=maxi(0,600-int(edge[3]))/8
            if style=="Competitive":
                for observed: Dictionary in sim.social_state.owners[owner].memories:
                    if observed.subject==candidate.recipient and int(observed.kind)<=4:
                        candidate.score+=25;candidate.why.append(["edge","contribution_seen",25])
                        var social: Array=candidate.get("social",[]).duplicate();if not int(observed.id) in social:social.append(int(observed.id))
                        candidate["social"]=social
                        break
        # G2a-1 follow-up: a resolved approach that left a reason to come back
        # adds a bounded, once-only salience the next day (reason follow_up).
        var due := _follow_up_due(state, owner, candidate, today)
        if due>0:candidate.score+=StrategyDecision.FOLLOW_UP;candidate.why.append(["follow_up",due,StrategyDecision.FOLLOW_UP])
    result.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.score > y.score or x.score == y.score and str(x.type) + x.recipient < str(y.type) + y.recipient)
    if not result.is_empty(): result[0]["appraisal"] = appraisal
    return result

## Input manifest (review M2): every memory row and edge the decision read,
## and a check that each row is the owner's own record.
static func manifest(state: Dictionary, sim: SeasonSimulation, owner: String, appraisal: Dictionary, evidence: Array, recipient: String, social: Array = []) -> Dictionary:
    var index: Dictionary = state.memory.get("_index", {}).get(owner, {}).get("rows", {})
    var rows: Array = []
    var seen := {}
    var owner_only := true
    for id: Variant in evidence:
        var r: Dictionary = index.get(int(id), {})
        if r.is_empty(): owner_only = false; continue
        rows.append([int(id), str(r.channel), str(r.get("source", "")), int(r.day)]); seen[int(id)] = true
    for r: Array in appraisal.get("inputs", []):
        if seen.has(int(r[0])): continue
        seen[int(r[0])] = true
        if not index.has(int(r[0])): owner_only = false
        rows.append(r)
    var edges := {}
    var own: Dictionary = sim.social_state.owners[owner].edges
    if own.has(recipient): edges[recipient] = [int(own[recipient].scores[0]), int(own[recipient].scores[1])]
    # G2a-1 (D-G2A2): the owner's own social-state memories (engine records of
    # what this owner saw or did) that created the opportunity. Each id must be
    # in this owner's social memory list; anything else marks owner_only false.
    var social_rows: Array = []
    var mine: Dictionary = {}
    for m: Dictionary in sim.social_state.owners[owner].memories: mine[int(m.id)] = m
    for id: Variant in social:
        if not mine.has(int(id)): owner_only = false; continue
        var m: Dictionary = mine[int(id)]
        social_rows.append([int(id), str(m.get("key", "")), str(m.subject), int(m.get("day", 0))])
    return {"rows":rows, "social":social_rows, "edges":edges, "anchor":StrategyProfile.anchor_hash(sim), "owner_only":owner_only}

## The newest resolved row for (type, recipient) whose follow-up is due today
## or earlier and that no later row for the same pair has used. Returns its id.
static func _follow_up_due(state: Dictionary, owner: String, cand: Dictionary, today: int) -> int:
    var found := 0
    for r: Dictionary in current(state, owner):
        if r.type != cand.type or r.recipient != cand.recipient: continue
        var f: Dictionary = r.get("follow_up", {})
        if r.status == "resolved" and not f.is_empty() and int(f.due) <= today and today - int(f.due) <= 1: found = int(r.id)
        elif found > 0 and int(r.id) > found: found = 0
    return found

## Reason trace entry for a newly created objective (Lab and tests; not saved).
static func _trace(trace: Array, state: Dictionary, sim: SeasonSimulation, row: Dictionary, cand: Dictionary, appraisal: Dictionary, ranked: Array, pool: Array) -> void:
    var why: Array = cand.get("why", []).duplicate(true)
    var sp := StrategyProfile.of(sim, str(row.owner))
    var missing := StrategyDecision.preferred_not_viable(sp, pool)
    if not missing.is_empty(): why.append(["preferred_not_viable", missing])
    trace.append({"day":sim.day(), "tick":sim.tick, "owner":row.owner, "id":int(row.id), "type":row.type, "recipient":row.recipient, "score":int(row.score),
        "evidence":row.evidence.duplicate(), "approach":str(cand.get("approach", "standard")), "why":why, "alternatives":ranked.map(func(c: Dictionary) -> String: return "%s:%s:%d" % [c.type, c.recipient, int(c.score)]),
        "hypothetical_target":appraisal.get("hypothetical_target", {}).duplicate(true), "under_pressure":bool(appraisal.get("under_pressure", false)),
        "plan":StrategyDecision.plan(sim, str(row.owner), row), "manifest":manifest(state, sim, str(row.owner), appraisal, row.evidence, str(row.recipient), cand.get("social", []))})
    if trace.size() > 512: trace.pop_front()

## The strongest situational reason behind a candidate, as a short code (why).
static func _why_code(cand: Dictionary) -> String:
    for w: Array in cand.get("why", []):
        if str(w[0]) in ["threat_related", "discredit_rival", "protects_ally", "inform_ally", "pressure_response", "follow_up"]: return str(w[0])
    var a := str(cand.get("approach", "standard"))
    return {"rivals_circle":"close_to_threat_circle", "useful_partner":"contribution_seen", "indirect":"claim_about_me", "direct":"claim_about_me", "both_sides":"discredit_rival", "open":"fresh_news"}.get(a, str(cand.type))

static func _suspicions(memory: Dictionary, owner: String) -> Array:
    return memory.get("beliefs", {}).get(owner, []).filter(func(b: Dictionary) -> bool: return b.prov == "suspicion")

static func _cand(type: String, owner: String, recipient: String, bonus: int, evidence: Array) -> Dictionary:
    return {"type":type, "owner":owner, "recipient":recipient, "score":int(TYPES[type].base) + bonus, "evidence":evidence}

## Self-evaluation at a semantic boundary (initiative boundary, after a close,
## first evaluation of a new day = dawn reconsideration). Returns the best live
## objective or {}. Never fabricates knowledge, meetings or outcomes.
static func evaluate(state: Dictionary, sim: SeasonSimulation, owner: String, trace: Array = []) -> Dictionary:
    var store := ensure(state)
    if not store.rows.has(owner): store.rows[owner] = []
    var today := sim.day()
    if int(store.seen_day.get(owner, 0)) < today:
        store.seen_day[owner] = today
        for row: Dictionary in open_rows(state, owner):
            if not sim.roster.has(str(row.recipient)) or sim.roster[row.recipient].status != "active": set_status(state, sim, row, "moot", "recipient_gone")
            elif today - int(row.created_day) > STALE_DAYS: set_status(state, sim, row, "abandoned", "stale")
    var ranked: Array=[]
    var keys: Dictionary={}
    var pool := candidates(state,sim,owner)
    var settled: Array = current(state,owner).filter(func(r: Dictionary)->bool:return r.status in ["resolved","abandoned"])
    var appraisal: Dictionary = pool[0].get("appraisal", {}) if not pool.is_empty() else {}
    for cand: Dictionary in pool:
        var key: String=str(cand.type)+":"+str(cand.recipient)
        if keys.has(key) or int(cand.score)<ConversationTuning.INITIATIVE_THRESHOLD:continue
        if settled.any(func(r: Dictionary)->bool:return r.type==cand.type and r.recipient==cand.recipient and r.evidence==cand.evidence and (not cand.evidence.is_empty() or int(r.created_day)==today)):continue
        keys[key]=true
        ranked.append(cand)
        if ranked.size()==MAX_OPEN:break
    # Reconsider priorities from current owned knowledge. A pending approach is
    # left intact until its exchange ends; an obsolete open plan is not sticky.
    for old: Dictionary in open_rows(state,owner):
        if old.status!="open":continue
        var matches: Array=ranked.filter(func(c: Dictionary)->bool:return c.type==old.type and c.recipient==old.recipient)
        if matches.is_empty():set_status(state,sim,old,"reconsidered","context_changed")
        elif old.has("approach") and str(old.approach)!=str(matches[0].get("approach","standard")):
            # G2a-1 response to change: a new way of acting replaces the plan.
            var changed:=old.duplicate(true)
            changed.approach=str(matches[0].get("approach","standard"));changed.about=str(matches[0].get("about",""));changed.why_code=_why_code(matches[0])
            changed.score=matches[0].score;changed.evidence=matches[0].evidence.duplicate();changed.updated_tick=sim.tick;changed.note="approach_changed"
            store.rows[owner].append(changed)
        elif old.score!=matches[0].score or old.evidence!=matches[0].evidence:
            var updated:=old.duplicate(true)
            updated.score=matches[0].score
            updated.evidence=matches[0].evidence.duplicate()
            updated.updated_tick=sim.tick
            updated.note="reweighted"
            store.rows[owner].append(updated)
    var live := open_rows(state, owner)
    for cand: Dictionary in ranked:
        if live.size() >= MAX_OPEN: break
        if live.any(func(r: Dictionary) -> bool: return r.type == cand.type and r.recipient == cand.recipient): continue
        store.seq = int(store.seq) + 1
        var row := {"id":int(store.seq), "owner":owner, "type":cand.type, "recipient":cand.recipient, "status":"open", "evidence":cand.evidence, "motive":TYPES[cand.type].motive,
            "agenda":TYPES[cand.type].agenda, "score":int(cand.score), "created_day":today, "updated_tick":sim.tick, "note":"",
            "approach":str(cand.get("approach", "standard")), "about":str(cand.get("about", "")), "why_code":_why_code(cand), "social":cand.get("social", []).duplicate(), "defer":0}
        store.rows[owner].append(row)
        live.append(row)
        _trace(trace, state, sim, row, cand, appraisal, ranked, pool)
    live.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.score) > int(y.score) or int(x.score) == int(y.score) and int(x.id) < int(y.id))
    return live[0] if not live.is_empty() else {}

## Intention for the existing initiative pipeline (validated by
## SocialInitiative.valid_intention). Status -> seeking.
static func intention(state: Dictionary, sim: SeasonSimulation, row: Dictionary) -> Dictionary:
    set_status(state, sim, row, "seeking")
    return {"m":str(row.motive), "to":str(row.recipient), "st":"seek", "ev":"obj:%d" % int(row.id), "s":"", "at":sim.tick, "n":0, "r":-1, "day":sim.day()}

static func pursuing_for(state: Dictionary, owner: String, recipient: String) -> Dictionary:
    for row: Dictionary in open_rows(state, owner):
        if row.recipient == recipient and row.status == "seeking": return row
    return {}

## Outcome after an exchange: resolved only when the agenda really completed.
static func after_close(state: Dictionary, sim: SeasonSimulation, owner: String, id: int, goals_done: bool) -> void:
    for row: Dictionary in open_rows(state, owner):
        if int(row.id) == id: set_status(state, sim, row, "resolved" if goals_done else "reconsidered", "exchange")

## Listener interpretation (contract §4): a new told claim that conflicts with
## an earlier one about the same speaker's stance becomes a suspicion with both
## ids as support. No liar is identified; no truth flag is stored.
const OPPOSITE := {"says_trusts":"says_distrusts", "says_distrusts":"says_trusts"}
## G2a-1: `horizon` (days, the owner's memory channel) limits which earlier
## records can still be recalled to notice a contradiction; -1 keeps the
## pre-G2a behavior for existing callers.
static func interpret(memory: Dictionary, owner: String, id: int, day: int, horizon := -1) -> int:
    ConversationMemory.ensure(memory)
    var row: Dictionary = memory._index.get(owner, {}).get("rows", {}).get(id, {})
    var pred := str(row.get("prop", {}).get("pred", ""))
    if row.is_empty() or not OPPOSITE.has(pred) or row.prop.get("args", []).size() < 2: return 0
    var who := str(row.prop.args[0])
    var about := str(row.prop.args[1])
    var rival := ConversationMemory.prop_key({"pred":OPPOSITE[pred], "args":[who, about]})
    var best: Dictionary={}
    var best_weight:=0
    for other: Dictionary in memory._index[owner].by_prop.get(rival, []):
        if int(other.id)==id or other.channel!="told":continue
        if horizon>=0 and day-int(other.day)>horizon:continue
        var weight:=effective_weight(memory,owner,other,day)
        if weight>best_weight:best=other;best_weight=weight
    if best.is_empty():return 0
    var current_weight:=effective_weight(memory,owner,row,day)
    return ConversationMemory.believe(memory,owner,{"subject":who,"prov":"suspicion","support":[int(best.id),id],"confidence":clampi(mini(current_weight,best_weight),50,600),"day":day,
        "prop":{"pred":"conflicting_claims","args":[about,who],"weights":[best_weight,current_weight],"favored_record":id if current_weight>best_weight else int(best.id),"interpretation":"possible_changed_opinion" if int(best.day)<int(row.day) else "unresolved_conflict"}})

static func claim_weight(row: Dictionary, day: int) -> int:
    var confidence:=clampi(int(row.get("confidence",500)),0,1000)
    var age:=maxi(0,day-int(row.day))
    var provenance:=1000 if row.channel=="firsthand" else 750 if row.get("prov","")=="rumor" else 900
    var hops:=maxi(1,row.get("chain",[]).size())
    return clampi(confidence*provenance/(1000+age*100+(hops-1)*150)+int(row.sig)*10,0,1000)

## Relevance is an exact proposition/subject match above, not a claim about
## hidden intentions. A listener can cautiously discount a report only when
## their own earlier record provides a reason to suspect a source's interest.
static func source_interest(memory: Dictionary, owner: String, id: int) -> bool:
    return memory.get("beliefs",{}).get(owner,[]).any(func(b: Dictionary)->bool:return b.prop.get("pred","")=="possible_sharer_interest" and id in b.support)

static func effective_weight(memory: Dictionary, owner: String, row: Dictionary, day: int) -> int:
    return maxi(0,claim_weight(row,day)-(100 if source_interest(memory,owner,int(row.id)) else 0))

static func assess_source(memory: Dictionary, owner: String, id: int, day: int) -> void:
    ConversationMemory.ensure(memory)
    var row: Dictionary=memory._index.get(owner,{}).get("rows",{}).get(id,{})
    if row.is_empty() or row.channel!="told" or row.source.is_empty() or row.subject.is_empty():return
    for prior: Dictionary in memory._index[owner].by_counterparty.get(row.source,[]):
        if int(prior.id)==id or int(prior.day)>day:continue
        if prior.source==row.source and prior.prop.get("pred","")=="says_distrusts" and row.subject in prior.prop.get("args",[]):
            ConversationMemory.believe(memory,owner,{"subject":row.source,"prov":"interpretation","support":[id,int(prior.id)],"confidence":300,"day":day,"prop":{"pred":"possible_sharer_interest","args":[row.source,row.subject],"hypothesis":"possible_rivalry_or_concern"}})
            return
