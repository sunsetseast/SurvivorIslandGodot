class_name TonsaiIdolHunting
extends TonsaiIdolFixture
## Environmental adapter on the same authority, registry, UI and physical contact.
var assisted := false
var _assist_list: VBoxContainer
var _assist_toggle: Button
var _access_poll := 0.0

func _build_locations() -> void:
    for id: String in authority.state.anchors:
        var row: Dictionary=authority.state.anchors[id]
        var node:=Node3D.new();node.name=id;add_child(node)
        node.position=camp.gathering.ground(row.position);nodes[id]=node
        match str(row.mode):
            "cavity":DiscoveryCavity.build(node,camp)
            "buried":_earth(node)
            "covered":
                var cover:=MeshInstance3D.new();cover.name="Cover"
                cover.mesh=camp.kit.library["limestone-far"]
                var stone:=ShaderMaterial.new();stone.shader=TonsaiEnvironmentKit.ROCK
                stone.set_shader_parameter("limestone",load(TonsaiSiteData.DIR+"rock_06_diff_1k.jpg"))
                cover.material_override=stone
                var bounds:=cover.mesh.get_aabb();cover.scale=Vector3(.65,.24,.55)/bounds.size
                cover.position=-bounds.get_center()*cover.scale+Vector3(0,.15,0)
                node.add_child(cover)
        if row.mode=="partial":
            var root:=Node3D.new();root.name="RootScreen";node.add_child(root)
            root.position=Vector3(.10,0,-.24);DiscoveryCavity.build(root,camp,false)
            # Picking bounds remain the package, not surrounding vegetation.
            root.reparent(self,true)

func _install_assistance() -> void:
    _assist_toggle=IslandActionPanel.button("Enable assisted diagnostics",func() -> void:
        assisted=not assisted;_assist_list.visible=assisted
        _assist_toggle.text="Disable assisted diagnostics" if assisted else "Enable assisted diagnostics"
        _layout())
    testing.body.add_child(_assist_toggle)
    _assist_list=VBoxContainer.new();testing.body.add_child(_assist_list);_assist_list.hide()
    for id: String in authority.state.anchors:
        var row: Dictionary=authority.state.anchors[id]
        var label:=str(row.landmark)+" · "+str(row.mode)
        if row.mode in IdolPlacement.HIDDEN:label+=" · "+("occupied" if id in authority.state.placement.selected else "empty")
        _assist_list.add_child(IslandActionPanel.button(label,func() -> void:visit(id)))

func visit(id: String) -> void:
    if not assisted:return
    authority.release_access(_owner())
    camp.gathering.release_press();camp.hud.touch.cancel();camp.interaction.clear_selection()
    testing.hide();panel.hide()
    var at: Vector3=nodes[id].global_position
    camp.player.global_position=camp.gathering.ground([at.x+.4949747,0,at.z+.4949747])+Vector3.UP*.03
    camp.player.velocity=Vector3.ZERO;camp.player.yaw=0;camp.player.pitch=-.55
    camp.player.set_heading(PI);camp.player.sync_camera()

func _owner() -> String:
    return camp.local_host._simulation.contestant_for(camp.local_host._principal)

func _process(delta: float) -> void:
    super._process(delta)
    # One active local access lease, no global location/visibility scan.
    _access_poll+=delta
    if _access_poll<.25:return
    _access_poll=0
    for actor: String in authority.access.keys():
        var id: String=authority.access[actor]
        var body:=camp.gathering.actor(actor)
        if body==null or body.global_position.distance_to(nodes[id].global_position)>PhysicalIdols.REACH or (actor==_owner() and camp.interaction.registry.selected!=id):authority.release_access(actor)

func evidence(actor: String, target: String, operation: String, recipient: String) -> Dictionary:
    if operation not in ["retrieve","examine_item","examine_cavity","dig","uncover"]:return super.evidence(actor,target,operation,recipient)
    var body:=camp.gathering.actor(actor)
    var key:=target if nodes.has(target) else str(authority.state.items.get(target,{}).get("anchor",""))
    if body==null or not nodes.has(key):return {}
    var point: Vector3=nodes[key].global_position
    var height:=.67 if authority.state.anchors[key].mode=="cavity" else .35
    var ray:=PhysicsRayQueryParameters3D.create(body.global_position+Vector3.UP*.65,point+Vector3.UP*height,1|4)
    ray.exclude=[body.get_rid()]
    return {"safe":camp.gathering.safe(body),"visible":camp.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"distance":body.global_position.distance_to(point),"lit_fire":false}

