class_name SeasonSimulation
extends RefCounted
## Scene-free rule owner. Local and future dedicated hosts supply trusted physical observations.

const RULESET := "technical-season"
const RULESET_VERSION := 1
const TICK_SECONDS := .25
const TICKS_PER_DAY := 2400
const MAX_TICK := 1_000_000_000
const REACH := 2.65
## Movement (m) that counts as walking away for attribution; below it is jitter.
const WALK_AWAY_EPSILON := 0.25

var configuration: Dictionary = {}
var ruleset_version := 1
var opening: Dictionary = {}
var calendar_seconds := 0
var conditions: Dictionary = {}
var water_state: Dictionary = {}
var gathering_state: Dictionary = {}
var social_state: Dictionary = {}
var tribal_dynamics: Dictionary = {}
var social_exchange: Dictionary = {} # v9 conversations (Phase 5E)
var _live: Dictionary = {} # transient human exchanges by actor; never serialized
var _closed: Dictionary = {} # transient last close {with, status} per actor for the UI view
var _talk_anchor: Dictionary = {} # transient: abstract-camp anchor of each side of a live v9 talk
var _talk_origin: Dictionary = {} # transient: where/what each side was when a v9 talk or card opened (walk-away attribution)
var _recalled: Dictionary = {} # transient "actor:target" -> day of the last recall opener (never saved)
var _invite_closed: Dictionary = {} # transient last invitation outcome {from, status} per human for the UI view
var _talk_keys: Dictionary = {} # transient memo for _talk_key (pure hash); never saved
var _tick_memo: Dictionary = {} # transient per-tick memo of pure reads (practical urgency/feasibility); never saved
var _tick_memo_at := -1
var _npc_talk_at := -1 # transient: tick of the last NPC-NPC exchange (one per tick; only read within that tick)
var unavailable: Dictionary = {} # transient host input: actor -> scene reason (e.g. swimming); never saved
var initiative_profile := "" # transient test override of the phase activity profile (NI14); never saved
var dynamics_observer := Callable() # trusted (owner,subject,location,mode)
var encounter_samples: Dictionary = {} # transient, cleared at scene/suspend boundaries
var social_observer := Callable() # Trusted local scene callback, never serialized.
var social_physical_locations: Array[String] = []
var transaction_state := {"sequence":0}
var _profiles: Dictionary = {}
var season_id: String
var player_id: String
var roster: Dictionary
var camps: Dictionary[String, CampSimulation] = {}
var tick := 0
var revision := 0
var pose: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _receipts: Dictionary = {}
# Explicit M2 adapter; absent in ordinary v8/v9 seasons and never serialized.
var slice_command := Callable()
## Phase 5G G2a-2: group membership (unavailable for other initiatives) and the
## group view; both unset unless a ConversationSlice is attached.
var slice_engaged := Callable()
var slice_group_view := Callable()
var slice_view := Callable()
## v10 only (M4): objective self-evaluation at the initiative boundary.
var slice_objectives := Callable()
var slice_npc_record := Callable() # M5 owner-memory adapter for genuine legacy exchanges.
var slice_npc_exchange := Callable() # M5 live adapter only; unset in normal seasons.
var slice_positions_known := false
## Catalog metadata rebuilt on configure/restore; no v8/v9 snapshot change.
var gameplay_styles: Dictionary = {}

func _init(owner_id: String, season: String, seed_value: int, owners: Dictionary = {}) -> void:
    player_id = owner_id
    season_id = season
    roster = SeasonCatalog.roster(owner_id, owners)
    rng.seed = seed_value
    for location: String in SeasonCatalog.LOCATIONS:
        camps[location] = CampSimulation.new()
    for id: String in roster:
        camps[roster[id].location].add(id, SeasonCatalog.FIRST_ACTIVITIES.get(id, "") if roster[id].controller == "ai" else "")

func advance(physical_location: String) -> void:
    advance_locations([physical_location])

func advance_locations(physical_locations: Array[String]) -> void:
    if not slice_positions_known: social_physical_locations=physical_locations.duplicate()
    if tick >= MAX_TICK:
        return
    if ruleset_version >= 5:
        CampGathering.dawn(gathering_state, day(), roster)
        if ruleset_version >= 6:
            CampHarvesting.advance(gathering_state,tick+1,day())
            for actor: String in roster:
                var urgent: bool = roster[actor].status!="active" or int(conditions[actor].energy)<25*LivingCampRules.SCALE or int(conditions[actor].hydration)<25*LivingCampRules.SCALE
                if urgent and (roster[actor].status!="active" or CampHarvesting.held(gathering_state.harvesting,actor)!=""):
                    CampGathering.cancel(gathering_state,actor)
                    gathering_state.routes.erase(actor)
                    CampGathering.release_to_last_land(gathering_state,actor)
        # JSON key sorting must not change same-tick reservation outcomes.
        # The canonical roster order is preserved on restore, including for AI/humans.
        for actor: String in roster:
            if not gathering_state.actions.has(actor): continue
            var a: Dictionary = gathering_state.actions[actor]
            # Physical adapters refresh reach every simulation tick. Offscreen actions
            # are driven only after abstract arrival by the same scheduler.
            if tick + 1 >= int(a.deadline):
                CampGathering.complete(gathering_state, roster, actor, tick + 1, day(), opening.tribal_inventory, transaction_state, season_id)
                if ruleset_version>=7: _social_commits(tick+1,a.position)
                gathering_state.routes.erase(actor)
                if ruleset_version>=6 and roster[actor].controller=="ai": camps[roster[actor].location].people[actor].deadline=tick+1
    tick += 1
    revision += 1
    if ruleset_version >= 3: calendar_seconds += LivingCampRules.STEP_SECONDS
    if ruleset_version >= 4:
        for stats: Dictionary in water_state.statistics.values():
            if stats.day != day():
                stats.day = day()
                stats.daily_milli = 0
    for id: String in roster:
        var person: Dictionary = roster[id]
        if person.status != "active": continue
        var camp := camps[person.location]
        if ruleset_version >= 5 and gathering_state.routes.has(id):
            var route: Dictionary = gathering_state.routes[id]
            var resource_target := CampGathering.target(gathering_state,route.target)
            var stale: bool = resource_target.is_empty()
            if not stale and route.operation in ["pickup","insert"]:
                stale = CampGathering.distance(route.position,resource_target.position) > .001 or resource_target.get("carrier","") != "" or resource_target.get("state","ground") != "ground"
            if stale or route.stage == "occupied" and not gathering_state.actions.has(id):
                gathering_state.routes.erase(id)
                CampGathering.cancel(gathering_state,id)
                camp.people[id].deadline = tick + 20
                continue
            LivingCampRules.advance(conditions[id], "light" if route.stage == "travel" else "strenuous")
            if route.stage == "travel":
                if not physical_locations.has(person.location) and tick >= int(route.deadline):
                    GatheringJobs.arrived(gathering_state, roster, id, route.position, true, tick, water_state.reservations,CampHarvesting.cadence(person.get("attributes",{}),conditions[id]) if ruleset_version>=6 else CampHarvesting.CADENCE,true)
                elif tick > int(route.deadline) + 240:
                    gathering_state.routes.erase(id)
                    camp.people[id].deadline = tick + 20
            continue
        if ruleset_version >= 5 and gathering_state.actions.has(id):
            LivingCampRules.advance(conditions[id], "strenuous")
            continue
        var activity: Dictionary = camp.people[id]
        if activity.get("needs_presence", false): continue
        if ruleset_version >= 3:
            var effort := "light" if ruleset_version>=5 and CampGathering.held(gathering_state,id)!="" else LivingCampRules.effort(activity.activity, activity.stage)
            LivingCampRules.advance(conditions[id],effort)
        var water_mode := str(activity.get("water_mode", "personal"))
        if ruleset_version >= 4 and activity.stage == "waiting" and tick >= int(activity.deadline) and person.controller == "ai":
            if int(conditions[id].hydration) <= 75 * LivingCampRules.SCALE and not camp.conversations.values().has(id):
                drink_canteen(id)
        if ruleset_version >= 5 and person.controller == "ai" and activity.stage == "waiting" and tick >= int(activity.deadline) and not camp.conversations.values().has(id):
            var held := CampGathering.held(gathering_state,id)
            if held != "":
                var continuation := GatheringJobs.route(gathering_state,roster,opening.tribal_inventory,id,tick,float(_profiles[id].ability))
                if int(conditions[id].energy) < 25*LivingCampRules.SCALE or int(conditions[id].hydration) < 25*LivingCampRules.SCALE:
                    continuation=GatheringJobs.job("place",held,gathering_state.positions[id],gathering_state.positions[id],tick,1.0)
                if not continuation.is_empty():
                    gathering_state.routes[id]=continuation
                    continue
        var previous: String = activity.activity
        var traveling: bool = activity.stage == "travel"
        var resuming: bool = activity.has("remaining")
        var performing: bool = activity.stage == "occupied"
        if ruleset_version >= 3 and activity.stage == "waiting" and tick >= int(activity.deadline):
            _profiles[id]["food_available"] = opening.tribal_inventory[person.tribe].values().any(func(item: Dictionary) -> bool: return item.type in ["coconut", "fruit"] and int(item.quantity) > 0)
        if ruleset_version >= 4:
            _profiles[id]["water_available"] = PersonalWater.needed(water_state, roster, id, "personal") or PersonalWater.needed(water_state, roster, id, "tribal")
            _profiles[id]["canteen_ml"] = water_state.canteens[id]
        if ruleset_version>=8 and person.controller=="ai":
            if performing and tick>=int(activity.deadline): _npc_practical(id)
            if ruleset_version>=9 and performing and tick>=int(activity.deadline): _initiative_boundary(id)
            _profiles[id]["practical_preference"]=_practical_preference(id)
            # Steering is read only when the activity chooser runs (waiting, deadline
            # passed); derive it there instead of every tick (same value, performance).
            if ruleset_version>=9 and activity.stage=="waiting" and tick>=int(activity.deadline):
                if social_exchange.intentions.has(id): _profiles[id]["social_preference"]=SocialInitiative.preference(self,id)
                elif _profiles[id].has("social_preference"): _profiles[id].erase("social_preference")
        if person.controller == "ai" and slice_engaged.is_valid() and bool(slice_engaged.call(id)):
            camp.people[id].deadline = int(camp.people[id].deadline) + 1  # held in a group, like a 1:1 partner
        elif person.controller == "ai" or ruleset_version >= 3 and performing:
            camp.schedule(id, tick, physical_locations.has(person.location), rng, conditions.get(id, {}), _profiles.get(id, {}))
        if ruleset_version >= 5 and traveling and activity.stage=="occupied" and not physical_locations.has(person.location):
            gathering_state.positions[id]=GatheringPaths.activity_point(activity.activity)
        if ruleset_version >= 5 and person.controller == "ai" and activity.activity == "work" and activity.stage == "travel" and not resuming:
            var carry := CampGathering.held(gathering_state,id)
            var skill := .4 * LivingCampRules.rating(person.get("attributes",{}),"strength") + .3 * LivingCampRules.rating(person.get("attributes",{}),"endurance") + .3 * float(_profiles[id].work)
            var route := GatheringJobs.route(gathering_state,roster,opening.tribal_inventory,id,tick,skill)
            camp.interrupt(id,tick)
            if not route.is_empty(): gathering_state.routes[id] = route
            else: camp.people[id].deadline = tick + 20
        if ruleset_version >= 4 and previous != "spring" and activity.activity == "spring" and not activity.has("water_mode"):
            var mode := "tribal" if PersonalWater.needed(water_state, roster, id, "tribal") and rng.randf() < float(_profiles[id].work) * .75 else "personal"
            if ruleset_version>=8 and _practical_preference(id)=="spring": mode="tribal"
            if not _water_activity(id, mode): camp.interrupt(id, tick)
        if ruleset_version >= 3 and not resuming and traveling and activity.stage == "occupied" and activity.activity in ["work", "fire", "trail"]:
            activity.deadline = tick + ceili(float(LivingCampRules.DURATION[activity.activity]) / LivingCampRules.efficiency(conditions[id]))
        if ruleset_version >= 3 and performing and activity.stage == "waiting":
            if previous == "spring":
                if ruleset_version >= 4:
                    var result := PersonalWater.complete(water_state, roster, id, water_mode, tick, day())
                    if ruleset_version>=7: _social_commits(tick)
                    if person.controller == "human": activity["water_result"] = result
                else: recover(id, "water", true)
            elif previous == "shore" and conditions[id].nutrition < 85 * LivingCampRules.SCALE:
                if not recover(id, "coconut"): recover(id, "fruit")

    if ruleset_version>=8:
        TribalDynamics.expire(tribal_dynamics,tick)
        if tick%8==0: _encounters()
    if ruleset_version>=9:
        if tick%8==0: SocialExchange.expire(social_exchange,day())
        _invitations_tick()
        if tick%ConversationTuning.INTENTION_STEP_TICKS==0: _intentions_step()
        _advance_exchanges()
    reconcile_equipment()

func observe_travel(location: String, id: String, activity: String, arrived: bool) -> bool:
    var person: Dictionary = roster.get(id, {})
    if person.get("controller") != "ai" or person.get("location") != location or person.get("status") != "active":
        return false
    var camp := camps[location]
    var resuming: bool = camp.people[id].has("remaining")
    var changed := camp.arrived(id, activity, tick, rng) if arrived else camp.travel_failed(id, activity, tick)
    if changed and arrived and not resuming and ruleset_version >= 3 and activity in ["work", "fire", "trail"]:
        camp.people[id].deadline = tick + ceili(float(LivingCampRules.DURATION[activity]) / LivingCampRules.efficiency(conditions[id]))
    if changed and arrived and ruleset_version >= 4 and activity == "spring":
        camp.people[id].deadline = tick + (int(camp.people[id].get("water_ticks", 16)) if not resuming else maxi(1, int(camp.people[id].deadline) - tick))
    reconcile_equipment()
    revision += int(changed)
    return changed

