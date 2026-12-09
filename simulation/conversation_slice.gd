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
## Read-only capture provenance; never participates in NPC utility or selection.
var line_origin := "reply"
var island_mode := false
## Phase 5G G1 reason trace (Lab and tests; bounded; never saved).
var strategy_trace: Array = []
## Phase 5G G2a-2 group conversation signals (docs/phase5g/G2A2_UI_CONTRACT.md).
signal group_changed(view: Dictionary)
signal group_event(event: Dictionary)

func _init(sim_value: SeasonSimulation, saved: Dictionary = {}) -> void:
    sim = sim_value
    state = saved.duplicate(true) if not saved.is_empty() else {"format":FORMAT, "ruleset":SLICE_RULESET, "seq":0, "memory":ConversationMemory.initial(), "shown":{}, "live":{}, "archive":[], "receipts":{}}

    if not state.has("receipts"): state["receipts"] = {}
    # M3: additive tiers for M2 states; indexes are always rebuilt, never loaded.
    state.memory.erase("_index")
    ConversationMemory.ensure(state.memory)
    sim.slice_command = command
    sim.slice_view = selection
    sim.slice_objectives = objective_boundary
    sim.slice_engaged = group_engaged
    sim.slice_group_view = group_view
    ConversationObjectives.ensure(state)
    # Phase 5G G1 (D-F44): freeze the strategic roster anchor for this season.
    StrategyProfile.freeze(sim)

func group_engaged(id: String) -> bool:
    return ConversationGroup.engaged(self, id)

func group_view() -> Dictionary:
    return ConversationGroup.view(self)

func private_enough() -> bool:
    return sim._audience(str(state.live.player),str(state.live.npc)).is_empty()

func command(request: Dictionary) -> Dictionary:
    var id: String = str(request.get("id",""))
    if state.receipts.has(id): return state.receipts[id].duplicate(true)
    if request.get("kind") == "talk.group":
        var group_result := ConversationGroup.command(self, request)
        # A declined invite changed the group (event), so it is receipted too.
        if group_result.ok or str(group_result.get("reason", "")) == "declined": state.receipts[id] = group_result.duplicate(true)
        return group_result
    if not active(): return {"ok":false,"reason":"no_conversation"}
    if request.get("exchange") != state.live.id or request.get("step") != state.live.beats: return {"ok":false,"reason":"stale"}
    var result := choose(str(request.get("key","")),str(request.get("subject","")))
    if result.ok: state.receipts[id] = result.duplicate(true)
    return result

## Plain-data state for the v10 pathway only (never written into a v9 slot).
func to_dict() -> Dictionary:
    var result := state.duplicate(true)
    result.memory = ConversationMemory.saved(state.memory)
    return result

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
    # M4: an NPC pursuing its own objective brings that objective's agenda.
    var objective := ConversationObjectives.pursuing_for(state, npc, me) if initiator == "npc" else {}
    var approach := str(objective.get("approach", "standard")) if not objective.is_empty() else "standard"
    if not objective.is_empty():
        agenda = str(objective.agenda)
        # G2a-2: a stored player-targeted approach shapes the player
        # conversation (agenda, opener, disclosure), via StrategyDecision.plan.
        agenda = str(APPROACH_AGENDA.get(approach, agenda))
        ConversationObjectives.set_status(state, sim, objective, "pursuing")
    state.live = {"id":int(state.seq), "player":me, "npc":npc, "initiator":initiator, "motive":motive, "privacy":privacy, "met_at_open":met,
        "objective":int(objective.get("id", 0)), "evidence":objective.get("evidence", []).duplicate(), "agenda":{"id":agenda, "goals":ConversationFlow.AGENDAS[agenda].map(func(g: String) -> Dictionary: return {"id":g, "done":false}), "started_tick":sim.tick},
        "expectations":[], "topic":{}, "history":[], "beats":0, "npc_ask_run":0, "player_ask_run":0, "discomfort":0, "new_info":0, "closing":false,
        "used":{}, "shown_keys":{}, "opened_tick":sim.tick, "opened_day":sim.day()}
    pending = {"need":null}
    var live: Dictionary = state.live
    if agenda=="probe_trust_map" and not private_enough():
        agenda = "get_acquainted" if met=="unmet" else "check_in"
        live.agenda = {"id":agenda,"goals":ConversationFlow.AGENDAS[agenda].map(func(g: String) -> Dictionary: return {"id":g,"done":false}),"started_tick":sim.tick}
    line_origin="npc_opening" if initiator=="npc" else "reply"
    if motive=="practical" and not str(sim._live[me].get("request","")).is_empty():
        say("open_practical",{"need":str(sim._live[me].request)},"ask")
        expect("practical_request","")
    elif approach in ["useful_partner", "open", "both_sides", "indirect"] and _approach_opener(objective):
        pass
    elif agenda == "verify_observation" and ConversationFlow._cite_evidence(self):
        ConversationFlow.mark(live, "cite_evidence")
    elif agenda == "probe_trust_map" and private_enough():
        say("open_trust", {}, "ask_trust")
        expect("trust_who", "")
        ConversationFlow.mark(live, "ask_trust")
    else:
        var intro := record_for("intro")
        var disclosure := record_for("disclosure_personal")
        if not disclosure.is_empty() and private_enough() and int(disclosure.tick) < sim.tick and not _recalled_today(int(disclosure.id)) :
            say("callback_disclosure", {"when":ConversationSliceLines.when_phrase(int(disclosure.day), sim.day())}, "callback")
            remember(npc, "callback_used", me, 2, {"pred":"recalled", "args":[int(disclosure.id)]})
            ConversationFlow.mark(live, "callback")
            _personal_callback_affinity(npc, me, int(disclosure.id))
        elif not intro.is_empty() and _prior_exchanges()==1:
            say("recall_prior_meeting", {"when":_when_where(intro)}, "callback")
            remember(npc, "callback_used", me, 2, {"pred":"recalled", "args":[int(intro.id)]})
            ConversationFlow.mark(live, "callback")
        elif met == "unmet":
            say("greet_unmet", {}, "greet")
        else:
            say("open_check_in" if initiator == "npc" and not ConversationSliceLines.variants("open_check_in", npc_style()).is_empty() else "greet_known", {}, "greet")
    line_origin="reply"
    return true

