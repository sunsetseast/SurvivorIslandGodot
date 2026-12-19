class_name TonsaiCamp
extends Node3D

const REACH := 2.65
const CAPTURE_VIEWS := {
    "coast": [Vector3(-41, 3.25, 57), Vector3(-27, 11.0, 97)],
    "camp": [Vector3(-13, 4.1, -24), Vector3(1, 2.15, -36)],
    "fire": [Vector3(-11.0, 3.55, -28.1), Vector3(-9.0, 2.37, -31.0)],
    "shelter": [Vector3(12.0, 3.05, -28.8), Vector3(12.0, 3.0, -44.0)],
    "jungle": [Vector3(14, 2.5, -29), Vector3(26, 2.0, -10)],
    "well": [Vector3(104.1, 11.30, 33.1), Vector3(108, 10.69, 36)],
    "cave": [Vector3(4.5, 4.5, 89), Vector3(8, 8.0, 106)],
    "cave-interior": [Vector3(11, 3.4, 100), Vector3(11, 4.2, 109)],
}
var site := TonsaiSiteData.new()
const LOCATION := "tonsai"
var session: GameSession
var local_host: LocalGameSession
var remote: RemoteGameSession
var profile: PlayerProfile
var _standalone := false
signal preference_failed
var terrain: TonsaiTerrain
var kit: TonsaiEnvironmentKit
var props: TonsaiCampProps
var player: CampThirdPerson
var navigation: NavigationRegion3D
var inhabitants: Array[TonsaiNpc] = []
var destinations: Dictionary[StringName, Vector3] = {}
var island_panel: IslandConversationPanel
var partner: TonsaiNpc
var hud: TonsaiCampHud
var interaction: IslandObjectInteraction
var gathering: TonsaiGathering
var loaded := false
var economical := false
var capture_camera: Camera3D
var _metrics_tick := 0.0
var _review := false
var _bridge: JavaScriptObject
var _capture_callback: JavaScriptObject
var _web_visibility_callback: JavaScriptObject
var _started := Time.get_ticks_msec()
var _tracing := false
var _trace: Array = []
var _territory := PackedVector2Array()

func _ready() -> void:
    # Only the B player opts in. The camp, NPCs and baseline keep their timing.
    get_tree().physics_interpolation = true
    physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    if not site.load_inputs():
        push_error("Tonsai inputs missing. Run bash ci/build-tonsai.sh.")
        return
    terrain = TonsaiTerrain.new()
    add_child(terrain)
    terrain.build(site)
    kit = TonsaiEnvironmentKit.new()
    add_child(kit)
    if not kit.build(site, terrain):
        push_error("Tonsai environment kit is incomplete.")
        return
    props = TonsaiCampProps.new()
    add_child(props)
    props.build(site)
    navigation = NavigationRegion3D.new()
    navigation.navigation_mesh = load(TonsaiSiteData.DIR + "navigation.res") as NavigationMesh
    if navigation.navigation_mesh == null:
        push_error("Tonsai navigation was not baked.")
        return
    add_child(navigation)
    if session == null:
        _standalone = true
        var guest := GameStateData.new_id()
        session = LocalGameSession.new(SeasonSimulation.new(guest, GameStateData.new_id(), 7216), guest)
    local_host = session as LocalGameSession
    remote = session as RemoteGameSession
    if local_host != null:
        local_host.bind_physical_location(LOCATION)
    session.resolved.connect(_apply_talk_result)
    _spawn_cast()
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = TonsaiCampHud.new()
    hud.camp = self
    layer.add_child(hud)
    if profile != null:
        hud.apply_preferences()
    if local_host != null and local_host.island_slice != null:
        island_panel=IslandConversationPanel.new()
        island_panel.camp=self
        add_child(island_panel)
        local_host.set_clock_mode(str(profile.preferences.get("conversation_clock",ConversationTuning.DEFAULT_CLOCK_MODE)) if profile!=null else ConversationTuning.DEFAULT_CLOCK_MODE)
        if local_host.island_slice.active():
            _apply_talk_result({"ok":true,"event":{"type":"conversation_opened","with":local_host.island_slice.state.live.npc}})
    elif conversation_v9():
        _install_conversation_ui()
    if OS.has_feature("web"):
        _bridge = JavaScriptBridge.get_interface("window")
        _review = bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('review')"))
        var doc := JavaScriptBridge.get_interface("document")
        _web_visibility_callback = JavaScriptBridge.create_callback(_visibility_changed)
        doc.addEventListener("visibilitychange", _web_visibility_callback)
        if _review:
            _capture_callback = JavaScriptBridge.create_callback(_capture)
            _bridge.tonsaiView = _capture_callback
    if local_host != null and not session.view(LOCATION).get("gathering", {}).is_empty():
        gathering = TonsaiGathering.new()
        gathering.camp = self
        add_child(gathering)
        interaction = IslandObjectInteraction.new()
        interaction.camp = self
        add_child(interaction)
        if local_host.physical_idols!=null:
            var idols: TonsaiIdolFixture=TonsaiIdolHunting.new() if int(local_host.physical_idols.state.version)==2 else TonsaiIdolFixture.new()
            idols.camp=self
            add_child(idols)
    loaded = true
    if local_host != null:
        local_host.bind_social_observer(_social_witness)
        local_host.bind_dynamics_observer(_dynamics_witness)

