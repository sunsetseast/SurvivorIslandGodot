class_name TonsaiNpc
extends CampHumanoidMotor

var contestant: String
var display_name: String
var session: GameSession
var local_host: LocalGameSession
var remote: RemoteGameSession
var is_remote_human := false
var destinations: Dictionary[StringName, Vector3]
var agent: NavigationAgent3D
var target_activity: StringName = &""
var delay := 0.0
var talking_to: Node3D
var at_activity := false
var travel_distance := 0.0
var _no_progress := 0.0
var _approach := Vector3.INF
var _island_seek_to := ""
var _island_seek_point := Vector3.INF
var _island_social_route := false

func _ready() -> void:
    collision_layer = 8 if remote == null else 0
    collision_mask = 1 | 4
    super()
    if remote == null:
        _create_agent()
    else:
        set_physics_process(false)
    _create_label()

func _create_agent() -> void:
    agent = NavigationAgent3D.new()
    agent.radius = RADIUS
    agent.path_desired_distance = .55
    agent.target_desired_distance = .60
    agent.path_max_distance = 2.5
    add_child(agent)
func _create_label() -> void:
    var identifier := Label3D.new()
    identifier.text = display_name
    identifier.position.y = 1.92
    identifier.pixel_size = .0035
    identifier.font = IslandTheme.font()
    identifier.modulate = Color.WHITE
    identifier.outline_modulate = Color.BLACK
    identifier.font_size = 45
    identifier.outline_size = 5
    identifier.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    identifier.visibility_range_end = 15.0
    add_child(identifier)

func _process(_delta: float) -> void:
    if remote == null:
        return
    var frame := remote.interpolated(contestant)
    if frame.is_empty():
        return
    position = frame.position
    set_heading(frame.heading)
    var activity := remote.activity("tonsai", contestant)
    if frame.talking:
        set_motion(&"Talk")
    elif int(frame.locomotion) >= Locomotion.SWIM:
        set_motion(&"Swim" if frame.speed > .16 else &"Tread")
    elif frame.speed > .16:
        set_motion(&"Jog" if frame.speed > 2.55 else &"Walk")
    elif activity.get("stage") == "occupied" and activity.get("activity") == "shelter":
        set_motion(&"SitDown")
    else:
        set_motion(&"Idle")
    presentation.match_speed(motion_clip, frame.speed)

func _physics_process(delta: float) -> void:
    if local_host!=null and local_host.island_slice!=null:
        if _island_social_motion(delta):
            _island_social_route=true
            return
        if _island_social_route:
            _island_social_route=false
            _island_seek_to=""
            # Rebuild the physical route from the still-authoritative activity.
            target_activity=&""
            at_activity=false
    if is_instance_valid(talking_to):
        walk_direction(Vector3.ZERO, false, delta, false)
        face_point(talking_to.global_position, delta)
        set_motion(&"Talk")
        return
    if delay > 0.0:
        delay -= delta
        walk_direction(Vector3.ZERO, false, delta, motion_clip == &"Idle")
        return
    var activity := session.activity(TonsaiCamp.LOCATION, contestant)
    var assigned := StringName(activity.get("activity", ""))
    if target_activity != assigned:
        if not target_activity.is_empty():
            _leave()
            return
        target_activity = assigned
        if not target_activity.is_empty():
            if activity.get("gathering",false):
                var p: Array = activity.point
                _approach = Vector3(float(p[0]), global_position.y, float(p[2]))
                var parent_camp := get_parent() as TonsaiCamp
                if parent_camp != null: _approach = parent_camp.site.ground(float(p[0]),float(p[2]))
            else: _approach = destinations.get(target_activity,global_position)
            if local_host != null and not session.view(TonsaiCamp.LOCATION).get("condition", {}).is_empty():
                var angle := float(contestant.hash() % 18) * TAU / 18.0
                _approach += Vector3(cos(angle), 0, sin(angle)) * (.05 if activity.get("gathering",false) else .7)
            agent.target_desired_distance=.15 if activity.get("gathering",false) else .60
            agent.target_position = _approach
    if target_activity==assigned and activity.get("gathering",false) and activity.get("stage")=="travel":
        var point: Array=activity.point
        var camp := get_parent() as TonsaiCamp
        var destination := camp.site.ground(point[0],point[2])
        if _approach.distance_to(destination)>.16:
            _approach=destination
            agent.target_position=destination
            at_activity=false
    if target_activity.is_empty():
        walk_direction(Vector3.ZERO, false, delta)
        return
    if activity.get("stage") == "occupied":
        walk_direction(Vector3.ZERO, false, delta, false)
        if not at_activity:
            at_activity = true
            _activity_pose()
        return
    var observed := false
    if local_host != null and _close_to(_approach, .3 if activity.get("gathering",false) else .83):
        if activity.get("gathering",false):
            var camp := get_parent() as TonsaiCamp
            var reachable := camp != null and camp.gathering != null and camp.gathering.safe(self)
            if reachable:
                var query := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.8,_approach+Vector3.UP*.3,1|4)
                reachable = get_world_3d().direct_space_state.intersect_ray(query).is_empty()
            if reachable and activity.get("operation") in ["tool.place","tool.return"]:
                reachable=camp.gathering.clear_rest("machete",CampGathering.STOCKPILE if activity.operation=="tool.return" else TonsaiGathering.coords(global_position))
            observed = local_host.report_gathering_arrival(contestant,TonsaiGathering.coords(global_position),reachable,true,camp.gathering.landing_clear(str(target_activity)) if camp.gathering.projection.get("sources",{}).has(str(target_activity)) else true)
        else: observed = local_host.report_travel(contestant, String(target_activity), true)
    if observed:
        at_activity = true
        _activity_pose()
        return
    var next := agent.get_next_path_position()
    var toward := next - global_position
    toward.y = 0.0
    var previous := global_position
    walk_direction(toward.normalized(), false, delta)
    var stepped := Vector2(global_position.x - previous.x, global_position.z - previous.z).length()
    travel_distance += stepped
    _no_progress = maxf(0.0, _no_progress - delta * 2.0) if stepped > .007 else _no_progress + delta
    if _no_progress >= 4.0 and local_host != null:
        if activity.get("gathering",false): local_host.report_gathering_arrival(contestant,TonsaiGathering.coords(global_position),false,false)
        else: local_host.report_travel(contestant, String(target_activity), false)
        _leave()

