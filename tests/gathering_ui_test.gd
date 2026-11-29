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
    sim.initialize_opening(packet)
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
    var adapter := camp.gathering
    var wood := ""
    var tribe: String = sim.roster["1"].tribe
    for id: String in sim.gathering_state.items:
        var row: Dictionary = sim.gathering_state.items[id]
        if row.tribe != tribe: continue
        var p := adapter.ground(row.position)
        var nav := NavigationServer3D.map_get_closest_point(camp.navigation.get_navigation_map(),p)
        check(p.distance_to(nav) < 1.2,"source navigation clearance " + id)
        if row.type == "wood" and wood.is_empty(): wood = id
    var point := adapter.ground(sim.gathering_state.items[wood].position)
    camp.player.position = point + Vector3(0,.15,.8)
    await frames(5)
    camp.player.yaw = 2.8
    camp.player.pitch = -.18
    camp.player.sync_camera()
    await frames(5)
    check(adapter.reachable(camp.player,wood),"grounded resource reachable with LOS")
    check(adapter.perform({"operation":"pickup","target":wood}).get("ok",false),"physical pickup begins")
    for step in 5:
        await frames(2)
        sim.advance("tonsai")
        if step == 3: await capture("pickup")
    await frames(2)
    check(CampGathering.held(sim.gathering_state,"1") == wood,"real action completion attaches held resource")
    await frames(30)
    await capture("carry")
    print("Wood grip errors: ",adapter.modifiers["1"].grip_errors)
    check(camp.player.carry_blocks_water and camp.player.carry_blocks_sprint,"unsafe water and sprint guarded")
    check(camp.player.movement_speed_multiplier == .9,"wood load movement cost")
    check(adapter.modifiers.has("1"),"shared public rig modifier")
    camp.player.position = adapter.ground(CampGathering.STOCKPILE) + Vector3(0,.15,.7)
    await frames(5)
    check(adapter.perform({"operation":"deposit","target":"stockpile"}).get("ok",false),"physical explicit deposit")
    for step in 5:
        await frames(2)
        sim.advance("tonsai")
    await frames(3)
    check(not sim.gathering_state.items.has(wood) and sim.gathering_state.statistics["1"].delivered.wood == 1,"delivery credits once")
    await loads(sim,adapter)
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
        camp.player.position=adapter.ground(sim.gathering_state[field][id].position)+Vector3(0,.15,.7)
        await frames(5)
        check(adapter.perform({"operation":"pickup","target":id}).get("ok",false),"physical " + type + " pickup")
        for tick in 5:
            await frames(2)
            sim.advance("tonsai")
        await frames(30)
        check(CampGathering.held(sim.gathering_state,"1")==id,"physical " + type + " held")
        await capture(type)
        print(type," grip errors: ",adapter.modifiers["1"].grip_errors)
        for error: float in adapter.modifiers["1"].grip_errors.values(): check(error < .015,"aligned public " + type + " grip")
        check(adapter.perform({"operation":"place","target":id}).get("ok",false),"physical " + type + " placement")
        for tick in 5:
            await frames(2)
            sim.advance("tonsai")
        await frames(3)
        check(CampGathering.held(sim.gathering_state,"1")=="","placed " + type + " persists on ground")
