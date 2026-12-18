class_name TonsaiIdolFixture
extends Node3D
## Explicit diagnostic scene adapter; never enabled for an existing season.
var camp: TonsaiCamp
var authority: PhysicalIdols
var nodes: Dictionary={}
var panel: IslandActionPanel
var list: VBoxContainer
var message: Label
var art: IdolArtView
var _art_catalog: Dictionary={}
var _ui: Control
var possessions_button: Button
var testing_button: Button
var testing: IslandActionPanel
var testing_status: Label
var _save_row: HBoxContainer
var _selected_item := ""
var _giving := false
var _notice := ""


func _ready() -> void:
    authority=camp.local_host.physical_idols
    authority.contact=evidence
    authority.changed.connect(refresh)
    if IdolArtView.available():_art_catalog=JSON.parse_string(FileAccess.get_file_as_string("res://private_idol_art/catalog.json"))
    _build_locations()
    _ui=Control.new();_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _ui.theme=camp.hud.theme;camp.hud.add_child(_ui)
    panel=IslandActionPanel.new("Belongings");_ui.add_child(panel);list=panel.body;panel.hide()
    panel.back_requested.connect(func() -> void:
        if _giving:_giving=false
        else:_selected_item=""
        _notice="";_render_possessions();_layout())
    possessions_button=IslandActionPanel.button("Belongings",open_possessions)
    possessions_button.custom_minimum_size.x=118;_ui.add_child(possessions_button)
    testing_button=IslandActionPanel.button("Testing",open_testing)
    testing_button.custom_minimum_size.x=88;_ui.add_child(testing_button)
    testing=IslandActionPanel.new("Testing menu");_ui.add_child(testing);testing.hide()
    _install_assistance()
    # Existing preference callbacks and controls; no second settings authority.
    camp.hud.fixture_diagnostics=true
    for control: Button in [camp.hud.sensitivity_button,camp.hud.reset_button,camp.hud.quality_button,camp.hud.controller_button,camp.hud.steering_button,camp.hud.diagnostics_button,camp.hud.trace_button]:
        control.reparent(testing.body);control.custom_minimum_size=Vector2(0,44)
    testing_status=camp.hud._label("Diagnostic fixture · season rules unset",13)
    testing_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;testing.body.add_child(testing_status)
    if IdolArtView.available():
        art=IdolArtView.new();art.camp=camp;camp.hud.add_child(art)
        art.dismissed.connect(open_possessions)
        art.panel.visibility_changed.connect(_inspection_changed)
    camp.interaction.target_selected.connect(func(_id: String) -> void:
        panel.hide();testing.hide()
        if art!=null:art.close())
    camp.get_viewport().size_changed.connect(_layout)
    _layout();refresh()

func _process(_delta: float) -> void:
    var blocked:=camp.player.locked or camp.hud._conversation_docked() or camp.hud.dialog.visible
    var viewing:=art!=null and art.panel.visible
    possessions_button.visible=not blocked and not viewing
    testing_button.visible=not blocked and not viewing
    if blocked:
        panel.hide();testing.hide()
        if art!=null:art.close()

func _inspection_changed() -> void:
    if not is_inside_tree() or not camp.hud.is_inside_tree():return
    var viewing:=art!=null and art.panel.visible
    camp.hud.inspection_open=viewing
    var blocked:=camp.player.locked or camp.hud._conversation_docked() or camp.hud.dialog.visible
    possessions_button.visible=not blocked and not viewing
    testing_button.visible=not blocked and not viewing
    camp.hud.refresh()

func _layout() -> void:
    var safe:=IslandActionPanel.surface(_ui,camp.hud.touch.safe)
    testing_button.position=Vector2(safe.end.x-88,safe.position.y)
    possessions_button.position=testing_button.position-Vector2(126,0)
    if panel.visible:panel.layout_in(safe)
    if testing.visible:testing.layout_in(safe)

func open_possessions() -> void:
    testing.hide();camp.interaction.clear_selection()
    if art!=null:art.close()
    _render_possessions();panel.show();_layout()

func open_testing() -> void:
    panel.hide();camp.interaction.clear_selection()
    if art!=null:art.close()
    testing.scroll.scroll_vertical=0;testing.show();_layout()

func add_testing_action(label: String, action: Callable, pinned := false) -> void:
    var button:=IslandActionPanel.button(label,action)
    if not pinned:
        testing.body.add_child(button);return
    if _save_row==null:
        testing_status.reparent(testing.footer)
        _save_row=HBoxContainer.new();testing.footer.add_child(_save_row)
        testing.footer.show()
    button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    _save_row.add_child(button)

