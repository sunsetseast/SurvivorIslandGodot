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
    "water":["hauled water for the whole camp", "hauling water for the whole camp"],
    "delivery":["carried supplies back without being asked", "carrying supplies back without being asked"],
    "fire":["kept the fire going all night", "keeping the fire going"],
    "shelter":["worked on the shelter all morning", "working on the shelter"],
    "":["pulled their weight around camp", "pulling their weight around camp"],
}

## Same tribe, active, not the speaker, not the listener, and met by the
## owner or evidenced by an owned memory (P2, P9). Names alone never count.
static func eligible_subjects(slice: ConversationSlice, owner: String, listener: String) -> Array:
    var sim := slice.sim
    var result: Array = []
    for id: String in sim.roster:
        if id == owner or id == listener or sim.roster[id].tribe != sim.roster[owner].tribe or sim.roster[id].status != "active": continue
        if ConversationMemory.met_state(slice.state.memory, sim, owner, id) != "unmet" or not evidence(slice, owner, id).is_empty(): result.append(id)
    return result

## The owner's own witnessed-work memories of `subject` (kind <= 4), oldest first.
static func evidence(slice: ConversationSlice, owner: String, subject: String) -> Array:
    var rows: Array = []
    for memory: Dictionary in slice.sim.social_state.owners[owner].memories:
        if memory.subject == subject and int(memory.kind) <= 4:
            var prefix := str(memory.get("key", "")).get_slice(":", 0)
            var phrase: Array = EVIDENCE.get(prefix, EVIDENCE[""])
            rows.append({"id":int(memory.id), "past":phrase[0], "ing":phrase[1]})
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
            if ConversationMemory.asked(slice.state.memory, player, npc, "resp:" + str(row.key)) and row.act == "ask": continue
            candidates.append_array(_expand(slice, row, str(row.key), "", expectation))
    for key: String in ConversationMoves.ROWS:
        var row: Dictionary = ConversationMoves.ROWS[key]
        if not _appropriate(slice, key, row, met): continue
        candidates.append_array(_expand(slice, row, key, str(row.category), {}))
    # P3 within the exchange: a keyed option (move+subject) is said once, and a
    # subject already explained with a reason is not re-raised as an observation.
    candidates = candidates.filter(func(o: Dictionary) -> bool: return not slice.state.live.used.has("key:" + str(o.key)) \
        and not (o.move == "share_observation" and slice.state.live.used.has("reason:" + str(o.subject))))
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
    var free: Array = []
    for row: Dictionary in ConversationMoves.FREE:
        free.append({"key":row.key, "label":str(row.labels[0]), "move":row.key, "subject":"", "category":"free", "why":["free"]})
    var last: Dictionary = live.history.back() if not live.history.is_empty() else {}
    return {"speaker":str(last.get("speaker", npc)), "line":last.duplicate(), "met_state":met,
        "expectation":{} if expectation.is_empty() else {"id":int(expectation.id), "kind":str(expectation.kind), "from":str(expectation.from), "text":str(expectation.text)},
        "primary":primary.map(func(o: Dictionary) -> Dictionary: return _public(o)), "categories":categories, "free":free,
        "pending":slice.pending.duplicate(true), "history":live.history.duplicate(true)}

static func _public(option: Dictionary) -> Dictionary:
    var result := {"key":option.key, "label":option.label, "move":option.move, "subject":option.subject, "category":option.category, "why":option.why.duplicate()}
    if option.has("picker"): result["picker"] = option.picker.duplicate(true)
    return result

## P1 met gate, P3 settled, P4 privacy, P5 condition, P6 phase (Day 1 open),
## P7 owned knowledge, P8 not repeated within this conversation.
static func _appropriate(slice: ConversationSlice, key: String, row: Dictionary, met: String) -> bool:
    var live: Dictionary = slice.state.live
    var sim := slice.sim
    if ConversationMoves.met_rank(met) < ConversationMoves.met_rank(row.min_met) or ConversationMoves.met_rank(met) > ConversationMoves.met_rank(row.max_met): return false
    if row.get("once", false) and ConversationMemory.asked(slice.state.memory, live.player, live.npc, key): return false
    if live.used.has(key) and row.subject_kind in ["none", "listener", "event"]: return false
    if int(row.sensitivity) >= 2 and live.privacy != "aside" and not sim._audience(live.player, live.npc).is_empty(): return false
    if str(row.get("privacy", "")) == "aside" and live.privacy != "aside" and not sim._audience(live.player, live.npc).is_empty(): return false
    var condition: Dictionary = sim.conditions[live.player]
    if (int(condition.energy) < 25 * LivingCampRules.SCALE or int(condition.hydration) < 25 * LivingCampRules.SCALE) and row.category != "camp": return false
    if row.has("needs_record") and slice.record_for(str(row.needs_record)).is_empty(): return false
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
            if subjects.is_empty(): return []
            var bound: String = str(live.topic.get("subject", ""))
            var pick := bound if subjects.has(bound) else _best_subject(slice, subjects)
            var option := base.duplicate(true)
            option.subject = pick
            slots["subject"] = slice.name_of(pick)
            option.why.append("bound_subject" if pick == bound else "best_known")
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
                slots["subject"] = slice.name_of(id)
                slots["evidence"] = rows[0].past if response else rows[0].ing
                option.why.append("owned_memory")
                out.append(_finish_option(slice, option, labels, slots, key + ":" + id))
            return out
        "event":
            var record := slice.record_for(str(row.get("needs_record", "")))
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
    if option.response:
        return 1000 + 100 - ConversationMoves.RESPONSES[str(expectation.kind)].map(func(r: Dictionary) -> String: return r.key).find(option.move) * 10
    var row: Dictionary = ConversationMoves.ROWS.get(option.move, {})
    if str(live.agenda.get("id", "")) in row.get("agenda_fit", []): score += 300; option.why.append("agenda")
    if not str(option.subject).is_empty() and option.subject == str(live.topic.get("subject", "")): score += 250; option.why.append("topic")
    if option.why.has("memory_callback"): score += 200
    var band := slice.band()
    if option.intimate: score += 150 if band in ["close", "friendly"] else -200
    if option.act == "ask": score -= 150 * int(live.player_ask_run)
    for previous: Array in slice.state.shown.get(live.player + "|" + live.npc, []):
        if previous.has(option.move): score -= 300; option.why.append("recently_shown"); break
    var style := slice.npc_style()
    if option.move == "joke": score += 100 if style == "playful" else -100 if style == "reserved" else 0
    if option.move == "get_to_know" and style == "warm": score += 100
    return score
