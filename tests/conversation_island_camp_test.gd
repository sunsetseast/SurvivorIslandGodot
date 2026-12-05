extends SceneTree
var camp: TonsaiCamp
var failures:=0
var checks:=0
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func frames(n: int) -> void:
    for i in n:
        await physics_frame
        if camp!=null:camp.local_host.step(1.0/60)
func _initialize() -> void:
    call_deferred("run")
func run() -> void:
    root.size=Vector2i(956,440)
    var cast:=SurvivorContestantCatalog.new()
    var fixture:=not cast.available
    if fixture:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"f".repeat(32),42)
    sim.configure(config,cast)
    sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id)
    host.enable_island_conversations()
    camp=load("res://tonsai/camp.tscn").instantiate()
    camp.session=host
    root.add_child(camp)
    await frames(15)
    check(camp.loaded and camp.island_panel!=null and camp.hud.conversation==null,"live adaptive panel replaces only v10 conversation HUD")
    check(camp.inhabitants.size()==config.tribes.filter(func(t:Dictionary)->bool:return int(config.selected) in t.members)[0].members.size()-1,"actual selected tribe in camp")
    # UI fixture: explicit idle partner/proximity. Natural scheduling is below.
    var npc: TonsaiNpc=camp.inhabitants[0]
    for bot: TonsaiNpc in camp.inhabitants:bot.delay=1000
    camp.player.position=camp.site.ground(-7,-26)+Vector3.UP*.14
    npc.position=camp.player.position+Vector3(.8,0,0)
    npc.set_heading(-PI/2)
    camp.player.set_heading(PI/2)
    sim.camps.tonsai.interrupt(npc.contestant,sim.tick)
    await frames(3)
    check(camp.begin_talk(),"physically approach actual tribemate and begin")
    var bystander: TonsaiNpc=camp.inhabitants[1]
    var prior:=bystander.position
    bystander.position=camp.player.position+Vector3(0,0,-1.8)
    bystander.set_heading(PI)
    check(sim._audience(sim.contestant_for(sim.player_id),npc.contestant).has(bystander.contestant),"nearby bystander can hear while facing away")
    bystander.position=camp.player.position+Vector3(0,0,-12)
    check(not sim._audience(sim.contestant_for(sim.player_id),npc.contestant).has(bystander.contestant),"distant bystander cannot overhear")
    bystander.position=prior
    var panel:=camp.island_panel
    check(host.island_slice.active() and panel.root.visible and not camp.player.locked,"live organized dialogue without movement lock")
    panel._choose("introduce_self")
    check(host.island_slice.state.live.beats==1 and not host.island_slice.selection().primary.is_empty(),"actual first encounter response through reused panel")
    for size: Vector2i in [Vector2i(956,440),Vector2i(812,375)]:
        root.size=size
        await frames(3)
        panel._layout()
        check(panel.column.get_combined_minimum_size().y<=panel.column.size.y+.5,"landscape panel height "+str(size))
        check(panel.column.position.x>size.x*.2,"world/movement area remains visible "+str(size))
    panel._navigate({"kind":"categories"})
    check(not panel.options.get_children().is_empty(),"organized secondary categories")
    panel._back()
    panel._show_history()
    check(panel.history.visible and not panel.history.text.is_empty(),"readable history")
    panel._show_history()
    var before:=camp.player.position
    camp.player.touch_direction=Vector2(0,-1)
    await frames(120)
    camp.player.touch_direction=Vector2.ZERO
    check(camp.player.position.distance_to(before)>3,"player can physically walk away")
    check(not host.island_slice.active(),"separation closes real engine and slice")
    root.remove_child(camp);camp.queue_free();camp=null
    host.close_island_conversations()
    await physics_frame
    if fixture:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("conversation_island_camp_test: ",checks," checks, ",failures," failures; private_cast=",not fixture)
    quit(1 if failures else 0)