func command(principal: String, request: Dictionary, observation: Dictionary) -> Dictionary:
    var actor: Variant = request.get("actor")
    var id: Variant = request.get("id")
    if actor is not String or actor.is_empty() or actor != contestant_for(principal):
        return _result(id, false, "not_owned")
    if id is not String or not GameStateData.identity(id):
        return _result("", false, "invalid_id")
    var receipt_key: String = actor + ":" + id
    if _receipts.has(receipt_key):
        return _receipts[receipt_key].duplicate(true)
    if ruleset_version >= 5 and str(request.get("kind", "")).begins_with("gather."):
        return gathering_command(actor, request, observation)
    if ruleset_version >= 3 and str(request.get("kind", "")).begins_with("camp."):
        return _camp_command(actor, request, observation)
    var target: Variant = request.get("target")
    var camp := camps[roster[actor].location]
    if target is not String or target == actor or not camp.people.has(target) or roster[target].status != "active" \
            or roster[target].controller != "ai":
        return _result(id, false, "invalid_target")
    var kind: Variant = request.get("kind")
    var event := {}
    match kind:
        "talk.choose":
            if not slice_command.is_valid(): return _result(id,false,"unknown_command")
            if observation.get("target")!=target or observation.get("location")!=roster[actor].location or observation.get("accessible")!=true or not GameStateData.number(observation.get("distance"),0,REACH): return _result(id,false,"unavailable")
            var choice: Dictionary = slice_command.call(request)
            if not choice.get("ok",false): return _result(id,false,str(choice.get("reason","invalid_choice")),choice)
            event = choice
        "talk.group":
            if not slice_command.is_valid(): return _result(id,false,"unknown_command")
            if observation.get("location")!=roster[actor].location: return _result(id,false,"unavailable")
            var group_choice: Dictionary = slice_command.call(request)
            if not group_choice.get("ok",false): return _result(id,false,str(group_choice.get("reason","invalid_choice")),group_choice)
            event = group_choice
        "talk.begin":
            if ruleset_version >= 5 and (gathering_state.routes.has(target) or gathering_state.actions.has(target) or CampGathering.held(gathering_state,target)!=""):
                return _result(id,false,"busy")
            if camp.conversations.has(actor) or camp.conversations.values().has(target) or observation.get("target") != target \
                    or observation.get("location") != roster[actor].location \
                    or not GameStateData.number(observation.get("distance"), 0, REACH) \
                    or observation.get("accessible") != true:
                return _result(id, false, "unavailable")
            # Working side by side is the shared context for spend_time (CC8); captured
            # before the interrupt below releases both activities.
            var shared: String=""
            if ruleset_version>=9 and not str(camp.people[actor].activity).is_empty() and camp.people[actor].activity==camp.people[target].activity \
                    and camp.people[actor].stage=="occupied" and camp.people[target].stage=="occupied":
                shared=str(camp.people[actor].activity)
            if ruleset_version >= 5:
                CampGathering.cancel(gathering_state, actor)
                CampGathering.cancel(gathering_state, target)
                gathering_state.routes.erase(actor)
                gathering_state.routes.erase(target)
            if ruleset_version >= 3:
                if ruleset_version>=9: _hold_talk_anchors(actor,target)
                camp.interrupt(actor, tick)
                camp.interrupt(target, tick)
            camp.conversations[actor] = target
            event = {"type": "conversation_opened", "with": target}
            if ruleset_version>=9:
                var privacy: String=str(request.get("privacy","open"))
                if privacy not in ConversationCatalog.PRIVACY: privacy="open"
                _live[actor]={"id":SocialExchange.issue(social_exchange),"partner":target,"beats":0,"reads":0,"content":false,"source_withheld":false,"privacy":privacy,"opened":tick,"transcript":[],"last":"",
                    "shared":shared,"seen":{},"span_until":-1,"span_decay":100}
                _closed.erase(actor)
                _mark_origin(actor,target)
                var recall := _recall(actor,target)
                var opening := recall
                if not recall.is_empty(): _live[actor].transcript.append({"speaker":target,"intent":"_recall","response":"engage","text":recall})
                else:
                    # The partner's greeting, so a conversation never opens empty (UI_CONTRACT §2.2).
                    var greet_view := knowledge_view(target,actor,"check_in","",_live[actor])
                    var greet := ConversationTemplates.pick("_greet","engage",SocialExchange.style(greet_view.ratings),SocialExchange.band(greet_view),SocialExchange.roll(str(rng.seed),actor+":"+target+":"+str(tick)+":greet"))
                    if not greet.is_empty():
                        opening=ConversationTemplates.render(greet,{"condition":_condition_word(target)})
                        _live[actor].transcript.append({"speaker":target,"intent":"_greet","response":"engage","text":opening})
                event.merge({"exchange":_ref(actor,int(_live[actor].id)),"step":0,"reply":opening,"recall":not recall.is_empty()})
        "talk.answer":
            # M3 approach card: exactly three answers (UI_CONTRACT §5). Every
            # human response is an explicit command (CP1); replays hit _receipts.
            if ruleset_version<9: return _result(id,false,"unknown_command")
            var invitation: Dictionary=social_exchange.invitations.get(actor,{})
            if invitation.is_empty() or invitation.from!=target or request.get("token")!=_ref(actor,int(invitation.tok)): return _result(id,false,"stale")
            var answer: String=str(request.get("answer",""))
            if answer not in SocialInitiative.ANSWERS: return _result(id,false,"invalid_answer")
            if answer=="accept" and (unavailable.has(actor) or not _direct_presence(actor,target) or camp.conversations.has(actor) or camp.conversations.values().has(target)):
                _answer_invitation(actor,"lapse","separated",_separation_by(actor,target,false))
                revision+=1
                return _result(id,false,"left")
            event=_answer_invitation(actor,answer)
        "talk.request":
            # NPC-initiated practical request (UI_CONTRACT §5.3): explicit player
            # consent only; agree goes through the 5D agreement path, nothing else.
            if ruleset_version<9: return _result(id,false,"unknown_command")
            var live: Dictionary=_live.get(actor,{})
            if live.is_empty() or live.partner!=target or camp.conversations.get(actor)!=target: return _result(id,false,"invalid_conversation_action")
            if request.get("exchange")!=_ref(actor,int(live.id)) or str(live.get("request","")).is_empty(): return _result(id,false,"stale")
            var answer: String=str(request.get("answer",""))
            if answer not in ConversationTuning.REQUEST_ANSWERS: return _result(id,false,"invalid_answer")
            # Same presence revalidation as talk.act: a stale answer resolves nothing
            # in 5D (no agreement, attempt or answer record); the talk closes as left.
            if unavailable.has(actor) or not _direct_presence(actor,target):
                var by := _separation_by(actor,target)
                _close_exchange(actor,camp,"left",by)
                revision+=1
                return _result(id,false,"left",{"type":"conversation_closed","with":target,"status":"left","by":by})
            event=_answer_request(actor,target,answer,live)
        "talk.practical":
            if ruleset_version<8 or request.get("expected_revision")!=revision or camp.conversations.get(actor)!=target or not _direct_presence(actor,target):
                return _result(id,false,"unavailable")
            var category: String=str(request.get("category",""))
            if category not in practical_options(actor,target): return _result(id,false,"unavailable")
            var response := practical_request(actor,target,category)
            event={"type":"practical_reply","with":target,"reply":response}
        "talk.act":
            if ruleset_version<9: return _result(id,false,"unknown_command")
            var live: Dictionary=_live.get(actor,{})
            if live.is_empty() or camp.conversations.get(actor)!=target or live.partner!=target:
                return _result(id,false,"invalid_conversation_action")
            if request.get("exchange")!=_ref(actor,int(live.id)) or request.get("step")!=live.beats: return _result(id,false,"stale")
            if not _direct_presence(actor,target):
                var by := _separation_by(actor,target)
                _close_exchange(actor,camp,"left",by)
                revision+=1
                return _result(id,false,"left",{"type":"conversation_closed","with":target,"status":"left","by":by})
            event=_beat(actor,target,str(request.get("intent","")),str(request.get("subject","")),live,camp)
            if event.is_empty(): return _result(id,false,"unavailable")
        "talk.respond":
            var topic: Variant = request.get("topic")
            if ruleset_version>=9: return _result(id,false,"invalid_conversation_action")
            if camp.conversations.get(actor) != target or topic is not String or not CampSimulation.TOPICS.has(topic):
                return _result(id, false, "invalid_conversation_action")
            for record: Dictionary in camp.people[actor].journal:
                if record.id == id:
                    return _result(id, true, "", {"type": "conversation_reply", "with": record.with, "reply": record.reply})
            var reply := camp.respond(actor, target, topic, tick, id)
            if ruleset_version>=7:
                for owner: String in [actor,target]:
                    _remember(owner,target if owner==actor else actor,5,"talk:"+(actor+":"+id).sha256_text(),tick,day(),roster[actor].location,"participant",0,"",0,topic)
            event = {"type": "conversation_reply", "with": target, "reply": reply}
        "talk.end":
            if camp.conversations.get(actor) != target:
                return _result(id, false, "invalid_conversation_action")
            if ruleset_version>=9: _walkout(actor)
            camp.conversations.erase(actor)
            _live.erase(actor)
            _talk_origin.erase(actor)
            _talk_origin.erase(target)
            if ruleset_version>=9: _closed[actor]={"with":target,"status":"ended","by":"player"}
            event = {"type": "conversation_closed", "with": target}
            if ruleset_version>=9: event["by"]="player"
        _:
            return _result(id, false, "unknown_command")
    reconcile_equipment()
    revision += 1
    var result := _result(id, true, "", event)
    _receipts[receipt_key] = result.duplicate(true)
    if _receipts.size() > CampSimulation.MAX_RECORDS:
        _receipts.erase(_receipts.keys().front())
    return result

func _result(id: Variant, ok: bool, reason: String, event := {}) -> Dictionary:
    return {"id": str(id), "ok": ok, "reason": reason, "revision": revision, "event": event}

func project(principal: String, location: String, include_knowledge := true) -> Dictionary:
    var actor := contestant_for(principal)
    if actor.is_empty() or location != roster[actor].location:
        return {}
    var cast := {}
    var camp := camps[location]
    for id: String in camp.people:
        var person: Dictionary = camp.people[id]
        cast[id] = {"name": roster[id].name, "activity": person.activity, "stage": person.stage}
        if ruleset_version >= 5 and gathering_state.routes.has(id):
            var route: Dictionary = gathering_state.routes[id]
            cast[id].merge({"activity":route.target,"stage":route.stage,"gathering":true,"point":route.position.duplicate()},true)
    var tribe_name: String = roster[actor].tribe
    var tribe_color := "white"
    for tribe: Dictionary in configuration.get("tribes", []):
        if tribe.id == roster[actor].tribe:
            tribe_name = tribe.name
            tribe_color = tribe.color
    var projection := {"season_id": season_id, "revision": revision, "tick": tick, "day": day(),
        "phase": "camp", "cast": cast, "objects": camp.objects.duplicate(true),
        "controlled": actor, "pose": pose.duplicate(true),
        "knowledge": camp.people[actor].journal.duplicate(true) if include_knowledge else [],
        "tribe":roster[actor].tribe, "tribe_name":tribe_name, "tribe_color":tribe_color, "supplies":camp_supplies(actor),
        "marooning_season":ruleset_version >= 2, "calendar":LivingCampRules.calendar(calendar_seconds) if ruleset_version >= 3 else {},
        "condition":conditions.get(actor, {}).duplicate(true),
        "canteen_ml":water_state.get("canteens", {}).get(actor, -1),
        "gathering":gathering_projection(actor),
        "contribution":water_state.get("statistics", {}).get(actor, {}).duplicate(true)}
    if ruleset_version>=8:
        projection["practical_options"]=practical_options(actor,str(camp.conversations.get(actor,""))) if ruleset_version<9 else _public_requests(actor,str(camp.conversations.get(actor,"")))
        projection["first_meetings"]=TribalDynamics.first_projection(tribal_dynamics,actor) if include_knowledge else []
        projection["practical_memory"]=TribalDynamics.projection(tribal_dynamics,actor,tick) if include_knowledge else []
    if ruleset_version>=7: projection["social_memory"]=SocialState.projection(social_state,actor) if include_knowledge else []
    return projection

func contestant_for(principal: String) -> String:
    if not principal.is_empty():
        for id: String in roster:
            var person: Dictionary = roster[id]
            if person.controller == "human" and person.owner == principal and person.status == "active":
                return id
    return ""

func day() -> int:
    return int(LivingCampRules.calendar(calendar_seconds).day) if ruleset_version >= 3 else floori(float(tick) / TICKS_PER_DAY) + 1

func snapshot() -> Dictionary:
    var world := {}
    for location: String in camps:
        world[location] = camps[location].snapshot()
    var result := {"season_id": season_id, "player_id": player_id, "ruleset": RULESET if configuration.is_empty() else SurvivorSeasonConfiguration.RULESET,
        "ruleset_version": ruleset_version, "revision": revision, "tick": tick, "day": day(),
        "phase": "camp", "seed": str(rng.seed), "rng_state": str(rng.state),
        "controlled": contestant_for(player_id), "roster": roster.duplicate(true),
        "tribes": tribe_locations(), "world": world, "pose": pose.duplicate(true)}
    if not configuration.is_empty():
        result["configuration"] = configuration.duplicate(true)
    if ruleset_version >= 2:
        result.merge(opening.duplicate(true))
    if ruleset_version >= 3:
        result.merge({"calendar_seconds":calendar_seconds, "conditions":conditions.duplicate(true), "transaction_state":transaction_state.duplicate(true)})
    if ruleset_version >= 4: result["water_state"] = water_state.duplicate(true)
    if ruleset_version >= 5: result["gathering_state"] = SurvivorContestantCatalog._integers(gathering_state)
    if ruleset_version >= 7: result["social_state"] = social_state.duplicate(true)
    if ruleset_version>=8: result["tribal_dynamics"]=tribal_dynamics.duplicate(true)
    if ruleset_version>=9: result["social_exchange"]=social_exchange.duplicate(true)
    return result

## Ruleset isolation (OD4). Normal play (GameApp slots, dedicated server) never
## runs a season above NORMAL_PLAY_MAX_RULESET; v9 exists only on the test pathway.
## Older saves keep loading exactly as before (no forced upgrades, no downgrade).
const NORMAL_PLAY_MAX_RULESET := 8
## GameApp slot loads upgrade v1..v7 saves up to this (unchanged behavior).
const SLOT_RESTORE_TARGET := 8
## The dedicated server's historic default (server seasons are never upgraded past v7).
const SERVER_RESTORE_TARGET := 7

