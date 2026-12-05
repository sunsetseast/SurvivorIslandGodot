extends SceneTree
## Actual loaded-camp observation. No personality, condition, readiness,
## intention, memory or NPC position injection. Initial human venue is declared.
var camp: TonsaiCamp
var reports: Array=[]
func _initialize() -> void:call_deferred("run")
func run() -> void:
    var cast:=SurvivorContestantCatalog.new()
    if not cast.available:printerr("Actual private catalog required for private live report");quit(1);return
    var options:=OS.get_cmdline_user_args()
    var ticks:=int(options[1]) if options.size()>1 else 960
    var modes: Array=["v10"] if options.size()>2 and options[2]=="v10" else ["v9","v10"]
    for mode: String in modes:
        var config:=OpeningFixture.config(cast)
        var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
        var sim:=SeasonSimulation.new("a".repeat(32),"9".repeat(32),42)
        sim.configure(config,cast)
        sim.initialize_opening(packet,9)
        var host:=LocalGameSession.new(sim,sim.player_id)
        if mode=="v10":host.enable_island_conversations()
        camp=load("res://tonsai/camp.tscn").instantiate()
        camp.session=host
        root.add_child(camp)
        # Only the human's initial testing venue differs from shore spawn.
        camp.player.position=camp.site.ground(-7,-26)+Vector3.UP*.14
        var frame_times: Array=[]
        var frame_start:=Time.get_ticks_usec()
        var steps: Array=[]
        var invitations: Array=[]
        var movements: Dictionary={}
        var peer_poses: Dictionary={}
        var last_invite:=""
        for frame in ticks*15:
            await physics_frame
            frame_times.append(Time.get_ticks_usec()-frame_start)
            frame_start=Time.get_ticks_usec()
            for npc: TonsaiNpc in camp.inhabitants:
                movements[npc.contestant]=float(movements.get(npc.contestant,0))+npc.global_position.distance_to(peer_poses.get(npc.contestant,npc.global_position))
                peer_poses[npc.contestant]=npc.global_position
            var before:=sim.tick
            host.step(1.0/60)
            if sim.tick!=before:steps.append(host.last_step_usec)
            var card: Dictionary=host.conversation_view().get("invitation",{})
            if not card.is_empty() and str(card.token)!=last_invite:
                last_invite=card.token
                var avatar:=camp._social_avatar(card.from)
                invitations.append({"tick":sim.tick,"from":card.from,"distance":camp.player.position.distance_to(avatar.position),"motive":sim.social_exchange.invitations[sim.contestant_for(sim.player_id)].m})
                # A natural invitation is observed before any fixture response.
                camp.answer_invitation(card.token,"later")
        steps.sort()
        frame_times.sort()
        var sample: Dictionary={"mode":mode,"seed":42,"roster":sim.roster.size(),"loaded_npcs":camp.inhabitants.size(),"ticks":sim.tick,"physical_frames":ticks*15,"step_mean_usec":steps.reduce(func(sum: float,x: Variant)->float:return sum+float(x),0.0)/maxi(1,steps.size()),"step_p95_usec":steps[int(steps.size()*.95)] if not steps.is_empty() else 0,"natural_invitations":invitations,"npc_travel_m":movements,"method":"fixed 60-fps headless loaded camp; only human initial venue set; actual catalog, scheduler, movement, availability, audience and conditions"}
        sample["source"]=ProjectSettings.get_setting("marooning_build/implementation_sha","")
        sample["frame_mean_usec"]=frame_times.reduce(func(sum: float,x: Variant)->float:return sum+float(x),0.0)/maxi(1,frame_times.size())
        sample["frame_p95_usec"]=frame_times[int(frame_times.size()*.95)]
        if mode=="v10":
            sample["memory"]=host.island_slice.to_dict().memory
            sample["costs"]=host.island_metrics.duplicate(true)
            sample["npc_exchanges"]=host.island_slice.npc_log.duplicate(true)
            sample["objective_rows"]=host.island_slice.state.objectives.duplicate(true)
            sample["transcript"]=host.island_slice.line_log.duplicate(true)
        reports.append(sample)
        root.remove_child(camp);camp.queue_free();camp=null
        host.close_island_conversations()
        await physics_frame
        print("LIVE_REPORT ",mode," ticks=",sim.tick," invitations=",invitations.size()," step_mean_usec=",sample.step_mean_usec)
    var args:=OS.get_cmdline_user_args()
    if args.size()>0:
        var file:=FileAccess.open(args[0],FileAccess.WRITE)
        file.store_string(JSON.stringify(reports,"  ",true))
    quit()
