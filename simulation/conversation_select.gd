class_name ConversationSelect
extends RefCounted
## Phase 5E.1 M2 five-layer selection (contract §1): possible -> appropriate
## (P1-P9) -> NPC wants (agenda) -> prominent (ranked primary, 3-5) ->
## accessible (non-empty categories). Static, deterministic, no RNG draws
## (ties use the keyed SocialExchange.roll). Builds only from owner-legitimate
## state: the player's own memories, met-state and public roster facts.

const PRIMARY_MIN := 3
const PRIMARY_MAX := 5
const PER_CATEGORY := 2
const EVIDENCE := {
    "water":["brought water back", "bringing water back"],
    "delivery":["carried supplies back", "carrying supplies back"],
    "fire":["helped with the fire", "helping with the fire"],
    "work":["worked on camp supplies", "working on camp supplies"],
    "":["pulled their weight around camp", "pulling their weight around camp"],
}

## Same tribe, active, not the speaker or listener. Identity is public tribe knowledge; factual statements still need evidence.
static func eligible_subjects(slice: ConversationSlice, owner: String, listener: String) -> Array:
    var sim := slice.sim
    var result: Array = []
    for id: String in sim.roster:
        if id == owner or id == listener or sim.roster[id].tribe != sim.roster[owner].tribe or sim.roster[id].status != "active": continue
        result.append(id)
    return result

## The owner's own witnessed-work memories of `subject` (kind <= 4), oldest first.
static func evidence(slice: ConversationSlice, owner: String, subject: String) -> Array:
    var rows: Array = []
    for memory: Dictionary in slice.sim.social_state.owners[owner].memories:
        if memory.subject == subject and int(memory.kind) <= 4:
            var prefix := str(memory.get("key", "")).get_slice(":", 0)
            if prefix not in EVIDENCE or prefix.is_empty(): continue
            var phrase: Array = EVIDENCE[prefix]
            rows.append({"id":int(memory.id), "key":str(memory.key), "past":phrase[0], "ing":phrase[1]})
    return rows

static func build(slice: ConversationSlice) -> Dictionary:
    var live: Dictionary = slice.state.live
    if live.is_empty(): return {}
    var player: String = live.player
    var npc: String = live.npc
    var expectation := slice.open_expectation()
    var met := ConversationMemory.met_state(slice.state.memory, slice.sim, player, npc)
    var candidates: Array = []
    if not expectation.is_empty():
        for row: Dictionary in ConversationMoves.RESPONSES.get(str(expectation.kind), []):
            if not slice.private_enough() and row.key in ["answer_trust","trust_listener","give_reason","strategy_preference","answer_distrust","like_not_trust","trust_changing","bluff_trust"]: continue
            if ConversationMemory.asked(slice.state.memory, player, npc, "resp:" + str(row.key)) and row.act == "ask": continue
            candidates.append_array(_expand(slice, row, str(row.key), "", expectation))
    for key: String in ConversationMoves.ROWS:
        if candidates.any(func(o: Dictionary)->bool:return o.move==key and o.response):continue
        var row: Dictionary = ConversationMoves.ROWS[key]
        if not _appropriate(slice, key, row, met): continue
        candidates.append_array(_expand(slice, row, key, str(row.category), {}))
    # P3 within the exchange: a keyed option (move+subject) is said once, and a
    # subject already explained with a reason is not re-raised as an observation.
    candidates = candidates.filter(func(o: Dictionary) -> bool: return (o.response or not slice.state.live.used.has("key:" + str(o.key))) \
        and not (o.move == "share_observation" and slice.state.live.used.has("reason:" + str(o.subject))))
    candidates=candidates.filter(func(o: Dictionary)->bool:
        return o.response or not ConversationMemory.settled(slice.state.memory,player,npc,str(o.move)+":"+str(o.subject),signature(slice,str(o.move),str(o.subject))))
    for option: Dictionary in candidates: option["score"] = _score(slice, option, expectation)
    candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score or a.score == b.score and a.tie < b.tie)
    var primary: Array = []
    var per := {}
    for option: Dictionary in candidates:
        if primary.size() >= PRIMARY_MAX: break
        if option.get("never_primary", false): continue
        if not option.response and int(per.get(option.category, 0)) >= PER_CATEGORY: continue
        if not option.response and not expectation.is_empty() and primary.size() >= PRIMARY_MIN: continue
        primary.append(option)
        per[option.category] = int(per.get(option.category, 0)) + 1
    var categories: Array = []
    for cat: Dictionary in ConversationMoves.CATEGORIES:
        var groups := {}
        var order: Array = []
        for option: Dictionary in candidates:
            if option.response or option.category != cat.id or primary.has(option): continue
            if not groups.has(option.move):
                groups[option.move] = {"id":option.move, "label":str(option.group_label), "count":0, "options":[]}
                order.append(option.move)
            groups[option.move].count += 1
            groups[option.move].options.append(_public(option))
        if order.is_empty(): continue
        var list: Array = order.map(func(id: String) -> Dictionary: return groups[id])
        var total := 0
        for g: Dictionary in list: total += int(g.count)
        categories.append({"id":cat.id, "label":cat.label, "count":total, "groups":list})
    # M4 semantic coverage: every legitimate answer stays reachable. Answers
    # beyond the 3-5 primary slots are grouped under one "Other answers" entry.
    var extra: Array = candidates.filter(func(o: Dictionary) -> bool: return o.response and not primary.has(o))
    if not extra.is_empty():
        categories.push_front({"id":"answers", "label":"Other answers", "count":extra.size(),
            "groups":extra.map(func(o: Dictionary) -> Dictionary: return {"id":o.move, "label":str(o.get("group_label", o.label)), "count":1, "options":[_public(o)]})})
    var free: Array = []
    for row: Dictionary in ConversationMoves.FREE:
        free.append({"key":row.key, "label":str(row.labels[0]), "move":row.key, "subject":"", "category":"free", "why":["free"]})
    if primary.is_empty(): primary.assign(free)
    var last: Dictionary = live.history.back() if not live.history.is_empty() else {}
    return {"speaker":str(last.get("speaker", npc)), "line":last.duplicate(), "met_state":met,
        "expectation":{} if expectation.is_empty() else {"id":int(expectation.id), "kind":str(expectation.kind), "from":str(expectation.from), "text":str(expectation.text)},
        "primary":primary.map(func(o: Dictionary) -> Dictionary: return _public(o)), "categories":categories, "free":free,
        "pending":slice.pending.duplicate(true), "history":live.history.duplicate(true)}