## True when a saved season may enter normal play. A v9 (or newer) save is
## refused, never downgraded, re-written or deleted; the test pathway admits it.
## Owner v9 test pathway (5E f). Enabled only when a preview build carries the
## project setting below (ci/build-tonsai.sh with SURVIVOR_V9_TEST_PATHWAY=1; no
## production workflow sets it) AND the page URL has ?v9test=1. Its saves live in
## a separate storage namespace and never sync to the cloud.
const TEST_PATHWAY_SETTING := "survivor_phase5e/v9_test_pathway"
const TEST_PATHWAY_SUFFIX := "-v9test"
static func test_pathway_enabled(build_flag: bool, web: bool, query_value: String) -> bool:
    return build_flag and web and query_value=="1"
static func test_pathway_prefix(prefix: String, test_pathway: bool) -> String:
    return prefix+TEST_PATHWAY_SUFFIX if test_pathway and not prefix.ends_with(TEST_PATHWAY_SUFFIX) else prefix
## Ruleset of a new opening and the slot restore target: v8 in normal play.
static func pathway_ruleset(test_pathway: bool) -> int:
    return ConversationTuning.RULESET_VERSION if test_pathway else SLOT_RESTORE_TARGET

static func normal_play_admits(data: Variant, test_pathway := false) -> bool:
    if data is not Dictionary: return false
    var version: Variant=data.get("ruleset_version",1)
    if version is not int and version is not float: return false
    return test_pathway or int(version)<=NORMAL_PLAY_MAX_RULESET

static func restore(data: Dictionary, upgrade := true, target_version := 7, fixture_catalog: SurvivorContestantCatalog = null) -> SeasonSimulation:
    var sim := SeasonSimulation.new(data.player_id, data.season_id, int(data.seed))
    if data.get("ruleset") == SurvivorSeasonConfiguration.RULESET:
        sim.configure(data.configuration, fixture_catalog if fixture_catalog != null else SurvivorContestantCatalog.new())
    sim.ruleset_version = int(data.ruleset_version)
    if sim.ruleset_version >= 2:
        for key: String in ["inventory_version", "tribal_inventory", "opening_history", "initialization"]:
            sim.opening[key] = data[key].duplicate(true) if data[key] is Dictionary else data[key]
    # Keep the ruleset's canonical roster order across JSON encoders and migrations.
    for id: String in sim.roster:
        sim.roster[id] = data.roster[id].duplicate(true)
    sim.tick = int(data.tick)
    sim.revision = int(data.revision)
    sim.pose = data.pose.duplicate(true)
    sim.rng.state = int(data.rng_state)
    if sim.ruleset_version >= 3:
        sim.calendar_seconds = int(data.calendar_seconds)
        sim.conditions = data.conditions.duplicate(true)
        sim.transaction_state = data.transaction_state.duplicate(true)
        sim._enable_camps()
    for location: String in sim.camps:
        var saved: Dictionary = data.world[location].duplicate(true)
        if not sim.configuration.is_empty():
            var ordered := {}
            for id: String in sim.camps[location].people:
                ordered[id] = saved.people[id]
            saved.people = ordered
        sim.camps[location].restore(saved)
    if sim.ruleset_version >= 4:
        sim.water_state = data.water_state.duplicate(true)
        for camp: CampSimulation in sim.camps.values(): camp.equipment_reservations = sim.water_state.reservations
    if sim.ruleset_version == 2: sim.upgrade_living()
    if upgrade and sim.ruleset_version == 3: sim.upgrade_equipment_water()
    if sim.ruleset_version >= 5: sim.gathering_state = data.gathering_state.duplicate(true)
    if upgrade and sim.ruleset_version == 4: sim.upgrade_gathering()
    if upgrade and target_version>=6 and sim.ruleset_version==5: sim.upgrade_harvesting()
    if sim.ruleset_version >= 7: sim.social_state = data.social_state.duplicate(true)
    if upgrade and target_version>=7 and sim.ruleset_version==6: sim.upgrade_social()
    if sim.ruleset_version>=8: sim.tribal_dynamics=data.tribal_dynamics.duplicate(true)
    if upgrade and target_version>=8 and sim.ruleset_version==7: sim.upgrade_dynamics()
    if sim.ruleset_version>=9: sim.social_exchange=data.social_exchange.duplicate(true)
    if upgrade and target_version>=9 and sim.ruleset_version==8: sim.upgrade_exchange()
    return sim

func tribe_locations() -> Dictionary:
    if configuration.is_empty():
        return SeasonCatalog.TRIBES.duplicate()
    var result := {}
    for tribe: Dictionary in configuration.tribes:
        result[tribe.id] = tribe.location
    return result

func configure(config: Dictionary, catalog: SurvivorContestantCatalog) -> void:
    gameplay_styles.clear()
    for entry: Dictionary in catalog.all(): gameplay_styles[str(entry.id)]=str(entry.style)
    configuration = config.duplicate(true)
    roster = SurvivorSeasonConfiguration.roster_for(config, catalog, player_id)
    camps.clear()
    for tribe: Dictionary in config.tribes:
        camps[tribe.location] = CampSimulation.new()
    for id: String in roster:
        camps[roster[id].location].add(id, "")

func initialize_opening(packet: Dictionary, version := 7) -> bool:
    if configuration.is_empty() or not opening.is_empty() or tick != 0 or revision != 0 or not SurvivorOpeningHandoff.valid(packet, configuration):
        return false
    opening = packet.duplicate(true)
    ruleset_version = 2
    for camp: CampSimulation in camps.values():
        camp.objects = {"fire":{"lit":false, "construction_level":0}, "shelter":{"construction_level":0}}
    # Domain-separated camp-v1 stream: first 15 SHA-256 hex digits of this exact
    # UTF-8 text seed a fresh Godot RNG; copy its state while retaining original seed.
    var camp_rng := RandomNumberGenerator.new()
    camp_rng.seed = ("survivor:camp-v1:" + configuration.seed).sha256_text().left(15).hex_to_int()
    rng.state = camp_rng.state
    upgrade_living()
    if version >= 4: upgrade_equipment_water()
    if version >= 5: upgrade_gathering()
    if version >= 6: upgrade_harvesting()
    if version >= 7: upgrade_social()
    if version >= 8: upgrade_dynamics()
    if version >= 9: upgrade_exchange()
    return true

func _enable_camps() -> void:
    for camp: CampSimulation in camps.values(): camp.living = true
    for id: String in roster:
        var attributes: Dictionary = roster[id].get("attributes", {})
        _profiles[id] = LivingCampRules.profile(attributes)
        if ruleset_version >= 5:
            _profiles[id].ability = .4 * LivingCampRules.rating(attributes,"strength") + .3 * LivingCampRules.rating(attributes,"endurance") + .3 * float(_profiles[id].work)

func upgrade_living() -> void:
    if ruleset_version != 2: return
    # Preserve old technical day and fractional progress. Day 1 has 22 hours;
    # later days have 24 hours. No historical depletion is invented.
    var old_day := day()
    var progress := tick % TICKS_PER_DAY
    calendar_seconds = progress * 79200 / TICKS_PER_DAY if old_day == 1 else 79200 + (old_day - 2) * 86400 + progress * 86400 / TICKS_PER_DAY
    for id: String in roster:
        conditions[id] = LivingCampRules.initial(float(opening.opening_history.contestants[id].fatigue))
    CampResources.migrate(opening.tribal_inventory)
    ruleset_version = 3
    _enable_camps()
    # Convert pre-v3 exclusive reservation representation without changing intent.
    for camp: CampSimulation in camps.values():
        camp.reservations.clear()
        for id: String in camp.people:
            var activity: String = camp.people[id].activity
            if not activity.is_empty():
                if not camp.reservations.has(activity): camp.reservations[activity] = []
                camp.reservations[activity].append(id)

func resource_transaction(actor: String, tribe: String, sequence: int, operation: String, args: Dictionary) -> bool:
    if ruleset_version >= 5 and operation == "acquire": return false
    if ruleset_version < 3 or not roster.has(actor) or roster[actor].tribe != tribe or roster[actor].status != "active": return false
    if ruleset_version >= 4 and opening.tribal_inventory[tribe].get(str(args.get("instance", "")), {}).get("type") == "water": return false
    if ruleset_version >= 6 and opening.tribal_inventory[tribe].get(str(args.get("instance", "")), {}).get("type") == "machete": return false
    var ok := CampResources.transact(opening.tribal_inventory, transaction_state, season_id, tribe, sequence, operation, args, ruleset_version >= 4, ruleset_version >= 5)
    if ok: revision += 1
    return ok

func recover(actor: String, type: String, at_well := false) -> bool:
    if type not in ["water", "coconut", "fruit"]: return false
    if ruleset_version >= 4:
        if type == "water": return drink_canteen(actor) > 0
        if int(conditions[actor].nutrition) >= LivingCampRules.MAXIMUM: return false
    var tribe: String = roster[actor].tribe
    var amount := 250 if type == "water" else 1
    var supplied := false
    for instance: String in opening.tribal_inventory[tribe]:
        var item: Dictionary = opening.tribal_inventory[tribe][instance]
        if item.type == type and int(item.quantity) >= amount:
            supplied = resource_transaction(actor, tribe, int(transaction_state.sequence) + 1, "consume", {"instance":instance, "quantity":amount})
            break
    if not supplied and not (at_well and type == "water"): return false
    var key := "hydration" if type == "water" else "nutrition"
    conditions[actor][key] = mini(LivingCampRules.MAXIMUM, int(conditions[actor][key]) + (12 if type == "water" else 10) * LivingCampRules.SCALE)
    revision += 1
    return true

func _camp_command(actor: String, request: Dictionary, observation: Dictionary) -> Dictionary:
    if request.get("expected_revision") != revision: return _result(request.id, false, "stale")
    var camp := camps[roster[actor].location]
    var kind: String = request.kind
    var site := str(request.get("site", ""))
    var ok := false
    var before_water := int(water_state.canteens[actor]) if ruleset_version >= 4 else 0
    if ruleset_version >= 5 and (gathering_state.actions.has(actor) or CampGathering.held(gathering_state, actor) != "") and kind != "camp.stop": return _result(request.id, false, "hands_busy")
    if camp.conversations.has(actor): return _result(request.id, false, "unavailable")
    if kind == "camp.drink" and ruleset_version >= 4:
        if observation.get("location") == roster[actor].location and observation.get("safe_land") == true:
            ok = drink_canteen(actor) > 0
    elif kind == "camp.stop":
        camp.interrupt(actor, tick)
        ok = true
    elif observation.get("location") == roster[actor].location and observation.get("site") == site and observation.get("accessible") == true and GameStateData.number(observation.get("distance"), 0, REACH):
        if kind == "camp.start" and site in ["shelter", "spring"]:
            if ruleset_version >= 4 and site == "spring":
                var mode := str(request.get("mode", "personal"))
                if camp.people[actor].stage == "waiting" and camp.available(site) and PersonalWater.needed(water_state, roster, actor, mode):
                    ok = camp.start(actor, site, tick, rng)
                    if ok: _water_activity(actor, mode)
            else: ok = camp.start(actor, site, tick, rng)
        elif kind == "camp.consume" and site == "shelter":
            if ruleset_version >= 4 and request.get("resource") == "water": ok = false
            else: ok = recover(actor, str(request.get("resource", "")))
    reconcile_equipment()
    if ok: revision += 1
    var water_delta := int(water_state.canteens[actor]) - before_water if ruleset_version >= 4 else 0
    var result := _result(request.id, ok, "" if ok else "unavailable", {"type":"camp_action", "water_ml":water_delta})
    if ok:
        _receipts[actor + ":" + request.id] = result.duplicate(true)
        if _receipts.size() > CampSimulation.MAX_RECORDS: _receipts.erase(_receipts.keys().front())
    return result

func upgrade_equipment_water() -> void:
    if ruleset_version != 3: return
    CampResources.consolidate(opening.tribal_inventory, season_id)
    CampResources.initialize_equipment(opening.tribal_inventory)
    water_state = PersonalWater.initial(roster)
    for actor: String in roster: water_state.statistics[actor].day = day()
    # Old spring work is cancelled without water or credit; other work is retained.
    for camp: CampSimulation in camps.values():
        for actor: String in camp.people:
            if camp.people[actor].activity == "spring": camp.interrupt(actor, tick)
    ruleset_version = 4
    for camp: CampSimulation in camps.values(): camp.equipment_reservations = water_state.reservations

func _water_activity(actor: String, mode: String) -> bool:
    if not PersonalWater.needed(water_state, roster, actor, mode): return false
    var person: Dictionary = camps[roster[actor].location].people[actor]
    person["water_mode"] = mode
    person["water_ticks"] = 16 if mode == "personal" else 48 if PersonalWater.members(roster, actor).size() <= 6 else 64
    if person.stage == "occupied": person.deadline = tick + int(person.water_ticks)
    return true

func drink_canteen(actor: String) -> int:
    if ruleset_version < 4 or not roster.has(actor) or roster[actor].status != "active": return 0
    var amount := PersonalWater.drink(water_state, conditions, actor)
    if amount > 0: revision += 1
    return amount

func reserve_equipment(actor: String, instance: String, unit_index: int) -> bool:
    if ruleset_version < 4 or not roster.has(actor) or roster[actor].status != "active" or water_state.reservations.has(actor): return false
    var person: Dictionary = camps[roster[actor].location].people[actor]
    # Only purposeful existing work can hold a tool. Future tasks add explicit mappings.
    if person.activity != "work" or person.stage not in ["travel", "occupied"]: return false
    var item: Dictionary = opening.tribal_inventory[roster[actor].tribe].get(instance, {})
    if ruleset_version >= 6 and item.get("type")=="machete": return false
    if item.is_empty() or item.type not in ["machete", "tools"] or unit_index < 0 or unit_index >= int(item.quantity): return false
    for reservation: Dictionary in water_state.reservations.values():
        if reservation.instance == instance and reservation.unit_index == unit_index: return false
    water_state.reservations[actor] = {"actor":actor, "tribe":roster[actor].tribe, "activity":person.activity, "instance":instance, "unit_index":unit_index}
    revision += 1
    return true

func reconcile_equipment() -> void:
    if ruleset_version < 4: return
    for actor: String in water_state.reservations.keys():
        var person: Dictionary = camps[roster[actor].location].people[actor]
        if roster[actor].status != "active" or person.stage == "waiting" or person.activity != water_state.reservations[actor].activity:
            water_state.reservations.erase(actor)

