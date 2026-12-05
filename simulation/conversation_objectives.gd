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
    "investigate":{"motive":"bond", "agenda":"verify_observation", "base":380},
    "verify_claims":{"motive":"bond", "agenda":"verify_observation", "base":380},
    "share_information":{"motive":"share_news", "agenda":"check_in", "base":380},
}
## Verbatim catalog style strings (directive §4); tendencies, not scripts.
const STYLE_BIAS := {"Power Player":{"info":3, "risk":3}, "Social Genius":{"social":4}, "Shadow Strategist":{"info":4, "guard":3},
    "Competitive":{"risk":2}, "Wildcard":{"risk":4}, "Lethal Charmer":{"social":3, "guard":2, "candor":-3}}

static func initial() -> Dictionary: return {"seq":0, "rows":{}, "seen_day":{}}

static func ensure(state: Dictionary) -> Dictionary:
    if not state.has("objectives"): state["objectives"] = initial()
    return state.objectives

## Bounded tendencies from catalog style + the 27 attributes (never key names).
static func profile(sim: SeasonSimulation, id: String) -> Dictionary:
    var at: Dictionary = sim.roster[id].get("attributes", {})
    var a := func(k: String) -> int: return clampi(int(at.get(k, 5)), 1, 10)
    var p := {"info":a.call("interrogation") + a.call("awareness") + a.call("paratend") - 15, "social":a.call("connections") + a.call("likeability") + a.call("alliances") - 15,
        "candor":a.call("honesty") * 2 - a.call("deception") - a.call("paratend") / 2 - 7, "guard":a.call("paratend") + a.call("deception") - a.call("connections") - 5,
        "risk":a.call("risk") + a.call("bigmove") - a.call("paratend") - 5}
    var bias: Dictionary = STYLE_BIAS.get(str(sim.roster[id].get("style", "")), {})
    for k: String in bias: p[k] = int(p[k]) + int(bias[k])
    return p

static func rows(state: Dictionary, owner: String) -> Array: return ensure(state).rows.get(owner, [])

## Latest row per objective id.
static func current(state: Dictionary, owner: String) -> Array:
    var latest := {}
    for row: Dictionary in rows(state, owner): latest[int(row.id)] = row
    var ids := latest.keys()
    ids.sort()
    return ids.map(func(i: int) -> Dictionary: return latest[i])

static func open_rows(state: Dictionary, owner: String) -> Array:
    return current(state, owner).filter(func(r: Dictionary) -> bool: return r.status in LIVE)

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
    var p := profile(sim, owner)
    var today := sim.day()
    var result: Array = []
    for c: Dictionary in SocialInitiative.pool(sim, owner):
        var other: String = c.id
        var e: Array = sim.social_state.owners[owner].edges[other].scores
        if int(e[3]) < ConversationTuning.ACQUAINTED_FAMILIARITY:
            result.append(_cand("learn_unfamiliar", owner, other, int(p.social) * 10 + int(p.info) * 4, []))
        elif int(e[1]) >= 420 and int(e[1]) <= 600:
            result.append(_cand("learn_trust", owner, other, int(p.info) * 10 - int(p.guard) * 3, []))
        if int(e[0]) >= 500:
            result.append(_cand("form_relationship", owner, other, int(p.social) * 12 - int(p.guard) * 5, []))
        # Evidence-driven objectives (owned recall only; guaranteed lane first).
        for row: Dictionary in ConversationMemory.recall(memory, owner, {"partner":other, "kinds":["observation"]}, today):
            if today - int(row.day) > 5: continue
            if row.counterparty == other or row.subject == other:
                result.append(_cand("investigate", owner, other, int(p.info) * 12 + int(row.sig) * 10 + 30, [int(row.id)]))
                break
        if int(e[1]) >= 560:
            for row: Dictionary in ConversationMemory.recall(memory, owner, {"kinds":["observation"]}, today):
                if row.channel == "firsthand" and row.counterparty != other and row.subject != other and today - int(row.day) <= 2:
                    result.append(_cand("share_information", owner, other, int(p.social) * 8 + int(p.candor) * 6, [int(row.id)]))
                    break
    for s: Dictionary in _suspicions(memory, owner):
        if str(s.get("prop", {}).get("pred", "")) == "conflicting_claims" and sim.roster.has(str(s.prop.args[1])) and str(s.prop.args[1]) != owner:
            result.append(_cand("verify_claims", owner, str(s.prop.args[1]), int(p.info) * 15, s.support.duplicate()))
    result.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.score > y.score or x.score == y.score and str(x.type) + x.recipient < str(y.type) + y.recipient)
    return result

