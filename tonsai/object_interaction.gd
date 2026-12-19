class_name IslandObjectInteraction
extends Node
## Adapts existing physical props. Never owns inventory, equipment or quantities.
signal target_selected(id: String)
var camp: TonsaiCamp
var registry := IslandInteractionRegistry.new()
var _nodes: Dictionary = {}
var _managed: Dictionary = {}
var _restored := false
var _bounds: Dictionary = {}
var _visible: Array[String] = []
var _labels: Array[Label] = []
var _poll := 0.0
var _owner := ""
var _focus := ""
var _signature := ""
var _inspected := ""
var _locator: Dictionary = {}
var _locator_until := 0
var queries := 0
var processing_usec := 0
var samples := 0
var _ui: Control
var panel: IslandActionPanel
var details: Label
var actions: VBoxContainer
var assist: Button
var locator: Button
var _ring: MeshInstance3D

func _ready() -> void:
    process_priority = 4
    _ring=MeshInstance3D.new()
    var mesh:=TorusMesh.new()
    mesh.inner_radius=.25
    mesh.outer_radius=.27
    mesh.rings=24
    mesh.ring_segments=4
    _ring.mesh=mesh
    var material:=StandardMaterial3D.new()
    material.albedo_color=Color("c9b98b")
    material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    _ring.material_override=material
    _ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    camp.add_child(_ring)
    _ring.hide()
    _ui=Control.new()
    _ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _ui.theme=camp.hud.theme
    camp.hud.add_child(_ui)
    camp.hud.touch.world_tapped.connect(select_at)
    panel = IslandActionPanel.new("Interact")
    panel.theme = camp.hud.theme
    _ui.add_child(panel)
    actions=panel.body
    details = camp.hud._label("",14)
    details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    actions.add_child(details)
    panel.dismissed.connect(clear_selection)
    panel.hide()
    assist = camp.hud._button("Inspect focus", func() -> void:
        if not _focus.is_empty(): _select(_focus))
    _ui.add_child(assist)
    locator = camp.hud._button("Dismiss guidance", func() -> void: _locator.clear())
    _ui.add_child(locator)
    locator.hide()
    for i in IslandInteractionRegistry.LABEL_CAP:
        var label := camp.hud._label("", 14)
        _ui.add_child(label)
        label.hide()
        _labels.append(label)

func blocked() -> bool:
    return camp.hud.inspection_open or camp.player.locked or is_instance_valid(camp.partner) or camp.local_host.paused or camp.hud.dialog.visible or camp.hud._conversation_docked()