func camp_supplies(actor: String) -> Dictionary:
    var items: Dictionary = opening.get("tribal_inventory", {}).get(roster[actor].tribe, {}).duplicate(true)
    if ruleset_version >= 4:
        for id: String in items.keys():
            if items[id].type == "water": items.erase(id)
    return items

func upgrade_gathering() -> void:
    if ruleset_version != 4: return
    gathering_state = CampGathering.initial(roster, opening.tribal_inventory, day())
    ruleset_version = 5
    for id: String in roster:
        var activity: Dictionary = camps[roster[id].location].people[id]
        if activity.stage=="occupied": gathering_state.positions[id]=GatheringPaths.activity_point(activity.activity)
    _enable_camps()

func gathering_command(actor: String, request: Dictionary, observation: Dictionary) -> Dictionary:
    if request.get("expected_revision") != revision: return _result(request.id, false, "stale")
    var camp := camps[roster[actor].location]
    if camp.conversations.has(actor) or camp.conversations.values().has(actor): return _result(request.id, false, "unavailable")
    var operation := str(request.kind).trim_prefix("gather.")
    var ok := false
    if operation == "cancel":
        CampGathering.cancel(gathering_state, actor)
        ok = true
    elif camp.people[actor].stage == "waiting":
        ok = CampGathering.begin(gathering_state, roster, actor, operation, str(request.get("target", "")), observation, tick, water_state.reservations,CampHarvesting.cadence(roster[actor].get("attributes",{}),conditions[actor]) if ruleset_version>=6 else CampHarvesting.CADENCE)
    if ok: revision += 1
    return _result(request.id, ok, "" if ok else "unavailable", {"type":"gathering_action"})

func gathering_projection(actor: String) -> Dictionary:
    if ruleset_version < 5: return {}
    var result := {"items":{}, "baskets":{}, "actions":{}, "statistics":gathering_state.statistics[actor].duplicate(true)}
    for field: String in ["items", "baskets"]:
        for id: String in gathering_state[field]:
            if gathering_state[field][id].tribe == roster[actor].tribe:
                result[field][id] = gathering_state[field][id].duplicate(true)
    if ruleset_version >= 6:
        result.statistics["labor"]=gathering_state.harvesting.labor[actor].duplicate(true)
        result.statistics["production"]=gathering_state.harvesting.production[actor].duplicate(true)
        for field: String in ["tools","sources"]:
            result[field]={}
            for id: String in gathering_state.harvesting[field]:
                if gathering_state.harvesting[field][id].tribe==roster[actor].tribe:
                    result[field][id]=gathering_state.harvesting[field][id].duplicate(true)
    for id: String in gathering_state.actions:
        if roster[id].tribe == roster[actor].tribe: result.actions[id] = gathering_state.actions[id].duplicate(true)
    return result

func upgrade_harvesting() -> void:
    if ruleset_version != 5: return
    gathering_state["harvesting"] = CampHarvesting.initial(roster,opening.tribal_inventory,day())
    for actor: String in water_state.reservations.keys():
        var r: Dictionary = water_state.reservations[actor]
        if opening.tribal_inventory[r.tribe][r.instance].type=="machete":
            var id := CampHarvesting.tool_id(r.tribe,r.instance,int(r.unit_index))
            if gathering_state.harvesting.tools.has(id):
                var tool: Dictionary = gathering_state.harvesting.tools[id]
                tool.state="carried" if CampGathering.held(gathering_state,actor)=="" else "ground"
                tool.owner=actor if tool.state=="carried" else ""
                tool.position=gathering_state.positions[actor].duplicate()
            water_state.reservations.erase(actor)
            camps[roster[actor].location].interrupt(actor,tick)
    ruleset_version=6

func social_cursors() -> Dictionary:
    return {"harvest":int(gathering_state.harvesting.sequence),"delivery":int(gathering_state.sequence),"water":int(water_state.completion)}

func upgrade_social() -> void:
    if ruleset_version!=6: return
    social_state=SocialState.initial(roster,tick,social_cursors())
    # Existing replies seed only rejection guards, never impressions or memories.
    for owner: String in roster:
        for record: Dictionary in camps[roster[owner].location].people[owner].journal:
            var subject: String=record.with
            var initiator: String=owner if roster[owner].controller=="human" else subject
            SocialState._receipt_seen(social_state.owners[owner].edges[subject],"talk:"+(initiator+":"+str(record.id)).sha256_text())
    ruleset_version=7

func _social_available(owner: String, actor: String) -> bool:
    if owner==actor or roster[owner].location!=roster[actor].location or roster[owner].status!="active": return false
    var camp: CampSimulation=camps[roster[owner].location]
    var activity: Dictionary=camp.people[owner]
    return not camp.conversations.has(owner) and not camp.conversations.values().has(owner) and not (activity.activity=="shelter" and activity.stage=="occupied") and not activity.get("needs_presence",false)

func _social_event(actor: String, kind: int, key: String, at: int, event_day: int, anchor: Array, amount: int, source := "", generation := 0, recipients: Array = [], resources := 0, actor_anchor: Array = []) -> void:
    var location: String=roster[actor].location
    SocialState.remember(social_state,roster,actor,actor,kind,key,at,event_day,location,"participant",amount,source,generation,"",resources)
    var witnesses := []
    for owner: String in roster:
        if not _social_available(owner,actor): continue
        var mode := "physical" if social_physical_locations.has(location) else "abstract"
        var witnessed := false
        if mode=="physical" and social_observer.is_valid():
            witnessed=social_observer.call(owner,actor,location,at,anchor.duplicate())
        elif mode=="abstract":
            witnessed=_social_abstract(owner,actor,anchor,actor_anchor)
        if not witnessed: continue
        witnesses.append(owner)
        _remember(owner,actor,4 if kind==3 and recipients.has(owner) else kind,key,at,event_day,location,mode,amount,source,generation,"",resources)

    if ruleset_version>=8 and kind in [2,3]:
        TribalDynamics.fulfill(tribal_dynamics,actor,"materials" if kind==2 else "water",key,at,witnesses,event_day)

func _social_commits(at: int, actor_anchor: Array = []) -> void:
    var cursors: Dictionary=social_state.cursors
    var h: Dictionary=gathering_state.harvesting
    for e: Dictionary in h.events:
        if int(e.id)<=int(cursors.harvest): continue
        # Only events emitted by this completion boundary, never historical scans.
        if int(e.tick)==at:
            var source: Dictionary=h.sources[e.source]
            _social_event(e.actor,0 if e.kind=="contact" else 1,"harvest:"+str(e.id),at,int(e.day),source.position,int(e.amount),e.source,int(source.generation),[],1<<CampGathering.TYPES.find(source.type),actor_anchor)
    cursors.harvest=int(h.sequence)
    var deliveries := {}
    for e: Dictionary in gathering_state.events:
        if int(e.id)<=int(cursors.delivery) or int(e.tick)!=at: continue
        var key: String=e.transporter
        if not deliveries.has(key): deliveries[key]={"id":e.id,"day":e.day,"amount":0,"resources":0}
        deliveries[key].amount+=int(e.amount)
        deliveries[key].resources |= 1<<CampGathering.TYPES.find(e.resource)
    for actor: String in deliveries:
        var row: Dictionary=deliveries[actor]
        _social_event(actor,2,"delivery:"+str(row.id),at,int(row.day),CampGathering.STOCKPILE,int(row.amount),"",0,[],int(row.resources),actor_anchor)
    cursors.delivery=int(gathering_state.sequence)
    for e: Dictionary in water_state.events:
        if int(e.id)<=int(cursors.water) or int(e.tick)!=at: continue
        _social_event(e.actor,3,"water:"+str(e.id),at,int(e.day),GatheringPaths.activity_point("spring"),0,"",0,e.recipients)
    cursors.water=int(water_state.completion)

func _social_abstract(owner: String, actor: String, anchor: Array, actor_anchor: Array = []) -> bool:
    var observer_anchor := _social_occupied_anchor(owner)
    if observer_anchor.is_empty(): return false
    var position: Array=actor_anchor if not actor_anchor.is_empty() else anchor
    if not SocialVisibility.clear(observer_anchor,position) or not SocialVisibility.clear(observer_anchor,anchor): return false
    var a: Array=GatheringPaths.ANCHORS[SocialVisibility.index(observer_anchor)]
    var b: Array=GatheringPaths.ANCHORS[SocialVisibility.index(position)]
    var offset := Vector3(b[0]-a[0],b[1]-a[1],b[2]-a[2])
    if offset.length()<=1.5: return true
    # Abstract facing is known only for an arrived, ongoing harvesting action.
    var action: Dictionary=gathering_state.actions.get(owner,{})
    if action.get("operation")!="harvest": return false
    var target: Dictionary=gathering_state.harvesting.sources.get(action.target,{})
    if target.is_empty(): return false
    var facing := Vector2(target.position[0]-a[0],target.position[2]-a[2])
    return facing.length()>.01 and facing.normalized().dot(Vector2(offset.x,offset.z).normalized())>=cos(deg_to_rad(70))

func _social_occupied_anchor(actor: String) -> Array:
    # v9: a pair talking in an abstract camp stays where the talk began (both were
    # within reach to open it, and the talk interrupts their activities), instead
    # of losing its anchor and "separating" on the next tick.
    if ruleset_version>=9 and _talk_anchor.has(actor) and not gathering_state.routes.has(actor):
        var camp: CampSimulation=camps[roster[actor].location]
        if camp.conversations.has(actor) or camp.conversations.values().has(actor): return _talk_anchor[actor]
        _talk_anchor.erase(actor)
    if gathering_state.routes.has(actor):
        var route: Dictionary=gathering_state.routes[actor]
        if route.stage=="occupied" and gathering_state.actions.has(actor):
            var position: Array=gathering_state.actions[actor].position
            if CampGathering.distance(position,route.position)<.01: return position
        return []
    var activity: Dictionary=camps[roster[actor].location].people[actor]
    if activity.stage=="occupied" and not activity.get("needs_presence",false) and activity.activity in ["spring","fire","shore","trail","work"]:
        return GatheringPaths.activity_point(activity.activity)
    return []

func upgrade_dynamics() -> void:
    if ruleset_version!=7: return
    tribal_dynamics=TribalDynamics.initial(social_state,roster,tick)
    ruleset_version=8

func _remember(owner: String, subject: String, kind: int, key: String, at: int, event_day: int, location: String, mode: String, amount := 0, source := "", generation := 0, topic := "", resources := 0, delta_override: Array = []) -> bool:
    var accepted := SocialState.remember(social_state,roster,owner,subject,kind,key,at,event_day,location,mode,amount,source,generation,topic,resources,delta_override)
    if accepted and ruleset_version>=8 and owner!=subject:
        TribalDynamics.observed(tribal_dynamics,social_state,owner,subject,kind,at,event_day,mode,source,generation,resources)
    return accepted

func _encounters() -> void:
    for owner: String in roster:
        for subject: String in roster:
            if not _social_available(owner,subject) or not _social_available(subject,owner): continue
            if not tribal_dynamics.pairs[owner].get(subject,{}).get("first",{}).is_empty(): continue
            var key := owner+":"+subject
            var physical: bool=social_physical_locations.has(roster[owner].location)
            var samples: Dictionary=encounter_samples if physical else tribal_dynamics.samples
            var visible := false
            if physical:
                visible=dynamics_observer.is_valid() and dynamics_observer.call(owner,subject,roster[owner].location,"encounter")
            else:
                var a := _social_occupied_anchor(owner)
                var b := _social_occupied_anchor(subject)
                visible=not a.is_empty() and not b.is_empty() and CampGathering.distance(a,b)<=3 and _social_abstract(owner,subject,b,b)
            if not visible:
                samples.erase(key)
                continue
            if int(samples.get(key,-1))==tick-8:
                TribalDynamics.first(tribal_dynamics,social_state,owner,subject,"encounter",tick,day(),"physical" if physical else "abstract")
                samples.erase(key)
            else: samples[key]=tick
    for samples: Dictionary in [encounter_samples,tribal_dynamics.samples]:
        for key: String in samples.keys():
            if int(samples[key])!=tick: samples.erase(key)

func clear_encounters() -> void:
    encounter_samples.clear()
    if ruleset_version>=8: tribal_dynamics.samples.clear()

func _direct_presence(a: String, b: String) -> bool:
    if not roster.has(a) or not roster.has(b) or a==b or roster[a].location!=roster[b].location or roster[a].status!="active" or roster[b].status!="active": return false
    for actor: String in [a,b]:
        var activity: Dictionary=camps[roster[actor].location].people[actor]
        if activity.get("needs_presence",false) or activity.activity=="shelter": return false
    if social_physical_locations.has(roster[a].location):
        return dynamics_observer.is_valid() and dynamics_observer.call(a,b,roster[a].location,"direct") and dynamics_observer.call(b,a,roster[a].location,"direct")
    var aa := _social_occupied_anchor(a)
    var bb := _social_occupied_anchor(b)
    return not aa.is_empty() and not bb.is_empty() and CampGathering.distance(aa,bb)<=REACH and _social_abstract(a,b,bb,bb) and _social_abstract(b,a,aa,aa)

func _practical_safe(actor: String) -> bool:
    var activity: Dictionary=camps[roster[actor].location].people[actor]
    return roster[actor].status=="active" and not activity.get("needs_presence",false) and activity.activity!="shelter" and int(conditions[actor].energy)>25*LivingCampRules.SCALE and int(conditions[actor].hydration)>30*LivingCampRules.SCALE and not gathering_state.actions.has(actor) and not gathering_state.routes.has(actor) and CampGathering.held(gathering_state,actor)=="" and not water_state.reservations.has(actor)

## v9: one 5D feasibility answer per (actor, category) per tick, shared by the
## AI-AI 5D request scan and initiative (both read the same tick state). v8 and
## older keep the direct call (unchanged behavior).
func _feasible_now(actor: String, category: String) -> bool:
    if ruleset_version<9: return _practical_feasible(actor,category)
    if _tick_memo_at!=tick:
        _tick_memo.clear()
        _tick_memo_at=tick
    var key := "f:"+actor+":"+category
    if not _tick_memo.has(key): _tick_memo[key]=_practical_feasible(actor,category)
    return bool(_tick_memo[key])

