class_name LocalGameSession
extends GameSession

const MAX_STEPS := 4
var island_object_observations: Dictionary = {"version":1,"owners":{}}
var physical_idols: PhysicalIdols
var island_poses: Dictionary = {}
var island_npc_talk: Dictionary = {}
var island_metrics := {"objective_calls":0,"objective_usec":0,"exchange_calls":0,"exchange_usec":0}
var island_slice: ConversationSlice
var _simulation: SeasonSimulation
var _principal: String
var _physical_location := ""
var _talk_observation: Dictionary = {}
var _accumulator := 0.0
var last_step_usec := 0
var paused := false
var practical_dialogue := false
var gathering_guard := Callable() # Trusted physical adapter; never serialized.
var _clock_mode: String = ConversationTuning.DEFAULT_CLOCK_MODE # player preference; never saved
## True when this session shares its world with other players. Held stops world
## time for everyone, so it is refused there (TM3).
var shared_world := false

func _init(simulation: SeasonSimulation, principal: String) -> void:
    _simulation = simulation
    _principal = principal

func submit(request: Dictionary) -> Dictionary:
    if island_slice!=null and request.get("kind")=="talk.begin" and request.get("actor")==_simulation.contestant_for(_principal) and not _simulation._receipts.has(str(request.get("actor",""))+":"+str(request.get("id",""))):
        if _simulation.unavailable.has(str(request.actor)) or not SocialInitiative.available(_simulation,str(request.get("target",""))):return {"id":str(request.get("id","")),"ok":false,"reason":"busy","event":{}}
    if paused and (str(request.get("kind", "")).begins_with("camp.") or str(request.get("kind", "")).begins_with("gather.")): return {"ok":false, "reason":"paused"}
    if paused and not practical_dialogue and request.get("kind")=="talk.practical": return {"ok":false,"reason":"paused"}
    var motive := str(_simulation.social_exchange.get("invitations",{}).get(_simulation.contestant_for(_principal),{}).get("m","")) if island_slice != null else ""
    var before := _simulation.revision
    var result := _simulation.command(_principal, request, _talk_observation)
    _talk_observation = {}
    if island_slice != null and result.get("ok",false):
        if result.event.get("type","")=="conversation_opened" and not island_slice.active():
            island_slice.open(str(result.event.with),"npc" if request.get("kind")=="talk.answer" else "player",motive)
        if request.get("kind")=="talk.choose":
            result.event.merge({"type":"conversation_beat","with":request.target,"ended":result.event.has("closed")})
        if _simulation.revision!=before and request.get("kind") in ["talk.begin","talk.answer","talk.choose"] and island_slice.active():
            var me:=_simulation.contestant_for(_principal)
            _simulation._bystanders(me,str(island_slice.state.live.npc),_simulation._live[me])
        sync_island_conversation()
    # Held charges only a fresh, accepted beat: a replayed receipt leaves the
    # revision unchanged and an invalid or stale command is not ok.
    var fresh: bool = result.get("ok", false) and _simulation.revision != before
    if fresh and request.get("kind") == "talk.request" and _simulation.ruleset_version >= 9 and _clock_mode == "held":
        # A practical-request answer is one conversational beat (consistent with talk.act).
        for i in int(ConversationTuning.CLOCK_MODES.held.charge):
            _simulation.advance(_physical_location)
    if fresh and (request.get("kind")=="talk.act" or island_slice!=null and request.get("kind") in ["talk.choose","talk.group"]) and _simulation.ruleset_version >= 9 and _clock_mode == "held":
        # Held (OD1): world time moves only by acts. A beat charges a fixed slice;
        # an accepted spend_time span runs to completion at once.
        var ticks: int = int(ConversationTuning.CLOCK_MODES.held.charge)
        if result.event.get("intent") == "spend_time" and result.event.get("response") == "engage": ticks = maxi(ticks, ConversationTuning.SPEND_TIME_SPAN_TICKS)
        for i in ticks:
            _simulation.advance(_physical_location)
    if island_slice==null or fresh or not result.get("ok",false):resolved.emit(result.duplicate(true))
    return result