## G2a-2: agendas for player-targeted approaches that need the existing
## question flow (direct cites the evidence; indirect and rivals_circle probe
## the trust map, which already requires privacy).
const APPROACH_AGENDA := {"direct":"verify_observation", "indirect":"probe_trust_map", "rivals_circle":"probe_trust_map"}
const APPROACH_OPENERS := {
    "useful_partner":["You've been carrying a lot around camp. We'd work well together.", "You work hard. We should team up on the chores."],
    "open":["Just so you know, I saw {subject} and {other} together earlier.", "Heads up: {subject} and {other} were off together earlier."],
    "both_sides":["Between us, I wanted to keep you in the loop.", "I'd rather this stays between us, but I wanted you to know where I stand."],
    "pretext":["{subject} was saying good things about you earlier...", "{subject} seems to rate you, you know."],
}

## The NPC's opening line for a player-targeted approach (framing, method,
## disclosure from the stored row). Returns false when the premise or plan
## does not yield an opener (the ordinary opening follows).
func _approach_opener(objective: Dictionary) -> bool:
    var live: Dictionary = state.live
    var npc: String = live.npc
    var me: String = live.player
    var plan := StrategyDecision.plan(sim, npc, objective)
    var approach := str(plan.approach)
    if not StrategyDecision.premise_changed(state, sim, npc, objective).is_empty(): return false
    if str(plan.privacy) == "seek" and not private_enough(): return false
    live["approach"] = {"approach":approach, "framing":str(plan.framing), "method":str(plan.method), "disclosure":str(plan.disclosure), "row":int(objective.id)}
    var about := str(objective.get("about", ""))
    var family := approach
    var slots := {}
    match approach:
        "useful_partner":
            remember(npc, "disclosure_strategic", me, 3, {"pred":"offered_teamwork", "args":[npc, me]}, "own_statement")
            remember(me, "disclosure_strategic", npc, 3, {"pred":"offered_teamwork", "args":[npc, me]}, "told")
        "open":
            var ev: Array = objective.get("evidence", [])
            var seen: Dictionary = state.memory._index.get(npc, {}).get("rows", {}).get(int(ev[0]) if not ev.is_empty() else 0, {})
            if seen.is_empty() or seen.prop.get("pred", "") != "seen_together": return false
            slots = {"subject":name_of(str(seen.prop.args[0])), "other":name_of(str(seen.prop.args[1]))}
            remember(me, "observation", npc, 3, {"pred":"seen_together", "args":seen.prop.args.duplicate()}, "told", str(seen.prop.args[0]))
        "indirect":
            if str(plan.disclosure) != "cover_story" or about.is_empty(): return false
            family = "pretext"
            slots = {"subject":name_of(about)}
            host_truth({"speaker":npc, "listener":me, "pred":"says_trusts", "about":about, "stance":"false"})
            remember(me, "opinion", npc, 3, {"pred":"says_trusts", "args":[about, me]}, "told", about)
    var options: Array = APPROACH_OPENERS[family]
    var text := ConversationSliceLines.render(str(options[SocialExchange.roll(str(sim.rng.seed), "%s:%s:%d:approach" % [me, npc, int(live.id)]) % options.size()]), slots)
    _history(npc, text, "approach_" + family, about, "tell")
    return true

static func _response_row(move: String) -> Dictionary:
    for list: Array in ConversationMoves.RESPONSES.values():
        for response: Dictionary in list:
            if response.key == move: return response
    return ConversationMoves.ROWS.get(move,{})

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
    if not option.has("picker") and not subject.is_empty() and subject!=str(option.subject): return {"ok":false,"reason":"invalid_subject"}
    pending = {"need":null}
    var move: String = str(option.move)
    var label: String = str(option.label)
    if chosen_subject.is_empty() and option.has("picker"):
        return {"ok":false,"reason":"need_subject"}
    if chosen_subject != str(option.subject) and option.has("picker"):
        var row: Dictionary = _response_row(move) if option.category=="response" else ConversationMoves.ROWS.get(move,{})
        if row.is_empty():
            for list: Array in ConversationMoves.RESPONSES.values():
                for response: Dictionary in list:
                    if response.key==option.move: row=response
        var labels: Array = row.labels
        var variant := SocialExchange.roll(str(sim.rng.seed),"%s:%s:%d:label:%s" % [live.player,live.npc,int(live.id),key]) % labels.size()
        label = ConversationSliceLines.render(str(labels[variant]),{"subject":name_of(chosen_subject),"player":name_of(live.player)})
    # M4: a menu label may describe intent ("Bluff: ..."); the player speaks
    # only the in-world line, identical to the sincere answer.
    var spoken_row: Dictionary = _response_row(move) if option.category=="response" else ConversationMoves.ROWS.get(move,{})
    if spoken_row.has("spoken"):
        var spoken: Array = spoken_row.spoken
        var pick := SocialExchange.roll(str(sim.rng.seed),"%s:%s:%d:label:%s" % [live.player,live.npc,int(live.id),key]) % spoken.size()
        label = ConversationSliceLines.render(str(spoken[pick]),{"subject":name_of(chosen_subject),"player":name_of(live.player)})
    var base_live: Dictionary=sim._live.get(live.player,{})
    if not str(base_live.get("request","")).is_empty():
        var answer: String={"agree_request":"agree","decline_request":"decline","defer_request":"defer"}.get(move,"defer")
        var reply:=sim.command(sim.player_id,{"kind":"talk.request","actor":live.player,"target":live.npc,"exchange":sim._ref(live.player,int(base_live.id)),"answer":answer,"id":("m2-request:%d:%d"%[int(live.id),int(live.beats)]).md5_text()}, {"target":live.npc,"location":sim.roster[live.player].location,"distance":1.0,"accessible":true})
        if not reply.ok:return {"ok":false,"reason":reply.reason}
        live["practical_outcome"]=reply.event
    # Bookkeeping before the NPC reacts.
    for o: Dictionary in payload.primary: live.shown_keys[o.move] = true
    live.used[move] = true
    live.used["key:" + key] = true
    if move in ["give_reason", "share_observation"]: live.used["reason:" + chosen_subject] = true
    live.beats = int(live.beats) + 1
    var act := str(option.get("act", ConversationMoves.ROWS.get(move, {}).get("act", "tell")))
    if option.category == "response": act = _response_act(move)
    live.player_ask_run = int(live.player_ask_run) + 1 if act == "ask" else 0
    _history(live.player, label, move, chosen_subject,act)
    if not chosen_subject.is_empty(): live.topic["subject"] = chosen_subject
    var row: Dictionary = ConversationMoves.ROWS.get(move, {})
    if row.get("once", false): ConversationMemory.mark_asked(state.memory, live.player, live.npc, move)
    if option.category == "response": ConversationMemory.mark_asked(state.memory, live.player, live.npc, "resp:" + move)
    _resolve_expectation(move)
    live["last_move"] = move
    _effects(move, chosen_subject, option)
    var reason := ConversationFlow.npc_turn(self, move, chosen_subject, option)
    if ConversationMoves.ROWS.has(move):
        ConversationMemory.settle(state.memory,live.player,live.npc,move+":"+chosen_subject,ConversationSelect.signature(self,move,chosen_subject))
    if not reason.is_empty(): return _finish_close(reason, move)
    if selection().primary.is_empty() and selection().free.is_empty(): _gap("empty_primary_after:" + move)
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
    var prior := open_expectation()
    if not prior.is_empty() and prior.kind==kind and prior.subject==subject: return
    if not prior.is_empty(): prior.status="superseded"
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
    # Avoid the previous two deliveries when another authored structure exists.
    var used: Array = []
    for entry: Dictionary in state.archive:
        if entry.npc==live.npc:
            for line: Dictionary in entry.history:
                if line.speaker==live.npc and line.move==family: used.append(line.text)
    var text := ""
    for offset in options.size():
        text = ConversationSliceLines.render(str(options[(roll+offset)%options.size()]),all)
        if text not in used.slice(maxi(0,used.size()-2)): break
    _history(live.npc,text,family,str(live.topic.get("subject","")),kind)
    if text.contains("?"):
        var question_kind: String = ConversationSliceLines.QUESTIONS.get(family, "")
        if family=="react_ask_why" and npc_style()!="reserved": question_kind=""
        if not question_kind.is_empty(): expect(question_kind,str(live.topic.get("subject","")))
        elif family not in ConversationSliceLines.RHETORICAL: _gap("unanswered_question:"+family)