func _practical_feasible(actor: String, category: String) -> bool:
    if category=="water":
        return PersonalWater.needed(water_state,roster,actor,"tribal") and GatheringPaths.distance(gathering_state.positions[actor],GatheringPaths.activity_point("spring"))<100000
    if category!="materials": return false
    return not GatheringJobs.route(gathering_state,roster,opening.tribal_inventory,actor,tick,float(_profiles[actor].ability)).is_empty()

func practical_options(requester: String, helper: String) -> Array:
    if ruleset_version<8 or not roster.has(helper) or requester==helper or roster[helper].controller!="ai" or roster[helper].tribe!=roster[requester].tribe: return []
    var result := []
    for category: String in TribalDynamics.CATEGORIES:
        if _feasible_now(helper,category): result.append(category)
    return result

func practical_request(requester: String, helper: String, category: String) -> String:
    if ruleset_version<8 or category not in TribalDynamics.CATEGORIES or not roster.has(helper) or roster[helper].controller!="ai" or not _direct_presence(requester,helper): return "Busy right now."
    if int(tribal_dynamics.issued)>=SocialState.LIMIT: return "Busy right now."
    if TribalDynamics.busy(tribal_dynamics,requester,tick) or TribalDynamics.busy(tribal_dynamics,helper,tick) or not _practical_safe(requester) or not _practical_safe(helper): return "Busy right now."
    var key := requester+":"+helper+":"+category
    if int(tribal_dynamics.attempts.get(key,{}).get("day",0))==day(): return "We already discussed that today."
    for attempt_key: String in tribal_dynamics.attempts:
        if attempt_key.begins_with(requester+":") and tick-int(tribal_dynamics.attempts[attempt_key].tick)<240: return "Busy right now."
    tribal_dynamics.attempts[key]={"tick":tick,"day":day(),"response":"declined"}
    if not _feasible_now(helper,category): return "No useful work available right now."
    for actor: String in [requester,helper]:
        var accepted: Array=tribal_dynamics.accepted.get(actor,[day(),0])
        if accepted[0]==day() and accepted[1]>=2: return "Busy right now."
    var influence := TribalDynamics.influence(tribal_dynamics,social_state,helper,requester,category)
    var willingness := roundi(450*float(_profiles[helper].work)+200*LivingCampRules.efficiency(conditions[helper])+ .25*influence+100*_practical_urgency(helper,category))
    if willingness<600: return "No thanks, I'll choose my own work."
    tribal_dynamics.attempts[key].response="accepted"
    TribalDynamics.accept(tribal_dynamics,social_state,requester,helper,category,tick,day())
    return "Yes, I'll try to help with materials." if category=="materials" else "Yes, I'll try to refill tribal water."

func _practical_preference(actor: String) -> String:
    var record: Dictionary=tribal_dynamics.agreements.get(actor,{})
    if record.is_empty() or record.status!="accepted" or tick>int(record.deadline) or not _practical_safe(actor) or not _practical_feasible(actor,record.category): return ""
    return "work" if record.category=="materials" else "spring"

func _npc_practical(requester: String) -> void:
    var camp: CampSimulation=camps[roster[requester].location]
    if not _practical_safe(requester) or camp.conversations.has(requester) or camp.conversations.values().has(requester) or TribalDynamics.busy(tribal_dynamics,requester,tick): return
    if float(_profiles[requester].work)+float(_profiles[requester].social)<1.1: return
    for helper: String in roster:
        if helper==requester or roster[helper].controller!="ai" or roster[helper].tribe!=roster[requester].tribe or not _practical_safe(helper) or camp.conversations.has(helper) or camp.conversations.values().has(helper) or not _direct_presence(requester,helper): continue
        for category: String in practical_options(requester,helper):
            var key := requester+":"+helper+":"+category
            if int(tribal_dynamics.attempts.get(key,{}).get("day",0))==day(): continue
            practical_request(requester,helper,category)
            return

func _practical_urgency(actor: String, category: String) -> float:
    var members := PersonalWater.members(roster,actor)
    if category=="water":
        var deficit := 0
        for id: String in members:
            if id!=actor: deficit+=PersonalWater.CAPACITY-int(water_state.canteens[id])
        return clampf(float(deficit)/maxi(1,(members.size()-1)*PersonalWater.CAPACITY),0,1)
    var total := 0
    var goal := members.size()*5 # wood x2; coconut, bamboo, fronds x1
    for type: String in CampGathering.TYPES:
        var stock := 0
        for item: Dictionary in opening.tribal_inventory[roster[actor].tribe].values():
            if item.type==type: stock+=int(item.quantity)
        total+=maxi(0,members.size()*(2 if type=="wood" else 1)-stock)
    return clampf(float(total)/maxi(1,goal),0,1)

# ------------------------------------------------------------- Phase 5E (v9) ---

func upgrade_exchange() -> void:
    if ruleset_version!=8: return
    # Additive: no history, claims or sightings are fabricated from v8 journals.
    social_exchange=SocialExchange.initial(roster,tick)
    ruleset_version=9

## Read-only phase context provider (SPEC §9). Only camp-life values exist in 5E.
func phase_context() -> String:
    return "day1_arrival" if day()==1 else "camp_life"

## `by` records who ended it: `player`, `partner` or `unknown`. Only `player`
## can carry the CC7 walk-out cost; a partner-ended or unattributable close never
## penalizes the player.
func _close_exchange(actor: String, camp: CampSimulation, status := "ended", by := "") -> void:
    var partner: String=str(_live.get(actor,{}).get("partner",camp.conversations.get(actor,"")))
    if by.is_empty(): by="player" if status=="ended" else "partner" if status in ["wrapped","interrupted"] else _separation_by(actor,partner)
    if status=="left" and by=="player": _walkout(actor)
    camp.conversations.erase(actor)
    _live.erase(actor)
    _talk_origin.erase(actor)
    _talk_origin.erase(partner)
    _closed[actor]={"with":partner,"status":status,"by":by}

## Who caused a separation between the player and an NPC partner (a walk-away
## record, never saved). The side whose own state took it out of reach (inactive,
## a presence-bound activity, shelter, swimming) is the one that left. Otherwise
## responsibility needs evidence: exactly one side moved or changed activity since
## the live talk opened. Anything else (an obstruction with nobody moving, both
## moving, a camp change, no recorded origin) is `unknown`, which never costs the player.
func _separation_by(human: String, npc: String, live_talk := true) -> String:
    if npc.is_empty() or not roster.has(npc): return "unknown"
    var npc_gone := _presence_blocked(npc)
    var human_gone := _presence_blocked(human) or unavailable.has(human)
    if npc_gone and not human_gone: return "partner"
    if human_gone and not npc_gone: return "player"
    if npc_gone or roster[human].location!=roster[npc].location: return "unknown"
    # A pending card survives save/load but its origin would not, so a card
    # separation with both sides eligible is always `unknown` (deterministic).
    if not live_talk: return "unknown"
    var human_moved := _moved_since_origin(human)
    var npc_moved := _moved_since_origin(npc)
    if human_moved==1 and npc_moved==0: return "player"
    if npc_moved==1 and human_moved==0: return "partner"
    return "unknown"

## Snapshot of each side when a v9 talk opens (transient, never saved; a reload
## releases live talks, so continuous and reloaded runs agree).
func _mark_origin(a: String, b: String) -> void:
    for actor: String in [a,b]:
        var activity: Dictionary=camps[roster[actor].location].people[actor]
        _talk_origin[actor]={"p":gathering_state.get("positions",{}).get(actor,[]).duplicate(),"a":str(activity.activity),"s":str(activity.stage),
            "r":gathering_state.get("routes",{}).has(actor),"l":roster[actor].location}
        if _talk_origin.size()>64: _talk_origin.erase(_talk_origin.keys().front())

## 1 moved or changed what it was doing, 0 provably stayed, -1 no evidence.
func _moved_since_origin(actor: String) -> int:
    var origin: Dictionary=_talk_origin.get(actor,{})
    if origin.is_empty() or origin.l!=roster[actor].location: return -1
    var activity: Dictionary=camps[roster[actor].location].people[actor]
    if str(activity.activity)!=origin.a or str(activity.stage)!=origin.s or gathering_state.get("routes",{}).has(actor)!=origin.r: return 1
    var now: Array=gathering_state.get("positions",{}).get(actor,[])
    if now.is_empty() or (origin.p as Array).is_empty(): return -1 if now.size()!=(origin.p as Array).size() else 0
    return 1 if CampGathering.distance(now,origin.p)>WALK_AWAY_EPSILON else 0

func _presence_blocked(actor: String) -> bool:
    if roster[actor].status!="active": return true
    var activity: Dictionary=camps[roster[actor].location].people[actor]
    return activity.get("needs_presence",false) or activity.activity=="shelter"

func _talk_key(text: String) -> String:
    # Pure function of (season, text); memoized because opportunity and motive
    # scans hash the same memory keys repeatedly (M3 performance). Never saved.
    var cached: String=_talk_keys.get(text,"")
    if not cached.is_empty(): return cached
    if _talk_keys.size()>=4096: _talk_keys.clear()
    cached="talk:"+(season_id+":"+text).sha256_text()
    _talk_keys[text]=cached
    return cached

## Public tribal stock shortfalls by type, plus water if the owner's own canteen
## is not full. Never derived from another contestant's private state.
func _public_needs(owner: String) -> Array:
    var result := []
    var members := PersonalWater.members(roster,owner)
    for type: String in CampGathering.TYPES:
        var stock := 0
        for item: Dictionary in opening.tribal_inventory[roster[owner].tribe].values():
            if item.type==type: stock+=int(item.quantity)
        if stock<members.size()*(2 if type=="wood" else 1): result.append({"coconut":"coconuts","wood":"wood","bamboo":"bamboo","palm_frond":"palm fronds"}[type])
    if int(water_state.canteens[owner])<PersonalWater.CAPACITY: result.append("water")
    return result

## v9 practical request categories offered from public camp needs only; the
## helper's private feasibility is revealed only by its spoken reply.
func _public_requests(actor: String, helper: String) -> Array:
    if helper.is_empty() or not roster.has(helper) or roster[helper].controller!="ai" or roster[helper].tribe!=roster[actor].tribe: return []
    var needs := _public_needs(actor)
    var result := []
    if needs.any(func(n: String) -> bool: return n!="water"): result.append("materials")
    result.append("water")
    return result

## Opportunity registry (SPEC §2.4, CM9): typed records produced only from the
## owner's own evidence or public camp state. New producers add kinds here and
## rows in ConversationCatalog; the engine does not change.
func opportunities(owner: String, partner: String) -> Array:
    var result: Array=[{"kind":"always","ref":"","salience":0}]
    var camp: CampSimulation=camps[roster[owner].location]
    var mine: Dictionary=camp.people[owner]
    var theirs: Dictionary=camp.people[partner]
    var live_shared: String=str(_live.get(owner,{}).get("shared","")) if _live.get(owner,{}).get("partner","")==partner else ""
    if not live_shared.is_empty() or not str(mine.activity).is_empty() and mine.activity==theirs.activity and mine.stage=="occupied" and theirs.stage=="occupied":
        result.append({"kind":"shared_activity","ref":"","salience":200})
    var edge: Dictionary=social_state.owners[owner].edges[partner]
    for memory: Dictionary in social_state.owners[owner].memories:
        if int(memory.kind)>4 or memory.mode=="participant": continue
        var salience := SocialState.recency(memory,day())
        if memory.subject==partner:
            var kind: String="witnessed_work" if int(memory.kind)<=1 else "witnessed_help"
            var intent: String="compliment_work" if kind=="witnessed_work" else "thank_for_help"
            if not SocialState.receipt_known(edge,_talk_key(intent+":"+memory.key)): result.append({"kind":kind,"ref":str(memory.id),"salience":salience})
        elif memory.subject!=owner and roster[memory.subject].tribe==roster[owner].tribe:
            result.append({"kind":"firsthand_observation","ref":str(memory.id),"salience":salience,"subject":memory.subject})
    for subject: String in roster:
        if subject==owner or subject==partner or roster[subject].tribe!=roster[owner].tribe: continue
        if not tribal_dynamics.pairs[owner].get(subject,{}).get("first",{}).is_empty(): result.append({"kind":"known_person","ref":subject,"salience":100})
    for claim: Dictionary in social_exchange.claims[owner]:
        if claim.speaker==partner: result.append({"kind":"told_claim","ref":_ref(owner,int(claim.id)),"salience":int(claim.confidence)})
    if _live.get(owner,{}).get("content",false): result.append({"kind":"exchange_content","ref":"","salience":300})
    if not _public_requests(owner,partner).is_empty(): result.append({"kind":"public_need","ref":"","salience":0})
    return result

## Offered intents and their subjects, from the owner's opportunities only.
func conversation_options(owner: String, partner: String) -> Dictionary:
    # Grouped once by kind (M3 performance): same subjects in the same order.
    var by_kind := {}
    for opportunity: Dictionary in opportunities(owner,partner):
        if not by_kind.has(opportunity.kind): by_kind[opportunity.kind]=[]
        if not str(opportunity.ref).is_empty(): by_kind[opportunity.kind].append(opportunity.ref)
    var result := {}
    for intent: String in ConversationCatalog.live_ids(ruleset_version,phase_context()):
        var row: Dictionary=ConversationCatalog.INTENTS[intent]
        var available: bool=by_kind.has(row.requires)
        var subjects: Array=by_kind.get(row.requires,[]).duplicate()
        if row.subject=="need":
            subjects=_public_requests(owner,partner)
            available=not subjects.is_empty()
        if available and (row.subject in ["none","exchange"] or not subjects.is_empty()): result[intent]=subjects
    return result