func _exit_tree() -> void:
    if local_host != null:
        local_host.bind_social_observer(Callable())
        local_host.bind_dynamics_observer(Callable())
    if session != null and session.resolved.is_connected(_apply_talk_result):
        session.resolved.disconnect(_apply_talk_result)
    if _bridge != null and _review:
        _bridge.tonsaiView = null
        _bridge.tonsaiMetrics = null
    if _web_visibility_callback != null:
        JavaScriptBridge.get_interface("document").removeEventListener("visibilitychange", _web_visibility_callback)

func _visibility_changed(_arguments: Array) -> void:
    hud.touch.cancel()

func _spawn_cast() -> void:
    destinations[&"fire"] = site.ground(-9.6, -33.45)
    destinations[&"shelter"] = Vector3(12.9, site.layout.shelter.deck.y, -43.3)
    destinations[&"shore"] = site.ground(-45.2, -25.3)
    destinations[&"spring"] = site.well_anchor(&"conversation")
    destinations[&"trail"] = site.ground(36.0, 4.0)
    destinations[&"work"] = site.ground(2.0, -39.6)
    for record: Dictionary in site.layout.territory:
        _territory.append(Vector2(TonsaiTerrain.OFFSHORE_EDGE if record.x == -70 else float(record.x), record.z))
    player = CampThirdPerson.new()
    player.name = "Explorer"
    player.water = terrain.water
    player.water_motion = load("res://world/assets/surface-swimming.res") as AnimationLibrary
    player.position = site.point(site.layout.spawn) + Vector3.UP * .13
    add_child(player)
    player.process_priority = -1
    player.select_controller(true)
    var view := session.view(LOCATION)
    player.name = view.cast[view.controlled].name
    if remote != null:
        var initial := remote.movement(view.controlled)
        player.remote = remote
        player.remote_actor = view.controlled
        player.position = SurvivorMultiplayerWire.position_from(initial)
        player.set_heading(initial[3])
        player.locomotion = int(initial[4])
        player.restore_dive(initial[5])
        player.collision_mask = 1 | 4
        player.sync_camera()
    else:
        _restore_pose(view.pose)
    props.campfire.lit = view.objects.fire.lit
    # Initial formation is presentation data. The assigned camp roster comes from the session.
    var entries := [
        Vector3(-7.4, 4.8, -25.9), Vector3(.2, 1.3, -30), Vector3(-22, .2, -27.8),
        Vector3(11.5, 2.5, -31), Vector3(-5, 3.1, -34), Vector3(-13, 1.8, -27),
        Vector3(-17, 2.2, -30), Vector3(-2, 3.4, -25),
    ]
    for id: String in view.cast:
        if id == view.controlled:
            continue
        var entry: Vector3 = entries[inhabitants.size() % entries.size()]
        var npc := TonsaiNpc.new()
        npc.name = id
        npc.contestant = id
        npc.display_name = view.cast[id].name
        npc.position = site.ground(entry.x, entry.z) + Vector3.UP * .14
        npc.session = session
        npc.local_host = local_host
        npc.remote = remote
        if remote != null:
            var row := remote.movement(id)
            npc.position = SurvivorMultiplayerWire.position_from(row)
            for member: Dictionary in remote.room.roster:
                if member.contestant == id:
                    npc.is_remote_human = true
        npc.destinations = destinations
        npc.delay = entry.y if view.tick == 0 else .2
        npc.rotation.y = -1.4 - entry.y * .45
        var activity: Dictionary = view.cast[id]
        if remote == null and activity.stage == "occupied" and destinations.has(StringName(activity.activity)):
            npc.position = destinations[StringName(activity.activity)] + Vector3.UP * .14
        if local_host != null and local_host._simulation.ruleset_version >= 5:
            var state: Dictionary = local_host._simulation.gathering_state
            if local_host.island_slice!=null and local_host.island_poses.has(id):
                var saved_pose: Dictionary=local_host.island_poses[id]
                var point: Array=saved_pose.get("position",[])
                if CampGathering.point(point):npc.position=Vector3(point[0],point[1],point[2]);npc.set_heading(float(saved_pose.get("heading",0)));npc.delay=float(saved_pose.get("delay",0))
            elif state.routes.has(id) or CampGathering.held(state,id) != "":
                var saved: Array = state.positions[id]
                npc.position = site.ground(float(saved[0]),float(saved[2])) + Vector3.UP*.14
        add_child(npc)
        inhabitants.append(npc)