func go_to_discovery() -> void:
    camp.gathering.release_press();camp.hud.touch.cancel()
    camp.interaction.clear_selection();testing.hide();panel.hide()
    camp.player.global_position=camp.gathering.ground([-1.5,0,-42.5])+Vector3.UP*.05
    camp.player.velocity=Vector3.ZERO
    camp.player.yaw=0;camp.player.pitch=-.25
    camp.player.set_heading(PI);camp.player.sync_camera();camp.player.reset_camera()

func _render_possessions() -> void:
    panel.clear_body()
    var owner:=camp.local_host._simulation.contestant_for(camp.local_host._principal)
    var items:=authority.inventory(owner)
    possessions_button.text="Belongings"+(" · %d" % items.size() if not items.is_empty() else "")
    if _selected_item not in items:_selected_item=""
    panel.heading.text="Belongings"
    panel.back_button.visible=not _selected_item.is_empty()
    if not _notice.is_empty():
        var notice:=camp.hud._label(_notice,14)
        notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;list.add_child(notice)
    if _selected_item.is_empty():
        if items.is_empty():
            var empty:=camp.hud._label("You are carrying no private items.",14)
            empty.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;list.add_child(empty)
        for id: String in items:
            list.add_child(IslandActionPanel.button(_item_name(id),func() -> void:
                _selected_item=id;_giving=false;_notice="";_render_possessions();_layout()))
        return
    var id:=_selected_item
    panel.heading.text=_item_name(id)
    if _giving:
        var found:=false
        for npc: TonsaiNpc in camp.inhabitants:
            if npc.global_position.distance_to(camp.player.global_position)>PhysicalIdols.REACH:continue
            found=true
            var recipient:=npc.contestant
            list.add_child(IslandActionPanel.button("Give to "+npc.display_name,func() -> void:
                var result:=authority.act(owner,id,"transfer",recipient)
                _notice="" if result.ok else str(result.reason)
                _giving=false;_render_possessions();_layout()))
        if not found:
            var hint:=camp.hud._label("Approach a contestant, then choose Give again.",14)
            hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;list.add_child(hint)
        return
    list.add_child(IslandActionPanel.button("Examine",func() -> void:_owned_action(id,"examine_owned")))
    var kind: String=authority.state.items[id].kind
    if kind=="package":list.add_child(IslandActionPanel.button("Open package",func() -> void:
        var result:=authority.act(owner,id,"open")
        _notice="" if result.ok else str(result.reason)
        if result.ok:_selected_item=""
        _render_possessions();_layout()))
    if kind in ["note","clue"]:list.add_child(IslandActionPanel.button("Read note" if kind=="note" else "Read clue",func() -> void:_owned_action(id,"read")))
    list.add_child(IslandActionPanel.button("Give…",func() -> void:_giving=true;_render_possessions();_layout()))

func _owned_action(id: String, operation: String) -> void:
    var owner:=camp.local_host._simulation.contestant_for(camp.local_host._principal)
    _notice=""
    var result:=authority.act(owner,id,operation)
    if not result.ok:
        _notice=str(result.reason);_render_possessions();_layout();return
    if art!=null and art.open_item(id,operation=="read"):
        panel.hide();return
    _notice=authority.note_text(id) if operation=="read" else authority.appearance(id)
    _render_possessions();_layout()

func _item_name(id: String) -> String:
    return {"package":"Wrapped package","idol":"Carved stone object","note":"Rules note","wrapping":"Wrapping and twine","clue":"Written clue"}[authority.state.items[id].kind]

func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, collision: bool) -> void:
    var mesh:=MeshInstance3D.new()
    var shape:=BoxMesh.new();shape.size=size;mesh.mesh=shape
    var material:=StandardMaterial3D.new();material.albedo_color=color;material.roughness=1
    mesh.material_override=material;mesh.position=at;parent.add_child(mesh)
    if collision:
        var body:=StaticBody3D.new();body.collision_layer=4;body.collision_mask=0
        var part:=CollisionShape3D.new();var solid:=BoxShape3D.new();solid.size=size;part.shape=solid
        body.position=at;body.add_child(part);parent.add_child(body)

func evidence(actor: String, target: String, operation: String, recipient: String) -> Dictionary:
    var body:=camp.gathering.actor(actor)
    if body==null:return {}
    var point:=body.global_position
    var height:=.2
    if operation=="transfer":
        var other:=camp.gathering.actor(recipient)
        if other==null:return {}
        point=other.global_position
    elif operation in ["retrieve","examine_item","examine_cavity"]:
        var key:=target if nodes.has(target) else str(authority.state.items.get(target,{}).get("anchor",""))
        if not nodes.has(key):return {}
        point=nodes[key].global_position
        if authority.state.anchors[key].mode=="cavity":height=.67
    var query:=PhysicsRayQueryParameters3D.create(body.global_position+Vector3.UP*.6,point+Vector3.UP*height,1|4)
    query.exclude=[body.get_rid()]
    var hit:=camp.get_world_3d().direct_space_state.intersect_ray(query)
    return {"safe":camp.gathering.safe(body),"visible":hit.is_empty(),"distance":body.global_position.distance_to(point),"lit_fire":false}