func _process(delta: float) -> void:
    _poll += delta
    if _poll < .25: return
    _poll = 0
    var start := Time.get_ticks_usec()
    _owner = str(camp.session.view("tonsai").controlled)
    _sync()
    _visible.clear()
    _focus = ""
    var focus_distance := 85.0
    var camera := camp.player.camera
    var css:=camp.get_viewport().get_visible_rect().size
    if OS.has_feature("web"):
        var window:=JavaScriptBridge.get_interface("window")
        css=Vector2(float(window.innerWidth),float(window.innerHeight))
    var safe:=layout_surface(css)
    # At most eight nearby candidates get visibility checks per poll (up to 64 rays/s), independent
    # of total island population. Four labels are reused, never allocated here.
    var candidates := registry.nearby(_owner,camp.player.global_position)
    for id: String in candidates.slice(0,8):
        if registry._entries[id].get("category","") == "private_item" or not registry._entries[id].get("ambient",true):continue
        if not visible_object(id): continue
        registry.observe(_owner,id,camp.local_host.current_tick(),true)
        if camp.local_host.island_slice!=null and registry._entries[id].category in ["tools","baskets","facility"]:
            var observations: Dictionary=camp.local_host.island_object_observations.owners
            if not observations.has(_owner):observations[_owner]={}
            var record:=registry.locate(_owner,id)
            observations[_owner][id]={"position":TonsaiGathering.coords(record.position),"tick":record.tick,"carrier":record.carrier,"availability":record.availability}
        _visible.append(id)
        var point := camera.unproject_position(anchor(id))/_ui.scale
        var distance := point.distance_to(css*.5)
        if distance < focus_distance: _focus=id;focus_distance=distance
    if not registry.selected.is_empty() and (not registry.eligible(_owner,registry.selected,true) or camp.player.global_position.distance_to(registry._entries[registry.selected].position)>8 or not visible_object(registry.selected)):
        camp.gathering.release_press()
        registry.selected=""
    if not registry.selected.is_empty() and not _visible.has(registry.selected):_visible.push_front(registry.selected)
    var highlighted := registry.selected if registry.selected in _visible else _focus
    _ring.visible=not blocked() and not highlighted.is_empty() and registry._entries[highlighted].get("category","") not in ["private_item","natural_cavity","natural_hiding"]
    if _ring.visible:_ring.global_position=registry._entries[highlighted].position+Vector3.UP*.025
    var label_rects: Array[Rect2] = []
    for i in _labels.size():
        var label := _labels[i]
        label.visible = i < _visible.size() and not blocked()
        if not label.visible: continue
        var id: String = _visible[i]
        label.text = ("> " if id == registry.selected or id == _focus else "") + str(registry.describe(_owner,id,true).name)
        var p := camera.unproject_position(anchor(id))/_ui.scale
        label.position = Vector2(clampf(p.x-label.size.x*.5,safe.position.x,safe.end.x-label.size.x),clampf(p.y-24,safe.position.y,safe.end.y-24))
        var rect := Rect2(label.position,label.size)
        for occupied: Rect2 in label_rects:
            if rect.intersects(occupied.grow(3)):
                rect.position.y=occupied.end.y+4
        label.visible=safe.encloses(rect)
        if label.visible:
            label.position=rect.position
            label_rects.append(rect)
    assist.visible = not blocked() and not _focus.is_empty() and registry.selected.is_empty()
    assist.position = Vector2(safe.end.x-170,safe.end.y-172)
    panel.visible = not blocked() and not registry.selected.is_empty()
    if panel.visible:
        _inspect()
        panel.layout_in(safe)
    locator.visible = not blocked() and not _locator.is_empty() and Time.get_ticks_msec()<_locator_until
    locator.position = Vector2(safe.position.x+170,safe.end.y-54)
    if locator.visible:
        var distance := camp.player.global_position.distance_to(_locator.position)
        var offset: Vector3 = _locator.position-camp.player.global_position
        var side := camp.player.camera.global_basis.x.dot(offset)
        var forward := -camp.player.camera.global_basis.z.dot(offset)
        var bearing := "Ahead" if forward>absf(side) else "Behind" if -forward>absf(side) else "Right" if side>0 else "Left"
        locator.text = "%s · last seen %dm · Dismiss" % [bearing,roundi(distance)]
    if panel.visible:
        for label: Label in _labels:
            if label.visible and label.get_rect().intersects(panel.get_rect()):label.hide()
    processing_usec += Time.get_ticks_usec()-start
    samples += 1

func _sync() -> void:
    var gathering := camp.gathering
    var alive := {}
    for field: String in ["items","baskets","tools","sources"]:
        for id: String in gathering.projection.get(field,{}):
            if not gathering.props.has(id): continue
            var row: Dictionary = gathering.projection[field][id]
            # Contents belong to the basket inspection, not separate pick targets.
            if row.get("state","") == "in_basket": continue
            var node: Node3D = gathering.props[id]
            var type := "basket" if field=="baskets" else "machete" if field=="tools" else str(row.type)
            var possessor := str(row.get("carrier",row.get("owner","")))
            var name: String = {"bamboo":"Bamboo", "wood":"Deadwood", "coconut":"Coconut", "palm_frond":"Palm frond", "basket":"Basket", "machete":"Machete"}.get(type,type)
            if field=="sources": name={"bamboo":"Mature bamboo","wood":"Deadwood source","coconut":"Palm","palm_frond":"Frond source"}[type]
            registry.register(id,{"position":node.global_position,"name":name,"category":field,"possessor":possessor,"availability":"Carried by player" if possessor==_owner else "Observed in use" if not possessor.is_empty() else "Observed available"})
            if not _nodes.has(id) or _nodes[id]!=node:
                _nodes[id]=node
                _bounds[id]=GatheringVisual.mesh_bounds(node,node.transform.affine_inverse())
            alive[id]=true
    for id: String in ["stockpile","spring","shelter","fire"]:
        var point: Vector3 = gathering.ground(CampGathering.STOCKPILE) if id=="stockpile" else camp.destinations[StringName(id)]
        registry.register(id,{"position":point,"name":{"stockpile":"Communal stockpile","spring":"Freshwater well","shelter":"Shelter / rest","fire":"Unlit campfire"}[id],"category":"facility"})
        _bounds[id]=AABB(Vector3(-.5,0,-.5),Vector3(1,1,1))
        alive[id]=true
    for id: String in _managed:
        if not alive.has(id): registry.unregister(id);_nodes.erase(id);_bounds.erase(id)
    _managed=alive
    if not _restored:
        _restored=true
        if camp.local_host.island_slice!=null:
            for owner: String in camp.local_host.island_object_observations.owners:
                registry._observations[owner]={}
                for id: String in camp.local_host.island_object_observations.owners[owner]:
                    if not registry.eligible(owner,id):continue
                    var row: Dictionary=camp.local_host.island_object_observations.owners[owner][id].duplicate(true)
                    row.id=id;row.name=registry.describe(owner,id).name
                    row.position=Vector3(float(row.position[0]),float(row.position[1]),float(row.position[2]))
                    registry._observations[owner][id]=row