func refresh() -> void:
    var owner:=_owner()
    for id: String in nodes:
        var node: Node3D=nodes[id]
        var row: Dictionary=authority.state.anchors[id]
        var item:=item_at(id)
        if row.mode in IdolPlacement.HIDDEN:
            var operation: String={"cavity":"examine_cavity","buried":"dig","covered":"uncover"}[row.mode]
            var opened: bool=authority.knows(owner,id) if row.mode=="cavity" else authority.access.get(owner,"")==id
            var actions: Array=[{"operation":operation,"target":id,"label":{"cavity":"Examine cavity","buried":"Dig loose earth","covered":"Lift loose stone"}[row.mode]}]
            if opened and not item.is_empty():actions.append({"operation":"retrieve","target":id,"label":"Retrieve wrapped object"})
            if row.mode=="covered":
                var cover: MeshInstance3D=node.get_node("Cover")
                cover.position.x=(-cover.mesh.get_aabb().get_center()*cover.scale).x+(.6 if opened else 0.0)
            camp.interaction.register_physical(id,node,{"name":{"cavity":"Broken stump","buried":"Loose earth","covered":"Loose stone"}[row.mode],"category":"natural_hiding","ambient":false,"anchor_offset":Vector3.UP*(.66 if row.mode=="cavity" else .12),"actions":actions,"guard":guard,"execute":perform})
            if opened and not item.is_empty():_contents(node,"package",.49 if row.mode=="cavity" else .025)
            else:_clear_contents(node)
        else:
            node.visible=not item.is_empty()
            if item.is_empty():_clear_contents(node);camp.interaction.registry.unregister(id);continue
            var kind: String=authority.state.items[item].kind
            _contents(node,"clue" if kind=="clue" else "package",.025)
            camp.interaction.register_physical(id,node,{"name":"Written clue" if kind=="clue" else "Wrapped object","category":"private_item","policy":IslandInteractionRegistry.Policy.UNFAMILIAR,"anchor_offset":Vector3.UP*.08,"examine":examine,"examine_guard":examine_reason,"actions":[{"operation":"retrieve","target":id,"label":"Retrieve"}],"guard":guard,"execute":perform})
            if authority.knows(owner,item+":examined"):camp.interaction.registry.discover(owner,id,true)
    _render_possessions()
    if panel.visible:_layout()

func _contents(node: Node3D, kind: String, height: float) -> void:
    if node.has_node("Contents"):return
    var prop:=Node3D.new();prop.name="Contents";node.add_child(prop)
    if not _place_art(kind,prop,height):box(prop,Vector3(0,height+.085,0),Vector3(.17,.17,.16),Color("a08a63"),false)

func guard(actor: String, id: String, operation: String) -> String:
    return authority.reason(actor,id if operation in ["examine_cavity","dig","uncover"] else item_at(id),operation)

func perform(actor: String, id: String, operation: String) -> void:
    authority.act(actor,id if operation in ["examine_cavity","dig","uncover"] else item_at(id),operation)

func _clear_contents(node: Node3D) -> void:
    var contents:=node.get_node_or_null("Contents")
    if contents!=null:node.remove_child(contents);contents.queue_free()

func _earth(node: Node3D) -> void:
    # A permanent irregular bare patch follows the existing slope, with no rim,
    # hole or previous-search trace. No terrain/master or navmesh is modified.
    var radii: Array[float]=[.34,.28,.36,.30,.25,.33,.29,.35,.27,.31,.24,.32]
    var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var origin:=node.position
    for i in radii.size():
        for index: int in [-1,i,(i+1)%radii.size()]:
            var offset:=Vector2.ZERO if index<0 else Vector2(sin(TAU*index/radii.size()),cos(TAU*index/radii.size()))*radii[index]
            var y:=camp.site.height(origin.x+offset.x,origin.z+offset.y)-origin.y+.009
            tool.set_color(Color("74583a") if index<0 else Color("77694b"))
            tool.add_vertex(Vector3(offset.x,y,offset.y))
    tool.generate_normals()
    var soil:=MeshInstance3D.new();soil.name="Earth";soil.mesh=tool.commit()
    var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=1
    soil.material_override=mat;soil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.add_child(soil)