func remember(owner: String, kind: String, counterparty: String, sig: int, prop: Dictionary, channel := "firsthand", subject := "") -> int:
    var live: Dictionary = state.live
    var place := str(sim.camps[sim.roster[owner].location].people[owner].get("activity", ""))
    var id:=ConversationMemory.remember(state.memory, owner, {"kind":kind, "subject":subject, "counterparty":counterparty if not counterparty.is_empty() else (live.player if owner == live.npc else live.npc),
        "day":sim.day(), "tick":sim.tick, "place":place, "channel":channel, "source":live.npc if channel == "told" and owner == live.player else live.player if channel == "told" else "",
        "prop":prop, "confidence":clampi(int(sim.social_state.owners[owner].edges[counterparty].scores[1]),100,900) if channel=="told" and sim.social_state.owners[owner].edges.has(counterparty) else 1000,
        "confidential":bool(live.get("confidential",false)), "sig":sig, "text_ref":"x%d" % int(live.id)})
    ConversationObjectives.assess_source(state.memory,owner,id,sim.day())
    return id

## Relationship change through the real engine (SocialState participant memory).
func edge(owner: String, subject: String, delta: Array) -> void:
    state.seq = int(state.seq) + 1
    var move: String = str(state.live.get("last_move","check_in"))
    var topic: String = {"introduce_self":"get_to_know","share_why_here":"get_to_know","answer_trust":"read_person:trust","trust_listener":"read_person:trust","trust_you":"read_person:trust"}.get(move,move)
    if not ConversationCatalog.INTENTS.has(topic): topic="check_in"
    sim._remember(owner, subject, 5, sim._talk_key("slice:%d" % int(state.seq)), sim.tick, sim.day(), sim.roster[owner].location, "participant", 0, "", 0, topic, 0, delta)

## M3 (contract §5, O2): remembering a personal disclosure may warm liking
## once, for an owner whose own attributes value personal bonds. Affinity
## only; never trust. Guarded so reconnecting or reloading cannot repeat it.
func _personal_callback_affinity(owner: String, about: String, record: int) -> void:
    var traits: Dictionary = sim.roster[owner].get("attributes", {})
    if int(traits.get("connections", 5)) + int(traits.get("likeability", 5)) < 14: return
    if ConversationMemory.settled(state.memory, owner, about, "callback_affinity", str(record)): return
    ConversationMemory.settle(state.memory, owner, about, "callback_affinity", str(record))
    edge(owner, about, [3, 0, 0, 0])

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
        if str(row.text_ref) != "x%d" % int(live.id) and (kind!="disclosure_personal" or row.channel=="told" and row.source==live.player): return row
    return {}

func own_record(kind: String, channel := "") -> Dictionary:
    if not active(): return {}
    for row: Dictionary in ConversationMemory.recall(state.memory,player(),{"partner":state.live.npc,"kinds":[kind]},sim.day()):
        if channel.is_empty() or row.channel==channel: return row
    return {}

## The NPC's own view of a tribemate: "trusts" (same trust band as
## npc_trusted_other), "seen" (owned evidence) or "unknown".
## M4 boundary hook: the NPC re-evaluates its objectives; a recipient who is
## the player becomes an ordinary seek intention, an NPC recipient a real
## NPC-to-NPC exchange when both are available and in sight.
func objective_boundary(npc: String) -> Dictionary:
    observe_owned_sightings(npc)
    if active() and npc in [str(state.live.get("npc", "")), str(state.live.get("player", ""))]: return {}
    if not SocialInitiative.available(sim,npc) or sim.tick-SocialInitiative.last_initiation(sim,npc)<SocialInitiative.spacing(sim,npc):return {}
    var row := ConversationObjectives.evaluate(state, sim, npc, strategy_trace)
    if row.is_empty() or SocialInitiative.suppressed(sim,npc,str(row.recipient),str(row.motive),"obj:%d"%int(row.id)): return {}
    if str(row.recipient) == player():
        # G2a-2: who/when/privacy of a stored player-targeted approach (the
        # G2a-1 gate: premise re-check, privacy wait, focus patience).
        if str(row.get("approach", "standard")) != "standard" and not _approach_gate(npc, player(), row).is_empty(): return {}
        return ConversationObjectives.intention(state, sim, row)
    if sim.roster[row.recipient].controller == "ai":
        if island_mode:return ConversationObjectives.intention(state,sim,row)
        npc_exchange(npc, str(row.recipient), row)
    return {}

