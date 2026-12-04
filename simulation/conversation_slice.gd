class_name ConversationSlice
extends RefCounted
## Phase 5E.1 M2 adaptive conversation slice (experimental ruleset 10).
## Runs on a real SeasonSimulation: the engine opens and closes the exchange
## (talk.begin / talk.answer / talk.end, presence, walk-away attribution) and
## owns relationships (SocialState via _remember) and claims (_claim); the
## slice owns selection, expectations, agenda, wording, uncapped history and
## the significant-memory ledger. Its state is separate from the v9 snapshot,
## so v8 play, v9 saves and the M1 Laboratory baseline are untouched.

const SLICE_RULESET := 10
const FORMAT := 1

var sim: SeasonSimulation
var state: Dictionary = {}
var pending: Dictionary = {"need":null}
var gaps: Array = []
## Every line in order across exchanges (presentation/Lab capture; not saved).
var line_log: Array = []

func _init(sim_value: SeasonSimulation, saved: Dictionary = {}) -> void:
    sim = sim_value
    state = saved.duplicate(true) if not saved.is_empty() else {"format":FORMAT, "ruleset":SLICE_RULESET, "seq":0, "memory":ConversationMemory.initial(), "shown":{}, "live":{}, "archive":[]}

## Plain-data state for the v10 pathway only (never written into a v9 slot).
func to_dict() -> Dictionary:
    return state.duplicate(true)

func player() -> String:
    return sim.contestant_for(sim.player_id)

func name_of(id: String) -> String:
    return str(sim.roster[id].name) if sim.roster.has(id) else id

func active() -> bool:
    return not state.live.is_empty()

## Opens the slice on an exchange the engine has already opened.
## initiator: "player" (talk.begin) or "npc" (accepted approach, with motive).
func open(npc: String, initiator: String, motive := "", privacy := "open") -> bool:
    var me := player()
    if sim.camps[sim.roster[me].location].conversations.get(me) != npc: return false
    state.seq = int(state.seq) + 1
    var met := ConversationMemory.met_state(state.memory, sim, me, npc)
    # The agenda is the NPC's: its own met-state with the player decides it.
    var npc_met := ConversationMemory.met_state(state.memory, sim, npc, me)
    var agenda := ConversationFlow.agenda_for(motive, npc_met, not ConversationSelect.eligible_subjects(self, me, npc).is_empty())
    state.live = {"id":int(state.seq), "player":me, "npc":npc, "initiator":initiator, "motive":motive, "privacy":privacy, "met_at_open":met,
        "agenda":{"id":agenda, "goals":ConversationFlow.AGENDAS[agenda].map(func(g: String) -> Dictionary: return {"id":g, "done":false}), "started_tick":sim.tick},
        "expectations":[], "topic":{}, "history":[], "beats":0, "npc_ask_run":0, "player_ask_run":0, "discomfort":0, "new_info":0, "closing":false,
        "used":{}, "shown_keys":{}, "opened_tick":sim.tick, "opened_day":sim.day()}
    pending = {"need":null}
    var live: Dictionary = state.live
    if agenda == "probe_trust_map":
        say("open_trust", {}, "ask_trust")
        expect("trust_who", "")
        ConversationFlow.mark(live, "ask_trust")
    else:
        var intro := record_for("intro")
        var disclosure := record_for("disclosure_personal")
        if not disclosure.is_empty() and int(disclosure.day) < sim.day() or not disclosure.is_empty() and agenda == "check_in" and _prior_exchanges() > 0:
            say("callback_disclosure", {"when":ConversationSliceLines.when_phrase(int(disclosure.day), sim.day())}, "callback")
            remember(npc, "callback_used", me, 2, {"pred":"recalled", "args":[int(disclosure.id)]})
            ConversationFlow.mark(live, "callback")
        elif not intro.is_empty():
            say("recall_prior_meeting", {"when":_when_where(intro)}, "callback")
            remember(npc, "callback_used", me, 2, {"pred":"recalled", "args":[int(intro.id)]})
            ConversationFlow.mark(live, "callback")
        elif met == "unmet":
            say("greet_unmet", {}, "greet")
        else:
            say("open_check_in" if initiator == "npc" else "greet_known", {}, "greet")
    return true

## The current selection payload (contract §1.3). Empty when no exchange.
func selection() -> Dictionary:
    if state.live.is_empty(): return {}
    var payload := ConversationSelect.build(self)
    if payload.primary.is_empty() and payload.free.is_empty(): _gap("no_options")
    return payload

