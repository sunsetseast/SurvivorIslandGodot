extends SceneTree
## Public synthetic cast, loaded M5 island; paired against exact source baseline.
## Desktop GL timings are not physical iPhone Safari performance.
func _initialize() -> void: call_deferred("run")
func run() -> void:
    var width:=int(OS.get_environment("INTERACTION_WIDTH"))
    if width==0:width=956
    var height:=440 if width==956 else 375
    root.size=Vector2i(width,height)
    root.content_scale_size=root.size
    var cast:=SurvivorContestantCatalog.new()
    var generated:=not cast.available
    if generated:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast,3)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast)
    sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id)
    host.enable_island_conversations()
    var camp:=load("res://tonsai/camp.tscn").instantiate() as TonsaiCamp
    camp.session=host
    root.add_child(camp)
    for i in 30:await physics_frame
    for npc: TonsaiNpc in camp.inhabitants:npc.delay=1000
    camp.player.position=camp.site.ground(2,-40)+Vector3.UP*.12
    camp.player.yaw=0
    camp.player.pitch=-.45
    camp.player.sync_camera()
    if OS.get_environment("INTERACTION_DENSE")=="1":
        var index:=0
        for row: Dictionary in sim.gathering_state.items.values():
            row.position=[2.0+sin(index)*.4,0.0,-39.6+cos(index)*.4]
            index+=1
        sim.revision+=1
        for i in 3:await physics_frame
    var interaction: Node=camp.get("interaction")
    if interaction!=null:
        interaction._owner=sim.contestant_for(sim.player_id)
        interaction._sync()
        var tools: Array=camp.gathering.projection.tools.keys()
        tools.sort()
        interaction._select(tools[0])
        interaction._inspected=tools[0]
        interaction._signature=""
        interaction._inspect()
    for i in 60:
        await process_frame
        await RenderingServer.frame_post_draw
    var start:=Time.get_ticks_usec()
    var cpu:=0.0
    var draws:=0.0
    var cost:=int(interaction.processing_usec) if interaction!=null else 0
    var samples:=int(interaction.samples) if interaction!=null else 0
    var queries:=int(interaction.queries) if interaction!=null else 0
    for i in 180:
        await process_frame
        await RenderingServer.frame_post_draw
        cpu+=Performance.get_monitor(Performance.TIME_PROCESS)*1000
        draws+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
    var seconds:=float(Time.get_ticks_usec()-start)/1000000
    print("INTERACTION_RENDER ",JSON.stringify({"label":OS.get_environment("INTERACTION_LABEL"),"viewport":str(root.size),"frames":180,"seconds":seconds,"cpu_ms":cpu/180,"draw_calls":draws/180,"interaction_usec":float(interaction.processing_usec-cost)/(interaction.samples-samples) if interaction!=null and interaction.samples>samples else 0,"rays_per_second":float(interaction.queries-queries)/seconds if interaction!=null else 0,"items":sim.gathering_state.items.size()}))
    var output:=OS.get_environment("INTERACTION_CAPTURE")
    if not output.is_empty():root.get_texture().get_image().save_png(output)
    host.close_island_conversations()
    camp.free()
    if generated:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    quit()