func _close_to(p: Vector3, reach := .83) -> bool:
    return Vector2(p.x - global_position.x, p.z - global_position.z).length() < reach and absf(p.y - global_position.y) < 1.05

func _leave() -> void:
    if motion_clip == &"SitDown":
        set_motion(&"StandUp")
        delay = 1.15
    else:
        set_motion(&"Idle")
        delay = .7
    target_activity = &""
    at_activity = false
    _no_progress = 0.0

func interrupt(partner: Node3D) -> void:
    talking_to = partner
    planar = Vector3.ZERO
    set_motion(&"Talk")

func resume() -> void:
    talking_to = null
    _no_progress = 0.0
    if at_activity:
        _activity_pose()
    elif not target_activity.is_empty():
        agent.target_position = _approach
        set_motion(&"Idle")

func _activity_pose() -> void:
    if not CampSimulation.ACTIVITIES.has(String(target_activity)):
        set_motion(&"Idle")
        return
    var pose: StringName = CampSimulation.ACTIVITIES[String(target_activity)].pose
    set_motion(&"SitDown" if pose == &"Seated" else pose)


## M5 social travel uses the existing agent/motor and the NPC's own legitimate
## intention. It never reports destination arrival as presence or completes work.
func _island_social_motion(delta: float) -> bool:
    var sim:=local_host._simulation
    var camp:=get_parent() as TonsaiCamp
    var shown: Dictionary=local_host.island_npc_talk
    if int(shown.get("until",-1))>sim.tick and contestant in [shown.get("a"),shown.get("b")]:
        var other: String=shown.b if shown.a==contestant else shown.a
        var peer: CampPhysicalMotor=camp._social_avatar(other)
        if peer!=null:
            walk_direction(Vector3.ZERO,false,delta,false)
            face_point(peer.global_position,delta)
            set_motion(&"Talk")
            return true
    # An available recipient can hear a nearby approach even from behind;
    # orient before the engine's mutual-presence check. Busy/swimming people
    # remain unavailable and no agreement or disclosure is forced here.
    if SocialInitiative.available(sim,contestant):
        for speaker: String in sim.social_exchange.intentions:
            var incoming: Dictionary=sim.social_exchange.intentions[speaker]
            if incoming.to!=contestant or incoming.st!="seek" or not SocialInitiative.available(sim,speaker):continue
            if camp._dynamics_witness(contestant,speaker,TonsaiCamp.LOCATION,"hearing"):
                var approaching: CampPhysicalMotor=camp._social_avatar(speaker)
                if approaching!=null:
                    walk_direction(Vector3.ZERO,false,delta,false)
                    face_point(approaching.global_position,delta)
                    set_motion(&"Idle")
                    return true
    var intention: Dictionary=sim.social_exchange.intentions.get(contestant,{})
    if intention.is_empty() or sim.unavailable.has(str(intention.to)):return false
    var target: CampPhysicalMotor=camp._social_avatar(str(intention.to))
    if target==null or target.swimming():return false
    if intention.st=="invited":
        walk_direction(Vector3.ZERO,false,delta,false)
        face_point(target.global_position,delta)
        set_motion(&"Idle")
        return true
    if intention.st!="seek" or not SocialInitiative.available(sim,contestant) or not SocialInitiative.available(sim,str(intention.to)) or not SocialInitiative.sees(sim,contestant,str(intention.to)):return false
    if global_position.distance_to(target.global_position)<=1.8:
        walk_direction(Vector3.ZERO,false,delta,false)
        face_point(target.global_position,delta)
    else:
        # Same moving-goal tolerance as ordinary gathering navigation. Replacing
        # a goal every frame repeatedly restarts A* and loses route progress.
        if _island_seek_to!=str(intention.to) or _island_seek_point.distance_to(target.global_position)>.16:
            _island_seek_to=str(intention.to)
            _island_seek_point=target.global_position
            agent.target_position=_island_seek_point
        agent.target_desired_distance=1.5
        var toward:=agent.get_next_path_position()-global_position
        toward.y=0
        var before:=global_position
        walk_direction(toward.normalized(),false,delta)
        var moved:=Vector2(global_position.x-before.x,global_position.z-before.z).length()
        travel_distance+=moved
        _no_progress=maxf(0,_no_progress-delta*2) if moved>.007 else _no_progress+delta
        if _no_progress>=4.0:
            var objective:=ConversationObjectives.pursuing_for(local_host.island_slice.state,contestant,str(intention.to))
            if not objective.is_empty():ConversationObjectives.set_status(local_host.island_slice.state,sim,objective,"reconsidered","path_blocked")
            sim._drop_intention(contestant)
            _no_progress=0
            target_activity=&""
        set_motion(&"Walk")
    return true