## One player move by option key (from selection primary/categories/free),
## with an optional subject (picker). Returns {ok, reason, closed?, pending?}.
func choose(key: String, subject := "") -> Dictionary:
    if state.live.is_empty(): return {"ok":false, "reason":"no_conversation"}
    var live: Dictionary = state.live
    var camp: CampSimulation = sim.camps[sim.roster[live.player].location]
    if camp.conversations.get(live.player) != live.npc:
        return _finish_close("departure", "engine_closed")
    if not sim._direct_presence(live.player, live.npc):
        var by := sim._separation_by(live.player, live.npc)
        sim._close_exchange(live.player, camp, "left", by)
        return _finish_close("departure", "separated:" + (by if not by.is_empty() else "ambiguous"))
    var payload := selection()
    var option := _find(payload, key)
    if option.is_empty(): return {"ok":false, "reason":"not_offered"}
    var chosen_subject: String = subject if not subject.is_empty() else str(option.subject)
    if option.has("picker"):
        var refs: Array = option.picker.refs.map(func(r: Dictionary) -> String: return r.ref)
        if chosen_subject.is_empty():
            pending = {"need":"subject", "picker":option.picker.duplicate(true), "key":key}
            return {"ok":false, "reason":"need_subject", "pending":pending.duplicate(true)}
        if not refs.has(chosen_subject): return {"ok":false, "reason":"invalid_subject"}
    pending = {"need":null}
    var move: String = str(option.move)
    var label: String = str(option.label)
    if chosen_subject != str(option.subject) and option.has("picker"):
        label = label.replace(name_of(str(option.subject)), name_of(chosen_subject))
    # Bookkeeping before the NPC reacts.
    for o: Dictionary in payload.primary: live.shown_keys[o.move] = true
    live.used[move] = true
    live.used["key:" + key] = true
    if move in ["give_reason", "share_observation"]: live.used["reason:" + chosen_subject] = true
    live.beats = int(live.beats) + 1
    var act := str(option.get("act", ConversationMoves.ROWS.get(move, {}).get("act", "tell")))
    if option.category == "response": act = _response_act(move)
    live.player_ask_run = int(live.player_ask_run) + 1 if act == "ask" else 0
    _history(live.player, label, move, chosen_subject)
    var row: Dictionary = ConversationMoves.ROWS.get(move, {})
    if row.get("once", false): ConversationMemory.mark_asked(state.memory, live.player, live.npc, move)
    if option.category == "response": ConversationMemory.mark_asked(state.memory, live.player, live.npc, "resp:" + move)
    _resolve_expectation(move)
    _effects(move, chosen_subject, option)
    var reason := ConversationFlow.npc_turn(self, move, chosen_subject, option)
    if not reason.is_empty(): return _finish_close(reason, move)
    if selection().primary.is_empty(): _gap("empty_primary_after:" + move)
    return {"ok":true, "reason":""}

## Player leaves through the always-visible exit (talk.end semantics).
func leave() -> Dictionary:
    if state.live.is_empty(): return {"ok":false, "reason":"no_conversation"}
    return choose("leave")

# ------------------------------------------------------------------ helpers

func band() -> String:
    var live: Dictionary = state.live
    return SocialExchange.band({"edge":sim.social_state.owners[live.npc].edges[live.player].scores, "knows":ConversationMemory.met_state(state.memory, sim, live.npc, live.player) != "unmet", "negative_today":false})

func npc_style() -> String:
    var live: Dictionary = state.live
    var attributes: Dictionary = sim.roster[live.npc].attributes
    var ratings := {"social":float(sim._profiles[live.npc].social)}
    for key: String in ["likeability", "connections", "honesty", "paratend", "aggression", "awareness"]: ratings[key] = LivingCampRules.rating(attributes, key)
    return SocialExchange.style(ratings)

func open_expectation() -> Dictionary:
    for row: Dictionary in state.live.get("expectations", []):
        if row.status == "open" and row.to == state.live.player: return row
    return {}

func expect(kind: String, subject: String) -> void:
    var live: Dictionary = state.live
    state.seq = int(state.seq) + 1
    live.expectations.append({"id":int(state.seq), "kind":kind, "from":live.npc, "to":live.player, "subject":subject,
        "text":str(live.history.back().text) if not live.history.is_empty() else "", "opened_tick":sim.tick, "status":"open"})
    live.npc_ask_run = int(live.npc_ask_run) + 1