## Import only this owner's actual visibility-validated engine sightings.
## The saved cursor makes ingestion once-only across reload; the original
## engine record and its provenance remain unchanged.
func observe_owned_sightings(owner: String) -> void:
    if not state.has("sighting_cursors"):state["sighting_cursors"]={}
    var cursor:=int(state.sighting_cursors.get(owner,0))
    var next:=cursor
    for seen: Dictionary in sim.social_exchange.sightings.get(owner,[]):
        next=maxi(next,int(seen.id))
        if int(seen.id)<=cursor:continue
        ConversationMemory.remember(state.memory,owner,{"kind":"observation","class":"observation","channel":"firsthand","counterparty":str(seen.a),"subject":str(seen.b),"witnesses":[str(seen.a),str(seen.b)],"place":"camp","day":int(seen.day),"tick":int(seen.tick),"sig":int(seen.sig),"prop":{"pred":"seen_together","args":[str(seen.a),str(seen.b)],"engine_sighting":int(seen.id)}})
    state.sighting_cursors[owner]=next

## Host-side truth record (sincere/withheld/false). Never in memory,
## selection, evidence or Play Mode; used only for verification.
func host_truth(row: Dictionary) -> void:
    if not state.has("host"): state["host"] = []
    var rec := row.duplicate()
    rec["tick"] = sim.tick
    state.host.append(rec)

func npc_plausible_cover(ally: String) -> String:
    var npc: String = state.live.npc
    var best := ""
    var gap := 100000
    for id: String in sim.roster:
        if id == npc or id == ally or id == state.live.player or sim.roster[id].tribe != sim.roster[npc].tribe or sim.roster[id].status != "active": continue
        var e: Array = sim.social_state.owners[npc].edges[id].scores
        var d := absi(int(e[1]) - 500) + absi(int(e[0]) - 500)
        if d < gap or d == gap and id < best:
            best = id
            gap = d
    return best

