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
    for frame in count_value: await physics_frame
func run() -> void:
    root.size = Vector2i(956,440)
    var cast := SurvivorContestantCatalog.new()
    if not cast.available:
        if FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH): quit(1); return
        generated_catalog = true
        cast = OpeningFixture.catalog()
    var config := OpeningFixture.config(cast,3)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(), config,cast)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast)
    sim.initialize_opening(packet,5)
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
    var wood := ""
    var tribe: String = sim.roster["1"].tribe
    check(CampGathering.BASE_WALK_SPEED==CampPhysicalMotor.WALK_SPEED,"abstract carry speed matches physical motor")
    check(GatheringPaths.MANIFEST_VERSION==CampGathering.MANIFEST_VERSION,"baked habitat matches source manifest")
    for id: String in sim.gathering_state.items:
        var row: Dictionary = sim.gathering_state.items[id]
        if row.tribe != tribe: continue
        var p := adapter.ground(row.position)
        var nav := NavigationServer3D.map_get_closest_point(camp.navigation.get_navigation_map(),p)
        check(Vector2(p.x-nav.x,p.z-nav.z).length() < .3 and absf(p.y-nav.y) < .6,"source navigation clearance within hand reach %s (%s -> %s)" % [id,p,nav])
        var origin:=adapter.ground(CampGathering.STOCKPILE)
        var route:=NavigationServer3D.map_get_path(camp.navigation.get_navigation_map(),origin,p,true)
        check(not route.is_empty(),"source has actual stockpile navigation route")
        var length:=0.0
        for index in range(1,route.size()): length+=Vector2(route[index].x-route[index-1].x,route[index].z-route[index-1].z).length()
        check(absf(GatheringPaths.distance(CampGathering.STOCKPILE,row.position)-length)<.75,"offscreen source distance matches baked physical navigation")
        if row.type == "wood" and wood.is_empty(): wood = id
    var point := adapter.ground(sim.gathering_state.items[wood].position)
    camp.player.position = point + Vector3(0,.15,.45)
    await frames(5)
    camp.player.yaw = 2.8
    camp.player.pitch = -.18
    camp.player.sync_camera()
    await frames(5)
    check(adapter.reachable(camp.player,wood),"grounded resource reachable with LOS")
    check(adapter.perform({"operation":"pickup","target":wood}).get("ok",false),"physical pickup begins")
    await real_pickup(sim,adapter,"wood")
    await frames(2)
    check(CampGathering.held(sim.gathering_state,"1") == wood,"real action completion attaches held resource")
    await frames(30)
    await capture("carry")
    print("Wood grip errors: ",adapter.modifiers["1"].grip_errors)
    check(camp.player.carry_blocks_water and camp.player.carry_blocks_sprint,"unsafe water and sprint guarded")
    check(camp.player.movement_speed_multiplier == .9,"wood load movement cost")
    camp.hud.refresh()
    check(camp.hud.run_button.disabled,"run control truthfully disables unsafe sprint with load")
    var land: Array=sim.gathering_state.positions["1"].duplicate()
    var underwater:=sim.snapshot()
    underwater.pose={"location":"tonsai","position":land,"heading":0,"yaw":0,"pitch":0,"underwater":true}
    check(SaveCodec.decode(SaveCodec.encode(underwater,1,100)).status=="corrupt","unsafe underwater carried-load save rejected")
    camp.player.position=Vector3(-65,-1.07,-30)
    check(camp.terrain.water.depth_at(camp.player.position)>.4,"unsafe-water fallback fixture is actually water")
    await frames(5)
    check(CampGathering.held(sim.gathering_state,"1")=="" and sim.gathering_state.items.has(wood),"water-boundary fallback preserves loose resource")
    check(CampGathering.distance(sim.gathering_state.items[wood].position,land)<.001,"unsafe load placed at actual last validated land point")
    check(sim.gathering_state.statistics["1"].delivered.wood==0,"water fallback gives no stock or delivery credit")
    camp.player.position=adapter.ground(land)+Vector3(0,.15,.45)
    await frames(5)
    check(adapter.perform({"operation":"pickup","target":wood}).get("ok",false),"same dropped resource can be recovered from safe land")
    await real_pickup(sim,adapter,"wood")
    await frames(30)
    check(adapter.modifiers.has("1"),"shared public rig modifier")
    camp.player.position = adapter.ground(CampGathering.STOCKPILE) + Vector3(0,.15,.45)
    await frames(5)
    check(adapter.perform({"operation":"deposit","target":"stockpile"}).get("ok",false),"physical explicit deposit")
    for step in 5:
        await frames(2)
        sim.advance("tonsai")
    await frames(3)
    check(not sim.gathering_state.items.has(wood) and sim.gathering_state.statistics["1"].delivered.wood == 1,"delivery credits once")
    await basket_trip(sim,adapter)
    await loads(sim,adapter)
    for npc: TonsaiNpc in camp.inhabitants: npc.delay=0
    for frame in (6000 if OS.get_environment("GATHERING_CAPTURE_DIR").is_empty() else 0):
        camp.local_host.step(1.0/60.0)
        await physics_frame
    var npc_units := 0
    for id: String in sim.gathering_state.statistics:
        if id != "1" and sim.roster[id].tribe == tribe:
            for value: int in sim.gathering_state.statistics[id].delivered.values(): npc_units += value
    print("Visible NPC delivered units: ",npc_units)
    check(npc_units > 0 or not OS.get_environment("GATHERING_CAPTURE_DIR").is_empty(),"visible NPC navigates collects and deposits")
    check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status == "valid","physical NPC routes save strictly")
    for type: String in ["basket","coconut","wood","bamboo","palm_frond","grove"]:
        var visual := GatheringVisual.make(type)
        root.add_child(visual)
        var triangles := 0
        var surfaces := 0
        for mesh: MeshInstance3D in visual.find_children("*","MeshInstance3D",true,false):
            for index in mesh.mesh.get_surface_count():
                var arrays := mesh.mesh.surface_get_arrays(index)
                triangles += (arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null and arrays[Mesh.ARRAY_INDEX].size() > 0 else arrays[Mesh.ARRAY_VERTEX].size()) / 3
                surfaces += 1
        print("Gathering mesh ",type,": ",triangles," triangles, ",surfaces," surfaces")
        visual.free()
    camp.free()
    if generated_catalog: DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("Gathering physical/HUD: ",failures," failures")
    quit(1 if failures else 0)