static func _public(option: Dictionary) -> Dictionary:
    var result := {"key":option.key, "label":option.label, "move":option.move, "subject":option.subject, "category":option.category, "why":option.why.duplicate()}
    if option.has("picker"): result["picker"] = option.picker.duplicate(true)
    if option.has("evidence"): result["evidence"] = option.evidence
    if option.has("evidence_key"): result["evidence_key"] = option.evidence_key
    result["direct"] = bool(option.get("response",false))
    return result

## P1 met gate, P3 settled, P4 privacy, P5 condition, P6 phase (Day 1 open),
## P7 owned knowledge, P8 not repeated within this conversation.
static func _appropriate(slice: ConversationSlice, key: String, row: Dictionary, met: String) -> bool:
    var live: Dictionary = slice.state.live
    var sim := slice.sim
    if key == "introduce_self" and met != "unmet": return false
    if key=="ask_source" and live.get("evidence",[]).is_empty():return false
    if row.get("once", false) and ConversationMemory.asked(slice.state.memory, live.player, live.npc, key): return false
    if key == "get_to_know" and not slice.own_record("disclosure_personal", "told").is_empty(): return false
    if key == "ask_settling_in" and ConversationMemory.asked(slice.state.memory, live.player, live.npc, "ask_settling_in"): return false
    if live.used.has(key) and row.subject_kind in ["none", "listener", "event"]: return false
    if int(row.sensitivity) >= 2 and not slice.private_enough(): return false

    var condition: Dictionary = sim.conditions[live.player]
    if (int(condition.energy) < 25 * LivingCampRules.SCALE or int(condition.hydration) < 25 * LivingCampRules.SCALE) and row.category != "camp": return false
    if row.has("needs_record") and slice.own_record(str(row.needs_record)).is_empty(): return false
    if row.has("needs_record") and live.agenda.goals.any(func(g: Dictionary) -> bool: return g.id == "callback" and g.done) and live.history.any(func(h: Dictionary) -> bool: return h.move in ["callback_disclosure", "recall_prior_meeting"]): return false
    return true

## One option per move; a subject move carries its bound/best subject and a
## picker so only missing information is ever asked for.
static func _expand(slice: ConversationSlice, row: Dictionary, key: String, category: String, expectation: Dictionary) -> Array:
    var live: Dictionary = slice.state.live
    var response := not expectation.is_empty()
    var base := {"move":key, "category":category if not response else "response", "response":response, "act":str(row.act), "tone":str(row.get("tone", "")),
        "weight":int(row.get("weight", 300)), "never_primary":bool(row.get("never_primary", false)), "intimate":bool(row.get("intimate", false)), "why":[], "subject":""}
    var labels: Array = row.labels
    var slots := {"player":slice.name_of(live.player)}
    match str(row.subject_kind):
        "third":
            var subjects := eligible_subjects(slice, live.player, live.npc)
            if not response:
                subjects=subjects.filter(func(id: String)->bool:return not ConversationMemory.settled(slice.state.memory,live.player,live.npc,key+":"+id,signature(slice,key,id)))
            if subjects.is_empty(): return []
            var bound: String = str(live.topic.get("subject", ""))
            var pick := bound if subjects.has(bound) else ""
            var option := base.duplicate(true)
            option.subject = pick
            slots["subject"] = slice.name_of(pick) if not pick.is_empty() else "someone"
            option.why.append("bound_subject" if not bound.is_empty() and pick == bound else "choose_subject")
            option["picker"] = {"kind":"third", "refs":subjects.map(func(id: String) -> Dictionary: return {"ref":id, "label":slice.name_of(id), "met":ConversationMemory.met_state(slice.state.memory, slice.sim, live.player, id)})}
            return [_finish_option(slice, option, labels, slots, key)]
        "memory":
            var subject: String = str(live.topic.get("subject", ""))
            var subjects: Array = [subject] if response else eligible_subjects(slice, live.player, live.npc)
            var out: Array = []
            for id: String in subjects:
                var rows := evidence(slice, live.player, id)
                if rows.is_empty(): continue
                var option := base.duplicate(true)
                option.subject = id
                option["evidence"] = int(rows[0].id)
                option["evidence_key"] = str(rows[0].key)
                slots["subject"] = slice.name_of(id)
                slots["evidence"] = rows[0].past if response else rows[0].ing
                option.why.append("owned_memory")
                out.append(_finish_option(slice, option, labels, slots, key + ":" + id))
            return out
        "event":
            var record := slice.own_record(str(row.get("needs_record", "")))
            if record.is_empty(): return []
            slots["when"] = ConversationSliceLines.when_phrase(int(record.day), slice.sim.day())
            var option := base.duplicate(true)
            option.why.append("memory_callback")
            option["record"] = int(record.id)
            return [_finish_option(slice, option, labels, slots, key)]
    return [_finish_option(slice, base.duplicate(true), labels, slots, key)]

