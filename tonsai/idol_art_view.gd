class_name IdolArtView
extends Control
## Optional owner-private presentation adapter. Never discovers or owns items.
## The runtime catalog and artwork are staged outside public source control.
signal dismissed
var camp: TonsaiCamp
var catalog: Dictionary={}
var panel: PanelContainer
var view: SubViewport
var world: Node3D
var camera: Camera3D
var caption: Label
var viewport_box: SubViewportContainer
var text_scroll: ScrollContainer
var _model: Node3D
var _item := ""
var detail_button: Button
var _primary_key := ""
var _detail_active := false

static func available() -> bool:
    return bool(ProjectSettings.get_setting("private_idol_art/enabled",false)) and FileAccess.file_exists("res://private_idol_art/catalog.json")

func _ready() -> void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    catalog=JSON.parse_string(FileAccess.get_file_as_string("res://private_idol_art/catalog.json"))
    theme=camp.hud.theme
    panel=PanelContainer.new();add_child(panel)
    var column:=VBoxContainer.new();panel.add_child(column)
    caption=camp.hud._label("",16)
    caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    text_scroll=SurvivorMenuScroll.new()
    text_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    text_scroll.add_child(caption);column.add_child(text_scroll)
    viewport_box=SubViewportContainer.new()
    viewport_box.stretch=true;column.add_child(viewport_box)
    view=SubViewport.new();view.own_world_3d=true;view.transparent_bg=false
    view.render_target_update_mode=SubViewport.UPDATE_DISABLED
    viewport_box.add_child(view)
    world=Node3D.new();view.add_child(world)
    var environment:=WorldEnvironment.new();var settings:=Environment.new()
    settings.background_mode=Environment.BG_COLOR;settings.background_color=Color("292824")
    settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    settings.ambient_light_color=Color("d9decf");settings.ambient_light_energy=.65
    environment.environment=settings;world.add_child(environment)
    var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-35,-30,0);key.light_energy=1.7;world.add_child(key)
    var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-15,145,0);fill.light_energy=.45;world.add_child(fill)
    camera=Camera3D.new();camera.fov=38;world.add_child(camera)
    var buttons:=HBoxContainer.new();column.add_child(buttons)
    detail_button=IslandActionPanel.button("View cord",_toggle_detail)
    detail_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;buttons.add_child(detail_button)
    var dismiss:=IslandActionPanel.button("Back",func() -> void:close();dismissed.emit())
    dismiss.size_flags_horizontal=Control.SIZE_EXPAND_FILL;buttons.add_child(dismiss)
    get_viewport().size_changed.connect(layout)
    camp.local_host.physical_idols.changed.connect(_ownership_changed)
    close()

func _ownership_changed() -> void:
    if _item.is_empty():return
    var owner:=camp.local_host._simulation.contestant_for(camp.local_host._principal)
    if _item not in camp.local_host.physical_idols.inventory(owner):close()

func close() -> void:
    _item=""
    if detail_button!=null:detail_button.hide()
    panel.hide()
    view.render_target_update_mode=SubViewport.UPDATE_DISABLED
    if is_instance_valid(_model):_model.queue_free();_model=null

func layout(surface := Vector2.ZERO) -> void:
    var css:=get_viewport().get_visible_rect().size
    if OS.has_feature("web"):
        var window:=JavaScriptBridge.get_interface("window")
        css=Vector2(float(window.innerWidth),float(window.innerHeight))
    if surface!=Vector2.ZERO:css=surface
    scale=get_viewport().get_visible_rect().size/css
    size=css
    var safe:=Rect2(camp.hud.touch.safe.position/scale,camp.hud.touch.safe.size/scale).intersection(Rect2(Vector2.ZERO,css)).grow(-16)
    var target:=Vector2(minf(320,safe.size.x),minf(330,safe.size.y))
    text_scroll.custom_minimum_size=Vector2(target.x-28,74)
    caption.custom_minimum_size=Vector2(target.x-40,0)
    viewport_box.custom_minimum_size=Vector2(target.x-28,maxf(100,target.y-170))
    panel.size=target
    panel.position=Vector2(safe.end.x-panel.size.x,safe.position.y)
    if panel.visible:view.render_target_update_mode=SubViewport.UPDATE_ONCE

func open_item(id: String, reading := false) -> bool:
    close()
    var authority:=camp.local_host.physical_idols
    var owner:=camp.local_host._simulation.contestant_for(camp.local_host._principal)
    if authority==null or id not in authority.inventory(owner):return false
    var kind: String=authority.state.items[id].kind
    if reading and not authority.knows(owner,id+":read"):return false
    var mappings: Dictionary=catalog.get("read_kinds",{}) if reading else catalog.get("kinds",{})
    var key: String=str(mappings.get(kind,"")) if reading else str(catalog.get("items",{}).get(id,mappings.get(kind,"")))
    if key.is_empty() or not catalog.get("assets",{}).has(key):return false
    if not _show_asset(key):return false
    _item=id
    _primary_key=key;_detail_active=false
    detail_button.visible=catalog.assets[key].has("detail")
    detail_button.text="View cord"
    caption.text=authority.note_text(id) if reading else authority.appearance(id)
    return true

func _show_asset(key: String) -> bool:
    close()
    _model=IdolArtAssets.instantiate(catalog,key)
    if _model==null:return false
    world.add_child(_model)
    var bounds:=GatheringVisual.mesh_bounds(_model,Transform3D.IDENTITY)
    if bounds.size.length()<.001:close();return false
    # Frame the original metre-scale object by moving the camera, never rescale masters.
    var center:=bounds.get_center()
    var radius:=bounds.size.length()*.5
    camera.position=center+Vector3(0,.08,.996).normalized()*radius*3.2
    camera.look_at(center,Vector3.UP)
    camera.near=maxf(.001,radius*.05);camera.far=maxf(5,radius*20)
    panel.show();layout()
    view.render_target_update_mode=SubViewport.UPDATE_ONCE
    return true

func _toggle_detail() -> void:
    var id:=_item
    if id.is_empty():return
    var owner:=camp.local_host._simulation.contestant_for(camp.local_host._principal)
    if id not in camp.local_host.physical_idols.inventory(owner):close();return
    var detail:=not _detail_active
    var key: String=str(catalog.assets[_primary_key].detail) if detail else _primary_key
    if not _show_asset(key):return
    _item=id;_detail_active=detail
    caption.text="Jute cord presentation" if detail else camp.local_host.physical_idols.appearance(id)
    detail_button.show();detail_button.text="View idol" if detail else "View cord"

static func apply_accent(node: Node, tint: Color) -> int:
    var changed:=0
    if node is MeshInstance3D and node.mesh!=null:
        for surface in node.mesh.get_surface_count():
            var source: Material=node.mesh.surface_get_material(surface)
            if source is BaseMaterial3D and "Tribe Accent" in source.resource_name:
                var local:=source.duplicate() as BaseMaterial3D
                local.albedo_color=tint
                node.set_surface_override_material(surface,local);changed+=1
    for child in node.get_children():changed+=apply_accent(child,tint)
    return changed
