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
    for type: String in CampGathering.TYPES:
        var rotation := Basis(Vector3.UP,PI/2) if type=="bamboo" else Basis.IDENTITY
        var bounds: AABB=Transform3D(rotation,Vector3.ZERO)*GatheringVisual.bounds(type)
        check(CampHarvesting.FOOTPRINTS[type].encloses(Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)),"authoritative footprint encloses actual mesh "+type)
    var tool: String=adapter.projection.tools.keys()[0]
    camp.player.position=adapter.ground(CampGathering.STOCKPILE)+Vector3(0,.1,-.3)
    await frames(8)
    adapter.perform({"operation":"tool.pickup","target":tool})
    await frames(100)
    for operation: String in ["tool.place","tool.return"]:
        check(adapter.perform({"operation":operation,"target":tool}).get("ok",false),"clear tool action starts "+operation)
        adapter.set_physics_process(false) # Completion must guard even between presentation frames.
        var obstacle := StaticBody3D.new()
        obstacle.collision_layer=4
        var collider := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size=Vector3(.12,.3,.12)
        collider.shape=shape
        obstacle.add_child(collider)
        root.add_child(obstacle)
        obstacle.position=adapter.ground(CampGathering.STOCKPILE if operation=="tool.return" else TonsaiGathering.coords(camp.player.position))+Vector3(0,.1,.44)
        await physics_frame
        await physics_frame
        camp.local_host.step(1.0)
        camp.local_host.step(.25)
        adapter.set_physics_process(true)
        check(CampGathering.held(sim.gathering_state,"1")==tool,"new obstruction cancels completion and retains tool "+operation)
        obstacle.queue_free()
        await frames(4)
        if CampGathering.held(sim.gathering_state,"1")=="":
            adapter.perform({"operation":"tool.pickup","target":tool})
            await frames(100)
    # Actual finite harvested outputs, including their settling state, obstruct full meshes.
    var source: String=adapter.projection.sources.keys()[0]
    var row: Dictionary=sim.gathering_state.harvesting.sources[source]
    CampGathering.cancel(sim.gathering_state,"1")
    for type: String in ["bamboo","palm_frond"]:
        for id: String in adapter.projection.sources:
            if adapter.projection.sources[id].type==type: source=id;break
        row=sim.gathering_state.harvesting.sources[source]
        camp.player.position=adapter.ground(CampHarvesting.approach(row))+Vector3.UP*.1
        await frames(8)
        for contact in int(CampHarvesting.CONTACTS[type]):
            check(adapter.perform({"operation":"harvest","target":source}).get("ok",false),"finite output fixture contact")
            var action: Dictionary=sim.gathering_state.actions.get("1",{})
            if action.is_empty(): break
            sim.tick=int(action.deadline);sim.revision=sim.tick
            CampGathering.complete(sim.gathering_state,sim.roster,"1",sim.tick,sim.day(),sim.opening.tribal_inventory,sim.transaction_state,sim.season_id)
            await frames(1)
        var position := CampHarvesting.landing(row,0)
        position[2 if type=="bamboo" else 0]+= .8
        await frames(1)
        check(not adapter.clear_rest(type,position),"full "+type+" overlaps settling goods beyond .45m")
        CampHarvesting.advance(sim.gathering_state,sim.tick+4,sim.day())
        sim.tick+=4;sim.revision=sim.tick
        await frames(2)
        check(not adapter.clear_rest(type,position),"full "+type+" overlaps grounded goods beyond .45m")
    print("Final clearance corrections: ",failures," failures")
    camp.free()
    if generated_catalog: DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    quit(1 if failures else 0)