static func _finish_option(slice: ConversationSlice, option: Dictionary, labels: Array, slots: Dictionary, key: String) -> Dictionary:
    var live: Dictionary = slice.state.live
    var roll := SocialExchange.roll(str(slice.sim.rng.seed), "%s:%s:%d:label:%s" % [live.player, live.npc, int(live.id), key])
    option.label = ConversationSliceLines.render(str(labels[roll % labels.size()]), slots)
    option["group_label"] = ConversationSliceLines.render(str(labels[0]), slots)
    option.key = key
    option["tie"] = roll
    return option

static func _best_subject(slice: ConversationSlice, subjects: Array) -> String:
    var live: Dictionary = slice.state.live
    var best := ""
    var best_score := -1
    for id: String in subjects:
        var score := int(slice.sim.social_state.owners[live.player].edges[id].scores[1]) * 4 + evidence(slice, live.player, id).size() * 500
        if score > best_score or score == best_score and id < best:
            best = id
            best_score = score
    return best

## Contract §1.2 integer terms: E A C M F Q R P (S not used in the slice).
static func _score(slice: ConversationSlice, option: Dictionary, expectation: Dictionary) -> int:
    var live: Dictionary = slice.state.live
    var score := int(option.weight)
    if slice.state.live.met_at_open == "unmet":
        if not option.response and option.category not in ["connect","camp"]: option.never_primary=true
        if option.category in ["connect","camp"]: score += 350
        elif not option.response: score -= 400
    if option.response:
        return 1000 + 100 - ConversationMoves.RESPONSES[str(expectation.kind)].map(func(r: Dictionary) -> String: return r.key).find(option.move) * 10
    var row: Dictionary = ConversationMoves.ROWS.get(option.move, {})
    if str(live.agenda.get("id", "")) in row.get("agenda_fit", []): score += 300; option.why.append("agenda")
    if not str(option.subject).is_empty() and option.subject == str(live.topic.get("subject", "")): score += 250; option.why.append("topic")
    if option.why.has("memory_callback"): score += 200
    if option.move == "check_in" and (int(slice.sim.conditions[live.npc].energy)<50*LivingCampRules.SCALE or int(slice.sim.conditions[live.npc].hydration)<50*LivingCampRules.SCALE): score += 180
    if option.category == "camp" and not slice.sim._public_needs(live.player).is_empty(): score += 50
    var band := slice.band()
    if option.intimate: score += 150 if band in ["close", "friendly"] else -200
    if option.act == "ask": score -= 150 * int(live.player_ask_run)
    for previous: Array in slice.state.shown.get(live.player + "|" + live.npc, []):
        if previous.has(option.move): score -= 300; option.why.append("recently_shown"); break
    var style := slice.npc_style()
    if option.move == "joke": score += 100 if style == "playful" else -100 if style == "reserved" else 0
    if option.move == "get_to_know" and style == "warm": score += 100
    return score

## An answer stays settled until there is a meaningful speaker-owned reason:
## a new day/condition, changed public camp needs or new owned evidence. Tiny
## relationship increments from the same conversation do not reopen questions.
static func signature(slice: ConversationSlice, move: String, subject: String) -> String:
    var live: Dictionary=slice.state.live
    var data: Array=[move,subject]
    if move in ["share_observation","give_reason"]:
        data.append(evidence(slice,live.player,subject).map(func(e: Dictionary)->String:return e.key))
    else:
        data.append(slice.sim.day())
        if move=="check_in":data.append(slice.sim._condition_word(live.npc))
        if move in ["ask_camp","offer_help"]:data.append(slice.sim._public_needs(live.player))
        if not subject.is_empty():data.append(evidence(slice,live.player,subject).map(func(e: Dictionary)->String:return e.key))
    return JSON.stringify(data).sha256_text()