func checkpoint_player() -> bool:
    if local_host!=null and local_host.island_slice!=null:
        for npc: TonsaiNpc in inhabitants:
            local_host.island_poses[npc.contestant]={"position":[npc.position.x,npc.position.y,npc.position.z],"heading":npc.travel_heading,"delay":npc.delay}
    var point := player.position
    if not _valid_point(point):
        return false
    return local_host != null and local_host.checkpoint_pose({"location": LOCATION, "position": [point.x, point.y, point.z],
        "heading": wrapf(player.travel_heading, -PI, PI), "yaw": wrapf(player.yaw, -PI, PI),
        "pitch": player.pitch, "underwater": player.underwater() and player.dive_requested})

func _restore_pose(pose: Dictionary) -> void:
    if not GameStateData.pose(pose):
        return
    var point := Vector3(pose.position[0], pose.position[1], pose.position[2])
    if not _valid_point(point):
        return
    # Spawn with clearance; the existing motor reacquires floor/water on its first tick.
    player.position = point + Vector3.UP * .06
    player.yaw = pose.yaw
    player.pitch = pose.pitch
    player.set_heading(pose.heading)
    player.restore_dive(pose.underwater)
    player.sync_camera()

func _valid_point(point: Vector3) -> bool:
    return Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), _territory) \
        and point.y >= site.height(point.x, point.z) - .35

## v9 test pathway only (OD4): hosts the UI-owned panel and controller under the
## HUD. v1-v8 never install them and keep the developer dialog unchanged.
func _install_conversation_ui() -> void:
    var panel := ConversationPanel.new()
    panel.name_resolver = func(id: String) -> String:
        for npc in inhabitants:
            if npc.contestant == id: return npc.display_name
        return ""
    hud.add_child(panel)
    # M3 approach card (UI_CONTRACT §5): built here, laid out by the HUD hookup.
    var card := ConversationApproachCard.new()
    hud.add_child(card)
    var controller := ConversationController.new()
    hud.add_child(controller)
    controller.setup(self, session, panel, card)
    hud.conversation = controller
    hud.conversation_panel = panel
    hud.conversation_card = card
    controller.apply_clock_preference(str(profile.preferences.get("conversation_clock", ConversationTuning.DEFAULT_CLOCK_MODE)) if profile != null else ConversationTuning.DEFAULT_CLOCK_MODE)
    controller.clock_preference_changed.connect(func(mode: String) -> void: remember_preference("conversation_clock", mode))
    hud._layout()

## v1-v8 dialogue pauses the world and locks the player. v9 does neither (OD1,
## OD8): the world runs at the session's clock mode and walking away ends it.
func conversation_v9() -> bool:
    return local_host != null and local_host.ruleset_version() >= 9

func dialogue_holds() -> bool:
    return is_instance_valid(partner) and not conversation_v9()

## UI_CONTRACT §2.1 read surface; {} outside the v9 local pathway.
func conversation_view() -> Dictionary:
    return local_host.conversation_view() if conversation_v9() else {}

## UI_CONTRACT §3: one beat, fenced by the exchange token and step.
func conversation_act(intent: String, ref := "") -> Dictionary:
    var view := conversation_view()
    if not view.get("active", false):
        return {"ok":false, "reason":"invalid_conversation_action"}
    var result := session.submit({"id": GameStateData.new_id(), "actor": session.view(LOCATION).controlled, "kind": "talk.act",
        "target": view.with, "exchange": view.exchange, "step": view.step, "intent": intent, "subject": ref})
    if not result.get("ok", false) and result.get("reason") == "left":
        _apply_talk_result({"ok":true, "event":{"type":"conversation_closed", "with":view.with}})
    return result