## Listener-owned knowledge view (AUDIT §4.1). Nothing here belongs to another
## owner except the speaker's identity, the act and its offered payload.
func knowledge_view(listener: String, speaker: String, intent: String, subject: String, live: Dictionary) -> Dictionary:
    var edge: Dictionary=social_state.owners[listener].edges[speaker]
    var attributes: Dictionary=roster[listener].get("attributes",{})
    var ratings := {"social":float(_profiles[listener].social)}
    for key: String in ["likeability","connections","honesty","paratend","aggression","awareness"]: ratings[key]=LivingCampRules.rating(attributes,key)
    var budget := SocialExchange.budget(social_exchange,listener,speaker,day())
    var condition: Dictionary=conditions[listener]
    var today := 0
    for memory: Dictionary in social_state.owners[listener].memories:
        if int(memory.day)==day() and int(memory.kind)<=4: today+=1
    var about := {"knows":false,"roles":[],"trust":500,"other":""}
    if roster.has(subject) and subject!=listener:
        about.knows=not tribal_dynamics.pairs[listener].get(subject,{}).get("first",{}).is_empty()
        about.roles=TribalDynamics.roles(tribal_dynamics,listener,subject,day())
        about.trust=int(social_state.owners[listener].edges[subject].scores[1])
        var best := 0
        for sighting: Dictionary in social_exchange.sightings[listener]:
            if subject in [sighting.a,sighting.b] and int(sighting.count)>best:
                best=int(sighting.count)
                about.other=sighting.b if sighting.a==subject else sighting.a
    var row: Dictionary=ConversationCatalog.INTENTS[intent]
    return {"edge":edge.scores.duplicate(),"knows":not tribal_dynamics.pairs[listener].get(speaker,{}).get("first",{}).is_empty(),
        "negative_today":int(edge.day)==day() and edge.negative.any(func(v: int) -> bool: return v>0),
        "ratings":ratings,"privacy":live.privacy,"low":int(condition.energy)<35*LivingCampRules.SCALE or int(condition.hydration)<35*LivingCampRules.SCALE,
        "urgent":int(condition.energy)<25*LivingCampRules.SCALE or int(condition.hydration)<25*LivingCampRules.SCALE,
        "beats":live.beats,"reads":live.reads,"daily_reads":budget.reads,"repeat":row.subject=="none" and budget.intents.has(intent),
        "speaker_social":float(_profiles[speaker].social),"needs":_public_needs(listener) if intent=="what_needs_doing" else [],
        "today_evidence":today,"condition":_condition_word(listener),"about":about,"relevant":roster.has(subject) and subject!=listener,"source_withheld":live.source_withheld}

func _social_percent(owner: String) -> int:
    return roundi(clampf(float(_profiles[owner].social),0,1)*40)+80

func _weighted_delta(owner: String, delta: Array, decay: int) -> Array:
    var result: Array=delta.duplicate()
    for i in 4:
        if int(result[i])>0: result[i]=int(result[i])*decay/100
    result[0]=(int(result[0])*_social_percent(owner)+(50 if int(result[0])>=0 else -50))/100
    return result

## One owned, attributed claim; same origin corroborates instead of duplicating.
func _claim(owner: String, speaker: String, subject: String, kind: String, origin: String, detail: int, other: String, confidence: int) -> Dictionary:
    if owner==subject or not roster.has(subject) or roster[subject].tribe!=roster[owner].tribe: return {}
    for claim: Dictionary in social_exchange.claims[owner]:
        if claim.origin!=origin: continue
        if speaker not in claim.tellers and claim.tellers.size()<ConversationTuning.CHAIN:
            claim.tellers.append(speaker)
            claim.confidence=mini(ConversationTuning.SECONDHAND_MAX_CONFIDENCE,maxi(int(claim.confidence),confidence)+ConversationTuning.CORROBORATION_BONUS)
        return claim
    var row := {"id":SocialExchange.issue(social_exchange),"speaker":speaker,"subject":subject,"kind":kind,"origin":origin,"chain":[speaker],"hop":1,
        "confidence":clampi(confidence,0,1000),"detail":detail,"other":other,"tellers":[speaker],"tick":tick,"day":day(),"sig":3 if kind=="help_seen" else 2}
    SocialExchange.keep(social_exchange,"claims",owner,row)
    return row

func _record(owner: String, other: String, speaker: String, live: Dictionary, intent: String, response: String, about: String, line: Dictionary, sig: int) -> void:
    var ref: String="" if line.is_empty() else str(line.set)+":"+str(line.variant)
    SocialExchange.keep(social_exchange,"history",owner,{"id":SocialExchange.issue(social_exchange),"x":live.id,"with":other,"speaker":speaker,"intent":intent,"response":response,"about":about,"line":ref,"tick":tick,"day":day(),"sig":sig})

## Resolve exactly one player beat atomically. Returns the event or {} if not offered.
func _beat(actor: String, target: String, intent: String, subject: String, live: Dictionary, camp: CampSimulation) -> Dictionary:
    var core := _resolve_beat(actor,target,intent,subject,live)
    if core.is_empty(): return {}
    var response: String=core.response
    var text: String=core.text
    live.transcript.append({"speaker":target,"intent":intent,"response":response,"text":text})
    if live.transcript.size()>12: live.transcript.pop_front()
    if ConversationCatalog.INTENTS[intent].privacy=="open" and live.privacy=="open": _bystanders(actor,target,live)
    var ended: bool=response=="leave"
    if ended: _close_exchange(actor,camp,"wrapped" if int(live.beats)>=ConversationTuning.MAX_PLAYER_BEATS else "interrupted")
    return {"type":"conversation_beat","with":target,"exchange":_ref(actor,int(live.id)),"step":live.beats,"intent":intent,"response":response,"reply":text,"ended":ended}

## Shared beat core for player and NPC exchanges (NI8: one resolver). Applies
## effects, claims and history for both participants; returns {intent, response,
## text} or {} if the intent is not offered from the speaker's own facts.
func _resolve_beat(actor: String, target: String, intent: String, subject: String, live: Dictionary, precomputed := {}) -> Dictionary:
    if not ConversationCatalog.enabled(intent,ruleset_version,phase_context()): return {}
    var offered: Dictionary=precomputed if not precomputed.is_empty() else conversation_options(actor,target)
    if not offered.has(intent): return {}
    var row: Dictionary=ConversationCatalog.INTENTS[intent]
    if row.subject not in ["none","exchange"] and subject not in offered[intent]: return {}
    var about := ""
    var memory := {}
    var claim_row := {}
    if row.subject=="owned_memory":
        for m: Dictionary in social_state.owners[actor].memories:
            if str(m.id)==subject: memory=m
        about=memory.subject
    elif row.subject=="owned_claim":
        for c: Dictionary in social_exchange.claims[actor]:
            if _ref(actor,int(c.id))==subject: claim_row=c
        about=claim_row.subject
    elif row.subject=="person": about=subject
    # Keyed by facts both parties share, never by a global sequence (privacy differential).
    var roll_value := SocialExchange.roll(str(rng.seed),actor+":"+target+":"+str(live.opened)+":"+str(live.beats))
    var result: Dictionary
    if row.resolver=="practical":
        var reply := practical_request(actor,target,subject)
        var response: String="engage" if reply.begins_with("Yes") else "decline" if reply.begins_with("No thanks") else "busy"
        result={"intent":intent,"response":response,"effects":[ConversationCatalog.Z,ConversationCatalog.Z],"line":ConversationTemplates.pick(intent,response,"steady","",roll_value),"params":{},"claim":{},"prying":false,"retention":ConversationCatalog.retention(intent,response)}
    else:
        var view := knowledge_view(target,actor,intent,about,live)
        if intent=="ask_source": view.about.source=_source_label(target,actor,about,claim_row)
        result=SocialExchange.resolve(view,intent,roll_value)
    # CM10: never give the same pair the same line for the same intent twice in a
    # row; step to the next variant (deterministic, listener-owned history only).
    if not result.line.is_empty() and ConversationTemplates.variants(result.line)>1:
        for i in range(social_exchange.history[target].size()-1,-1,-1):
            var past: Dictionary=social_exchange.history[target][i]
            if past.with!=actor or past.speaker!=actor or past.intent!=result.intent or str(past.line).is_empty(): continue
            if past.line==str(result.line.set)+":"+str(result.line.variant):
                result.line.variant=(int(result.line.variant)+1)%ConversationTemplates.variants(result.line)
            break
    var response: String=result.response
    var resolved: bool=result.intent==intent or result.intent=="_source_relayed"
    var budget := SocialExchange.budget(social_exchange,target,actor,day())
    if resolved and row.resolver!="practical":
        var decay := 100
        if row.family in ["connect","grounded"]:
            decay=int(ConversationTuning.CONNECT_DECAY[mini(int(budget.connect),ConversationTuning.CONNECT_DECAY.size()-1)])
            budget.connect=mini(1000,int(budget.connect)+1)
        var key := _talk_key(intent+":"+str(memory.key)) if row.resolver=="grounded" else _talk_key(str(live.id)+":"+str(live.beats))
        var location: String=roster[actor].location
        # Prying has its own once-per-pair-per-day topic so a repeated read cannot dodge it.
        var topic: String="_prying" if result.prying else intent
        if intent=="spend_time" and response=="engage":
            # CC8: the effect lands only if the shared span completes (see _advance_exchanges).
            live.span_until=tick+ConversationTuning.SPEND_TIME_SPAN_TICKS
            live.span_decay=decay
        else:
            _remember(target,actor,5,key,tick,day(),location,"participant",0,"",0,topic,0,_weighted_delta(target,result.effects[0],decay))
            _remember(actor,target,5,key,tick,day(),location,"participant",0,"",0,topic,0,_weighted_delta(actor,result.effects[1],decay))
    if row.family=="read" and row.subject=="person" and resolved:
        live.reads=int(live.reads)+1
        budget.reads=mini(1000,int(budget.reads)+1)
    if row.subject=="none" and resolved: budget.intents[intent]=true
    if not result.claim.is_empty():
        _claim(actor,target,about,result.claim.kind,"read:"+target+":"+about+":"+intent+":"+str(day()),int(result.claim.detail),str(result.claim.other),int(result.claim.confidence))
    if intent=="share_observation" and resolved:
        var trust := int(social_state.owners[target].edges[actor].scores[1])
        var confidence := SocialState.recency(memory,day())*(400+trust*600/1000)/1000*ConversationTuning.TOLD_PERMILLE/1000
        var told := _claim(target,actor,about,"work_seen" if int(memory.kind)<=1 else "help_seen",str(memory.key),int(memory.kind),"",confidence)
        if response=="engage" and not told.is_empty(): _hearsay(target,about,int(memory.kind),int(told.confidence))
        live.content=true
    if row.family=="read" and response=="engage": live.content=true
    if intent=="ask_source" and response in ["withhold","deflect"]: live.source_withheld=true
    if intent=="keep_between_us" and response in ["engage","hedge"]:
        SocialExchange.keep(social_exchange,"expectations",target,{"id":SocialExchange.issue(social_exchange),"x":live.id,"speaker":actor,"tick":tick,"day":day(),"sig":5})
    for owner: String in [actor,target]:
        _record(owner,target if owner==actor else actor,actor,live,result.intent,response,about,result.line,int(result.retention))
    live.beats=int(live.beats)+1
    var params := {}
    for slot: String in result.params:
        params[slot]=roster[result.params[slot]].name if roster.has(result.params[slot]) else result.params[slot]
    if roster.has(about): params["subject"]=roster[about].name
    if not params.has("condition"): params["condition"]=_condition_word(target)
    var text: String="" if result.line.is_empty() else ConversationTemplates.render(result.line,params)
    return {"intent":str(result.intent),"response":response,"text":text}

## Hearsay may nudge perceived contribution only, capped per owner/subject/day (OD9).
func _hearsay(owner: String, subject: String, kind: int, confidence: int) -> void:
    var budget := SocialExchange.budget(social_exchange,owner,subject,day())
    var firsthand: int=SocialState.weighted(mini(kind,4),roster[owner].get("attributes",{}))[2]
    var amount := mini(firsthand*ConversationTuning.HEARSAY_PERCENT/100*confidence/1000,int(ConversationTuning.HEARSAY_CAP[2])-int(budget.hearsay[2]))
    if amount<=0: return
    var applied: Array=SocialState.apply(social_state.owners[owner].edges[subject],[0,0,amount,0],day())
    budget.hearsay[2]=int(budget.hearsay[2])+int(applied[2])

## Per-tick v9 exchange upkeep: separation ends an exchange cleanly (OD8) and a
## completed spend_time span lands its bounded effect once (CC8).
func _advance_exchanges() -> void:
    for actor: String in _live.keys():
        var live: Dictionary=_live[actor]
        var camp: CampSimulation=camps[roster[actor].location]
        if not _direct_presence(actor,live.partner):
            _close_exchange(actor,camp,"left",_separation_by(actor,live.partner))
            revision+=1
            continue
        if int(live.span_until)>=0 and tick>=int(live.span_until):
            _complete_span(actor,live)

func _complete_span(actor: String, live: Dictionary) -> void:
    var target: String=live.partner
    var effects: Array=ConversationCatalog.INTENTS.spend_time.effects.engage
    var key := _talk_key(str(live.id)+":span:"+str(live.span_until))
    var location: String=roster[actor].location
    _remember(target,actor,5,key,tick,day(),location,"participant",0,"",0,"spend_time",0,_weighted_delta(target,effects[0],int(live.span_decay)))
    _remember(actor,target,5,key,tick,day(),location,"participant",0,"",0,"spend_time",0,_weighted_delta(actor,effects[1],int(live.span_decay)))
    live.span_until=-1
    var line := ConversationTemplates.pick("_span_end","engage",SocialExchange.style(knowledge_view(target,actor,"spend_time","",live).ratings),"",SocialExchange.roll(str(rng.seed),actor+":"+target+":"+str(live.opened)+":span"))
    if not line.is_empty(): live.transcript.append({"speaker":target,"intent":"_span_end","response":"engage","text":ConversationTemplates.render(line,{"condition":_condition_word(target)})})
    if live.transcript.size()>12: live.transcript.pop_front()
    revision+=1

## Bystanders (M2): tribemates who can see the pair during an open beat record one
## owner-scoped sighting per exchange. Aside beats are not overheard in 5E (OD2).
func _bystanders(actor: String, target: String, live: Dictionary) -> void:
    var witnesses:=_audience(actor,target)
    if slice_npc_exchange.is_valid() and social_physical_locations.has(roster[actor].location):
        # M5: seeing a pair is distinct from hearing their words. Visible,
        # unobstructed interactions can be observed without overhearing content.
        witnesses=[]
        if dynamics_observer.is_valid():
            for id: String in roster:
                if id in [actor,target] or roster[id].location!=roster[actor].location or roster[id].status!="active":continue
                if dynamics_observer.call(id,actor,roster[actor].location,"nearby") and dynamics_observer.call(id,target,roster[actor].location,"nearby"):witnesses.append(id)
    for owner: String in witnesses:
        # BY6: a human bystander gets exactly the rule an NPC at the same spot gets.
        if live.seen.has(owner): continue
        live.seen[owner]=true
        var rows: Array=social_exchange.sightings[owner]
        var count := 1
        for i in range(rows.size()-1,-1,-1):
            if [rows[i].a,rows[i].b] in [[actor,target],[target,actor]]:
                count=mini(ConversationTuning.SIGHTING_MAX_COUNT,int(rows[i].count)+1)
                rows.remove_at(i)
        SocialExchange.keep(social_exchange,"sightings",owner,{"id":SocialExchange.issue(social_exchange),"a":actor,"b":target,"privacy":"open","count":count,"tick":tick,"day":day(),"sig":2})