func view(location: String) -> Dictionary:
    return _simulation.project(_principal, location)

func step(elapsed: float) -> void:
    if paused or (_simulation.ruleset_version >= 3 and elapsed > 1.0) or elapsed < 0:
        _accumulator = 0
        _simulation.clear_encounters()
        return
    # v9 conversation clock (OD1): the world keeps running at the chosen rate.
    # A pending approach card is a conversation moment too: in Held it holds the
    # clock (no lapse, CP1/TM3); in Relaxed and Live it lapses in world ticks.
    if in_conversation() or invitation_pending(): elapsed *= float(ConversationTuning.CLOCK_MODES[_clock_mode].k)
    var interval := SeasonSimulation.TICK_SECONDS
    _accumulator = minf(_accumulator + elapsed, interval * MAX_STEPS)
    if _accumulator < interval:
        return
    var started := Time.get_ticks_usec()
    while _accumulator >= interval:
        if gathering_guard.is_valid(): gathering_guard.call()
        _simulation.advance(_physical_location)
        sync_island_conversation()
        _accumulator -= interval
    last_step_usec = Time.get_ticks_usec() - started

func bind_physical_location(location: String) -> void:
    _simulation.social_observer=Callable()
    _simulation.dynamics_observer=Callable()
    _simulation.clear_encounters()
    _simulation.social_physical_locations.assign([location] if location!="" else [])
    _physical_location = location
    if _simulation.ruleset_version >= 3 and _simulation.camps.has(location):
        var camp: CampSimulation = _simulation.camps[location]
        for id: String in camp.people:
            var person: Dictionary = camp.people[id]
            if person.stage == "occupied" and _simulation.roster[id].controller == "human" and _simulation.ruleset_version >= 4:
                person["remaining"] = maxi(1, int(person.deadline) - _simulation.tick)
                person["needs_presence"] = true
            if _simulation.roster[id].controller == "ai" and person.stage == "occupied" and island_slice==null:
                person["remaining"] = maxi(1, int(person.deadline) - _simulation.tick)
                person.stage = "travel"
                person.deadline = _simulation.tick + 24

    if _simulation.ruleset_version >= 5 and island_slice==null:
        for actor: String in _simulation.gathering_state.actions.keys():
            if _simulation.roster[actor].location == location:
                _simulation.gathering_state.actions.erase(actor)
                _simulation.gathering_state.routes.erase(actor)
    _talk_observation = {}

func observe_talk(target: String, distance: float, accessible: bool) -> void:
    _talk_observation = {"location": _physical_location, "target": target,
        "distance": distance, "accessible": accessible}

func report_travel(id: String, activity: String, arrived: bool) -> bool:
    return _simulation.observe_travel(_physical_location, id, activity, arrived)

func checkpoint_pose(value: Dictionary) -> bool:
    if _physical_location != value.get("location") or _principal != _simulation.player_id or not GameStateData.pose(value):
        return false
    _simulation.pose = value.duplicate(true)
    _simulation.revision += 1
    return true

func checkpoint() -> Dictionary:
    return _simulation.snapshot() if _principal == _simulation.player_id else {}

func activity(location: String, id: String) -> Dictionary:
    # Hot path for local navigation. Returns only the projected activity fields.
    if _principal != _simulation.player_id or location != _physical_location:
        return {}
    if _simulation.ruleset_version >= 5 and _simulation.gathering_state.routes.has(id):
        var route: Dictionary = _simulation.gathering_state.routes[id]
        return {"activity":route.target, "stage":route.stage, "remaining":maxi(0,int(route.deadline)-_simulation.tick), "gathering":true, "point":route.position.duplicate(),"operation":route.operation}
    var person: Dictionary = _simulation.camps[location].people[id]
    return {"activity": person.activity, "stage": person.stage, "remaining":maxi(0, int(person.deadline) - _simulation.tick), "water_result":person.get("water_result", {}).duplicate(true)}

