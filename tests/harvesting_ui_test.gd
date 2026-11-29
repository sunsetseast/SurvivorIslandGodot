extends SceneTree
## Public technical rig/physics fixture; never claims owner-device acceptance.
var failures := 0
var camp: TonsaiCamp
var generated_catalog := false
func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        printerr("FAIL: ", label)
func _initialize() -> void: call_deferred("run")
func frames(count_value := 3) -> void:
    for frame in count_value:
        await physics_frame
        if is_instance_valid(camp) and camp.local_host!=null: camp.local_host.step(1.0/60.0)
func run() -> void:
    root.size = Vector2i(956,440)
    var cast := SurvivorContestantCatalog.new()
    if not cast.available:
        if FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH): quit(1); return
        generated_catalog = true
        cast = OpeningFixture.catalog()
    var config := OpeningFixture.config(cast,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(), config,cast)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast)
    sim.initialize_opening(packet,6)
    camp = load("res://tonsai/camp.tscn").instantiate()
    camp.session = LocalGameSession.new(sim,sim.player_id)
    root.add_child(camp)
    await frames(10)
    check(camp.loaded and camp.gathering != null,"physical v5 loads")
    if camp.gathering == null: quit(1); return
    # Deterministic readiness barrier for asynchronous map updates in fast headless runs.
    for attempt in 200:
        var anchor := camp.site.ground(2,-39.6)
        var nav_point := NavigationServer3D.map_get_closest_point(camp.navigation.get_navigation_map(),anchor)
        if anchor.distance_to(nav_point) < 1.2: break
        # The map's async merge uses real CPU time, not accelerated fixture ticks.
        OS.delay_msec(2)
        await physics_frame
    check(camp.site.ground(2,-39.6).distance_to(NavigationServer3D.map_get_closest_point(camp.navigation.get_navigation_map(),camp.site.ground(2,-39.6))) < 1.2,"navigation ready before clearance assertions")
    for npc: TonsaiNpc in camp.inhabitants: npc.delay=1000 # Isolate the human fixture; restore before NPC observation.
    var adapter := camp.gathering
    var ids: Array = adapter.projection.sources.keys()
    for id: String in ids:
        var manifest: Dictionary=adapter.projection.sources[id]
        var rotation := Basis(Vector3.UP,PI/2) if manifest.type=="bamboo" else Basis.IDENTITY
        var boxes: Array[AABB]=[]
        for ordinal in int(CampHarvesting.YIELDS[manifest.type][1]):
            var bounds: AABB=Transform3D(rotation,adapter.ground(CampHarvesting.landing(manifest,ordinal)))*GatheringVisual.bounds(manifest.type)
            for previous: AABB in boxes: check(not previous.intersects(bounds),"whole output meshes never overlap")
            boxes.append(bounds)
        check(adapter.landing_clear(id,true),"full physical landing template "+id)
    var blocked_id: String=ids[0]
    var blocked_row: Dictionary=adapter.projection.sources[blocked_id]
    var obstacle := StaticBody3D.new()
    obstacle.collision_layer=4
    var collider := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size=Vector3(.4,.8,.4)
    collider.shape=box
    obstacle.add_child(collider)
    root.add_child(obstacle)
    obstacle.position=adapter.ground(CampHarvesting.landing(blocked_row,0))+Vector3.UP*.35
    await frames(3)
    check(not adapter.landing_clear(blocked_id),"dynamic obstruction rejects whole output template")
    obstacle.queue_free()
    await frames(3)
    check(adapter.landing_clear(blocked_id),"cleared template can retry")
    var camera: Camera3D
    if not OS.get_environment("GATHERING_CAPTURE_DIR").is_empty():
        camera=Camera3D.new()
        root.add_child(camera)
        camera.current=true
    var tribe: String=sim.roster["1"].tribe
    var tool := ""
    for id: String in adapter.projection.tools:
        tool=id;break
    camp.player.position=adapter.ground(CampGathering.STOCKPILE)+Vector3(0,.1,-.3)
    await frames(8)
    check(adapter.perform({"operation":"tool.pickup","target":tool}).get("ok",false),"physical tool pickup")
    await frames(100)
    check(CampGathering.held(sim.gathering_state,"1")==tool,"tool attaches after timed pickup")
    for type: String in CampHarvesting.CONTACTS:
        if type=="coconut":
            adapter.perform({"operation":"tool.place","target":tool})
            await frames(100)
        var source := ""
        for id: String in adapter.projection.sources:
            if adapter.projection.sources[id].type==type: source=id;break
        var row: Dictionary=sim.gathering_state.harvesting.sources[source]
        camp.player.position=adapter.ground(CampHarvesting.approach(row))+Vector3.UP*.1
        await frames(10)
        check(adapter.reachable(camp.player,source),"physical source reach "+type)
        adapter.start_press({"operation":"harvest","target":source})
        await frames(10)
        adapter.release_press()
        check(int(row.contacts)==0,"release before first contact "+type)
        camp.hud.refresh()
        var button_point := camp.hud.gather_button.get_global_rect().get_center()
        touch(701,button_point,true)
        await frames(2)
        check(sim.gathering_state.actions.has("1"),"native GUI touch starts hold "+type)
        var look_point := Vector2(760,260)
        var native_yaw := camp.player.yaw
        touch(702,look_point,true)
        drag(702,look_point+Vector2(40,0))
        await frames(2)
        check(absf(angle_difference(native_yaw,camp.player.yaw))>.01,"second native touch orbits during action")
        touch(702,look_point+Vector2(40,0),false)
        touch(701,button_point,false,true)
        await frames(2)
        check(not sim.gathering_state.actions.has("1") and adapter._held_press.is_empty(),"canceled native touch releases hold")
        for controller in [false,true]:
            camp.player.controller_b=controller
            for steering in [false,true]:
                camp.player.camera_relative_steering=steering
                adapter.start_press({"operation":"harvest","target":source})
                var yaw_before := camp.player.yaw
                camp.player.orbit(Vector2(35,0),true)
                await frames(2)
                check(absf(angle_difference(yaw_before,camp.player.yaw))>.01,"camera orbit remains independent during hold")
                check(adapter._held_press.get("target")==source,"held source identity remains frozen")
                adapter.release_press()
        adapter.start_press({"operation":"harvest","target":source})
        var standing := camp.player.position
        camp.player.position.x+=.4
        await frames(2)
        check(not sim.gathering_state.actions.has("1"),"movement interrupts fractional contact "+type)
        camp.player.position=standing
        await frames(8)
        adapter.start_press({"operation":"harvest","target":source})
        adapter._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
        check(not sim.gathering_state.actions.has("1"),"background/focus cancellation "+type)
        if camera!=null:
            camera.position=camp.player.global_position+Vector3(-1.8,1.3,-1.5)
            camera.look_at(adapter.ground(row.position)+Vector3.UP*.9)
        adapter.start_press({"operation":"harvest","target":source})
        for attempt in 300:
            await frames(1)
            if row.contacts>0: break
        var partial: int=row.contacts
        camp.local_host.set_paused(true)
        await frames(2)
        check(not sim.gathering_state.actions.has("1"),"pause cancels incomplete contact "+type)
        check(row.contacts==partial,"pause retains completed contacts "+type)
        camp.local_host.set_paused(false)
        adapter.start_press({"operation":"harvest","target":source})
        var captured := false
        var previous_tool := Vector3.INF
        var maximum_step := 0.0
        for attempt in 900:
            await frames(1)
            if type!="coconut" and adapter.props.has(tool) and sim.gathering_state.actions.has("1"):
                var point: Vector3=adapter.props[tool].global_position
                if previous_tool!=Vector3.INF: maximum_step=maxf(maximum_step,point.distance_to(previous_tool))
                previous_tool=point
            if camera!=null and not captured and sim.gathering_state.actions.has("1"):
                var action: Dictionary=sim.gathering_state.actions["1"]
                if action.deadline-sim.tick==1:
                    await capture(type+"-contact")
                    print(type," grip ",adapter.modifiers["1"].grip_errors," feet ",adapter.modifiers["1"].foot_errors)
                    captured=true
            if not row.active: break
        check(not row.active,"held contact depletes "+type)
        if type!="coconut": check(maximum_step<.15,"repeat strokes have continuous recovery "+type+" max="+str(maximum_step))
        adapter.release_press()
        if camera!=null: await capture(type+"-fall")
        await frames(80)
        check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","physical harvest saves "+type)
        if type=="coconut":
            camp.player.position=adapter.ground(sim.gathering_state.harvesting.tools[tool].position)+Vector3.UP*.1
            await frames(8)
            adapter.perform({"operation":"tool.pickup","target":tool})
            await frames(100)
    print("Harvest physical landing/interaction failures: ",failures)
    for type: String in ["machete","bamboo","wood","coconut","palm_frond"]:
        var fixture := HarvestingVisual.tool() if type=="machete" else HarvestingVisual.source(type)
        print("HARVEST_GEOMETRY ",type," ",measure(fixture))
        fixture.free()
    if camera!=null: camera.free()
    camp.free()
    if generated_catalog: DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    quit(1 if failures else 0)

func capture(label: String) -> void:
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(OS.get_environment("GATHERING_CAPTURE_DIR").path_join(label+".png"))

func measure(node: Node) -> Dictionary:
    var result := {"triangles":0,"surfaces":0}
    if node is MeshInstance3D:
        result.triangles=node.mesh.get_faces().size()/3
        result.surfaces=node.mesh.get_surface_count()
    for child: Node in node.get_children():
        var value := measure(child)
        result.triangles+=int(value.triangles)
        result.surfaces+=int(value.surfaces)
    return result

func touch(id: int, point: Vector2, pressed: bool, canceled := false) -> void:
    var event := InputEventScreenTouch.new()
    event.index=id
    event.position=point
    event.pressed=pressed
    event.canceled=canceled
    root.push_input(event,true)

func drag(id: int, point: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index=id
    event.position=point
    root.push_input(event,true)
