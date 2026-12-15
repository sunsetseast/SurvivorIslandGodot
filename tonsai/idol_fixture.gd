class_name TonsaiIdolFixture
extends Node3D
## Explicit diagnostic scene adapter; never enabled for an existing season.
var camp: TonsaiCamp
var authority: PhysicalIdols
var nodes: Dictionary={}
var panel: PanelContainer
var list: VBoxContainer
var message: Label
var art: IdolArtView
var _art_catalog: Dictionary={}

func _ready() -> void:
    authority=camp.local_host.physical_idols
    authority.contact=evidence
    authority.changed.connect(refresh)
    if IdolArtView.available():_art_catalog=JSON.parse_string(FileAccess.get_file_as_string("res://private_idol_art/catalog.json"))
    # Fixture coordinates are fixed and grounded on the existing Tonsai terrain.
    for id: String in authority.state.anchors:
        var anchor: Dictionary=authority.state.anchors[id]
        var node:=Node3D.new()
        add_child(node)
        node.position=camp.gathering.ground(anchor.position)
        nodes[id]=node
        if anchor.mode=="cavity":
            # Open-front hollow log: same geometry and interaction for empty/occupied.
            for offset: Vector3 in [Vector3(-.28,.25,0),Vector3(.28,.25,0),Vector3(0,.5,0),Vector3(0,.02,0)]:
                box(node,offset,Vector3(.16,.5,.65) if absf(offset.x)>.1 else Vector3(.55,.1,.65),Color("514334"),true)
        else:
            if not _place_art("clue" if id=="clue-site" else "package",node,.02):
                box(node,Vector3(0,.1,0),Vector3(.24,.18,.2),Color("a08a63"),false)
        if anchor.mode=="partial":box(node,Vector3(.05,.3,-.22),Vector3(.65,.6,.12),Color("66745a"),true)
    panel=PanelContainer.new()
    panel.position=Vector2(12,70)
    panel.custom_minimum_size=Vector2(260,0)
    camp.hud.add_child(panel)
    var scroll:=ScrollContainer.new()
    scroll.custom_minimum_size=Vector2(270,230)
    panel.add_child(scroll)
    list=VBoxContainer.new();scroll.add_child(list)
    if IdolArtView.available():
        art=IdolArtView.new();art.camp=camp;camp.hud.add_child(art)
    refresh()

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
    if operation=="transfer":
        var other:=camp.gathering.actor(recipient)
        if other==null:return {}
        point=other.global_position
    elif operation in ["retrieve","examine_item","examine_cavity"]:
        var key:=target if nodes.has(target) else str(authority.state.items.get(target,{}).get("anchor",""))
        if not nodes.has(key):return {}
        point=nodes[key].global_position
    var query:=PhysicsRayQueryParameters3D.create(body.global_position+Vector3.UP*.6,point+Vector3.UP*.2,1|4)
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
            camp.interaction.register_physical(id,node,{"name":"Hollow log","category":"natural_cavity","actions":actions,"guard":guard,"execute":perform})
            # Actual contents appear only through examination, never a hidden locator.
            var contents:=node.get_node_or_null("Contents")
            if contents!=null:contents.queue_free();node.remove_child(contents)
            if authority.knows(owner,id) and not item.is_empty():
                var prop:=Node3D.new();prop.name="Contents";node.add_child(prop)
                if not _place_art("package",prop,.08):
                    box(prop,Vector3(0,.15,0),Vector3(.22,.17,.22),Color("a08a63"),false)
        else:
            node.visible=not item.is_empty()
            if item.is_empty():
                camp.interaction.registry.unregister(id)
                continue
            camp.interaction.register_physical(id,node,{"name":"Wrapped object" if authority.state.items[item].kind=="package" else "Written clue","category":"private_item","anchor_offset":Vector3.UP*.06 if not _art_catalog.is_empty() else Vector3.UP*.45,"policy":IslandInteractionRegistry.Policy.UNFAMILIAR,"examine":examine,"actions":[{"operation":"retrieve","target":id,"label":"Retrieve"}],"guard":guard,"execute":perform})
            if authority.knows(owner,item+":examined"):camp.interaction.registry.discover(owner,id,true)
    for child in list.get_children():list.remove_child(child);child.queue_free()
    list.add_child(camp.hud._button("Refresh nearby transfer choices",refresh))
    list.add_child(camp.hud._label("5H.1 diagnostic · private possessions",16))
    message=camp.hud._label("Diagnostic rules are not configured." if art!=null else "Temporary geometry / no season validity",14)
    message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;message.custom_minimum_size.x=245;list.add_child(message)
    for id: String in authority.inventory(owner):
        var row: Dictionary=authority.state.items[id]
        list.add_child(camp.hud._label("Wrapped package" if row.kind=="package" else str(row.kind).capitalize(),16))
        list.add_child(camp.hud._button("Examine possession",func() -> void:
            if authority.act(owner,id,"examine_owned").ok:message.text=authority.appearance(id)
            if art!=null:art.open_item(id)))
        if row.kind=="package":list.add_child(camp.hud._button("Open package",func() -> void: authority.act(owner,id,"open")))
        if row.kind in ["note","clue"]:list.add_child(camp.hud._button("Read",func() -> void:
            if authority.act(owner,id,"read").ok:message.text=authority.note_text(id)
            if art!=null:art.open_item(id,true)))
        for npc: TonsaiNpc in camp.inhabitants:
            if npc.global_position.distance_to(camp.player.global_position)>PhysicalIdols.REACH:continue
            var recipient:=npc.contestant
            list.add_child(camp.hud._button("Give to nearby contestant",func() -> void: authority.act(owner,id,"transfer",recipient)))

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