func anchor(id: String) -> Vector3:
    var point: Vector3 = registry._entries[id].position
    return registry._entries[id].get("anchor",point+Vector3.UP*.45)

func visible_object(id: String) -> bool:
    if not registry.eligible(_owner,id,true) or (_nodes.has(id) and not is_instance_valid(_nodes[id])): return false
    var camera := camp.player.camera
    var point := anchor(id)
    if camera.is_position_behind(point) or not camp.get_viewport().get_visible_rect().has_point(camera.unproject_position(point)): return false
    # Camera and contestant must both see it: an orbit cannot peek through walls.
    for origin: Vector3 in [camera.global_position,camp.player.global_position+Vector3.UP*1.35]:
        var query := PhysicsRayQueryParameters3D.create(origin,point,1|4)
        query.exclude=[camp.player.get_rid()]
        queries += 1
        var hit := camp.get_world_3d().direct_space_state.intersect_ray(query)
        if not hit.is_empty() and hit.position.distance_to(point)>.35: return false
    return true

func select_at(screen: Vector2) -> void:
    if blocked(): return
    var camera := camp.player.camera
    var origin := camera.project_ray_origin(screen)
    var direction := camera.project_ray_normal(screen)
    var hits: Array[Dictionary] = []
    for id: String in registry.nearby(_owner,camp.player.global_position,8,true):
        if _nodes.has(id) and not is_instance_valid(_nodes[id]):continue
        var transform := Transform3D(Basis.IDENTITY,registry._entries[id].position)
        if _nodes.has(id): transform=_nodes[id].global_transform
        var inverse := transform.affine_inverse()
        var hit: Variant = (_bounds[id] as AABB).grow(.08).intersects_ray(inverse*origin,inverse.basis*direction)
        if hit == null or not visible_object(id): continue
        hits.append({"id":id,"distance":origin.distance_to(transform*hit)})
    hits.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.id<b.id if is_equal_approx(a.distance,b.distance) else a.distance<b.distance)
    if hits.is_empty(): return
    # Explicit cycling disambiguates overlapping props; no action occurs on tap.
    var index := -1
    for i in hits.size():
        if hits[i].id==registry.selected: index=i
    _select(str(hits[(index+1)%hits.size()].id))

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and not event.is_echo():
        # Mouse selection uses the same click-vs-drag gate as touch below.
        if _mouse_start.distance_to(event.position)<8 and Time.get_ticks_msec()-_mouse_time<350: select_at(event.position)
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
        _mouse_start=event.position;_mouse_time=Time.get_ticks_msec()
var _mouse_start := Vector2.INF
var _mouse_time := 0

func _select(id: String) -> void:
    if registry.select(_owner,id):
        target_selected.emit(id)
        camp.gathering.release_press()
        _signature=""
        _inspected=""
        _inspect()