## Realises one NPC line from a family for this NPC's style (keyed variant).
func say(family: String, slots: Dictionary, kind: String) -> void:
    var live: Dictionary = state.live
    var options := ConversationSliceLines.variants(family, npc_style())
    if options.is_empty():
        _gap("missing_line:" + family)
        return
    var roll := SocialExchange.roll(str(sim.rng.seed), "%s:%s:%d:%d:%s" % [live.player, live.npc, int(live.id), live.history.size(), family])
    var all := {"player":name_of(live.player), "npc":name_of(live.npc)}
    all.merge(slots, true)
    if kind not in ["ask", "ask_trust", "ask_reason"]: live.npc_ask_run = 0
    _history(live.npc, ConversationSliceLines.render(str(options[roll % options.size()]), all), family, str(slots.get("subject", "")))

func remember(owner: String, kind: String, counterparty: String, sig: int, prop: Dictionary, channel := "firsthand", subject := "") -> int:
    var live: Dictionary = state.live
    var place := str(sim.camps[sim.roster[owner].location].people[owner].get("activity", ""))
    return ConversationMemory.remember(state.memory, owner, {"kind":kind, "subject":subject, "counterparty":counterparty if not counterparty.is_empty() else (live.player if owner == live.npc else live.npc),
        "day":sim.day(), "tick":sim.tick, "place":place, "channel":channel, "source":live.npc if channel == "told" and owner == live.player else live.player if channel == "told" else "",
        "prop":prop, "sig":sig, "text_ref":"x%d" % int(live.id)})

## Relationship change through the real engine (SocialState participant memory).
func edge(owner: String, subject: String, delta: Array) -> void:
    state.seq = int(state.seq) + 1
    sim._remember(owner, subject, 5, "slice:%d" % int(state.seq), sim.tick, sim.day(), sim.roster[owner].location, "participant", 0, "", 0, "", 0, delta)

func introduced(a: String, b: String) -> bool:
    return ConversationMemory.count(state.memory, a, "intro", b) > 0

## Names exchanged: an intro record (significant) for both owners.
func introduce() -> void:
    var live: Dictionary = state.live
    for owner: String in [live.player, live.npc]:
        var other: String = live.npc if owner == live.player else live.player
        if not introduced(owner, other): remember(owner, "intro", other, 4, {"pred":"met", "args":[owner, other]})

## Most relevant record of `kind` for this pair from an EARLIER exchange.
func record_for(kind: String) -> Dictionary:
    var live: Dictionary = state.live
    var rows := ConversationMemory.recall(state.memory, live.npc if kind != "intro" else live.player, {"partner":live.player if kind != "intro" else live.npc, "kinds":[kind]}, sim.day())
    for row: Dictionary in rows:
        if str(row.text_ref) != "x%d" % int(live.id): return row
    return {}

func npc_trusted_other() -> String:
    var live: Dictionary = state.live
    var best := ""
    var best_score := -1
    for id: String in sim.roster:
        if id == live.npc or id == live.player or sim.roster[id].tribe != sim.roster[live.npc].tribe or sim.roster[id].status != "active": continue
        if ConversationMemory.met_state(state.memory, sim, live.npc, id) == "unmet": continue
        var score := int(sim.social_state.owners[live.npc].edges[id].scores[1])
        if score > best_score or score == best_score and id < best:
            best = id
            best_score = score
    return best

func _prior_exchanges() -> int:
    return state.archive.filter(func(a: Dictionary) -> bool: return a.npc == state.live.npc).size()

func _when_where(record: Dictionary) -> String:
    var when := ConversationSliceLines.when_phrase(int(record.day), sim.day())
    var place: String = {"fire":"by the fire", "spring":"at the spring", "work":"while you were working", "shelter":"by the shelter"}.get(str(record.place), "")
    return (place + " " + when) if not place.is_empty() else when

func _history(speaker: String, text: String, move: String, subject: String) -> void:
    line_log.append({"speaker":speaker, "name":name_of(speaker), "text":text, "move":move, "exchange":int(state.live.id)})
    state.live.history.append({"speaker":speaker, "name":name_of(speaker), "text":text, "move":move, "subject":subject, "day":sim.day(), "tick":sim.tick, "npc":speaker != state.live.player})

