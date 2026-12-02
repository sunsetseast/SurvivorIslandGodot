extends SceneTree
var failures := 0
var generated_catalog := false
var camp: TonsaiCamp
func check(ok: bool, label: String) -> void:
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func frames(count_value: int) -> void:
    for i in count_value:
        await physics_frame
        camp.local_host.step(1.0/60)
func _initialize() -> void: call_deferred("run")
func run() -> void:
    root.size=Vector2i(956,440)
    var cast := SurvivorContestantCatalog.new()
    if not cast.available:
        if FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH): quit(1); return
        generated_catalog=true
        cast=OpeningFixture.catalog()
    var config := OpeningFixture.config(cast,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast)
    sim.initialize_opening(packet,8)
    camp=load("res://tonsai/camp.tscn").instantiate()
    camp.session=LocalGameSession.new(sim,sim.player_id)
    root.add_child(camp)
    await frames(10)
    var helper: TonsaiNpc=camp.inhabitants[0]
    for npc: TonsaiNpc in camp.inhabitants:
        npc.delay=1000
        sim.camps[sim.roster[npc.contestant].location].interrupt(npc.contestant,sim.tick)
        sim.gathering_state.routes.erase(npc.contestant)
        sim.gathering_state.actions.erase(npc.contestant)
    var actor: String=sim.contestant_for(sim.player_id)
    sim._profiles[helper.contestant].work=1.0
    sim.conditions[helper.contestant]={"energy":LivingCampRules.MAXIMUM,"hydration":60*LivingCampRules.SCALE,"nutrition":LivingCampRules.MAXIMUM,"health":LivingCampRules.MAXIMUM}
    sim.water_state.canteens[actor]=0
    for attempt in 200:
        var anchor: Vector3=camp.destinations[&"spring"]
        if anchor.distance_to(NavigationServer3D.map_get_closest_point(camp.navigation.get_navigation_map(),anchor))<1.2: break
        OS.delay_msec(2)
        await physics_frame
    var point: Vector3=camp.destinations[&"spring"]
    camp.player.position=point+Vector3.UP*.1
    helper.position=point+Vector3(.8,.1,0)
    await frames(3)
    check(camp.begin_talk(),"real talk opens")
    check(is_instance_valid(camp.partner),"physical partner")
    if not is_instance_valid(camp.partner): quit(1); return
    helper=camp.partner
    # The nearest partner is cast-dependent. A private 18-person cast can put a top
    # firemaker here, whose fire score beats the +0.20 agreement bias (a legitimate
    # 5D expiry, SPEC: soft bias, no forced route). Exercise that edge with the public
    # fixture too, then give the helper neutral chooser inputs, as work/conditions below.
    OpeningFixture.edge_personality(sim,helper.contestant)
    sim._profiles[helper.contestant].work=1.0
    OpeningFixture.neutral_choice_profile(sim,helper.contestant)
    sim.conditions[helper.contestant].hydration=60*LivingCampRules.SCALE
    check(camp.hud.practical_buttons.water.visible,"context water suggestion")
    check(camp.hud.topics.size()==CampSimulation.TOPICS.size(),"legacy topics retained")
    camp.local_host.set_paused(true,true)
    camp.suggest_practical("water")
    check(camp.hud.reply.text.begins_with("Yes"),"spoken practical acceptance")
    check(sim.tribal_dynamics.agreements.has(helper.contestant),"UI uses authoritative resolver")
    camp.end_talk()
    camp.local_host.set_paused(false)
    sim.camps[sim.roster[helper.contestant].location].people[helper.contestant].deadline=sim.tick
    sim.camps[sim.roster[helper.contestant].location].people[helper.contestant].last_activity="work"
    helper.delay=0
    var before: int=sim.water_state.completion
    for i in 5500:
        await frames(1)
        if sim.water_state.completion>before: break
    print("Visible helper tick=",sim.tick," paused=",camp.local_host.paused," agreement=",sim.tribal_dynamics.agreements.get(helper.contestant,{})," activity=",sim.camps[sim.roster[helper.contestant].location].people[helper.contestant]," position=",helper.position)
    check(sim.water_state.completion>before,"visible helper completes actual tribal water")
    check(sim.tribal_dynamics.agreements[helper.contestant].status=="fulfilled","visible service fulfills agreement")
    camp.queue_free()
    await process_frame
    if generated_catalog: DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("Tribal UI/visible cooperation failures: ",failures)
    quit(1 if failures else 0)
