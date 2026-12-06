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
func touch(id: int,point: Vector2,pressed: bool) -> void:
    var event:=InputEventScreenTouch.new()
    event.index=id;event.position=point;event.pressed=pressed
    root.push_input(event,true)
func drag(id: int,point: Vector2,relative: Vector2) -> void:
    var event:=InputEventScreenDrag.new()
    event.index=id;event.position=point;event.relative=relative
    root.push_input(event,true)
func _initialize() -> void:
    call_deferred("run")
func run() -> void:
    root.size=Vector2i(956,440)
    root.content_scale_size=Vector2i(956,440)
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
    npc.position=camp.player.position+Vector3(2.1,0,0)
    camp.player.set_heading(-PI/2)
    check(not SocialInitiative.sees(sim,sim.contestant_for(sim.player_id),npc.contestant),"facing away still excludes visual knowledge")
    check(sim._direct_presence(npc.contestant,sim.contestant_for(sim.player_id)),"nearby audible approach does not require player eye contact")
    npc.position=camp.player.position+Vector3(.8,0,0)
    camp.player.set_heading(PI/2)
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
        root.content_scale_size=size
        await frames(3)
        panel._layout()
        check(root.get_visible_rect().size==Vector2(size),"actual logical viewport matches target landscape")
        check(panel.column.get_combined_minimum_size().y<=panel.column.size.y+.5,"landscape panel height "+str(size))
        check(panel.column.position.x>size.x*.2,"world/movement area remains visible "+str(size))
    panel._safe_insets=Vector4(49,10,49,21)
    panel._layout()
    check(panel.column.position.x>=49 and panel.column.position.x+panel.column.size.x<=812-49,"declared notch insets bound conversation controls")
    check(panel.column.position.y+panel.column.size.y<=375-21,"declared home-indicator inset bounds conversation controls")
    panel._safe_insets=Vector4(10,10,10,10)
    panel._layout()
    panel._navigate({"kind":"categories"})
    check(not panel.options.get_children().is_empty(),"organized secondary categories")
    panel._back()
    panel._show_history()
    check(panel.history.visible and not panel.history.text.is_empty(),"readable history")
    panel._show_history()
    host.island_slice._finish_close("natural_close","test_presentation")
    panel.refresh()
    check(panel.finished and panel.root.visible and panel.end_button.text=="Back to camp","NPC ending stays readable until dismissed")
    check(not panel._controls(panel.root).has("tomorrow"),"no Laboratory idle shortcuts leak into camp")
    panel._choose("leave")
    await frames(3)
    check(camp.begin_talk(),"real conversation can resume after ending")
    var home:=camp.hud.touch.home()
    var viewport:=root.get_visible_rect().size
    var look:=Vector2(viewport.x-40,viewport.y-20)
    var yaw:=camp.player.yaw
    var beats:=int(host.island_slice.state.live.beats)
    touch(201,home,true);touch(202,look,true)
    await frames(2)
    drag(201,home-Vector2(0,30),Vector2(0,-30))
    drag(202,look-Vector2(45,0),Vector2(-45,0))
    await frames(10)
    check(camp.hud.touch.move_finger==201 and camp.hud.touch.look_finger==202,"dialogue leaves independent movement and camera touch ownership")
    check(absf(camp.player.yaw-yaw)>.02 and host.island_slice.state.live.beats==beats,"camera drag works without selecting dialogue")
    touch(201,home,false);touch(202,look,false)
    await frames(2)
    var before:=camp.player.position
    host.set_clock_mode("held")
    host._accumulator=0
    var held_tick:=sim.tick
    var closed_tick:=-1
    camp.player.touch_direction=Vector2(0,-1)
    for i in 120:
        await frames(1)
        if closed_tick<0 and not host.island_slice.active():closed_tick=sim.tick
    check(closed_tick==held_tick,"Held physical departure closes without advancing the conversation clock")
    camp.player.touch_direction=Vector2.ZERO
    check(camp.player.position.distance_to(before)>3,"player can physically walk away")
    check(not host.island_slice.active(),"separation closes real engine and slice")
    root.remove_child(camp);camp.queue_free();camp=null
    host.close_island_conversations()
    await physics_frame
    if fixture:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("conversation_island_camp_test: ",checks," checks, ",failures," failures; catalog_preexisting=",not fixture)
    quit(1 if failures else 0)
