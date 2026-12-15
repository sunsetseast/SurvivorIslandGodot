extends SceneTree
var failures:=0
var checks:=0
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize() -> void:call_deferred("run")
func run() -> void:
    if not IdolArtView.available():printerr("Private visual test requires authorized staged artwork");quit(1);return
    var cast:=SurvivorContestantCatalog.new("res://diagnostics/idol_cast.json")
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast);sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id);host.enable_island_conversations()
    host.physical_idols=PhysicalIdols.new(host,PhysicalIdols.fixture())
    var camp: TonsaiCamp=load("res://tonsai/camp.tscn").instantiate();camp.session=host;root.add_child(camp)
    for i in 20:await physics_frame
    var fixture: TonsaiIdolFixture
    for child in camp.get_children():
        if child is TonsaiIdolFixture:fixture=child
    var art:=fixture.art
    check(art!=null,"private art view explicitly installed")
    var owner:=sim.contestant_for(sim.player_id)
    check(not art.open_item("cache-0-idol"),"sealed component cannot expose artwork")
    check(not art.open_item("cache-0-package"),"missing closed-cache original retains fallback")
    var point: Vector3=fixture.nodes["cache-0"].global_position
    camp.player.global_position=point+Vector3(0,.02,.3)
    for i in 3:await physics_frame
    check(host.physical_idols.act(owner,"cache-0-package","retrieve").ok,"real physical retrieval")
    check(not art.open_item("cache-0-idol"),"retrieved opaque package still hides idol")
    check(host.physical_idols.act(owner,"cache-0-package","open").ok,"existing opening authority")
    check(art.open_item("cache-0-idol"),"owned revealed idol uses original mesh")
    check(art.view.render_target_update_mode==SubViewport.UPDATE_ONCE,"static inspection renders on demand")
    for key: String in art.catalog.assets:
        check(art._show_asset(key),"original model loads: "+key)
        var bounds:=GatheringVisual.mesh_bounds(art._model,Transform3D.IDENTITY)
        print("MODEL_BOUNDS ",key," ",bounds)
        check(bounds.size.y>.05 and bounds.size.y<.3,"authored handheld metre scale: "+key)
        var meshes:=art._model.find_children("*","MeshInstance3D",true,false)
        check(not meshes.is_empty(),"visible mesh: "+key)
        var source: MeshInstance3D=meshes[0]
        var original: Material=source.mesh.surface_get_material(0)
        check(original is BaseMaterial3D and original.albedo_texture!=null,"embedded stone atlas retained: "+key)
        check(IdolArtView.apply_accent(art._model,Color("#2677DF"))==1,"independent jewel override: "+key)
        check(source.mesh.surface_get_material(0)==original and source.get_surface_override_material(0)==null,"paint atlas untouched: "+key)
        for dims: Vector2i in [Vector2i(956,440),Vector2i(812,375)]:
            root.size=dims
            for i in 2:await process_frame
            art.layout(Vector2(dims))
            check(Rect2(Vector2.ZERO,Vector2(dims)).encloses(Rect2(art.panel.position,art.panel.size)),"inspection bounds "+key+str(dims))
    art.open_item("cache-0-idol")
    var npc: TonsaiNpc=camp.inhabitants[0];npc.delay=1000;npc.global_position=camp.player.global_position+Vector3(.2,0,0)
    for i in 3:await physics_frame
    check(host.physical_idols.act(owner,"cache-0-idol","transfer",npc.contestant).ok,"component transfers through existing authority")
    check(not art.panel.visible and not art.open_item("cache-0-idol"),"losing ownership closes private inspection")
    check(not art.open_item("cache-0-note",true),"unread note art cannot bypass reading")
    camp.queue_free();await process_frame;host.close_island_conversations()
    print("Private idol visual: ",checks," checks; ",failures," failures")
    quit(1 if failures else 0)