func arrivals(location: String) -> int:
    return _simulation.camps[location].arrivals

func ruleset_version() -> int:
    return _simulation.ruleset_version

func in_conversation() -> bool:
    return _simulation.ruleset_version >= 9 and (_simulation._live.has(_simulation.contestant_for(_principal)) or island_slice!=null and ConversationGroup.active(island_slice))

## UI_CONTRACT §2.1: the only conversation read surface (knowledge excluded, OD10).
func conversation_view() -> Dictionary:
    return _simulation.conversation_view(_principal, false)

func invitation_pending() -> bool:
    return _simulation.ruleset_version >= 9 and _simulation.social_exchange.invitations.has(_simulation.contestant_for(_principal))

func clock_mode() -> String:
    return _clock_mode

## Modes this session offers, in ConversationTuning.CLOCK_ORDER (no Held when shared).
func clock_modes() -> Array:
    return ConversationTuning.CLOCK_ORDER.filter(func(mode: String) -> bool: return mode!="held" or not shared_world)

func set_clock_mode(mode: String) -> bool:
    if not ConversationTuning.CLOCK_MODES.has(mode): return false
    if mode == "held" and shared_world: return false
    _clock_mode = mode
    return true

func current_tick() -> int:
    return _simulation.tick

func current_day() -> int:
    return _simulation.day()

func set_paused(value: bool, allow_practical_dialogue := false) -> void:
    practical_dialogue=value and allow_practical_dialogue
    if paused == value: return
    if value and _simulation.ruleset_version >= 5 and island_slice==null:
        _simulation.gathering_state.actions.clear()
        _simulation.gathering_state.routes.clear()
    _simulation.clear_encounters()
    paused = value
    _accumulator = 0

func observe_site(site: String, distance: float, accessible: bool) -> void:
    _talk_observation = {"location":_physical_location, "site":site, "distance":distance, "accessible":accessible}

## SPEC 5.3: scene-only states the simulation cannot see (swimming, diving)
## make the controlled contestant unavailable for approaches. Like the dynamics
## observer it is a host input re-sent every frame, never saved.
func observe_player_unavailable(reason: String) -> void:
    var actor := _simulation.contestant_for(_principal)
    if actor.is_empty(): return
    if reason.is_empty(): _simulation.unavailable.erase(actor)
    else: _simulation.unavailable[actor]=reason

func observe_safe_land(safe: bool) -> void:
    _talk_observation = {"location":_physical_location, "safe_land":safe}

func reconcile_player_presence(site: String, accessible: bool) -> void:
    if _simulation.ruleset_version < 4: return
    var actor := _simulation.contestant_for(_principal)
    var camp: CampSimulation = _simulation.camps[_physical_location]
    var person: Dictionary = camp.people[actor]
    if not person.has("needs_presence"): return
    person.erase("needs_presence")
    if accessible and person.activity == site:
        person.deadline = _simulation.tick + int(person.remaining)
        person.erase("remaining")
    else:
        camp.interrupt(actor, _simulation.tick)
    _simulation.reconcile_equipment()

func controlled_activity() -> Dictionary:
    var actor := _simulation.contestant_for(_principal)
    if actor.is_empty() or _simulation.ruleset_version < 3: return {}
    return activity(_physical_location, actor)

func observe_gathering(target: String, position: Array, accessible: bool, safe: bool, landing_clear := false) -> void:
    _talk_observation = {"location":_physical_location, "target":target, "position":position, "accessible":accessible, "safe_land":safe,"landing_clear":landing_clear}