## Others who can directly see the speaker (same rule as conversation presence).
func _audience(actor: String, target: String) -> Array:
    var result := []
    for owner: String in roster:
        if owner in [actor,target] or roster[owner].location!=roster[actor].location or roster[owner].tribe!=roster[actor].tribe: continue
        if slice_npc_exchange.is_valid() and social_physical_locations.has(roster[actor].location):
            # M5 audibility is spatial, not mutual eye contact. A nearby worker
            # can overhear either speaker without facing them.
            if roster[owner].status=="active" and dynamics_observer.is_valid() and (dynamics_observer.call(owner,actor,roster[actor].location,"hearing") or dynamics_observer.call(owner,target,roster[actor].location,"hearing")):result.append(owner)
        elif _direct_presence(owner,actor): result.append(owner)
    return result

## CM10: on the first exchange of a day the partner may refer back to the
## player's last topic with them on an earlier day (partner-owned history only).
func _recall(actor: String, target: String) -> String:
    var last := {}
    for row: Dictionary in social_exchange.history[target]:
        if row.with!=actor: continue
        if int(row.day)>=day(): return ""
        if row.speaker==actor and ConversationLines.OPTION_LABELS.has(row.intent): last=row
    if last.is_empty() or int(_recalled.get(actor+":"+target,-1))==day(): return ""
    _recalled[actor+":"+target]=day()
    var line := ConversationTemplates.pick("_recall","engage","","",SocialExchange.roll(str(rng.seed),actor+":"+target+":"+str(day())+":recall"))
    if line.is_empty(): return ""
    var topic: String=ConversationLines.OPTION_LABELS[last.intent]
    topic=topic.replace("{subject}",roster[last.about].name if roster.has(last.about) else "that")
    return ConversationTemplates.render(line,{"topic":topic})

## {condition} (TEMPLATE_CONTRACT rev 2): the speaker's own visible state only.
func _condition_word(owner: String) -> String:
    var c: Dictionary=conditions[owner]
    if int(c.hydration)<35*LivingCampRules.SCALE: return "thirsty"
    if int(c.energy)<35*LivingCampRules.SCALE: return "worn out"
    if int(c.nutrition)<35*LivingCampRules.SCALE: return "hungry"
    return ""

## {source} for ask_source (TEMPLATE_CONTRACT rev 2). Empty when the listener's
## answer rests on their own evidence (always so in 5E: reads are firsthand).
## Otherwise the teller who told the listener, named only if the asker has met
## them, else "someone". Never the asker's own private knowledge.
func _source_label(listener: String, asker: String, about: String, told: Dictionary) -> String:
    if told.is_empty() or str(told.get("origin","")).begins_with("read:"): return ""
    for claim: Dictionary in social_exchange.claims[listener]:
        if claim.subject!=about: continue
        var teller: String=claim.speaker
        if teller==asker or teller==listener or not roster.has(teller): continue
        var met: bool=not tribal_dynamics.pairs[asker].get(teller,{}).get("first",{}).is_empty()
        return str(roster[teller].name) if met else "someone"
    return ""

## Engine-made subject label from the player's own facts only (UI_CONTRACT §2.2).
func _subject_label(owner: String, kind: String, ref: String) -> String:
    match kind:
        "person":
            return str(roster[ref].name) if roster.has(ref) else ""
        "need":
            return ref
        "owned_claim":
            for claim: Dictionary in social_exchange.claims[owner]:
                if _ref(owner,int(claim.id))==ref: return str(roster[claim.subject].name)
        "owned_memory":
            for memory: Dictionary in social_state.owners[owner].memories:
                if str(memory.id)!=ref: continue
                var noun: String=["the gathering","the gathering","the materials","the water run","the water"][mini(int(memory.kind),4)]+" (day "+str(memory.day)+")"
                if memory.subject==_live.get(owner,{}).get("partner",""): return noun
                return str(roster[memory.subject].name)+" and "+noun
    return ""

func _choices(owner: String, options: Dictionary, follow: Array) -> Array:
    var result := []
    for intent: String in ConversationCatalog.INTENTS:
        if not options.has(intent): continue
        var row: Dictionary=ConversationCatalog.INTENTS[intent]
        var subjects := []
        if row.subject not in ["none","exchange"]:
            for ref: Variant in options[intent]:
                subjects.append({"ref":str(ref),"label":_subject_label(owner,row.subject,str(ref))})
        result.append({"intent":intent,"label":str(ConversationLines.OPTION_LABELS.get(intent,intent)),"category":row.category,"follow_up":intent in follow,"subjects":subjects})
    var order: Array=ConversationCatalog.CATEGORIES
    result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        if a.follow_up!=b.follow_up: return a.follow_up
        if a.category!=b.category: return order.find(a.category)<order.find(b.category)
        return ConversationCatalog.INTENTS.keys().find(a.intent)<ConversationCatalog.INTENTS.keys().find(b.intent))
    return result

## Opaque, stable, owner-scoped token for a host-issued id. Global sequence numbers
## would reveal how much happened elsewhere (cf. 5C owner-local memory ids).
func _ref(owner: String, id: int) -> String:
    return (str(rng.seed)+":ref:"+owner+":"+str(id)).sha256_text().substr(0,16)

## Owner-scoped conversation projection for the human (UI contract source).
func conversation_view(principal: String, include_knowledge := true) -> Dictionary:
    var actor := contestant_for(principal)
    if actor.is_empty() or ruleset_version<9: return {}
    var result := {"active":false,"phase":phase_context()}
    var live: Dictionary=_live.get(actor,{})
    if not live.is_empty():
        var options := conversation_options(actor,live.partner)
        var follow := []
        if not live.transcript.is_empty():
            for next: String in ConversationCatalog.INTENTS[live.transcript.back().intent].get("follow_ups",[]) if ConversationCatalog.INTENTS.has(live.transcript.back().intent) else []:
                if options.has(next): follow.append(next)
        result.merge({"active":true,"exchange":_ref(actor,int(live.id)),"with":live.partner,"step":live.beats,"privacy":live.privacy,
            "beats_left":maxi(0,ConversationTuning.MAX_PLAYER_BEATS-int(live.beats)),"options":options,"follow_ups":follow,
            "transcript":live.transcript.duplicate(true),"exits":ConversationCatalog.EXITS,"choices":_choices(actor,options,follow),
            "nearby":not _audience(actor,live.partner).is_empty()},true)
        if not str(live.get("request","")).is_empty():
            result["request"]={"category":str(live.request),"answers":ConversationTuning.REQUEST_ANSWERS.duplicate(),"exchange":_ref(actor,int(live.id))}
        # Rev 4.1: the player's own agreement as helper with this partner (5D
        # record, helper's view), so a chip can update mid-talk.
        var deal: Dictionary=tribal_dynamics.agreements.get(actor,{})
        if not deal.is_empty() and deal.requester==live.partner:
            result["agreement"]={"with":live.partner,"category":str(deal.category),"status":str(deal.status)}
    elif _closed.has(actor):
        result["closed"]=_closed[actor].duplicate()
    var invitation: Dictionary=social_exchange.invitations.get(actor,{})
    if not invitation.is_empty():
        result["invitation"]={"token":_ref(actor,int(invitation.tok)),"from":invitation.from,"label":_invite_text(actor,invitation),
            "progress":clampf(1.0-float(invitation.left)/ConversationTuning.INVITATION_LAPSE_TICKS,0,1),"remaining_ticks":int(invitation.left)}
    elif _invite_closed.has(actor):
        result["invitation_closed"]=_invite_closed[actor].duplicate()
    var partner: String=str(live.get("partner",invitation.get("from","")))
    if not partner.is_empty(): result["familiarity"]=_familiarity(actor,partner)
    if slice_view.is_valid(): result["selection"] = slice_view.call()
    if slice_group_view.is_valid():
        var group_view: Dictionary = slice_group_view.call()
        if not group_view.is_empty(): result["group"] = group_view
    result["knowledge"]=SocialExchange.projection(social_exchange,actor) if include_knowledge else {"history":[],"claims":[],"sightings":[],"expectations":[]}
    for list: Array in result.knowledge.values():
        for row: Dictionary in list: row.id=_ref(actor,int(row.id))
    return result

# ------------------------------------------------------- Phase 5E M3 (v9) ---

## Semantic boundary (activity completion, SPEC §5.2): continue a held intention's
## bounded search, or evaluate a new one. Never per frame, never all-pairs.
func _initiative_boundary(npc: String) -> void:
    var held: Dictionary=social_exchange.intentions.get(npc,{})
    if not held.is_empty():
        if held.st=="seek":
            held.n=int(held.n)+1
            if int(held.n)>ConversationTuning.SEEK_ATTEMPTS: _drop_intention(npc)
            else: _intention_try(npc)
        return
    var chosen: Dictionary=slice_objectives.call(npc) if slice_objectives.is_valid() else {}
    if chosen.is_empty():chosen=SocialInitiative.evaluate(self,npc)
    if chosen.is_empty(): return
    social_exchange.intentions[npc]=chosen
    _intention_try(npc)

func _drop_intention(npc: String) -> void:
    social_exchange.intentions.erase(npc)

## Every 8 ticks: intentions whose target is now actually present proceed; stale
## ones lapse at their window or at dawn (no exchange persists across dawn).
func _intentions_step() -> void:
    for npc: String in social_exchange.intentions.keys():
        var row: Dictionary=social_exchange.intentions[npc]
        if row.st=="invited": continue
        var start: int=int(row.r) if row.st=="later" else int(row.at)
        if int(row.day)!=day() or tick-start>ConversationTuning.SEEK_TICKS:
            _drop_intention(npc)
            continue
        if row.st=="later" and tick<int(row.r): continue
        _intention_try(npc)

## Arrival is actual co-presence (NI3): a destination is never presence. An NPC
## target hears the opener at once; a human target gets a consent card (CP1).
func _intention_try(npc: String) -> bool:
    var row: Dictionary=social_exchange.intentions[npc]
    var target: String=row.to
    if not SocialInitiative.available(self,npc) or not SocialInitiative.available(self,target) or not _direct_presence(npc,target): return false
    if roster[target].controller=="human":
        var recalled := 0 if row.m in ["practical","thank_request","check_request"] else SocialInitiative.callback(self,npc,target)
        var family: String="_invite_callback" if recalled>0 else "_invite_"+str(row.m)
        var view := knowledge_view(npc,target,"check_in","",{"privacy":"open","beats":0,"reads":0,"source_withheld":false})
        var line := ConversationTemplates.pick(family,"engage",SocialExchange.style(view.ratings),SocialExchange.band(view),SocialExchange.roll(str(rng.seed),npc+":"+target+":"+str(tick)+":invite"))
        social_exchange.invitations[target]={"tok":SocialExchange.issue(social_exchange),"from":npc,"m":row.m,"ev":row.ev,"s":row.s,"at":tick,
            "left":ConversationTuning.INVITATION_LAPSE_TICKS,"line":"" if line.is_empty() else str(line.set)+":"+str(line.variant),"day":day(),"c":recalled}
        _invite_closed.erase(target)
        # The NPC has walked up and waits for the answer instead of wandering off.
        var mine: Dictionary=camps[roster[npc].location].people[npc]
        if mine.stage=="occupied": mine.deadline=maxi(int(mine.deadline),tick+ConversationTuning.INVITATION_LAPSE_TICKS)
        row.st="invited"
        revision+=1
        return true
    # At most one NPC-NPC exchange resolves per tick (spike control); a second
    # one simply waits for the next presence check.
    if row.m!="practical" and _npc_talk_at==tick: return false
    if row.m=="practical": practical_request(npc,target,str(row.s))
    else:
        _npc_talk_at=tick
        if slice_npc_exchange.is_valid():
            var outcome: Dictionary=slice_npc_exchange.call(npc,target,row)
            if not outcome.get("ok",false):return false
            social_exchange.intentions.erase(npc)
            revision+=1
            return true
        _npc_exchange(npc,target,row)
    SocialInitiative.note(self,npc,target,row.m,"exchange",row.ev)
    social_exchange.intentions.erase(npc)
    revision+=1
    return true

## NPC↔NPC exchange (CM5, NI8): 2-4 beats resolved through the same resolver at
## one tick, alternating speakers; each reply is a natural follow-up offered from
## the replying NPC's own facts. Nothing persists across ticks or dawn.
func _npc_exchange(a: String, b: String, intention: Dictionary) -> int:
    var intent: String=ConversationTuning.MOTIVES[intention.m].intent
    var live := {"id":SocialExchange.issue(social_exchange),"partner":b,"beats":0,"reads":0,"content":false,"source_withheld":false,
        "privacy":str(ConversationCatalog.INTENTS[intent].privacy),"opened":tick,"transcript":[],"last":"","shared":"","seen":{},"span_until":-1,"span_decay":100}
    var span: int=int(ConversationTuning.NPC_BEATS[1])-int(ConversationTuning.NPC_BEATS[0])+1
    var total: int=int(ConversationTuning.NPC_BEATS[0])+SocialExchange.roll(str(rng.seed),a+":"+b+":"+str(tick)+":beats")%span
    var speaker := a
    var listener := b
    var subject: String=intention.s
    if intention.m=="check_request":
        # Same once-per-agreement receipt as the player path (_open_invited).
        SocialState._receipt_seen(social_state.owners[a].edges[b],_talk_key("check_request:"+subject))
        subject=""
    var offered := {}
    for k in total:
        live.partner=listener
        var result := _resolve_beat(speaker,listener,intent,subject,live,offered)
        if result.is_empty(): break
        if ConversationCatalog.INTENTS[intent].privacy=="open" and live.privacy=="open": _bystanders(speaker,listener,live)
        if result.response in ["leave","decline","busy"]: break
        var options := conversation_options(listener,speaker)
        offered=options
        var nexts := []
        for next: String in ConversationCatalog.INTENTS.get(result.intent,ConversationCatalog.INTENTS[intent]).follow_ups:
            if options.has(next) and next not in ["spend_time","practical_request"]: nexts.append(next)
        if nexts.is_empty(): break
        var pick := SocialExchange.roll(str(rng.seed),a+":"+b+":"+str(live.opened)+":"+str(k))
        intent=nexts[pick%nexts.size()]
        subject=""
        if not options[intent].is_empty(): subject=str(options[intent][pick%options[intent].size()])
        var swap := speaker
        speaker=listener
        listener=swap
    if slice_npc_record.is_valid() and not live.transcript.is_empty():slice_npc_record.call(a,b,live)
    return int(live.beats)