## Autonomous NPC-to-NPC exchange (M4.2): only between available NPCs in
## sight of each other (no teleport, no background omniscience). The speaker
## shares an owned firsthand observation (or withholds it by stance); both
## owners remember it with provenance, the engine records the attributed
## claim, one receipt-guarded edge applies, and the listener re-evaluates.
var npc_log: Array = []
func npc_exchange(a: String, b: String, row: Dictionary) -> Dictionary:
    if not SocialInitiative.available(sim, a) or not SocialInitiative.available(sim, b) or not SocialInitiative.sees(sim, a, b, true): return {"ok":false, "reason":"not_together"}
    var key := "npc:%s:%s:%d" % [a, b, int(row.get("id", 0))]
    if state.receipts.has(key): return state.receipts[key]
    ConversationMemory.ensure(state.memory)
    # Phase 5G G2a-1: the stored approach drives execution (StrategyDecision.plan).
    var approach := str(row.get("approach", "standard"))
    var share_family := "npc_share_seen"
    if approach != "standard":
        var gate := _approach_gate(a, b, row)
        if not gate.is_empty(): return gate
        if approach in ["direct", "indirect", "rivals_circle", "useful_partner"]: return _approach_exchange(a, b, row, key)
        if approach == "both_sides": share_family = "npc_share_confidential"
    var ev: Array = row.get("evidence", [])
    var seen: Dictionary = state.memory._index.get(a, {}).get("rows", {}).get(int(ev[0]) if not ev.is_empty() else 0, {})
    var result := {"ok":true, "shared":0}
    state.seq = int(state.seq) + 1
    var exchange := int(state.seq)
    if row.type in ["form_relationship","learn_unfamiliar"]:
        _npc_line(a,"npc_intro" if row.type=="learn_unfamiliar" else "npc_bond",{"npc":name_of(a)},exchange)
        _npc_line(b,"npc_bond_reply",{},exchange)
        for pair: Array in [[a,b],[b,a]]:
            ConversationMemory.remember(state.memory,pair[0],{"kind":"shared_experience","class":"bond","channel":"firsthand","counterparty":pair[1],"day":sim.day(),"tick":sim.tick,"sig":3,"prop":{"pred":"talked_at_camp","args":[a,b]}})
            sim._remember(pair[0],pair[1],5,sim._talk_key("m4-bond:%d"%exchange),sim.tick,sim.day(),sim.roster[a].location,"participant",0,"",0,"get_to_know",0,[2,0,0,4])
        SocialInitiative.note(sim,a,b,str(row.motive),"exchange","obj:%d"%int(row.id))
        sim._bystanders(a,b,{"privacy":"open","seen":{}})
        ConversationObjectives.set_status(state,sim,row,"resolved","npc_exchange")
        state.receipts[key]=result
        return result
    if row.type in ["learn_trust","verify_claims","investigate"]:
        var target: String=""
        if row.type=="verify_claims" and not seen.is_empty():target=str(seen.prop.args[1])
        if target.is_empty():
            var best:=550
            for id: String in sim.roster:
                if id in [a,b] or sim.roster[id].tribe!=sim.roster[b].tribe or sim.roster[id].status!="active":continue
                var trust:=int(sim.social_state.owners[b].edges[id].scores[1])
                if trust>best:best=trust;target=id
        # Strategy is private only when the real audience is empty.
        if not sim._audience(a,b).is_empty():
            _npc_line(a,"npc_bond",{},exchange)
            _npc_line(b,"npc_bond_reply",{},exchange)
            ConversationObjectives.set_status(state,sim,row,"reconsidered","audience_present")
        else:
            _npc_line(a,"npc_trust_question",{},exchange)
            var stance:=ConversationFlow.npc_stance(sim,b,target,a,state.memory) if not target.is_empty() else "withheld"
            if stance!="sincere" or target.is_empty():
                _npc_line(b,"npc_trust_guarded",{},exchange)
                ConversationObjectives.set_status(state,sim,row,"reconsidered","answer_withheld")
            else:
                _npc_line(b,"npc_trust_answer",{"subject":name_of(target)},exchange)
                var heard:=ConversationMemory.remember(state.memory,a,{"kind":"opinion","channel":"told","source":b,"chain":[b],"counterparty":b,"subject":target,"day":sim.day(),"tick":sim.tick,"sig":3,"confidence":clampi(int(sim.social_state.owners[a].edges[b].scores[1]),100,600),"prop":{"pred":"says_trusts","args":[b,target]}})
                ConversationMemory.remember(state.memory,b,{"kind":"opinion","channel":"own_statement","counterparty":a,"subject":target,"day":sim.day(),"tick":sim.tick,"sig":3,"prop":{"pred":"said_trusts","args":[b,target]}})
                ConversationObjectives.assess_source(state.memory,a,heard,sim.day())
                ConversationObjectives.interpret(state.memory,a,heard,sim.day())
                result.shared=heard
                ConversationObjectives.set_status(state,sim,row,"resolved","heard_opinion")
        SocialInitiative.note(sim,a,b,str(row.motive),"exchange","obj:%d"%int(row.id))
        state.receipts[key]=result
        return result
    var place := str(seen.get("place", "")) if not str(seen.get("place", "")).is_empty() else "camp"
    if seen.is_empty() or bool(seen.get("confidential",false)) or StrategyDecision.withholds_sighting(sim, a, b, state.memory):
        _npc_line(a, "npc_withhold_seen", {}, exchange)
        host_truth({"speaker":a, "listener":b, "pred":"seen_together", "about":str(seen.get("subject", "")), "stance":"withheld"})
    else:
        var x := str(seen.counterparty)
        var y := str(seen.subject)
        _npc_line(a, share_family, {"subject":name_of(x), "other":name_of(y), "place":place}, exchange)
        _npc_line(b, "npc_receive", {}, exchange)
        ConversationMemory.remember(state.memory, a, {"kind":"opinion", "class":"observation", "channel":"own_statement", "counterparty":b, "subject":y, "day":sim.day(), "tick":sim.tick,
            "place":place, "sig":3, "text_ref":"n%d" % exchange, "prop":{"pred":"told_seen_together", "args":[x, y, b], "source_record":int(seen.id)}})
        var trust := int(sim.social_state.owners[b].edges[a].scores[1])
        var heard := ConversationMemory.remember(state.memory, b, {"kind":"observation", "class":"observation", "channel":"told", "source":a, "chain":[a], "counterparty":x, "subject":y,
            "witnesses":[x, y], "day":sim.day(), "tick":sim.tick, "place":place, "sig":3, "confidence":clampi(trust, 100, 600), "text_ref":"n%d" % exchange, "prop":{"pred":"seen_together", "args":[x, y]}})
        ConversationObjectives.assess_source(state.memory,b,heard,sim.day())
        if x != b: sim._claim(b, a, x, "seen_talking", "npc:%d" % exchange, 0, y if y != b else "", clampi(trust, 0, 1000))
        sim._remember(b, a, 5, sim._talk_key("slice-npc:%d" % exchange), sim.tick, sim.day(), sim.roster[b].location, "participant", 0, "", 0, "share_observation", 0, [1, 0, 0, 3])
        host_truth({"speaker":a, "listener":b, "pred":"seen_together", "about":y, "stance":"sincere"})
        result.shared = heard
    SocialInitiative.note(sim,a,b,str(row.motive),"exchange","obj:%d"%int(row.id))
    sim._bystanders(a,b,{"privacy":"open","seen":{}})
    ConversationObjectives.set_status(state, sim, row, "resolved", "npc_exchange")
    ConversationObjectives.evaluate(state, sim, b)
    state.receipts[key] = result
    return result

## G2a-1 response to change and privacy-seeking. Returns {} to go ahead, or a
## result when the exchange does not run now. A premise that no longer holds
## reconsiders the objective; a plan that needs privacy waits (the objective
## stays live, `defer` counts the attempts) until the owner's patience (focus)
## runs out. Nothing is said while waiting.
func _approach_gate(a: String, b: String, row: Dictionary) -> Dictionary:
    var change := StrategyDecision.premise_changed(state, sim, a, row)
    if not change.is_empty():
        ConversationObjectives.set_status(state, sim, row, "reconsidered", "premise_" + change)
        return {"ok":false, "reason":"premise_" + change}
    var plan := StrategyDecision.plan(sim, a, row)
    if plan.privacy == "seek" and not sim._audience(a, b).is_empty():
        var n := int(row.get("defer", 0)) + 1
        if n >= int(plan.patience):
            ConversationObjectives.set_status(state, sim, row, "reconsidered", "no_privacy")
            return {"ok":false, "reason":"no_privacy"}
        var next := ConversationObjectives.set_status(state, sim, row, str(row.status), "waiting_privacy")
        next["defer"] = n
        return {"ok":false, "reason":"waiting_privacy"}
    return {}