## UI_CONTRACT §5: answers the pending approach card with accept, later or
## brush_off. Accept opens the conversation through the normal result path.
func answer_invitation(token: String, answer: String) -> Dictionary:
    var invitation: Dictionary = conversation_view().get("invitation", {})
    if invitation.is_empty() or invitation.get("token") != token:
        return {"ok":false, "reason":"stale"}
    return session.submit({"id": GameStateData.new_id(), "actor": session.view(LOCATION).controlled, "kind": "talk.answer",
        "target": invitation.from, "token": token, "answer": answer})

## UI_CONTRACT §5.3: the player's answer to the NPC's open practical request in
## the current conversation (`agree`, `decline` or `defer`). Refused as stale when
## no request is open or the exchange token is not the current one.
func answer_request(exchange: String, answer: String) -> Dictionary:
    var view := conversation_view()
    if view.get("request", {}).is_empty() or view.get("exchange") != exchange:
        return {"ok":false, "reason":"stale"}
    return session.submit({"id": GameStateData.new_id(), "actor": session.view(LOCATION).controlled, "kind": "talk.request",
        "target": view.with, "exchange": exchange, "answer": answer})

## UI_CONTRACT §5 distance cue: the conversation partner's (or the inviting
## NPC's) rendered distance from the player divided by REACH; 1.0 at separation.
## From positions the player can see; not part of the simulation view.
func conversation_distance() -> float:
    var view := conversation_view()
    var other := str(view.get("with", view.get("invitation", {}).get("from", "")))
    if other.is_empty(): return 0.0
    for npc in inhabitants:
        if npc.contestant == other:
            return clampf(player.global_position.distance_to(npc.global_position) / SeasonSimulation.REACH, 0.0, 1.0)
    return 1.0

func _talk_action(kind: String, target: String, topic := "") -> Dictionary:
    return session.submit({"id": GameStateData.new_id(), "actor": session.view(LOCATION).controlled,
        "kind": kind, "target": target, "topic": topic})

func remember_preference(key: String, value: Variant) -> void:
    if profile != null and not profile.set_preference(key, value):
        preference_failed.emit()

func nearby() -> TonsaiNpc:
    if player.swimming() or (remote != null and not remote.active):
        return null
    var closest: TonsaiNpc
    var distance := REACH
    for candidate in inhabitants:
        if candidate.is_remote_human:
            continue
        if local_host!=null and local_host.island_slice!=null and not SocialInitiative.available(local_host._simulation,candidate.contestant):continue
        var separation := player.global_position.distance_to(candidate.global_position)
        if separation >= distance:
            continue
        var eye := Vector3.UP * 1.35
        var sight := PhysicsRayQueryParameters3D.create(player.global_position + eye, candidate.global_position + eye, 1)
        if get_world_3d().direct_space_state.intersect_ray(sight).is_empty():
            closest = candidate
            distance = separation
    return closest

func begin_talk() -> bool:
    if is_instance_valid(partner):
        return false
    var candidate := nearby()
    if not is_instance_valid(candidate):
        return false
    if local_host != null:
        local_host.observe_talk(candidate.contestant, player.position.distance_to(candidate.position), true)
    return _talk_action("talk.begin", candidate.contestant).get("ok", false)

func respond(topic: StringName) -> String:
    if not is_instance_valid(partner):
        return ""
    var result := _talk_action("talk.respond", partner.contestant, String(topic))
    return result.get("event", {}).get("reply", "")

func end_talk() -> void:
    if is_instance_valid(partner):
        _talk_action("talk.end", partner.contestant)