func _find(payload: Dictionary, key: String) -> Dictionary:
    var pools: Array = payload.primary.duplicate()
    for cat: Dictionary in payload.categories:
        for group: Dictionary in cat.groups: pools.append_array(group.options)
    pools.append_array(payload.free)
    for option: Dictionary in pools:
        if option.key == key: return option
    return {}

func _response_act(move: String) -> String:
    for list: Array in ConversationMoves.RESPONSES.values():
        for row: Dictionary in list:
            if row.key == move: return str(row.act)
    for row: Dictionary in ConversationMoves.FREE:
        if row.key == move: return str(row.act)
    return "tell"

## Any player move resolves the open expectation (answered/declined/superseded).
func _resolve_expectation(move: String) -> void:
    var expectation := open_expectation()
    if expectation.is_empty(): return
    var status := "superseded"
    for row: Dictionary in ConversationMoves.RESPONSES.get(str(expectation.kind), []) + ConversationMoves.FREE:
        if row.key == move: status = str(row.status)
    expectation.status = status

## Memory, claims and relationship effects of the player's move. A player's
## statement is stored as said (own_statement / told claim), never as belief.
func _effects(move: String, subject: String, option: Dictionary) -> void:
    var live: Dictionary = state.live
    var p: String = live.player
    var n: String = live.npc
    match move:
        "answer_trust":
            remember(n, "opinion", p, 3, {"pred":"says_trusts", "args":[p, subject], "degree":"medium"}, "told", subject)
            remember(p, "opinion", n, 2, {"pred":"said_trusts", "args":[p, subject]}, "own_statement", subject)
            sim._claim(n, p, subject, "trust_read", "slice:%d:%s" % [int(live.id), move], 1, "", 400)
            edge(n, p, [3, 2, 0, 6])
        "trust_listener", "trust_you":
            remember(n, "opinion", p, 4, {"pred":"says_trusts", "args":[p, n]}, "told", n)
            edge(n, p, [4, 3, 0, 6])
        "give_reason", "share_observation":
            remember(n, "opinion", p, 3, {"pred":"says_works_hard", "args":[subject], "evidence":int(option.get("evidence", 0))}, "told", subject)
            sim._claim(n, p, subject, "assessment", "slice:%d:%s" % [int(live.id), move], 1, "", 350)
            edge(n, p, [2, 1, 0, 6])
        "share_why_here":
            remember(n, "disclosure_personal", p, 4, {"pred":"here_for", "args":[p, "family"]}, "told")
            edge(n, p, [4, 2, 0, 8])
        "strategy_probe_early", "decline", "drop_it", "say_nothing", "leave", "settling_later":
            edge(n, p, [0, 0, 0, 4])
        "accept_close":
            pass
        _:
            edge(n, p, [2, 0, 0, 6])
    edge(p, n, [1, 0, 0, 6])

func _gap(reason: String) -> void:
    gaps.append({"reason":reason, "exchange":int(state.live.get("id", 0)), "tick":sim.tick})

## Typed closure; the engine exchange is closed through talk.end semantics by
## the caller (departure) or here (natural). Ambiguous separation: no penalty.
func _finish_close(reason: String, detail: String) -> Dictionary:
    var live: Dictionary = state.live
    if live.history.size() > 1 and not introduced(live.player, live.npc) and live.met_at_open == "unmet": introduce()
    var pair: String = live.player + "|" + live.npc
    var shown: Array = state.shown.get(pair, [])
    shown.append(live.shown_keys.keys())
    state.shown[pair] = shown.slice(maxi(0, shown.size() - 2))
    for row: Dictionary in live.expectations:
        if row.status == "open": row.status = "suspended" if reason == "departure" else "lapsed"
    var camp: CampSimulation = sim.camps[sim.roster[live.player].location]
    if camp.conversations.get(live.player) == live.npc:
        state.seq = int(state.seq) + 1
        sim.command(sim.player_id, {"kind":"talk.end", "actor":live.player, "target":live.npc, "id":("slice:%d:%d" % [int(live.id), int(state.seq)]).md5_text()},
            {"target":live.npc, "location":sim.roster[live.player].location, "distance":1.0, "accessible":true})
    state.archive.append({"id":int(live.id), "npc":live.npc, "reason":reason, "detail":detail, "beats":int(live.beats), "history":live.history.duplicate(true),
        "agenda":live.agenda.duplicate(true), "expectations":live.expectations.duplicate(true), "day":int(live.opened_day)})
    state.live = {}
    pending = {"need":null}
    return {"ok":true, "reason":"", "closed":reason, "detail":detail}