## G2a-1 approach execution between two co-located NPCs. Reuses the exchange
## line log, owner-only memory, receipts and the engine's social memory; each
## approach changes the framing, what is disclosed, the persuasion method,
## what the listener is asked, what both remember and the follow-up.
func _approach_exchange(a: String, b: String, row: Dictionary, key: String) -> Dictionary:
    state.seq = int(state.seq) + 1
    var exchange := int(state.seq)
    var plan := StrategyDecision.plan(sim, a, row)
    var about := str(row.get("about", ""))
    var today := sim.day()
    var horizon := int(StrategyProfile.of(sim, a).horizon)
    var result := {"ok":true, "shared":0, "approach":str(plan.approach), "exchange":exchange, "heard":[], "told":[]}
    var outcome := ""
    var follow := ""
    var mem := func(owner: String, rec: Dictionary) -> int:
        rec.merge({"day":today, "tick":sim.tick, "sig":3})
        return ConversationMemory.remember(state.memory, owner, rec)
    var audience := sim._audience(a, b)
    match str(plan.approach):
        "useful_partner":
            _npc_line(a, "npc_partner_praise", {}, exchange)
            var eb: Array = sim.social_state.owners[b].edges[a].scores
            var accept := int(eb[0]) >= 480 and int(eb[1]) >= 450
            _npc_line(b, "npc_partner_accept" if accept else "npc_partner_maybe", {}, exchange)
            mem.call(a, {"kind":"disclosure_strategic", "channel":"own_statement", "counterparty":b, "subject":b, "prop":{"pred":"offered_teamwork", "args":[a, b]}})
            result.told.append(mem.call(b, {"kind":"disclosure_strategic", "channel":"told", "source":a, "chain":[a], "counterparty":a, "subject":a, "confidence":500, "prop":{"pred":"offered_teamwork", "args":[a, b]}}))
            mem.call(b, {"kind":"opinion", "channel":"own_statement", "counterparty":a, "subject":a, "prop":{"pred":"answered_teamwork", "args":[b, a, "yes" if accept else "maybe"]}})
            result.heard.append(mem.call(a, {"kind":"opinion", "channel":"told", "source":b, "chain":[b], "counterparty":b, "subject":b, "confidence":500, "prop":{"pred":"answered_teamwork", "args":[b, a, "yes" if accept else "maybe"]}}))
            sim._remember(b, a, 5, sim._talk_key("g2a-partner:%d" % exchange), sim.tick, today, sim.roster[a].location, "participant", 0, "", 0, "get_to_know", 0, [3, 1, 0, 4] if accept else [1, 0, 0, 3])
            sim._remember(a, b, 5, sim._talk_key("g2a-partner:%d" % exchange), sim.tick, today, sim.roster[a].location, "participant", 0, "", 0, "get_to_know", 0, [2, 1, 0, 4] if accept else [1, 0, 0, 3])
            outcome = "accepted" if accept else "noncommittal"
            if accept: follow = "check_back"
        "rivals_circle":
            _npc_line(a, "npc_bond", {"npc":name_of(a)}, exchange)
            _npc_line(b, "npc_bond_reply", {}, exchange)
            for pair: Array in [[a, b], [b, a]]:
                mem.call(pair[0], {"kind":"shared_experience", "class":"bond", "channel":"firsthand", "counterparty":pair[1], "prop":{"pred":"talked_at_camp", "args":[a, b]}})
                sim._remember(pair[0], pair[1], 5, sim._talk_key("g2a-circle:%d" % exchange), sim.tick, today, sim.roster[a].location, "participant", 0, "", 0, "get_to_know", 0, [2, 0, 0, 4])
            # The probe: ask about the believed threat without saying why.
            _npc_line(a, "npc_probe_other", {"other":name_of(about)}, exchange)
            var view := _opinion_answer(b, about, a, exchange, "npc_other_good", "npc_other_doubt", "npc_other_unsure")
            if not view.pred.is_empty():
                var heard := int(mem.call(a, {"kind":"opinion", "channel":"told", "source":b, "chain":[b], "counterparty":b, "subject":about, "confidence":clampi(int(sim.social_state.owners[a].edges[b].scores[1]), 100, 600), "prop":{"pred":view.pred, "args":[b, about]}}))
                result.heard.append(heard)
                ConversationObjectives.assess_source(state.memory, a, heard, today)
                ConversationObjectives.interpret(state.memory, a, heard, today, horizon)
            outcome = "bonded_" + str(view.outcome)
            if view.pred == "says_distrusts": follow = "cultivate"
        "direct":
            _npc_line(a, "npc_confront", {}, exchange)
            var eb: Array = sim.social_state.owners[b].edges[a].scores
            var doubts := int(eb[1]) < 450
            var bch: Dictionary = StrategyProfile.of(sim, b).ch
            var admits := doubts and -int(bch.honest) < 40
            _npc_line(b, "npc_confront_admit" if admits else "npc_confront_deny", {}, exchange)
            var pred := "says_distrusts" if admits else "says_trusts"
            host_truth({"speaker":b, "listener":a, "pred":pred, "about":a, "stance":"false" if doubts and not admits else "sincere"})
            mem.call(b, {"kind":"disagreement", "channel":"firsthand", "counterparty":a, "subject":a, "prop":{"pred":"confronted_by", "args":[a, b]}})
            mem.call(b, {"kind":"opinion", "channel":"own_statement", "counterparty":a, "subject":a, "prop":{"pred":"said_distrusts" if admits else "said_trusts", "args":[b, a]}})
            var heard := int(mem.call(a, {"kind":"opinion", "channel":"told", "source":b, "chain":[b], "counterparty":b, "subject":b, "confidence":clampi(int(sim.social_state.owners[a].edges[b].scores[1]), 100, 600), "prop":{"pred":pred, "args":[b, a]}}))
            result.heard.append(heard)
            ConversationObjectives.assess_source(state.memory, a, heard, today)
            ConversationObjectives.interpret(state.memory, a, heard, today, horizon)
            sim._remember(b, a, 5, sim._talk_key("g2a-confront:%d" % exchange), sim.tick, today, sim.roster[a].location, "participant", 0, "", 0, "check_in", 0, [-1, 0, 0, 3])
            outcome = "admitted" if admits else "denied"
            follow = "verify_if_conflict"
        "indirect":
            if str(plan.disclosure) == "cover_story":
                # A genuinely false pretext (honesty low enough to be willing,
                # deception high enough to try). Host truth records it as false.
                _npc_line(a, "npc_ask_pretext", {"subject":name_of(about)}, exchange)
                host_truth({"speaker":a, "listener":b, "pred":"says_trusts", "about":about, "stance":"false"})
                mem.call(a, {"kind":"opinion", "channel":"own_statement", "counterparty":b, "subject":about, "prop":{"pred":"said_says_trusts", "args":[about, b], "pretext":true}})
                var planted := int(mem.call(b, {"kind":"opinion", "channel":"told", "source":a, "chain":[a], "counterparty":a, "subject":about, "confidence":clampi(int(sim.social_state.owners[b].edges[a].scores[1]), 100, 600), "prop":{"pred":"says_trusts", "args":[about, b]}}))
                result.told.append(planted)
                ConversationObjectives.interpret(state.memory, b, planted, today, int(StrategyProfile.of(sim, b).horizon))
                # Detection is the listener's awareness against the speaker's
                # deception skill (never honesty, paranoia or aggression).
                var spot := int(StrategyProfile.of(sim, b).ch.accuracy) - int(StrategyProfile.of(sim, a).ch.deceit_skill)
                if spot > 0 and planted > 0:
                    ConversationMemory.believe(state.memory, b, {"subject":a, "prov":"interpretation", "support":[planted], "confidence":clampi(200 + spot * 3, 200, 600), "day":today, "prop":{"pred":"possible_pretext", "args":[a, about]}})
                    result["pretext_detected"] = true
                else: result["pretext_detected"] = false
            else:
                _npc_line(a, "npc_ask_about", {"subject":name_of(about)}, exchange)
            var view := _opinion_answer(b, about, a, exchange, "npc_other_good", "npc_other_doubt", "npc_other_unsure")
            if not view.pred.is_empty():
                var heard := int(mem.call(a, {"kind":"opinion", "channel":"told", "source":b, "chain":[b], "counterparty":b, "subject":about, "confidence":clampi(int(sim.social_state.owners[a].edges[b].scores[1]), 100, 600), "prop":{"pred":view.pred, "args":[b, about]}}))
                result.heard.append(heard)
                ConversationObjectives.assess_source(state.memory, a, heard, today)
                ConversationObjectives.interpret(state.memory, a, heard, today, horizon)
            outcome = ("pretext_" if str(plan.disclosure) == "cover_story" else "discreet_") + str(view.outcome)
            follow = "verify_if_conflict"
    SocialInitiative.note(sim, a, b, str(row.motive), "exchange", "obj:%d" % int(row.id))
    sim._bystanders(a, b, {"privacy":"open", "seen":{}})
    var done := ConversationObjectives.set_status(state, sim, row, "resolved", "approach_" + outcome)
    done["outcome"] = outcome
    if follow in ["check_back", "cultivate"]: done["follow_up"] = {"kind":follow, "due":today + 1}
    result["outcome"] = outcome
    result["audience"] = audience.size()
    state.receipts[key] = result
    return result

