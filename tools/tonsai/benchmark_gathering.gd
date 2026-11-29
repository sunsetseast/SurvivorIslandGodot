extends SceneTree
## Paired public v5/v6 static camp render, same renderer/viewport; no phone claim.
func _initialize() -> void: call_deferred("run")
func run() -> void:
    root.size=Vector2i(956,440)
    var catalog:=SurvivorContestantCatalog.new()
    var generated:=not catalog.available
    if generated:
        if FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH): quit(1);return
        catalog=OpeningFixture.catalog()
    var config:=OpeningFixture.config(catalog,3)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog).result(),config,catalog)
    var version:=int(OS.get_environment("GATHERING_BENCHMARK_VERSION"))
    if version not in [4,5,6]: quit(1);return
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,version)
    var camp:=load("res://tonsai/camp.tscn").instantiate() as TonsaiCamp
    camp.session=LocalGameSession.new(sim,sim.player_id)
    root.add_child(camp)
    var camera:=Camera3D.new()
    root.add_child(camera)
    camera.position=TonsaiCamp.CAPTURE_VIEWS.camp[0]
    camera.look_at(TonsaiCamp.CAPTURE_VIEWS.camp[1])
    camera.current=true
    for frame in 30:
        await process_frame
        await RenderingServer.frame_post_draw
    var start:=Time.get_ticks_usec()
    var draws:=0.0
    var primitives:=0.0
    var process_seconds:=0.0
    for frame in 60:
        await process_frame
        await RenderingServer.frame_post_draw
        draws+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
        primitives+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
        process_seconds+=Performance.get_monitor(Performance.TIME_PROCESS)
    var seconds:=float(Time.get_ticks_usec()-start)/1_000_000
    print("PAIRED_RENDER ",JSON.stringify({"version":version,"viewport":"956x440","frames":60,"seconds":seconds,"fps":60/seconds,"draws_per_frame":draws/60,"primitives_per_frame":primitives/60,"process_ms":process_seconds/60*1000,"items":sim.gathering_state.get("items",{}).size(),"sources":sim.gathering_state.get("harvesting",{}).get("sources",{}).size(),"tools":sim.gathering_state.get("harvesting",{}).get("tools",{}).size(),"save_bytes":SaveCodec.encode(sim.snapshot(),1,100).length()}))
    var tick_start := Time.get_ticks_usec()
    for step in 5000: sim.advance_locations([])
    print("PAIRED_TICK ",JSON.stringify({"version":version,"steps":5000,"mean_usec":float(Time.get_ticks_usec()-tick_start)/5000,"items":sim.gathering_state.get("items",{}).size(),"save_bytes":SaveCodec.encode(sim.snapshot(),1,100).length(),"valid":SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status}))
    camp.free()
    camera.free()
    if generated: DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    quit()