func _apply_talk_result(result: Dictionary) -> void:
    if not result.get("ok", false):
        return
    var event: Dictionary = result.event
    match event.get("type",""):
        "conversation_opened":
            for npc in inhabitants:
                if npc.contestant == event.with:
                    partner = npc
                    if not conversation_v9():
                        # v1-v8 only: dialogue takes the touch and locks the player.
                        hud.touch.cancel()
                        player.locked = true
                    partner.interrupt(player)
                    if remote != null:
                        partner.talking_to = null
                    if island_panel!=null:
                        island_panel.refresh()
                        hud.refresh()
                    elif hud.conversation != null:
                        hud.conversation.refresh()
                    else:
                        hud.show_dialog(partner.display_name)
                    break
        "practical_reply":
            hud.reply.text=event.reply
        "conversation_beat":
            player.presentation.select(&"Talk")
            if island_panel!=null:
                island_panel.refresh()
                hud.refresh()
            elif hud.conversation != null: hud.conversation.refresh()
            if event.get("ended", false):
                _apply_talk_result({"ok":true, "event":{"type":"conversation_closed", "with":event.with}})
        "conversation_reply":
            player.presentation.select(&"Talk")
            hud.reply.text = event.reply
        "conversation_closed":
            # A 1:1 that closed into a group hands the partner to the group hold.
            if is_instance_valid(partner) and not _group_members().has(partner.contestant):
                partner.resume()
            partner = null
            player.presentation.select(&"Idle")
            if island_panel!=null:
                island_panel.refresh()
                hud.refresh()
            elif hud.conversation != null:
                hud.conversation.refresh()
            else:
                player.locked = false
                hud.hide_dialog()

## G2a: group members' avatars stay in the conversation (face the player and
## hold); a member who leaves, or everyone when the group ends, resumes.
var _group_held: Array = []
func _group_members() -> Array:
    if local_host==null or local_host.island_slice==null: return []
    return ConversationGroup.npcs(local_host.island_slice)

func _sync_group_avatars() -> void:
    var members := _group_members()
    if members.is_empty() and _group_held.is_empty(): return
    for npc in inhabitants:
        if members.has(npc.contestant):
            if npc.talking_to != player: npc.interrupt(player)
        elif _group_held.has(npc.contestant) and npc != partner:
            npc.resume()
    _group_held = members

func set_economy(enabled: bool) -> void:
    economical = enabled
    kit.economy(enabled)
    props.campfire.quality = CampFire.Quality.ECONOMY if enabled else CampFire.Quality.FULL

func _physics_process(delta: float) -> void:
    if not loaded:
        return
    if local_host != null:
        # SPEC 5.3 anti-intrusion: the scene's swim/dive state reaches the sim
        # before it ticks, so no NPC approaches a swimming player.
        local_host.observe_player_unavailable("swimming" if player.swimming() or player.dive_requested else "")
        var activity := local_host.controlled_activity()
        if not activity.is_empty():
            var current_site := str(activity.activity)
            local_host.reconcile_player_presence(current_site, destinations.has(StringName(current_site)) and player.position.distance_to(destinations.get(StringName(current_site), Vector3.ZERO)) <= SeasonSimulation.REACH and not player.swimming())
            if activity.stage == "occupied":
                var site := str(activity.activity)
                if not destinations.has(StringName(site)) or player.position.distance_to(destinations[StringName(site)]) > SeasonSimulation.REACH:
                    living_action("camp.stop", site)
        if _standalone:
            local_host.set_paused(dialogue_holds(),dialogue_holds())
            local_host.step(delta)
        if local_host.island_slice!=null:
            local_host.sync_island_conversation(true)
            _sync_group_avatars()
        # v9: the engine may close the exchange on its own (separation, wrap-up).
        if is_instance_valid(partner) and conversation_v9() and (not local_host.in_conversation() or not _group_members().is_empty()):
            _apply_talk_result({"ok":true, "event":{"type":"conversation_closed", "with":partner.contestant}})
    # v9 never steers a walking player toward the partner (OD8: no movement lock).
    if is_instance_valid(partner) and (remote == null or remote.active) and (not conversation_v9() or player.get_real_velocity().length() < .1):
        player.face_point(partner.global_position, delta)