func _inspect() -> void:
    if not camp.gathering._held_press.is_empty():
        var held_id: String=camp.gathering._held_press.target
        var source: Dictionary=camp.gathering.target(held_id)
        if not source.is_empty():details.text=str(registry.describe(_owner,held_id,true).get("name","Harvest"))+"\nHold · %d/%d contacts" % [source.get("contacts",0),CampHarvesting.CONTACTS.get(source.get("type",""),1)]
        return
    var id := registry.selected
    var row := registry.describe(_owner,id,true)
    if row.is_empty(): return
    panel.heading.text=str(row.name)
    if _inspected!=id:
        var selection_signature: String="selection:"+id
        if _signature==selection_signature:return
        _signature=selection_signature
        panel.clear_footer()
        details.text=str(row.name)
        details.hide()
        for child in actions.get_children():
            if child!=details:actions.remove_child(child);child.queue_free()
        actions.add_child(IslandActionPanel.button("Inspect",func() -> void:
            _inspected=id;_signature="";_inspect()))
        return
    var descriptors := options(id)
    var text := ""
    var availability:=str(registry._entries[id].get("availability",""))
    if availability!="Observed available":text=availability
    var seen:=registry.locate(_owner,id)
    if not seen.is_empty() and not str(seen.get("carrier","")).is_empty():
        var cast: Dictionary=camp.session.view("tonsai").cast
        text+="\nLast observed with "+str(cast.get(seen.carrier,{}).get("name","a contestant"))
    var basket: Dictionary = camp.gathering.projection.get("baskets",{}).get(id,{})
    if not basket.is_empty():
        text += "\nCapacity %d/12 · %d items" % [camp.gathering.basket_load(id),basket.contents.size()]
        var counts := {}
        for item: String in basket.contents:
            var type: String = camp.gathering.projection.items[item].type
            counts[type]=int(counts.get(type,0))+1
        for type: String in counts: text += "\n%s ×%d" % [type.replace("_"," "),counts[type]]
    var source: Dictionary = camp.gathering.projection.get("sources",{}).get(id,{})
    if not source.is_empty(): text += "\n"+("Ready to harvest" if source.active else "Depleted · regrows at dawn")
    if row.name=="Unfamiliar object": text="Examine within reach to identify it."
    var task: Dictionary=camp.gathering.projection.get("actions",{}).get(_owner,{})
    if not task.is_empty() and task.target==id:text+="\nWorking · %ds" % ceili(maxf(0,float(task.deadline)-camp.local_host.current_tick())/4)
    if row.category=="items": text += "\nLoose resource · carry to stockpile"
    if id=="fire": text += "\nFire building is not available"
    var signature := text+JSON.stringify(descriptors)
    if signature==_signature: return
    _signature=signature
    panel.clear_footer()
    details.text=text.strip_edges()
    details.visible=not details.text.is_empty()
    for child in actions.get_children():
        if child!=details: actions.remove_child(child);child.queue_free()
    var reasons: Array[String]=[]
    for descriptor: Dictionary in descriptors:
        if not descriptor.reason.is_empty() and str(descriptor.reason) not in reasons:reasons.append(str(descriptor.reason))
    if not reasons.is_empty():
        var reason:=camp.hud._label("\n".join(reasons),13)
        reason.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;actions.add_child(reason)
    for descriptor: Dictionary in descriptors:
        var captured := descriptor.duplicate(true)
        var button := IslandActionPanel.button(str(descriptor.label),func() -> void: pass)
        button.disabled=not descriptor.reason.is_empty()
        if descriptor.operation=="harvest":
            button.button_down.connect(func() -> void:execute(id,captured))
            button.button_up.connect(func() -> void:camp.gathering.release_press())
        else:
            button.pressed.connect(func() -> void:execute(id,captured))
        if descriptors.size()<=2:
            panel.footer.add_child(button);panel.footer.show()
        else:actions.add_child(button)

func clear_selection() -> void:
    camp.gathering.release_press()
    registry.selected="";_signature="";_inspected="";panel.hide()


func options(id: String) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var gathering := camp.gathering
    var projection := gathering.projection
    var carry := gathering.held(_owner)
    var entry: Dictionary = registry._entries[id]
    if int(entry.get("policy",IslandInteractionRegistry.Policy.PUBLIC))==IslandInteractionRegistry.Policy.UNFAMILIAR and not registry.discovered(_owner,id):
        var reason: String=entry.examine_guard.call(_owner,id) if entry.get("examine_guard") is Callable else "Move within physical reach" if camp.player.global_position.distance_to(entry.position)>CampGathering.HAND_REACH else ""
        return [{"operation":"examine","target":id,"label":"Examine","reason":reason}]
    if entry.has("actions"):
        for descriptor: Dictionary in entry.actions:
            var copy := descriptor.duplicate()
            copy.reason=entry.guard.call(_owner,id,descriptor.operation) if entry.get("guard") is Callable else "Unavailable"
            result.append(copy)
        return result
    var category := str(registry._entries[id].category)
    if category=="facility" and id in ["spring","shelter"]:
        var reason := ""
        if camp.player.global_position.distance_to(registry._entries[id].position)>SeasonSimulation.REACH: reason="Move within physical reach"
        if not gathering.safe(camp.player): reason="Stand on safe ground"
        var activity := camp.local_host.controlled_activity()
        if activity.get("stage")=="occupied":
            result.append({"operation":"camp.stop","target":id,"label":"Stop activity","reason":reason})
        else:
            result.append({"operation":"camp.start","target":id,"mode":"personal","label":"Fill my canteen" if id=="spring" else "Rest","reason":reason})
            if id=="spring":
                var sim:=camp.local_host._simulation
                if not PersonalWater.needed(sim.water_state,sim.roster,_owner,"personal") and result[0].reason.is_empty():result[0].reason="Your canteen is full"
                var tribal_reason:=reason
                if tribal_reason.is_empty() and not PersonalWater.needed(sim.water_state,sim.roster,_owner,"tribal"):tribal_reason="Tribal canteens are full"
                result.append({"operation":"camp.start","target":id,"mode":"tribal","label":"Collect water for tribe","reason":tribal_reason})
        return result
    var operations: Array = []
    if projection.get("actions",{}).has(_owner): operations.append(["cancel","","Cancel activity"])
    elif category=="sources": operations.append(["harvest",id,"Hold · Harvest"])
    elif category=="tools":
        operations.append(["tool.place" if carry==id else "tool.pickup",id,"Place" if carry==id else "Pick up / borrow"])
        if carry==id:operations.append(["tool.return",id,"Return to stockpile"])
    elif category=="baskets":
        operations.append(["place" if carry==id else "pickup",id,"Place basket" if carry==id else "Pick up basket"])
        if not carry.is_empty() and carry!=id:operations.append(["insert",id,"Insert carried item"])
        operations.append(["unload",id,"Unload at stockpile"])
    elif category=="items":
        operations.append(["place" if carry==id else "pickup",id,"Place" if carry==id else "Pick up"])
        if carry==id:operations.append(["deposit","stockpile","Deposit at stockpile"])
    elif id=="stockpile" and not carry.is_empty():
        operations.append(["tool.return" if projection.get("tools",{}).has(carry) else "unload" if projection.baskets.has(carry) else "deposit",carry if projection.get("tools",{}).has(carry) or projection.baskets.has(carry) else "stockpile","Return / deposit carried item"])
    for operation: Array in operations:
        result.append({"operation":operation[0],"target":operation[1],"label":operation[2],"reason":gathering.unavailable(str(operation[0]),str(operation[1]))})
    return result