func refresh() -> void:
    var owner:=camp.local_host._simulation.contestant_for(camp.local_host._principal)
    for id: String in nodes:
        var node: Node3D=nodes[id]
        var anchor: Dictionary=authority.state.anchors[id]
        var item:=""
        for candidate: String in authority.state.items:
            if authority.state.items[candidate].anchor==id:item=candidate
        if anchor.mode=="cavity":
            var actions: Array=[{"operation":"examine_cavity","target":id,"label":"Examine cavity"}]
            if authority.knows(owner,id) and not item.is_empty():actions.append({"operation":"retrieve","target":id,"label":"Retrieve wrapped object"})
            camp.interaction.register_physical(id,node,{"name":"Hollow stump","category":"natural_cavity","anchor_offset":Vector3(0,.66,0),"actions":actions,"guard":guard,"execute":perform})
            # Actual contents appear only through examination, never a hidden locator.
            var contents:=node.get_node_or_null("Contents")
            if contents!=null:contents.queue_free();node.remove_child(contents)
            if authority.knows(owner,id) and not item.is_empty():
                var prop:=Node3D.new();prop.name="Contents";node.add_child(prop)
                if not _place_art("package",prop,.49):
                    box(prop,Vector3(0,.15,0),Vector3(.22,.17,.22),Color("a08a63"),false)
        else:
            node.visible=not item.is_empty()
            if item.is_empty():
                camp.interaction.registry.unregister(id)
                continue
            camp.interaction.register_physical(id,node,{"name":"Wrapped object" if authority.state.items[item].kind=="package" else "Written clue","category":"private_item","anchor_offset":Vector3.UP*.06 if not _art_catalog.is_empty() else Vector3.UP*.45,"policy":IslandInteractionRegistry.Policy.UNFAMILIAR,"examine":examine,"examine_guard":examine_reason,"actions":[{"operation":"retrieve","target":id,"label":"Retrieve"}],"guard":guard,"execute":perform})
            if authority.knows(owner,item+":examined"):camp.interaction.registry.discover(owner,id,true)
    _render_possessions()
    if panel.visible:_layout()

func item_at(id: String) -> String:
    for item: String in authority.state.items:
        if authority.state.items[item].anchor==id:return item
    return ""

func guard(actor: String, id: String, operation: String) -> String:
    return authority.reason(actor,id if operation=="examine_cavity" else item_at(id),operation)

func perform(actor: String, id: String, operation: String) -> void:
    authority.act(actor,id if operation=="examine_cavity" else item_at(id),operation)

func examine(actor: String, id: String) -> bool:
    return authority.act(actor,item_at(id),"examine_item").ok

func _place_art(kind: String, parent: Node3D, height: float) -> bool:
    var key:=str(_art_catalog.get("world",{}).get(kind,""))
    if key.is_empty():return false
    var model:=IdolArtAssets.instantiate(_art_catalog,key)
    if model==null:return false
    var bounds:=GatheringVisual.mesh_bounds(model,Transform3D.IDENTITY)
    model.position+=Vector3(-bounds.get_center().x,height-bounds.position.y,-bounds.get_center().z)
    parent.add_child(model)
    return true

func _build_locations() -> void:
    # Fixture coordinates are fixed and grounded on the existing Tonsai terrain.
    for id: String in authority.state.anchors:
        var anchor: Dictionary=authority.state.anchors[id]
        var node:=Node3D.new()
        add_child(node)
        node.position=camp.gathering.ground(anchor.position)
        nodes[id]=node
        if anchor.mode=="cavity":
            DiscoveryCavity.build(node,camp)
        else:
            if not _place_art("clue" if id=="clue-site" else "package",node,.02):
                box(node,Vector3(0,.1,0),Vector3(.24,.18,.2),Color("a08a63"),false)
        if anchor.mode=="partial":
            var root:=Node3D.new();root.name="PartialCover";add_child(root)
            root.position=node.position+Vector3(.10,0,-.35)
            DiscoveryCavity.build(root,camp,false)

func _install_assistance() -> void:
    add_testing_action("Go to discovery area",go_to_discovery)

func examine_reason(actor: String, id: String) -> String:
    return authority.reason(actor,item_at(id),"examine_item")