func gathering_presence(actor: String, position: Array, safe: bool, accessible: bool, landing_clear := false) -> void:
    if _simulation.ruleset_version < 5 or not _simulation.gathering_state.actions.has(actor): return
    var action: Dictionary = _simulation.gathering_state.actions[actor]
    var row := CampGathering.target(_simulation.gathering_state, action.target)
    if (action.operation=="harvest" and not landing_clear) or not safe or not accessible or not CampGathering.point(position) or row.is_empty() or (CampGathering.distance(position, row.position) > 2.0 and not (action.target == CampGathering.held(_simulation.gathering_state, actor) and action.operation in ["place", "unload","tool.place","tool.return"])) or CampGathering.distance(position, action.position) > .35:
        CampGathering.cancel(_simulation.gathering_state, actor)
        _simulation.gathering_state.routes.erase(actor)

func report_gathering_position(actor: String, position: Array, safe: bool) -> void:
    if _simulation.ruleset_version < 5 or not _simulation.roster.has(actor) or _simulation.roster[actor].location != _physical_location or not CampGathering.point(position) or not safe: return
    _simulation.gathering_state.positions[actor] = position.duplicate()

func report_gathering_arrival(actor: String, position: Array, safe: bool, arrived: bool, landing_clear := false) -> bool:
    if _simulation.ruleset_version < 5 or not _simulation.roster.has(actor) or _simulation.roster[actor].location != _physical_location: return false
    if not arrived:
        _simulation.gathering_state.routes.erase(actor)
        CampGathering.cancel(_simulation.gathering_state,actor)
        _simulation.camps[_physical_location].people[actor].deadline = _simulation.tick+20
        return true
    var state: Dictionary=_simulation.gathering_state
    if arrived and not safe and state.has("harvesting") and state.routes.has(actor) and state.routes[actor].operation=="tool.place":
        var tool := CampHarvesting.held(state.harvesting,actor)
        if tool!="": state.routes[actor]=GatheringJobs.job("tool.return",tool,CampGathering.STOCKPILE,state.positions[actor],_simulation.tick,.95)
        _simulation.revision+=1
        return false
    return GatheringJobs.arrived(_simulation.gathering_state,_simulation.roster,actor,position,safe,_simulation.tick,_simulation.water_state.reservations,CampHarvesting.cadence(_simulation.roster[actor].get("attributes",{}),_simulation.conditions[actor]) if _simulation.ruleset_version>=6 else CampHarvesting.CADENCE,landing_clear)

func release_unsafe_gathering_load(actor: String) -> bool:
    if _simulation.ruleset_version<5 or not _simulation.roster.has(actor) or _simulation.roster[actor].location!=_physical_location: return false
    var released:=CampGathering.release_to_last_land(_simulation.gathering_state,actor)
    if released: _simulation.revision+=1
    return released

func bind_social_observer(observer: Callable) -> void:
    _simulation.social_observer=observer

func controls_actor(actor: String) -> bool:
    return _simulation.contestant_for(_principal)==actor

func bind_dynamics_observer(observer: Callable) -> void:
    _simulation.dynamics_observer=observer
    _simulation.clear_encounters()

## M5 attaches the existing engine to this session's sole season authority.
func enable_island_conversations(saved: Dictionary = {}) -> void:
    island_slice = ConversationSlice.new(_simulation,saved)
    island_slice.island_mode=true
    _simulation.slice_objectives=func(npc: String)->Dictionary:
        var started:=Time.get_ticks_usec()
        var result:=island_slice.objective_boundary(npc)
        island_metrics.objective_calls+=1
        island_metrics.objective_usec+=Time.get_ticks_usec()-started
        return result
    _simulation.slice_npc_record=_island_record_npc_exchange
    _simulation.slice_npc_exchange=func(a: String,b: String,intention: Dictionary) -> Dictionary:
        var row:=ConversationObjectives.pursuing_for(island_slice.state,a,b)
        if not _simulation._direct_presence(a,b):return {"ok":false}
        var started:=Time.get_ticks_usec()
        var result: Dictionary
        if row.is_empty():
            # Preserve legitimate existing motives when M4 has no objective.
            # The existing resolver remains the authority; capture only actual
            # emitted words, not invented semantic interpretations.
            var beats:=_simulation._npc_exchange(a,b,intention)
            result={"ok":beats>0}
            if beats>0:SocialInitiative.note(_simulation,a,b,str(intention.m),"exchange",str(intention.ev))
        else:result=island_slice.npc_exchange(a,b,row)
        island_metrics.exchange_calls+=1
        island_metrics.exchange_usec+=Time.get_ticks_usec()-started
        if result.ok:
            if _simulation.roster[a].location==_physical_location:island_npc_talk={"a":a,"b":b,"until":_simulation.tick+8}
            island_slice.observe_owned_sightings(_simulation.contestant_for(_principal))
        return result