static func _suspicions(memory: Dictionary, owner: String) -> Array:
    return memory.get("beliefs", {}).get(owner, []).filter(func(b: Dictionary) -> bool: return b.prov == "suspicion")

static func _cand(type: String, owner: String, recipient: String, bonus: int, evidence: Array) -> Dictionary:
    return {"type":type, "owner":owner, "recipient":recipient, "score":int(TYPES[type].base) + bonus, "evidence":evidence}

## Self-evaluation at a semantic boundary (initiative boundary, after a close,
## first evaluation of a new day = dawn reconsideration). Returns the best live
## objective or {}. Never fabricates knowledge, meetings or outcomes.
static func evaluate(state: Dictionary, sim: SeasonSimulation, owner: String) -> Dictionary:
    var store := ensure(state)
    if not store.rows.has(owner): store.rows[owner] = []
    var today := sim.day()
    if int(store.seen_day.get(owner, 0)) < today:
        store.seen_day[owner] = today
        for row: Dictionary in open_rows(state, owner):
            if not sim.roster.has(str(row.recipient)) or sim.roster[row.recipient].status != "active": set_status(state, sim, row, "moot", "recipient_gone")
            elif today - int(row.created_day) > STALE_DAYS: set_status(state, sim, row, "abandoned", "stale")
    var live := open_rows(state, owner)
    for cand: Dictionary in candidates(state, sim, owner):
        if live.size() >= MAX_OPEN: break
        if live.any(func(r: Dictionary) -> bool: return r.type == cand.type and r.recipient == cand.recipient): continue
        if current(state, owner).any(func(r: Dictionary) -> bool: return r.type == cand.type and r.recipient == cand.recipient and r.status in ["resolved", "abandoned"] and r.evidence == cand.evidence): continue
        if int(cand.score) < ConversationTuning.INITIATIVE_THRESHOLD: continue
        store.seq = int(store.seq) + 1
        var row := {"id":int(store.seq), "owner":owner, "type":cand.type, "recipient":cand.recipient, "status":"open", "evidence":cand.evidence, "motive":TYPES[cand.type].motive,
            "agenda":TYPES[cand.type].agenda, "score":int(cand.score), "created_day":today, "updated_tick":sim.tick, "note":""}
        store.rows[owner].append(row)
        live.append(row)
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
static func interpret(memory: Dictionary, owner: String, id: int, day: int) -> int:
    ConversationMemory.ensure(memory)
    var row: Dictionary = memory._index.get(owner, {}).get("rows", {}).get(id, {})
    var pred := str(row.get("prop", {}).get("pred", ""))
    if row.is_empty() or not OPPOSITE.has(pred) or row.prop.get("args", []).size() < 2: return 0
    var who := str(row.prop.args[0])
    var about := str(row.prop.args[1])
    var rival := ConversationMemory.prop_key({"pred":OPPOSITE[pred], "args":[who, about]})
    for other: Dictionary in memory._index[owner].by_prop.get(rival, []):
        if int(other.id) != id and other.channel == "told":
            return ConversationMemory.believe(memory, owner, {"subject":who, "prov":"suspicion", "support":[int(other.id), id], "confidence":400, "day":day,
                "prop":{"pred":"conflicting_claims", "args":[about, who]}})
    return 0
