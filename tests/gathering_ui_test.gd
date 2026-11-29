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
    check(adapter.reachable(camp.player,wood),"grounded resource reachable with LOS")
    check(adapter.perform({"operation":"pickup","target":wood}).get("ok",false),"physical pickup begins")
    for step in 5:
        await frames(2)
        sim.advance("tonsai")
    await frames(2)
    check(CampGathering.held(sim.gathering_state,"1") == wood,"real action completion attaches held resource")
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