## The listener's own answer about a third person, from the listener's own
## edges and the speaker-belief-only stance. Returns the claimed predicate.
func _opinion_answer(speaker: String, other: String, listener: String, exchange: int, good: String, doubt: String, unsure: String) -> Dictionary:
    var stance := str(StrategyDecision.stance(sim, speaker, other, listener, state.memory).stance) if not other.is_empty() else "withheld"
    var trust := int(sim.social_state.owners[speaker].edges[other].scores[1]) if sim.social_state.owners[speaker].edges.has(other) else 500
    if stance == "withheld":
        _npc_line(speaker, "npc_trust_guarded", {}, exchange)
        return {"pred":"", "outcome":"guarded"}
    if stance == "false":
        # Deflection that hides a real view (host truth only).
        _npc_line(speaker, unsure, {"other":name_of(other)}, exchange)
        host_truth({"speaker":speaker, "listener":listener, "pred":"unsure", "about":other, "stance":"false"})
        return {"pred":"", "outcome":"deflected"}
    var pred := "says_trusts" if trust >= 550 else "says_distrusts" if trust <= 450 else ""
    _npc_line(speaker, good if pred == "says_trusts" else doubt if pred == "says_distrusts" else unsure, {"other":name_of(other)}, exchange)
    ConversationMemory.remember(state.memory, speaker, {"kind":"opinion", "channel":"own_statement", "counterparty":listener, "subject":other, "day":sim.day(), "tick":sim.tick, "sig":3, "prop":{"pred":"said_trusts" if pred == "says_trusts" else "said_distrusts" if pred == "says_distrusts" else "said_unsure", "args":[speaker, other]}})
    host_truth({"speaker":speaker, "listener":listener, "pred":pred if not pred.is_empty() else "unsure", "about":other, "stance":"sincere"})
    return {"pred":pred, "outcome":"trusts" if pred == "says_trusts" else "distrusts" if pred == "says_distrusts" else "unsure"}

func _npc_line(speaker: String, family: String, slots: Dictionary, exchange: int) -> void:
    var options := ConversationSliceLines.variants(family, SocialExchange.style(sim.roster[speaker].attributes))
    var text := ConversationSliceLines.render(str(options[SocialExchange.roll(str(sim.rng.seed), family + speaker + str(exchange)) % options.size()]), slots)
    var line := {"speaker":speaker, "name":name_of(speaker), "text":text, "move":family, "act":"npc", "origin":"npc_exchange", "exchange":exchange, "tick":sim.tick}
    line_log.append(line)
    npc_log.append(line)

func npc_view_of(subject: String) -> String:
    var live: Dictionary = state.live
    if sim.roster.has(subject) and subject != live.npc and int(sim.social_state.owners[live.npc].edges[subject].scores[1]) > 550: return "trusts"
    return "seen" if not ConversationSelect.evidence(self, live.npc, subject).is_empty() else "unknown"

func npc_trusted_other() -> String:
    var live: Dictionary = state.live
    var best := ""
    var best_score := 550
    for id: String in sim.roster:
        if id == live.npc or id == live.player or sim.roster[id].tribe != sim.roster[live.npc].tribe or sim.roster[id].status != "active": continue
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

