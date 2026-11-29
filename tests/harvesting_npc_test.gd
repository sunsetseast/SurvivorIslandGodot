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
    var config := OpeningFixture.config(cast,3)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(), config,cast)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast)
    sim.initialize_opening(packet,6)
    var state: Dictionary=sim.gathering_state
    var tribe: String=sim.roster["1"].tribe
    # Deliver the existing loose quota through production commands, so this fixture
    # isolates the subsequent tool/harvest/transport loop without minting stock.
    for id: String in state.items.keys():
        var row: Dictionary=state.items[id]
        if row.tribe!=tribe: continue
        var obs := {"location":sim.roster["1"].location,"target":id,"position":row.position,"accessible":true,"safe_land":true}
        check(CampGathering.begin(state,sim.roster,"1","pickup",id,obs,sim.tick,{}),"fixture loose pickup")
        sim.tick+=5;sim.revision=sim.tick
        CampGathering.complete(state,sim.roster,"1",sim.tick,sim.day(),sim.opening.tribal_inventory,sim.transaction_state,sim.season_id)
        obs.target="stockpile";obs.position=CampGathering.STOCKPILE
        CampGathering.begin(state,sim.roster,"1","deposit","stockpile",obs,sim.tick,{})
        sim.tick+=5;sim.revision=sim.tick
        CampGathering.complete(state,sim.roster,"1",sim.tick,sim.day(),sim.opening.tribal_inventory,sim.transaction_state,sim.season_id)
    var npc_id: String=PersonalWater.members(sim.roster,"1")[1]
    state.positions[npc_id]=CampGathering.STOCKPILE.duplicate()
    state.routes[npc_id]=GatheringJobs.route(state,sim.roster,sim.opening.tribal_inventory,npc_id,sim.tick,.7)
    check(state.routes[npc_id].operation=="tool.pickup","NPC decision retrieves real tool")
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
    var worker: TonsaiNpc
    for npc: TonsaiNpc in camp.inhabitants:
        if npc.contestant==npc_id: worker=npc;npc.delay=0
    var tool_seen := false
    var harvest_seen := false
    var transport_seen := false
    var placement_seen := false
    var before: Dictionary=state.statistics[npc_id].delivered.duplicate(true)
    for frame in 15000:
        for npc: TonsaiNpc in camp.inhabitants:
            if npc.contestant==npc_id: continue
            state.routes.erase(npc.contestant)
            state.actions.erase(npc.contestant)
            sim.camps[sim.roster[npc.contestant].location].people[npc.contestant].deadline=sim.tick+500
        await frames(1)
        tool_seen=tool_seen or CampHarvesting.held(state.harvesting,npc_id)!=""
        for amount: int in state.harvesting.production[npc_id].values(): harvest_seen=harvest_seen or amount>0
        for type: String in before: transport_seen=transport_seen or int(state.statistics[npc_id].delivered[type])>int(before[type])
        var action: Dictionary=state.actions.get(npc_id,{})
        placement_seen=placement_seen or action.get("operation") in ["tool.place","tool.return"]
        if transport_seen: break
    check(tool_seen,"visible NPC carries machete")
    check(harvest_seen,"visible NPC completes harvest contacts")
    check(placement_seen,"visible NPC safely frees hands")
    check(transport_seen,"visible NPC picks up and delivers harvested goods")
    check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","visible NPC strict save")
    print("Visible harvesting NPC failures: ",failures," actor ",npc_id," position ",worker.position," route ",state.routes.get(npc_id,{}))
    camp.free()
    if generated_catalog: DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    quit(1 if failures else 0)