func sync_island_conversation(physical := false) -> void:
    if island_slice==null:return
    var me:=_simulation.contestant_for(_principal)
    if physical and _simulation.social_exchange.invitations.has(me):
        var card: Dictionary=_simulation.social_exchange.invitations[me]
        if _simulation.unavailable.has(me) or not _simulation._direct_presence(me,str(card.from)):
            _simulation._answer_invitation(me,"lapse","separated",_simulation._separation_by(me,str(card.from),false))
            _simulation.revision+=1
    if physical and ConversationGroup.sync_presence(island_slice): _simulation.revision+=1
    if not island_slice.active(): return
    var live: Dictionary=island_slice.state.live
    var venue: CampSimulation=_simulation.camps[_simulation.roster[live.player].location]
    if physical and venue.conversations.get(live.player)==live.npc and not _simulation._direct_presence(live.player,live.npc):
        _simulation._close_exchange(live.player,venue,"left",_simulation._separation_by(live.player,live.npc))
        _simulation.revision+=1
    if venue.conversations.get(live.player)!=live.npc:
        island_slice._finish_close("departure","engine_closed")


func close_island_conversations() -> void:
    if physical_idols!=null:
        physical_idols.contact=Callable()
        physical_idols.host=null
        physical_idols=null
    if island_slice==null:return
    _simulation.slice_command=Callable()
    _simulation.slice_view=Callable()
    _simulation.slice_objectives=Callable()
    _simulation.slice_engaged=Callable()
    _simulation.slice_group_view=Callable()
    _simulation.slice_npc_exchange=Callable()
    _simulation.slice_npc_record=Callable()
    island_slice.sim=null
    island_slice=null


func _island_record_npc_exchange(a: String,b: String,live: Dictionary) -> void:
    for line: Dictionary in live.transcript:
        var speaker: String=str(line.get("speaker",""))
        if speaker not in [a,b]:continue
        var intent: String=str(line.get("intent",""))
        var response: String=str(line.get("response",""))
        var significance:=ConversationCatalog.retention(intent,response) if ConversationCatalog.INTENTS.has(intent) else 1
        for owner: String in [a,b]:
            var own:=owner==speaker
            ConversationMemory.remember(island_slice.state.memory,owner,{"kind":"shared_experience","class":"chatter","counterparty":b if owner==a else a,"channel":"own_statement" if own else "told","source":"" if own else speaker,"chain":[] if own else [speaker],"day":_simulation.day(),"tick":_simulation.tick,"place":_simulation.roster[owner].location,"sig":significance,"prop":{"pred":"heard_utterance","args":[speaker],"intent":intent,"response":response,"text":str(line.get("text",""))}})
        var captured: Dictionary={"speaker":speaker,"name":island_slice.name_of(speaker),"text":str(line.get("text","")),"move":intent,"act":"npc","origin":"npc_exchange","exchange":"legacy:%d"%int(live.id),"tick":_simulation.tick}
        island_slice.line_log.append(captured)
        island_slice.npc_log.append(captured)
    _simulation._bystanders(a,b,{"privacy":"open","seen":{}})