func _process(delta: float) -> void:
    if not loaded:
        return
    hud.touch.trace.frame(player)
    if _tracing and _trace.size() < 1200:
        var angles := player.camera.global_basis.get_euler()
        var velocity := player.get_real_velocity()
        var point := player.position
        var view := player.camera.global_position
        _trace.append([delta, player.yaw, player.pitch, angles.y, angles.x,
            point.x, point.y, point.z, velocity.x, velocity.z, player.travel_heading,
            player.camera.position.z, player.camera_obstructed(), player.raw_look.x,
            player.raw_look.y, view.x, view.y, view.z, hud.touch.move_finger,
            hud.touch.look_finger, player.movement_intent.x, player.movement_intent.z, Time.get_ticks_usec()])
    _metrics_tick += delta
    if _metrics_tick < .35:
        return
    _metrics_tick = 0.0
    hud.refresh()
    hud.refresh_diagnostics(delta)
    var fps := Engine.get_frames_per_second()
    var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
    var primitives := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
    var day: int = local_host.current_day() if local_host != null else int(session.view(LOCATION).get("day", 1))
    var projection := session.view(LOCATION)
    hud.stats.text = "%s · %s · Day %d" % [projection.cast[projection.controlled].name, projection.get("tribe_name", "Tonsai"), day]
    if local_host==null or local_host.island_slice==null or _review: hud.stats.text += " · %d FPS" % fps
    for npc in inhabitants:
        # Distant actors keep their physical schedules. Only skeletal
        # evaluation sleeps when nobody can read the pose.
        var distance := npc.global_position.distance_squared_to(player.global_position)
        npc.presentation.tree.active = distance < (38.0 if economical else 61.0) ** 2
    if _review:
        var actual := player.get_real_velocity()
        var remote_peer := []
        for npc in inhabitants:
            if npc.is_remote_human:
                remote_peer = [npc.position.x, npc.position.y, npc.position.z]
                break
        _bridge.tonsaiMetrics = JSON.stringify({
            "build": CampTouch.TouchTrace.BUILD,
            "fps": fps, "draws": draws, "primitives": primitives, "actors": inhabitants.size() + 1,
            "remote_peer": remote_peer,
            "x": player.position.x, "y": player.position.y, "z": player.position.z, "yaw": player.yaw,
            "travel": player.travel_distance, "arrivals": local_host.arrivals(LOCATION) if local_host != null else 0,
            "clip": player.motion_clip, "pose": player.presentation.playback.get_current_node(),
            "locomotion": CampHumanoidMotor.Locomotion.keys()[player.locomotion],
            "heading": player.travel_heading, "camera_y": player.camera.global_position.y,
            "controller": "B" if player.controller_b else "A",
            "economy": economical,
            "view_yaw": player.rendered_yaw(), "view_pitch": player.camera.global_basis.get_euler().x,
            "velocity_x": actual.x, "velocity_z": actual.z,
            "intent_x": player.movement_intent.x, "intent_z": player.movement_intent.z,
            "move_finger": hud.touch.move_finger, "look_finger": hud.touch.look_finger,
            "dive_requested": player.dive_requested, "sky": TonsaiTerrain.SkyPreset.keys()[terrain.sky_preset],
            "startup_ms": Time.get_ticks_msec() - _started if not bool(_bridge.tonsaiMetrics) else 0,
            "nearby": str(hud.nearby_actor),
            "dialogue": str(partner.contestant) if is_instance_valid(partner) else "",
            "reply": hud.reply.text, "controls": hud.control_positions()
        })

func _capture(values: Array) -> void:
    if values.is_empty():
        return
    var view := String(values[0])
    if view == "trace-start":
        _trace.clear()
        _tracing = true
        return
    if view == "trace-stop":
        _tracing = false
        _bridge.tonsaiTrace = JSON.stringify(_trace)
        return
    if view == "shore-start":
        hud.touch.cancel()
        player.planar = Vector3.ZERO
        player.velocity = Vector3.ZERO
        player.position = site.ground(-54.0, -27.0) + Vector3.UP * .12
        player.yaw = PI * .5
        player.pitch = -.17
        player.sync_camera()
        player.camera.current = true
        return
    if view == "follow":
        player.camera.current = true
        return
    if not CAPTURE_VIEWS.has(view):
        return
    if capture_camera == null:
        capture_camera = Camera3D.new()
        capture_camera.far = 270
        capture_camera.fov = 65.0
        add_child(capture_camera)
    capture_camera.position = CAPTURE_VIEWS[view][0]
    capture_camera.look_at(CAPTURE_VIEWS[view][1])
    capture_camera.current = true