func capture(label: String) -> void:
    var directory := OS.get_environment("GATHERING_CAPTURE_DIR")
    if directory.is_empty(): return
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(directory.path_join(label+".png"))

func loads(sim: SeasonSimulation, adapter: TonsaiGathering) -> void:
    var tribe: String = sim.roster["1"].tribe
    for type: String in ["coconut","basket","bamboo","palm_frond"]:
        var id := ""
        var field := "baskets" if type=="basket" else "items"
        for key: String in sim.gathering_state[field]:
            var row: Dictionary = sim.gathering_state[field][key]
            if row.tribe == tribe and row.get("state","ground")=="ground" and row.get("carrier","")=="" and (type=="basket" or row.type==type): id=key;break
        if id.is_empty(): continue
        camp.player.position=adapter.ground(sim.gathering_state[field][id].position)+Vector3(0,.15,.45)
        await frames(5)
        check(adapter.perform({"operation":"pickup","target":id}).get("ok",false),"physical " + type + " pickup")
        await real_pickup(sim,adapter,type)
        await frames(30)
        check(CampGathering.held(sim.gathering_state,"1")==id,"physical " + type + " held")
        await capture(type)
        if type=="bamboo":
            var pole: Node3D=adapter.props[id]
            var sk: Skeleton3D=camp.player.presentation.skeleton
            var shoulder:=sk.to_global(sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin)
            var support:=pole.to_global(Vector3(0,.065,0)).distance_to(shoulder)
            check(support>.08 and support<.14,"pole rests against actual shoulder support")
            check(absf(pole.global_basis.x.dot(Vector3(sin(camp.player.travel_heading),0,cos(camp.player.travel_heading))))>.99,"shoulder pole points along travel rather than across the neck")
        print(type," grip errors: ",adapter.modifiers["1"].grip_errors)
        for error: float in adapter.modifiers["1"].grip_errors.values(): check(error < .015,"aligned public " + type + " grip")
        check(adapter.perform({"operation":"place","target":id}).get("ok",false),"physical " + type + " placement")
        for tick in 5:
            await frames(2)
            sim.advance("tonsai")
        await frames(3)
        check(CampGathering.held(sim.gathering_state,"1")=="","placed " + type + " persists on ground")