func execute(id: String, descriptor: Dictionary) -> void:
    if blocked() or registry.selected!=id or not visible_object(id): return
    # Never use a cached nearby context. Recompute exact-target eligibility now.
    for current: Dictionary in options(id):
        if current.operation!=descriptor.operation or current.target!=descriptor.target or current.get("mode","")!=descriptor.get("mode","") or not current.reason.is_empty(): continue
        if current.operation=="examine":
            var examination: Variant=registry._entries[id].get("examine")
            if examination is Callable and not examination.call(_owner,id):return
            registry.discover(_owner,id,true)
        elif registry._entries[id].get("execute") is Callable:
            registry._entries[id].execute.call(_owner,id,current.operation)
        elif str(current.operation).begins_with("camp."):
            camp.living_action(current.operation,id,str(current.get("mode","")))
        else: camp.gathering.start_press(current)
        _signature=""
        return

func locate(id: String) -> bool:
    if registry._entries.get(id,{}).get("category","") in ["private_item","natural_cavity","natural_hiding"]:return false
    var record := registry.locate(_owner,id)
    if record.is_empty(): return false
    _locator=record
    _locator_until=Time.get_ticks_msec()+30000
    return true

func supply_locations() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    # Only canonical public equipment/facilities enter the supply roster. The
    # locator itself consumes cached observations, never live carrier positions.
    for id: String in registry._entries:
        var entry: Dictionary = registry._entries[id]
        if int(entry.get("policy",IslandInteractionRegistry.Policy.PUBLIC))!=IslandInteractionRegistry.Policy.PUBLIC or entry.category not in ["tools","baskets","facility"]: continue
        var known := registry.locate(_owner,id)
        var status := "Unknown location"
        if not known.is_empty():
            status = str(known.availability) if id in _visible else "Last-known location"
        result.append({"id":id,"name":entry.name,"known":not known.is_empty(),"status":status})
    result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.id<b.id)
    return result

## Extension point for physical facilities/objects with their own existing authority.
## `guard(owner,id,operation)` returns a reason or empty string. `execute` must
## validate again in its authority. Never put hidden occupancy in public metadata.
func register_physical(id: String, node: Node3D, metadata: Dictionary) -> void:
    var row := metadata.duplicate()
    row.position=node.global_position
    row.visual=node
    row.anchor=node.to_global(row.get("anchor_offset",Vector3.UP*.45))
    registry.register(id,row)
    _nodes[id]=node
    _bounds[id]=GatheringVisual.mesh_bounds(node,node.transform.affine_inverse())

## CSS-size controls stay readable when Godot's stretched canvas is larger than
## the browser. World picking continues to use viewport coordinates.
func layout_surface(css: Vector2) -> Rect2:
    _ui.scale=camp.get_viewport().get_visible_rect().size/css
    _ui.size=css
    var safe:=camp.hud.touch.safe
    return Rect2(safe.position/_ui.scale,safe.size/_ui.scale).grow(-12)
