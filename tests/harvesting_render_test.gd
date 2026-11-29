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
    var camera := Camera3D.new()
    root.add_child(camera)
    camera.current=true
    var tool: String=adapter.projection.tools.keys()[0]
    camp.player.position=adapter.ground(CampGathering.STOCKPILE)+Vector3(0,.1,-.3)
    await frames(8)
    adapter.perform({"operation":"tool.pickup","target":tool})
    complete(sim)
    await frames(3)
    for type: String in CampHarvesting.CONTACTS:
        if type=="coconut":
            adapter.perform({"operation":"tool.place","target":tool})
            complete(sim)
            await frames(3)
        var source := ""
        for id: String in adapter.projection.sources:
            if adapter.projection.sources[id].type==type: source=id;break
        var row: Dictionary=sim.gathering_state.harvesting.sources[source]
        camp.player.position=adapter.ground(CampHarvesting.approach(row))+Vector3.UP*.1
        camera.position=adapter.ground(row.position)+Vector3(-1.8,1.4,-2)
        camera.look_at(adapter.ground(row.position)+Vector3.UP*.9)
        await frames(10)
        check(adapter.perform({"operation":"harvest","target":source}).get("ok",false),"rendered contact starts "+type)
        var action: Dictionary=sim.gathering_state.actions.get("1",{})
        if action.is_empty(): continue
        sim.tick=int(action.deadline)-1
        sim.revision=sim.tick
        camp.local_host._accumulator=.24
        await frames(15) # allow the post-mixer stance transition to settle at the sampled contact
        await capture(type+"-contact")
        print(type," grip ",adapter.modifiers["1"].grip_errors," feet ",adapter.modifiers["1"].foot_errors)
        for error: float in adapter.modifiers["1"].grip_errors.values(): check(error<.015,"rendered hand alignment "+type)
        for error: float in adapter.modifiers["1"].foot_errors.values(): check(error<.015,"rendered foot stability "+type)
        complete(sim)
        await frames(3)
        while row.active:
            if not adapter.perform({"operation":"harvest","target":source}).get("ok",false): check(false,"render repeated contact "+type);break
            complete(sim)
            await frames(2)
        sim.tick+=2
        sim.revision=sim.tick
        await frames(3)
        await capture(type+"-fall")
        CampHarvesting.advance(sim.gathering_state,sim.tick+4,sim.day())
        if type=="coconut":
            camp.player.position=adapter.ground(sim.gathering_state.harvesting.tools[tool].position)+Vector3.UP*.1
            await frames(8)
            adapter.perform({"operation":"tool.pickup","target":tool})
            complete(sim)
            await frames(3)
    print("Rendered harvesting failures: ",failures)
    camera.free()
    camp.free()
    if generated_catalog: DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    quit(1 if failures else 0)

func complete(sim: SeasonSimulation) -> void:
    if not sim.gathering_state.actions.has("1"): return
    sim.tick=int(sim.gathering_state.actions["1"].deadline)
    sim.revision=sim.tick
    CampGathering.complete(sim.gathering_state,sim.roster,"1",sim.tick,sim.day(),sim.opening.tribal_inventory,sim.transaction_state,sim.season_id)
    camp.local_host._accumulator=0

func capture(label: String) -> void:
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(OS.get_environment("GATHERING_CAPTURE_DIR").path_join(label+".png"))
