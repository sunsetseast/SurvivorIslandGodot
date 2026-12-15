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
    check(not art.open_item("cache-0-package"),"unowned package cannot be inspected")
    var point: Vector3=fixture.nodes["cache-0"].global_position
    camp.player.global_position=point+Vector3(0,.02,.3)
    for i in 3:await physics_frame
    check(host.physical_idols.act(owner,"cache-0-package","retrieve").ok,"real physical retrieval")
    check(not art.open_item("cache-0-idol"),"retrieved opaque package still hides idol")
    check(art.open_item("cache-0-package"),"possessed closed package uses preferred original")
    var parcel_mesh: MeshInstance3D=art._model.find_children("*","MeshInstance3D",true,false)[0]
    check(parcel_mesh.mesh.get_surface_count()==2,"closed parcel has only burlap and twine surfaces")
    for index in parcel_mesh.mesh.get_surface_count():
        var material:=parcel_mesh.mesh.surface_get_material(index) as BaseMaterial3D
        check(material!=null and material.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and material.albedo_color.a==1,"closed package remains physically opaque")
        check(not "Tribe Accent" in material.resource_name,"closed package contains no jewel or tribe-color surface")
    check(fixture.nodes["cache-2"].find_children("*","MeshInstance3D",true,false).size()==fixture.nodes["empty"].find_children("*","MeshInstance3D",true,false).size(),"unexamined cavities have identical visible geometry")
    check(host.physical_idols.act(owner,"cache-0-package","open").ok,"existing opening authority")
    check(art.open_item("cache-0-idol"),"owned revealed idol uses original mesh")
    check(art.view.render_target_update_mode==SubViewport.UPDATE_ONCE,"static inspection renders on demand")
    for key: String in ["guardian","monkey","elephant","naga"]:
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
        check(source.mesh.surface_get_material(0)==original and source.get_surface_override_material(0) is ShaderMaterial,"source atlas intact with separate paint override: "+key)
        for dims: Vector2i in [Vector2i(956,440),Vector2i(812,375)]:
            root.size=dims
            for i in 2:await process_frame
            art.layout(Vector2(dims))
            check(Rect2(Vector2.ZERO,Vector2(dims)).encloses(Rect2(art.panel.position,art.panel.size)),"inspection bounds "+key+str(dims))
    check(art.open_item("cache-0-package")==false,"opened package no longer possessed")
    check(art.open_item("cache-0-wrapping"),"independent opened wrapping and liner artwork")
    check(not art.open_item("cache-0-note",true),"note read guard before rules presentation")
    check(host.physical_idols.act(owner,"cache-0-note","read").ok and art.open_item("cache-0-note",true),"actual note reading opens preferred paper")
    check(art.caption.text==host.physical_idols.note_text("cache-0-note"),"readable rules derive only from actual configuration")
    var note_mesh: MeshInstance3D=art._model.find_children("*","MeshInstance3D",true,false)[0]
    var paper:=note_mesh.get_surface_override_material(0) as ShaderMaterial
    check(paper!=null and is_equal_approx(float(paper.get_shader_parameter("heading_end")),.225),"illustrative printed rules masked at runtime without altering master")
    for key: String in ["closed_cache","note_tied","note_open","wrapping","guardian_cord","monkey_cord","elephant_cord","naga_cord"]:
        check(art._show_asset(key),"complete original presentation loads: "+key)
        var size:=GatheringVisual.mesh_bounds(art._model,Transform3D.IDENTITY).size
        print("PRESENTATION_BOUNDS ",key," ",size)
        check(size.length()>.01 and size.length()<1,"authored presentation scale: "+key)
    for key: String in ["guardian","monkey","elephant","naga"]:
        for hue: String in art.catalog.palettes:
            var a:=IdolArtAssets.instantiate(art.catalog,key)
            var b:=IdolArtAssets.instantiate(art.catalog,key)
            var pair: Dictionary=art.catalog.assets[key].palette.duplicate(true)
            pair.pigment=art.catalog.palettes[hue].pigment;pair.jewel=art.catalog.palettes[hue].jewel
            check(IdolArtAssets.apply_palette(a,pair)==2 and IdolArtAssets.apply_palette(b,pair)==2,"paint and jewel for "+key+"/"+hue)
            var ma: MeshInstance3D=a.find_children("*","MeshInstance3D",true,false)[0]
            var mb: MeshInstance3D=b.find_children("*","MeshInstance3D",true,false)[0]
            check(ma.mesh==mb.mesh and ma.get_surface_override_material(0)!=mb.get_surface_override_material(0),"palette instances share geometry and isolate material: "+key+"/"+hue)
            check(ma.get_surface_override_material(0).get_shader_parameter("pigment_atlas") is Texture2D,"authored paint coverage mask: "+key+"/"+hue)
            a.free();b.free()
    art.open_item("cache-0-idol")
    art._toggle_detail()
    check(art._detail_active and art._model.find_child("Pendant_Mount",true,false)!=null,"cord detail uses authored mount without equip operation")
    art._toggle_detail()
    check(not art._detail_active,"return to same owned idol presentation")
    var npc: TonsaiNpc=camp.inhabitants[0];npc.delay=1000;npc.global_position=camp.player.global_position+Vector3(.2,0,0)
    for i in 3:await physics_frame
    check(host.physical_idols.act(owner,"cache-0-idol","transfer",npc.contestant).ok,"component transfers through existing authority")
    check(not art.panel.visible and not art.open_item("cache-0-idol"),"losing ownership closes private inspection")
    check(art.open_item("cache-0-note",true),"idol transfer preserves independently possessed read note")
    camp.queue_free();await process_frame;host.close_island_conversations()
    print("Private idol visual: ",checks," checks; ",failures," failures")
    quit(1 if failures else 0)