## Lapse (CP1): 80 co-present ticks, separation, a new busy action, or dawn. A
## lapse counts as Later and is never worse. In Held the clock does not run
## while a card is pending (LocalGameSession), so nothing lapses.
func _invitations_tick() -> void:
    for human: String in social_exchange.invitations.keys():
        var row: Dictionary=social_exchange.invitations[human]
        var camp: CampSimulation=camps[roster[human].location]
        var busy: bool=camp.conversations.has(human) or camp.conversations.values().has(human) or _live.has(human) or unavailable.has(human) or not _practical_safe(human)
        if int(row.day)!=day() or busy or not _direct_presence(row.from,human):
            # Dawn and an NPC-caused separation are not the player's put-off.
            _answer_invitation(human,"lapse","dawn" if int(row.day)!=day() else "busy" if busy else "separated","unknown" if int(row.day)!=day() else "player" if busy else _separation_by(human,row.from,false))
            revision+=1
            continue
        row.left=int(row.left)-1
        if int(row.left)<=0:
            _answer_invitation(human,"lapse","timeout","player")
            revision+=1

## Applies one answer (accept, later, brush_off) or a lapse. CC7 costs land on
## the NPC's edge toward the human; Later/lapse are free the first time per NPC
## per day; Brush off costs more and ends that motive for the day.
func _answer_invitation(human: String, answer: String, reason := "answered", by := "player") -> Dictionary:
    var row: Dictionary=social_exchange.invitations[human]
    var npc: String=row.from
    var motive: String=row.m
    social_exchange.invitations.erase(human)
    _invite_closed[human]={"from":npc,"status":"lapsed" if answer=="lapse" else answer,"reason":reason,"by":by}
    if answer=="lapse" and by!="player":
        # Not the player's doing: no put-off recorded, no cost; the NPC drops it.
        social_exchange.intentions.erase(npc)
        return {"type":"invitation_closed","with":npc,"status":"lapsed","reason":reason,"by":by}
    var key := _talk_key(str(row.tok)+":"+answer)
    var location: String=roster[npc].location
    match answer:
        "accept":
            SocialInitiative.note(self,npc,human,motive,"accept",row.ev)
            social_exchange.intentions.erase(npc)
            _invite_closed.erase(human)
            return _open_invited(human,npc,row)
        "brush_off":
            SocialInitiative.note(self,npc,human,motive,"brush_off",row.ev)
            _remember(npc,human,5,key,tick,day(),location,"participant",0,"",0,"_rebuff",0,_weighted_delta(npc,ConversationTuning.BRUSH_OFF_COST,100))
            social_exchange.intentions.erase(npc)
        _:
            var retried := false
            for done: Dictionary in social_exchange.recent.get(npc,[]):
                if done.to==human and done.m==motive and done.a in ["later","lapse"] and int(done.day)==day(): retried=true
            if retried:
                SocialInitiative.note(self,npc,human,motive,"retry_later",row.ev)
                _remember(npc,human,5,key,tick,day(),location,"participant",0,"",0,"_deferred",0,_weighted_delta(npc,ConversationTuning.LATER_RETRY_COST,100))
                social_exchange.intentions.erase(npc)
            else:
                SocialInitiative.note(self,npc,human,motive,answer,row.ev)
                var intention: Dictionary=social_exchange.intentions.get(npc,{})
                if not intention.is_empty():
                    intention.st="later"
                    intention.r=tick+ConversationTuning.LATER_RETRY_TICKS
    return {"type":"invitation_closed","with":npc,"status":"lapsed" if answer=="lapse" else answer,"reason":reason,"by":by}

## Talk now: opens through the normal consent path (same interrupts as
## talk.begin). The opener lands as an explicit, consented beat.
func _open_invited(human: String, npc: String, row: Dictionary) -> Dictionary:
    var camp: CampSimulation=camps[roster[human].location]
    if ruleset_version>=5:
        for id: String in [human,npc]:
            CampGathering.cancel(gathering_state,id)
            gathering_state.routes.erase(id)
    _hold_talk_anchors(human,npc)
    camp.interrupt(human,tick)
    camp.interrupt(npc,tick)
    camp.conversations[human]=npc
    var intent: String=ConversationTuning.MOTIVES[row.m].intent
    var text := _invite_text(human,row)
    # AS15: a callback opener continues the earlier topic, so its follow-ups are offered.
    var shown: String=str(_callback_row(row).get("intent",intent))
    _live[human]={"id":SocialExchange.issue(social_exchange),"partner":npc,"beats":0,"reads":0,"content":false,"source_withheld":false,"privacy":str(ConversationCatalog.INTENTS[intent].privacy),
        "opened":tick,"transcript":[{"speaker":npc,"intent":shown,"response":"engage","text":text}],"last":"","shared":"","seen":{},"span_until":-1,"span_decay":100}
    _closed.erase(human)
    _mark_origin(human,npc)
    var live: Dictionary=_live[human]
    # SPEC 3.1/CC7: the NPC's request is open until the player takes a beat.
    if row.m=="practical": live["request"]=str(row.s)
    var catalog_row: Dictionary=ConversationCatalog.INTENTS[intent]
    var pair: Array=catalog_row.effects.get("engage",[ConversationCatalog.Z,ConversationCatalog.Z])
    var memory := {}
    for m: Dictionary in social_state.owners[npc].memories:
        if row.m!="check_request" and str(m.id)==str(row.s): memory=m
    var about: String=str(memory.get("subject",""))
    var key := _talk_key(intent+":"+str(memory.key)) if catalog_row.resolver=="grounded" and not memory.is_empty() else _talk_key("check_request:"+str(row.s)) if row.m=="check_request" else _talk_key(str(live.id)+":open")
    var location: String=roster[human].location
    _remember(human,npc,5,key,tick,day(),location,"participant",0,"",0,intent,0,_weighted_delta(human,pair[0],100))
    _remember(npc,human,5,key,tick,day(),location,"participant",0,"",0,intent,0,_weighted_delta(npc,pair[1],100))
    if intent=="share_observation" and not memory.is_empty():
        var trust := int(social_state.owners[human].edges[npc].scores[1])
        var confidence := SocialState.recency(memory,day())*(400+trust*600/1000)/1000*ConversationTuning.TOLD_PERMILLE/1000
        var told := _claim(human,npc,about,"work_seen" if int(memory.kind)<=1 else "help_seen",str(memory.key),int(memory.kind),"",confidence)
        if not told.is_empty(): _hearsay(human,about,int(memory.kind),int(told.confidence))
        live.content=true
    for owner: String in [human,npc]:
        _record(owner,npc if owner==human else human,npc,live,intent,"engage",about,{},ConversationCatalog.retention(intent,"engage"))
    if catalog_row.privacy=="open": _bystanders(npc,human,live)
    return {"type":"conversation_opened","with":npc,"exchange":_ref(human,int(live.id)),"step":0,"reply":text,"recall":false,"invited":true}

## The opener as the human sees it: engine-picked line, slots from the NPC's own
## facts and public names only. Never the motive id.
func _invite_text(_human: String, row: Dictionary) -> String:
    var parts: PackedStringArray=str(row.line).split(":")
    if parts.size()!=2: return ""
    var params := {"condition":_condition_word(row.from),"need":_request_need(row)}
    for m: Dictionary in social_state.owners[row.from].memories:
        if str(m.id)==str(row.s) and roster.has(m.subject): params["subject"]=roster[m.subject].name
    var earlier := _callback_row(row)
    if not earlier.is_empty():
        params["topic"]=str(ConversationLines.OPTION_LABELS[earlier.intent]).replace("{subject}",roster[earlier.about].name if roster.has(earlier.about) else "that")
    return ConversationTemplates.render({"intent":"_invite_callback" if int(row.get("c",0))>0 else "_invite_"+str(row.m),"response":"engage","set":parts[0],"variant":int(parts[1])},params)

## The NPC's own history row an invitation calls back to (AS15), or {}.
func _callback_row(row: Dictionary) -> Dictionary:
    if int(row.get("c",0))<=0: return {}
    for earlier: Dictionary in social_exchange.history[row.from]:
        if int(earlier.id)==int(row.c): return earlier
    return {}

## Relationship chip (UI_CONTRACT §5): the player's own facts only.
func _familiarity(owner: String, other: String) -> String:
    var exchanges := {}
    for row: Dictionary in social_exchange.history[owner]:
        if row.with==other: exchanges[row.x]=true
    if exchanges.size()>=3: return "familiar"
    if not exchanges.is_empty() or not tribal_dynamics.pairs[owner].get(other,{}).get("first",{}).is_empty(): return "met"
    return "new"

## CC7: the player ends or walks away while an NPC's request is still unanswered
## (no player beat yet): [-2,0,0,0] on the NPC's edge, once per pair per day; the
## need stays unresolved and no refusal is recorded (no phantom 5D attempt). An
## NPC that left its own spot is not walked out on.
func _walkout(human: String) -> void:
    var live: Dictionary=_live.get(human,{})
    if str(live.get("request","")).is_empty() or int(live.beats)>0: return
    var npc: String=live.partner
    _remember(npc,human,5,_talk_key(str(live.id)+":walkout"),tick,day(),roster[npc].location,"participant",0,"",0,"_walkout",0,_weighted_delta(npc,ConversationTuning.WALKOUT_COST,100))

## Public test seam (UI_CONTRACT §7): an NPC that can see the player offers an
## approach card now, through the same rules as natural initiative. Tests only;
## never called by game code. Returns false when the rules refuse (busy, swimming,
## another card pending, not present).
func offer_invitation_for_test(npc: String, motive := "get_acquainted") -> bool:
    var human := contestant_for(player_id)
    if ruleset_version<9 or human.is_empty() or not roster.has(npc) or roster[npc].controller!="ai" or not ConversationTuning.MOTIVES.has(motive) or social_exchange.intentions.has(npc): return false
    social_exchange.intentions[npc]={"m":motive,"to":human,"st":"seek","ev":"t"+str(tick),"s":"","at":tick,"n":0,"r":-1,"day":day()}
    if _intention_try(npc): return true
    social_exchange.intentions.erase(npc)
    return false

## {need} for request-related lines: the category word, from the requester's own
## request or its own agreement / witnessed memory.
func _request_need(row: Dictionary) -> String:
    match str(row.get("m","")):
        "practical": return str(row.s)
        "check_request":
            for record: Dictionary in tribal_dynamics.agreements.values():
                if str(record.id)==str(row.s) and record.requester==row.from: return str(record.category)
        "thank_request":
            for m: Dictionary in social_state.owners[row.from].memories:
                if str(m.id)==str(row.s): return "materials" if int(m.kind)==2 else "water"
    return ""

## The player's answer to an open NPC practical request. agree: the same gates as
## 5D practical_request (busy, daily accepted cap, issue limit, safe) minus the AI
## willingness roll, because the player has consented; then TribalDynamics.accept
## (its effects are the only consequence). decline: the 5D declined attempt, no
## cost. defer: nothing recorded, no cost. The request closes either way, so
## CC7 walk-out no longer applies.
func _answer_request(human: String, npc: String, answer: String, live: Dictionary) -> Dictionary:
    var category: String=str(live.request)
    var key := npc+":"+human+":"+category
    var outcome: String={"agree":"agreed","decline":"declined","defer":"deferred"}[answer]
    if answer=="agree":
        var capped := false
        for actor: String in [npc,human]:
            var accepted: Array=tribal_dynamics.accepted.get(actor,[day(),0])
            if accepted[0]==day() and accepted[1]>=2: capped=true
        if capped or int(tribal_dynamics.issued)>=SocialState.LIMIT or TribalDynamics.busy(tribal_dynamics,npc,tick) or TribalDynamics.busy(tribal_dynamics,human,tick) or not _practical_safe(npc) or not _practical_safe(human) or int(tribal_dynamics.attempts.get(key,{}).get("day",0))==day() \
                or not _feasible_now(human,category):
            # Revalidated like the 5D request path: an obsolete or infeasible ask
            # (the need is gone, no useful work) resolves naturally, no agreement.
            outcome="unable"
        else:
            tribal_dynamics.attempts[key]={"tick":tick,"day":day(),"response":"accepted"}
            TribalDynamics.accept(tribal_dynamics,social_state,npc,human,category,tick,day())
    elif answer=="decline" and int(tribal_dynamics.attempts.get(key,{}).get("day",0))!=day():
        tribal_dynamics.attempts[key]={"tick":tick,"day":day(),"response":"declined"}
    live.erase("request")
    var family: String="_request_"+outcome
    var view := knowledge_view(npc,human,"check_in","",live)
    var line := ConversationTemplates.pick(family,"engage",SocialExchange.style(view.ratings),SocialExchange.band(view),SocialExchange.roll(str(rng.seed),npc+":"+human+":"+str(live.opened)+":request"))
    var text := "" if line.is_empty() else ConversationTemplates.render(line,{"condition":_condition_word(npc),"need":category})
    live.transcript.append({"speaker":npc,"intent":"practical_request","response":"engage" if outcome=="agreed" else "decline" if outcome=="declined" else "busy","text":text})
    var event := {"type":"request_answered","with":npc,"exchange":_ref(human,int(live.id)),"answer":answer,"outcome":outcome,"category":category,"reply":text}
    if outcome=="agreed": event["deadline_ticks"]=int(tribal_dynamics.agreements[human].deadline)-tick
    return event

## Abstract camps only: remember where each side stood when a talk opened (never saved;
## a reload releases the talk anyway).
func _hold_talk_anchors(a: String, b: String) -> void:
    if social_physical_locations.has(roster[a].location): return
    for actor: String in [a,b]:
        var anchor := _social_occupied_anchor(actor)
        if not anchor.is_empty(): _talk_anchor[actor]=anchor