func living_action(kind: String, site: String, resource := "") -> Dictionary:
    if local_host == null: return {}
    var view := session.view("tonsai")
    if kind == "camp.drink":
        local_host.observe_safe_land(not player.swimming() and not player.dive_requested and not player.locked and not is_instance_valid(partner))
    else:
        if not destinations.has(StringName(site)): return {}
        local_host.observe_site(site, player.position.distance_to(destinations[StringName(site)]), not player.locked and not player.swimming() and not is_instance_valid(partner))
    var result := session.submit({"id":GameStateData.new_id(), "actor":view.controlled, "kind":kind,
        "site":site, "resource":resource, "mode":resource if site == "spring" and not resource.is_empty() else "personal", "expected_revision":view.revision})
    if hud != null:
        var water_ml := int(result.get("event", {}).get("water_ml", 0))
        hud.action_message.text = "Unavailable here or no current need"
        if result.get("ok", false):
            hud.action_message.text = "Drank %d ml" % -water_ml if water_ml < 0 else "Refilled %d ml" % water_ml if water_ml > 0 else "Cancelled" if kind == "camp.stop" else "Action started"
    return result

# Mechanically available evidence, not a claim about human attention. Avatar heading
# is +Z (CampPhysicalMotor), independent of the orbit camera.
func _social_avatar(actor: String) -> CampPhysicalMotor:
    if local_host != null and local_host.controls_actor(actor): return player
    for npc: TonsaiNpc in inhabitants:
        if npc.contestant==actor: return npc
    return null

func _social_witness(owner: String, actor: String, location: String, at: int, anchor: Array) -> bool:
    if not loaded or local_host==null or location!=LOCATION: return false
    var observer := _social_avatar(owner)
    var subject := _social_avatar(actor)
    if not is_instance_valid(observer) or not is_instance_valid(subject) or observer.swimming() or subject.swimming() or not observer.is_inside_tree() or not subject.is_inside_tree(): return false
    var target := Vector3(float(anchor[0]),float(anchor[1]),float(anchor[2]))
    if not site.heights.is_empty(): target=site.ground(target.x,target.z)
    if subject.global_position.distance_to(target)>SeasonSimulation.REACH: return false
    var offset := subject.global_position-observer.global_position
    if offset.length()>8.0: return false
    var flat := Vector3(offset.x,0,offset.z)
    if offset.length()>1.5 and Vector3(sin(observer.travel_heading),0,cos(observer.travel_heading)).dot(flat.normalized())<cos(deg_to_rad(70)): return false
    var eye := observer.global_position+Vector3.UP*1.35
    for point: Vector3 in [subject.global_position+Vector3.UP*1.35,target+Vector3.UP*.8]:
        var ray := PhysicsRayQueryParameters3D.create(eye,point,1)
        if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): return false
    return true

func _dynamics_witness(owner: String, actor: String, location: String, mode: String) -> bool:
    if not loaded or local_host==null or location!=LOCATION: return false
    var observer := _social_avatar(owner)
    var subject := _social_avatar(actor)
    if not is_instance_valid(observer) or not is_instance_valid(subject) or not observer.is_inside_tree() or not subject.is_inside_tree() or observer.swimming() or subject.swimming(): return false
    var offset := subject.global_position-observer.global_position
    # M3 initiative: "nearby" is the candidate-pool radius, "sight" the range at
    # which an NPC can see where someone is when it decides to seek them.
    var limit: float={"encounter":3.0,"nearby":ConversationTuning.NEARBY_METERS,"sight":ConversationTuning.SIGHT_METERS}.get(mode,SeasonSimulation.REACH)
    if offset.length()>limit: return false
    var locked_talk: bool=is_instance_valid(partner) and ((observer==player and subject==partner) or (subject==player and observer==partner))
    # In the live island, a nearby audible opener can request the human's
    # attention without first controlling their camera. This is co-presence,
    # not new visual knowledge: sight/nearby perception keeps its view cone.
    var audible_opener: bool=mode=="direct" and local_host.island_slice!=null
    if offset.length()>1.5 and mode!="hearing" and not audible_opener and not (mode=="direct" and locked_talk):
        if Vector3(sin(observer.travel_heading),0,cos(observer.travel_heading)).dot(Vector3(offset.x,0,offset.z).normalized())<cos(deg_to_rad(70)): return false
    var ray := PhysicsRayQueryParameters3D.create(observer.global_position+Vector3.UP*1.35,subject.global_position+Vector3.UP*1.35,1)
    return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func suggest_practical(category: String) -> void:
    if local_host==null or not is_instance_valid(partner): return
    var view := session.view(LOCATION)
    session.submit({"id":GameStateData.new_id(),"actor":view.controlled,"target":partner.contestant,"kind":"talk.practical","category":category,"expected_revision":view.revision})