func _history(speaker: String, text: String, move: String, subject: String, act := "") -> void:
    line_log.append({"speaker":speaker, "name":name_of(speaker), "text":text, "move":move, "act":act,"origin":"player" if speaker==state.live.player else line_origin, "exchange":int(state.live.id)})
    state.live.history.append({"speaker":speaker, "name":name_of(speaker), "text":text, "move":move, "act":act,"origin":"player" if speaker==state.live.player else line_origin, "subject":subject, "day":sim.day(), "tick":sim.tick, "npc":speaker != state.live.player})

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
    if expectation.kind=="choose_topic" and move in ConversationMoves.ROWS:status="answered"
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
        "opinion_changed","correct_record":
            var refs: Array=live.get("evidence",[]).duplicate()
            remember(n,"opinion",p,4,{"pred":"explains_changed_view" if move=="opinion_changed" else "corrects_earlier_statement","args":[p,str(live.topic.get("subject",""))],"support":refs},"told",str(live.topic.get("subject","")))
        "stir_conflict":
            var claim:=remember(n,"opinion",p,3,{"pred":"says_distrusts","args":[subject,n],"basis":"speaker_suggestion"},"told",subject)
            host_truth({"speaker":p,"listener":n,"pred":"says_distrusts","about":subject,"stance":"false","intention":"stir_conflict"})
            ConversationObjectives.interpret(state.memory,n,claim,sim.day())
        "request_confidentiality":
            live["confidential"]=private_enough() and (int(ConversationObjectives.profile(sim,n).guard)<5 or int(sim.social_state.owners[n].edges[p].scores[1])>=600)
        "answer_trust":
            var said := remember(n, "opinion", p, 3, {"pred":"says_trusts", "args":[p, subject], "degree":"medium"}, "told", subject)
            remember(p, "opinion", n, 2, {"pred":"said_trusts", "args":[p, subject]}, "own_statement", subject)
            ConversationObjectives.interpret(state.memory, n, said, sim.day())
            sim._claim(n, p, subject, "trust_read", "slice:%d:%s" % [int(live.id), move], 1, "", 400)
            edge(n, p, [3, 2, 0, 6])
        "bluff_trust":
            # Said, not believed: the listener stores the claim; the falsity is
            # host-side only and never a player belief or a listener fact.
            var claim := remember(n, "opinion", p, 3, {"pred":"says_trusts", "args":[p, subject], "degree":"medium"}, "told", subject)
            remember(p, "opinion", n, 2, {"pred":"said_trusts", "args":[p, subject]}, "own_statement", subject)
            host_truth({"speaker":p, "listener":n, "pred":"says_trusts", "about":subject, "stance":"false"})
            ConversationObjectives.interpret(state.memory, n, claim, sim.day())
            edge(n, p, [3, 2, 0, 6])
        "answer_distrust", "like_not_trust", "trust_changing":
            var pred: String = {"answer_distrust":"says_distrusts", "like_not_trust":"says_likes_not_trusts", "trust_changing":"says_trust_falling"}[move]
            var claim := remember(n, "opinion", p, 3, {"pred":pred, "args":[p, subject]}, "told", subject)
            remember(p, "opinion", n, 2, {"pred":"said_" + pred.trim_prefix("says_"), "args":[p, subject]}, "own_statement", subject)
            ConversationObjectives.interpret(state.memory, n, claim, sim.day())
            edge(n, p, [2, 1, 0, 6])
        "trust_listener", "trust_you":
            remember(n, "opinion", p, 4, {"pred":"says_trusts", "args":[p, n]}, "told", n)
            edge(n, p, [4, 3, 0, 6])
        "give_reason", "share_observation":
            remember(n, "opinion", p, 3, {"pred":"reports_observed_event", "args":[subject,str(option.get("evidence_key",""))], "evidence":int(option.get("evidence", 0)), "event":str(option.get("evidence_key",""))}, "told", subject)
            sim._claim(n, p, subject, "assessment", "slice:%d:%s" % [int(live.id), move], 1, "", 350)
            edge(n, p, [2, 1, 0, 6])
        "agree_request", "decline_request", "defer_request":
            if live.get("practical_outcome",{}).get("outcome","")=="agreed":
                remember(n,"commitment",p,4,{"pred":"agreed_to_help","args":[p,str(live.practical_outcome.category)],"deadline_ticks":live.practical_outcome.get("deadline_ticks",0)},"told")
        "share_why_here":
            remember(n, "disclosure_personal", p, 4, {"pred":"says_here_for", "args":[p, "family"]}, "told")
            remember(p, "disclosure_personal", n, 4, {"pred":"said_here_for", "args":[p, "family"]}, "own_statement")
            edge(n, p, [4, 2, 0, 8])
        "strategy_preference":
            remember(n,"disclosure_strategic",p,4,{"pred":"says_concerned_about","args":[p,subject]},"told",subject)
            remember(p,"disclosure_strategic",n,4,{"pred":"said_concerned_about","args":[p,subject]},"own_statement",subject)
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
    if int(live.get("objective", 0)) > 0:
        ConversationObjectives.after_close(state, sim, live.npc, int(live.objective), ConversationFlow.next_goal(live) in ["", "preclose"])
    if live.history.size() > 1 and not introduced(live.player, live.npc) and live.met_at_open == "unmet": introduce()
    var pair: String = live.player + "|" + live.npc
    var shown: Array = state.shown.get(pair, [])
    shown.append(live.shown_keys.keys())
    state.shown[pair] = shown.slice(maxi(0, shown.size() - 2))
    for row: Dictionary in live.expectations:
        if row.status == "open": row.status = "suspended" if reason == "departure" else "lapsed"
    var camp: CampSimulation = sim.camps[sim.roster[live.player].location]
    if camp.conversations.get(live.player) == live.npc:
        if reason=="group":
            # G2a-2: the 1:1 becomes a group conversation (never a walk-out).
            sim._close_exchange(live.player,camp,"ended","group")
            sim.revision+=1
        elif reason=="natural_close":
            # An NPC's voluntary ending is not a player walk-out.
            sim._close_exchange(live.player,camp,"ended","partner")
            sim.revision+=1
        else:
            state.seq = int(state.seq) + 1
            sim.command(sim.player_id, {"kind":"talk.end", "actor":live.player, "target":live.npc, "id":("slice:%d:%d" % [int(live.id), int(state.seq)]).md5_text()},
                {"target":live.npc, "location":sim.roster[live.player].location, "distance":1.0, "accessible":true})
    state.archive.append({"id":int(live.id), "npc":live.npc, "reason":reason, "detail":detail, "beats":int(live.beats), "history":live.history.duplicate(true),
        "agenda":live.agenda.duplicate(true), "expectations":live.expectations.duplicate(true), "day":int(live.opened_day)})
    state.live = {}
    pending = {"need":null}
    return {"ok":true, "reason":"", "closed":reason, "detail":detail}

func _recalled_today(record_id: int) -> bool:
    var owner: String=state.live.npc
    for row: Dictionary in state.memory.ring.get(owner,[])+state.memory.ledger.get(owner,[]):
        if row.kind=="callback_used" and int(row.day)==sim.day() and row.prop.get("args",[]).has(record_id): return true
    return false
