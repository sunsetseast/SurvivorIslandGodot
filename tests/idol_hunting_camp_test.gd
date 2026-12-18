extends SceneTree
var failures:=0
var checks:=0
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize() -> void:call_deferred("run")
func run() -> void:
    var cast:=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast);sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id);host.enable_island_conversations()
    host.physical_idols=PhysicalIdols.new(host,IdolPlacement.create(42,{"exposed":2,"partial":2,"cavity":2,"buried":2,"covered":2}))
    var camp: TonsaiCamp=load("res://tonsai/camp.tscn").instantiate();camp.session=host;root.add_child(camp)
    for i in 30:await physics_frame
    var hunting: TonsaiIdolHunting
    for node in camp.get_children():
        if node is TonsaiIdolHunting:hunting=node
    check(hunting!=null and not hunting.assisted and not hunting._assist_list.visible,"unassisted exploration by default")
    var owner:=sim.contestant_for(sim.player_id)
    var idol:=host.physical_idols
    var original_pose:=camp.player.global_position
    hunting.visit("storm-stump")
    check(camp.player.global_position==original_pose,"disabled diagnostic visit does nothing")
    hunting._assist_toggle.pressed.emit()
    check(hunting.assisted and hunting._assist_list.visible,"assistance explicitly enabled through existing menu callback")
    hunting.visit("storm-stump")
    for i in 4:await physics_frame
    check(idol.reason(owner,"storm-stump","examine_cavity").is_empty(),"diagnostic visit uses physically reachable approach")
    check(not idol.knows(owner,"storm-stump") and idol.inventory(owner).is_empty(),"diagnostic visit does not discover or retrieve")
    check(not idol.act(owner,"storm-stump-package","retrieve").ok,"assistance never bypasses physical examination")
    hunting._assist_toggle.pressed.emit()
    check(not hunting.assisted and not hunting._assist_list.visible,"assistance dismisses without persistent indicators")
    camp.player.global_position=original_pose;camp.player.velocity=Vector3.ZERO
    for i in 4:await physics_frame
    var registry:=camp.interaction.registry
    var map:=camp.navigation.get_navigation_map()
    var origin:=camp.player.global_position
    var approaches: Dictionary={}
    for id: String in hunting.nodes:
        var node: Node3D=hunting.nodes[id]
        var mode: String=idol.state.anchors[id].mode
        if mode in IdolPlacement.HIDDEN:
            check(not registry._entries[id].ambient and registry._entries[id].actions.size()==1,"generic single pre-discovery action/no ambient label "+id)
            check(node.get_node_or_null("Contents")==null,"no concealed contents geometry before examination "+id)
            check(not camp.interaction.locate(id),"no hidden locator "+id)
        else:check(not registry.eligible(owner,id) and registry.eligible(owner,id,true),"deliberate unfamiliar object selection "+id)
        var actor: String=camp.inhabitants[0].contestant if id in ["fallen-tree","roof-stone","tamarind-earth"] else owner
        var body: CharacterBody3D=camp.inhabitants[0] if actor!=owner else camp.player
        if actor!=owner:camp.inhabitants[0].delay=10000;camp.inhabitants[0].set_physics_process(false)
        var operation: String={"cavity":"examine_cavity","buried":"dig","covered":"uncover"}.get(mode,"examine_item")
        var target:=id if mode in IdolPlacement.HIDDEN else hunting.item_at(id)
        var found:=false
        for k in range(2,18):
            var angle:=TAU*k/16
            var at: Vector3=camp.gathering.ground([node.position.x+sin(angle)*.70,0,node.position.z+cos(angle)*.70])+Vector3.UP*.03
            var query:=PhysicsShapeQueryParameters3D.new();var capsule:=CapsuleShape3D.new();capsule.radius=.24;capsule.height=1.7
            query.shape=capsule;query.transform.origin=at+Vector3.UP*.88;query.collision_mask=1|4;query.exclude=[body.get_rid()]
            if not camp.get_world_3d().direct_space_state.intersect_shape(query).is_empty():continue
            body.global_position=at;body.velocity=Vector3.ZERO
            for j in 2:await physics_frame
            if not idol.reason(actor,target,operation).is_empty():continue
            var nearest:=NavigationServer3D.map_get_closest_point(map,at)
            var path:=NavigationServer3D.map_get_path(map,origin,nearest,true)
            if nearest.distance_to(at)>.4 or path.size()<2:continue
            found=true;approaches[id]=[at.x,at.y,at.z];break
        check(found,"clear navigable reachable/LOS approach "+id)
        if not found:continue
        if actor==owner:
            camp.player.yaw=0;camp.player.pitch=-.4;camp.player.sync_camera()
            for j in 8:await physics_frame
            camp.interaction._owner=owner
            var point:=camp.player.camera.unproject_position(node.global_position+Vector3.UP*(.60 if mode=="cavity" else .08))
            camp.interaction.clear_selection()
            # Shared repeated-tap disambiguation, including nearby camp resources.
            for tap in 16:
                camp.interaction.select_at(point)
                if registry.selected==id:break
            if registry.selected!=id:print("PICK_FAILURE ",id," visible=",camp.interaction.visible_object(id)," selected=",registry.selected," point=",point)
            check(registry.selected==id,"physical screen selection from reachable side approach "+id)
            if mode not in IdolPlacement.HIDDEN:
                check(camp.interaction.options(id)[0].reason.is_empty(),"unfamiliar examination UI uses authoritative reach "+id)
        camp.interaction.registry.selected=id
        check(idol.act(actor,target,operation).ok,"real physical operation "+id)
        if mode in IdolPlacement.HIDDEN:
            check((node.get_node_or_null("Contents")!=null)==(actor==owner),"contents shown only after personal examination "+id)
        var item:=hunting.item_at(id)
        check(idol.act(actor,item,"retrieve").ok,"real physical retrieval "+id)
        check(not idol.act(owner if actor!=owner else camp.inhabitants[0].contestant,item,"retrieve").ok,"exclusive scene retrieval "+id)
        if mode=="covered":check(node.get_node("Cover").position.x==(-node.get_node("Cover").mesh.get_aabb().get_center()*node.get_node("Cover").scale).x,"stone restored without search trace "+id)
    # Empty and occupied sites are authored by method, with equivalent generic actions.
    for id: String in IdolPlacement.locations():
        check(registry._entries.has(id) if idol.state.anchors[id].mode in IdolPlacement.HIDDEN else true,"empty natural opportunity remains "+id)
    for row: Dictionary in camp.interaction.supply_locations():check(not hunting.nodes.has(row.id),"no supply projection leak")
    check(not host.view("tonsai").has("physical_idols"),"Play omits hidden authority")
    print("H2_APPROACHES ",JSON.stringify(approaches))
    camp.queue_free();await process_frame;host.close_island_conversations();DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("Idol hunting camp: ",checks," checks; ",failures," failures")
    quit(1 if failures else 0)
