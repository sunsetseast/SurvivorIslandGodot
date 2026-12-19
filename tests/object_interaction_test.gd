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
    var center: Vector3=adapter.props[id].global_transform*interaction._bounds[id].get_center()
    var screen:=camp.player.camera.unproject_position(center)
    var picked: Array=[]
    for attempt in 8:
        interaction.select_at(screen)
        picked.append(interaction.registry.selected)
    check(id in picked,"physical bounds ray can select exact clustered tool")
    var before:=JSON.stringify(sim.gathering_state)
    check(interaction.registry.select(player,id),"specific tool selected")
    interaction._inspect()
    check(interaction._inspected!=id and interaction.details.text=="Machete","selection remains separate from inspection")
    interaction._inspected=id
    interaction._signature=""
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
    var blocker:=StaticBody3D.new()
    blocker.collision_layer=4
    var shape:=CollisionShape3D.new()
    var box:=BoxShape3D.new()
    box.size=Vector3(2,2,2)
    shape.shape=box
    blocker.add_child(shape)
    camp.add_child(blocker)
    blocker.global_position=camp.player.global_position+Vector3.UP*.8
    await frames(2)
    check(not interaction.visible_object(id),"physical occluder blocks observation and picking")
    blocker.free()
    await frames(2)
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
    # Gesture ownership production path: stationary taps select; drags/cancel cannot.
    var taps: Array=[]
    camp.hud.touch.world_tapped.connect(func(p: Vector2) -> void:taps.append(p))
    touch(80,Vector2(580,245),true)
    drag(80,Vector2(620,245))
    touch(80,Vector2(620,245),false)
    check(taps.is_empty(),"camera drag not tap")
    touch(81,Vector2(140,300),true)
    drag(81,Vector2(180,300))
    touch(81,Vector2(180,300),false)
    check(taps.is_empty(),"joystick drag release not tap")
    touch(82,Vector2(580,245),true)
    touch(82,Vector2(580,245),false,true)
    check(taps.is_empty(),"canceled touch not tap")
    var tap_count:=taps.size()
    touch(83,Vector2(420,165),true)
    touch(83,Vector2(420,165),false)
    check(taps.size()==tap_count+1,"unclaimed upper-left world tap selects without joystick ownership")
    for size: Vector2i in [Vector2i(956,440),Vector2i(812,375)]:
        root.size=size
        root.content_scale_size=size
        await frames()
        camp.hud.touch._resize()
        camp.hud._layout()
        interaction._process(.3)
        print("LAYOUT ",size," ",interaction.panel.position," ",interaction.panel.size," safe ",camp.hud.touch.safe)
        check(interaction.panel.position.x>=0 and interaction.panel.position.x+interaction.panel.size.x<=size.x,"inspection fits landscape "+str(size))
    root.content_scale_size=Vector2i(1280,720)
    await frames(2)
    var css_safe:=interaction.layout_surface(Vector2(812,375))
    check(interaction._ui.size==Vector2(812,375) and interaction._ui.scale.x>1,"CSS-size controls scale independently of stretched Godot canvas")
    check(css_safe.end.x<=812 and css_safe.end.y<=375,"CSS safe area conversion")
    # Real adapter path: identical searchable fixtures regardless of occupancy.
    for hiding: String in ["empty-hollow","occupied-hollow","concealed-bundle"]:
        var node:=Node3D.new()
        var visual:=MeshInstance3D.new()
        visual.mesh=BoxMesh.new()
        node.add_child(visual)
        camp.add_child(node)
        node.global_position=camp.player.global_position+Vector3(0,0,1)
        var metadata: Dictionary={"name":"Tree hollow","category":"hiding","actions":[{"operation":"search","target":hiding,"label":"Search hollow"}],"guard":func(_owner: String,_id: String,_op: String)->String:return ""}
        if hiding=="concealed-bundle":
            metadata={"name":"Test bundle","category":"secret","policy":IslandInteractionRegistry.Policy.CONCEALED}
            node.hide()
        interaction.register_physical(hiding,node,metadata)
    interaction._process(.3)
    check(not interaction.registry.nearby(player,camp.player.global_position,8,true).has("concealed-bundle"),"scene secret absent from physical pick candidates")
    check(not interaction._visible.has("concealed-bundle") and interaction._focus!="concealed-bundle","scene secret absent from labels/highlight/focus")
    check(not interaction.locate("concealed-bundle"),"scene secret locator denied")
    check(interaction.options("empty-hollow")[0].label==interaction.options("occupied-hollow")[0].label,"scene paired search prompts identical")
    check(interaction.registry.describe(player,"empty-hollow").name==interaction.registry.describe(player,"occupied-hollow").name,"scene paired identification identical")
    check(interaction.supply_locations().all(func(row: Dictionary)->bool:return row.id!="concealed-bundle"),"scene supply projection excludes secrets")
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