func complete_action(sim: SeasonSimulation) -> void:
    for tick in 5:
        await frames(2)
        sim.advance("tonsai")
    await frames(3)

func basket_trip(sim: SeasonSimulation, adapter: TonsaiGathering) -> void:
    var tribe: String = sim.roster["1"].tribe
    var basket := ""
    var wood := ""
    for id: String in sim.gathering_state.baskets:
        if sim.gathering_state.baskets[id].tribe==tribe: basket=id;break
    for id: String in sim.gathering_state.items:
        var item: Dictionary=sim.gathering_state.items[id]
        if item.tribe==tribe and item.type=="wood" and item.state=="ground": wood=id;break
    check(not basket.is_empty() and not wood.is_empty(),"earned basket and finite wood for physical trip")
    if basket.is_empty() or wood.is_empty(): return
    camp.player.position=adapter.ground(sim.gathering_state.baskets[basket].position)+Vector3(0,.15,.45)
    await frames(5)
    check(adapter.perform({"operation":"pickup","target":basket}).get("ok",false),"basket trip starts")
    await complete_action(sim)
    var site:=adapter.ground(sim.gathering_state.items[wood].position)
    camp.player.position=site+Vector3(0,.15,.85)
    await frames(5)
    check(adapter.perform({"operation":"place","target":basket}).get("ok",false),"portable basket placed at gathering site")
    await complete_action(sim)
    camp.player.position=site+Vector3(0,.15,.45)
    await frames(5)
    check(adapter.perform({"operation":"pickup","target":wood}).get("ok",false),"loose wood picked up beside basket")
    await complete_action(sim)
    check(adapter.perform({"operation":"insert","target":basket}).get("ok",false),"physical insertion begins")
    await complete_action(sim)
    check(adapter.basket_load(basket)==3,"physical basket has actual contents")
    check(adapter.props[wood].global_basis.get_scale().is_equal_approx(Vector3.ONE),"insertion keeps the same physical resource size")
    check(adapter.perform({"operation":"pickup","target":basket}).get("ok",false),"loaded basket carried")
    await complete_action(sim)
    camp.player.set_heading(.7)
    await frames(20)
    check(adapter.props[wood].global_basis.is_equal_approx(adapter.props[basket].global_basis),"loaded contents rotate with the same basket")
    camp.player.position=adapter.ground(CampGathering.STOCKPILE)+Vector3(0,.15,.45)
    await frames(5)
    check(adapter.perform({"operation":"place","target":basket}).get("ok",false),"loaded basket placed at camp without automatic unload")
    await complete_action(sim)
    check(adapter.basket_load(basket)==3,"placement retains loaded contents")
    var context:=adapter.context()
    check(context.get("operation")=="unload" and context.get("target")==basket,"grounded loaded basket offers explicit unload context")
    camp.hud.refresh()
    check(not camp.hud.place_button.visible,"empty hands do not expose invalid place action")
    check(adapter.perform(context).get("ok",false),"grounded basket unload starts through actual context")
    await complete_action(sim)
    check(adapter.basket_load(basket)==0 and sim.gathering_state.statistics["1"].delivered.wood==2,"grounded basket unload credits exactly actual units")

func real_pickup(sim: SeasonSimulation, adapter: TonsaiGathering, type: String) -> void:
    var measured := false
    var errors := {}
    var feet := {}
    var captured := false
    for frame in 90:
        camp.local_host.step(1.0/60.0)
        await physics_frame
        if adapter.modifiers["1"].bend > .89 and sim.gathering_state.actions.has("1"):
            measured=true
            errors=adapter.modifiers["1"].grip_errors.duplicate()
            feet=adapter.modifiers["1"].foot_errors.duplicate()
            if not captured:
                captured=true
                await capture("pickup-"+type)
        if not sim.gathering_state.actions.has("1"): break
    check(measured,"measured pre-commit " + type + " reach at actual cadence")
    check(errors.size()==GatheringVisual.grip(type).size(),"all pickup hand targets measured")
    check(feet.size()==2,"both pickup foot targets measured")
    for error: float in feet.values(): check(error < .015,"pickup feet stay planted")
    print(type," pickup cue errors: ",errors)
    for error: float in errors.values(): check(error < .015,"pre-commit " + type + " hand contact")
