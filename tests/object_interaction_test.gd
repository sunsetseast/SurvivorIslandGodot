extends SceneTree
var failures := 0
var checks := 0
var camp: TonsaiCamp
func check(ok: bool, message: String) -> void:
    checks+=1
    if not ok: failures+=1;printerr("FAIL: ",message)
func _initialize() -> void: call_deferred("run")
func frames(n := 3) -> void:
    for i in n: await physics_frame
func run() -> void:
    root.size=Vector2i(956,440)
    var cast:=SurvivorContestantCatalog.new()
    var generated:=not cast.available
    if generated:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast,3)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast)
    sim.initialize_opening(packet,9)
    camp=load("res://tonsai/camp.tscn").instantiate()
    camp.session=LocalGameSession.new(sim,sim.player_id)
    root.add_child(camp)
    await frames(20)
    for npc: TonsaiNpc in camp.inhabitants:npc.delay=1000
    var interaction:=camp.interaction
    var adapter:=camp.gathering
    check(interaction!=null,"camp installs reusable adapter")
    var player: String=sim.contestant_for(sim.player_id)
    camp.player.position=adapter.ground(CampGathering.STOCKPILE)+Vector3(0,.1,-.25)
    await frames(3)
    interaction._process(.3)
    check(interaction.registry._entries.has("spring") and interaction.registry._entries.has("shelter"),"real facilities registered")
    var tools: Array=adapter.projection.tools.keys()
    tools.sort()
    var id: String=tools[0]
    var other: String=tools[1]
    var point: Vector3=adapter.props[id].global_position
    camp.player.position=point+Vector3(0,.1,-.22)
    camp.player.camera.global_position=point+Vector3(0,2,-3)
    camp.player.camera.look_at(point+Vector3.UP*.15)
    interaction._owner=player
    interaction._sync()
    var before:=JSON.stringify(sim.gathering_state)
    check(interaction.registry.select(player,id),"specific tool selected")
    interaction._inspect()
    check(JSON.stringify(sim.gathering_state)==before,"inspection does not mutate canonical ledger")
    check(interaction.registry.selected==id,"inspection retains target")
    var pickup: Dictionary={}
    for option: Dictionary in interaction.options(id):
        if option.operation=="tool.pickup":pickup=option
    check(not pickup.is_empty(),"exact tool pickup descriptor")
    # Execute through the actual UI dispatcher. No nearby substitution.
    interaction.execute(id,pickup)
    check(sim.gathering_state.actions.get(player,{}).get("target")==id,"dispatch uses selected tool")
    check(sim.gathering_state.harvesting.tools[other].owner=="","other nearby tool untouched")
    adapter.perform({"operation":"cancel","target":""})
    camp.player.position+=Vector3(5,0,0)
    await frames()
    check(not adapter.unavailable("tool.pickup",id).is_empty(),"identification does not extend reach")
    before=JSON.stringify(sim.gathering_state)
    interaction.execute(id,pickup)
    check(JSON.stringify(sim.gathering_state)==before,"execution rejects stale reach")
    interaction.registry.observe(player,id,sim.tick,true)
    var last: Vector3=interaction.registry.locate(player,id).position
    interaction.registry.register(id,{"position":last+Vector3(20,0,0),"name":"Machete","category":"tools"})
    check(interaction.locate(id) and interaction._locator.position==last,"locator frozen last observation")
    check(interaction.registry.locate("other",id).is_empty(),"no omniscient other contestant")
    # Gesture ownership production path: look tap may select; drag/move/cancel cannot.
    var taps: Array=[]
    camp.hud.touch.world_tapped.connect(func(p: Vector2) -> void:taps.append(p))
    touch(80,Vector2(580,245),true)
    drag(80,Vector2(620,245))
    touch(80,Vector2(620,245),false)
    check(taps.is_empty(),"camera drag not tap")
    touch(81,Vector2(140,300),true)
    touch(81,Vector2(140,300),false)
    check(taps.is_empty(),"joystick release not tap")
    touch(82,Vector2(580,245),true)
    touch(82,Vector2(580,245),false,true)
    check(taps.is_empty(),"canceled touch not tap")
    for size: Vector2i in [Vector2i(956,440),Vector2i(812,375)]:
        root.size=size
        root.content_scale_size=size
        await frames()
        camp.hud.touch._resize()
        camp.hud._layout()
        interaction._process(.3)
        print("LAYOUT ",size," ",interaction.panel.position," ",interaction.panel.size," safe ",camp.hud.touch.safe)
        check(interaction.panel.position.x>=0 and interaction.panel.position.x+interaction.panel.size.x<=size.x,"inspection fits landscape "+str(size))
    interaction.registry.unregister(id)
    check(interaction.registry.selected=="","removed target invalidates selection")
    var decoded:=SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100))
    print("SAVE_STATUS ",decoded.get("status")," ",decoded.get("reason",""))
    check(decoded.status=="valid","existing save validates")
    print("Object interaction: ",checks," checks; ",failures," failures")
    camp.free()
    if generated:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    quit(1 if failures else 0)
func touch(id: int, point: Vector2, pressed: bool, canceled := false) -> void:
    var e:=InputEventScreenTouch.new()
    e.index=id;e.position=point;e.pressed=pressed;e.canceled=canceled
    root.push_input(e,true)
func drag(id: int, point: Vector2) -> void:
    var e:=InputEventScreenDrag.new()
    e.index=id;e.position=point;e.relative=Vector2(40,0)
    root.push_input(e,true)
