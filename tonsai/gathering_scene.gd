class_name TonsaiGathering
extends Node3D
## Physical adapter: observes reach/land/LOS. Owns presentation, never quantities.
var camp: TonsaiCamp
var projection: Dictionary = {}
var props: Dictionary = {}
var modifiers: Dictionary = {}
var stock: Dictionary = {}
var _revision := -1
var _view: Dictionary = {}
var _controlled := ""
var _bend: Dictionary = {}
var _held_press: Dictionary = {}
var _press_position := Vector3.ZERO
var _press_deadline := 0

func _ready() -> void:
    process_priority = 2
    camp.local_host.gathering_guard=refresh_presence

func actor(id: String) -> CampHumanoidMotor:
    if id == _controlled: return camp.player
    for npc: TonsaiNpc in camp.inhabitants:
        if npc.contestant == id: return npc
    return null

func ground(p: Array) -> Vector3:
    return camp.site.ground(float(p[0]), float(p[2]))

func safe(body: CampHumanoidMotor) -> bool:
    if body.swimming() or body.dive_requested or camp.terrain.water.depth_at(body.global_position) > .35: return false
    if NavigationServer3D.map_get_iteration_id(camp.navigation.get_navigation_map()) == 0: return false
    var closest := NavigationServer3D.map_get_closest_point(camp.navigation.get_navigation_map(), body.global_position)
    return closest.distance_to(body.global_position) < 1.2

func reachable(body: CampHumanoidMotor, id: String) -> bool:
    var row := target(id)
    if row.is_empty() or not safe(body): return false
    var destination := ground(row.position)
    if destination.distance_to(body.global_position) > (2.0 if id == "stockpile" else .85 if projection.get("sources",{}).has(id) else CampGathering.HAND_REACH): return false
    var query := PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP*.8, destination + Vector3.UP*.3, 1|4)
    query.exclude = [body.get_rid()]
    return body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func target(id: String) -> Dictionary:
    if id == "stockpile": return {"position":CampGathering.STOCKPILE}
    return projection.get("sources",{}).get(id,projection.get("tools",{}).get(id,projection.get("items", {}).get(id, projection.get("baskets", {}).get(id, {}))))

func _physics_process(delta: float) -> void:
    if _view.is_empty() or camp.local_host._simulation.revision != _revision:
        _view = camp.session.view("tonsai")
    var view: Dictionary = _view
    _controlled = str(view.controlled)
    projection = view.get("gathering", {})
    if projection.is_empty(): return
    for id: String in view.cast:
        var body := actor(id)
        if body == null: continue
        var carry := held(id)
        if not carry.is_empty() and (body.swimming() or camp.terrain.water.depth_at(body.global_position)>.4):
            # The last position was recorded only after land/nav validation. Keep the
            # same object/contents there if gravity or restored motion crosses water.
            camp.local_host.release_unsafe_gathering_load(id)
            body.carry_blocks_water=false
            body.carry_blocks_sprint=false
            return
        var type := "basket" if projection.baskets.has(carry) else "machete" if projection.get("tools",{}).has(carry) else str(projection.items.get(carry, {}).get("type", ""))
        camp.local_host.report_gathering_position(id,coords(body.global_position),safe(body) and (type!="machete" or clear_rest(type,coords(body.global_position))))
        body.carry_blocks_water = not carry.is_empty()
        body.carry_blocks_sprint = not carry.is_empty()
        var load := basket_load(carry) if type == "basket" else 0
        body.movement_speed_multiplier = lerpf(.95,.72,load/12.0) if type == "basket" else .95 if type == "coconut" else .9 if type == "wood" else .95 if type=="machete" else .78 if not type.is_empty() else 1.0
        var action: Dictionary = projection.actions.get(id, {})
        if not action.is_empty(): check_presence(id,body,carry,action)
        var modifier: GatheringGrip = modifiers.get(id)
        if modifier == null:
            modifier = GatheringGrip.new()
            body.presentation.skeleton.add_child(modifier)
            modifiers[id] = modifier
        modifier.active = body.global_position.distance_to(camp.player.global_position) < 32
        var goal := 0.0
        if not action.is_empty(): goal = smoothstep(0,1,1.0 - maxf(0,float(action.deadline) - camp.local_host.current_tick())/float(action.get("cadence",5)))
        _bend[id] = move_toward(float(_bend.get(id,0)),goal,delta*4)
        var bend_goal: float=_bend[id] if action.get("operation")!="harvest" else .75 if target(action.target).get("type")=="wood" else .18 if target(action.target).get("type")=="coconut" else .3
        modifier.bend=move_toward(modifier.bend,bend_goal,delta*4) if projection.has("sources") else bend_goal
        modifier.forward_direction=Vector3(sin(body.travel_heading),0,cos(body.travel_heading))
        modifier.grips.clear()
        if not carry.is_empty() and props.has(carry):
            var prop: Node3D = props[carry]
            var previous := prop.global_transform
            var offset := Vector3(0,.88,.36) if type == "basket" else Vector3(.19,1.36,.03) if type == "bamboo" else Vector3(0,.98,.28) if type == "palm_frond" else Vector3(.12,.94,.32)
            offset.y *= 1.0 - float(_bend[id])
            prop.global_transform = Transform3D(Basis(Vector3.UP,body.travel_heading),body.to_global(Vector3.ZERO))
            prop.global_position += prop.global_basis * offset
            if type == "bamboo":
                var sk: Skeleton3D=body.presentation.skeleton
                var shoulder:=sk.find_bone("upperarm_r")
                if shoulder>=0:
                    var support:=sk.to_global(sk.get_bone_global_pose(shoulder).origin)+Vector3.UP*.04-Basis(Vector3.UP,body.travel_heading).x*.04
                    prop.global_position=support.lerp(body.global_position+Basis(Vector3.UP,body.travel_heading)*Vector3(0,0,.45),float(_bend[id]))
                prop.global_basis=prop.global_basis*Basis(Vector3.UP,PI/2*(1.0-float(_bend[id])))
            if type == "palm_frond": prop.global_basis = prop.global_basis * Basis(Vector3.RIGHT,-PI/2*(1.0-float(_bend[id])))
            if action.get("operation")=="insert" and projection.baskets.has(action.target):
                prop.global_position = prop.global_position.lerp(ground(projection.baskets[action.target].position)+Vector3.UP*.1,float(_bend[id]))
            if type=="machete" and action.get("operation")!="harvest":
                var destination := prop.global_transform
                if previous.origin.distance_to(destination.origin)>2.5: previous=destination # bind/load or fixture relocation
                prop.global_transform=previous.interpolate_with(destination,minf(1,delta*12))
                prop.global_position=previous.origin.move_toward(destination.origin,delta*3)
            for grip: Vector3 in GatheringVisual.grip(type): modifier.grips.append(prop.to_global(grip))
        elif not action.is_empty() and action.operation in ["pickup","unload","tool.pickup"] and props.has(action.target):
            var prop: Node3D = props[action.target]
            var resource := "basket" if projection.baskets.has(action.target) else "machete" if projection.get("tools",{}).has(action.target) else str(projection.items[action.target].type)
            if resource=="bamboo": modifier.grips.append(prop.to_global(Vector3(0,.12,0)))
            else:
                for grip: Vector3 in GatheringVisual.grip(resource): modifier.grips.append(prop.to_global(grip))
        if action.get("operation")=="harvest":
            var source := target(action.target)
            var toward := ground(source.position)-body.global_position
            if toward.length_squared()>.001: body.set_heading(atan2(toward.x,toward.z))
            var contact := ground(source.position)+HarvestingVisual.contact(source.type)
            var phase := clampf(1.0-(float(action.deadline)-camp.local_host.current_tick()-camp.local_host._accumulator/SeasonSimulation.TICK_SECONDS)/float(action.cadence),0,1)
            modifier.grips.clear()
            if source.type=="coconut":
                var sway := sin(phase*TAU)*.045
                modifier.grips.append(contact+Vector3(.11,sway,-.14))
                modifier.grips.append(contact+Vector3(-.11,-sway,-.14))
            elif props.has(carry):
                var blade: Node3D=props[carry]
                var basis := Basis(Vector3.UP,body.travel_heading)
                var windup := body.global_position+basis*Vector3(.25,1.55,-.1)
                var strike := contact-basis*Vector3(0,0,.42)
                # End and start share the strike pose: the next contact begins with
                # recovery/lift, then windup/contact. No deadline-boundary teleport.
                var lift := smoothstep(0,.4,phase) if phase<.4 else 1.0-smoothstep(.4,1,phase)
                var origin := strike.lerp(windup,lift)
                blade.global_transform=Transform3D(basis,origin)
                modifier.grips.append(origin)
    update_harvest_presentation(delta)
    continue_press()
    for key: String in projection.items:
        var resource: Dictionary = projection.items[key]
        if resource.state == "in_basket" and props.has(key) and props.has(resource.owner):
            props[key].global_transform=props[resource.owner].global_transform*Transform3D(Basis.IDENTITY,content_offset(resource.owner,key))
    if int(view.revision) != _revision:
        _revision = int(view.revision)
        sync_props(view)

static func coords(p: Vector3) -> Array:
    return [p.x,p.y,p.z]

func held(id: String) -> String:
    for key: String in projection.get("tools",{}):
        if projection.tools[key].owner==id: return key
    for key: String in projection.get("items", {}):
        if projection.items[key].state == "carried" and projection.items[key].owner == id: return key
    for key: String in projection.get("baskets", {}):
        if projection.baskets[key].carrier == id: return key
    return ""

func basket_load(id: String) -> int:
    var units := 0
    for key: String in projection.baskets.get(id, {}).get("contents", []): units += int(CampGathering.COST[projection.items[key].type])
    return units

func sync_props(view: Dictionary) -> void:
    var alive := {}
    for field: String in ["items", "baskets","tools","sources"]:
        for id: String in projection.get(field,{}):
            alive[id] = true
            var row: Dictionary = projection[field][id]
            var type := "basket" if field == "baskets" else "machete" if field=="tools" else str(row.type)
            if field=="sources" and props.has(id) and props[id].get_meta("generation",row.generation)!=row.generation:
                props[id].queue_free()
                props.erase(id)
            if not props.has(id):
                props[id] = HarvestingVisual.source(type,CampHarvesting.roll(id,int(row.generation),"yield",CampHarvesting.YIELDS[type])) if field=="sources" else HarvestingVisual.tool() if field=="tools" else GatheringVisual.make(type)
                add_child(props[id])
                if field=="sources": props[id].set_meta("generation",row.generation)
            var node: Node3D = props[id]
            if field=="sources" or field=="tools" and row.state!="carried" or field == "baskets" and row.carrier == "" or field == "items" and row.state in ["ground","settling"]:
                node.scale = Vector3.ONE
                node.position = rest_point(type,row.position) if row.has("ordinal") or field=="tools" else ground(row.position)
                node.rotation = Vector3(0,PI/2 if type=="bamboo" and field=="items" else 0,0)
            elif field == "items" and row.state == "in_basket" and props.has(row.owner):
                node.global_transform=props[row.owner].global_transform*Transform3D(Basis.IDENTITY,content_offset(row.owner,id))
            else: node.scale = Vector3.ONE
    for id: String in props.keys():
        if not alive.has(id):
            props[id].queue_free()
            props.erase(id)
    # Quantized stock tiers: at most three meshes per resource, independent of units.
    var totals := CampGathering.zeros()
    for row: Dictionary in view.supplies.values():
        if totals.has(row.type): totals[row.type] += int(row.quantity)
    for type: String in totals:
        var tier := 0 if totals[type] == 0 else 1 if totals[type] < 5 else 2 if totals[type] < 15 else 3
        if stock.get(type, {}).get("tier", -1) == tier: continue
        if stock.has(type): stock[type].node.queue_free()
        var pile := Node3D.new()
        add_child(pile)
        pile.position = ground(CampGathering.STOCKPILE) + Vector3(CampGathering.TYPES.find(type)*1.1-1.6,0,-1.4)
        stock[type] = {"tier":tier, "node":pile}
        for i in tier:
            var prop := GatheringVisual.make(type)
            pile.add_child(prop)
            prop.position = Vector3(0,i*.13,0)
    if not has_node("Groves"):
        var groves := Node3D.new()
        groves.name = "Groves"
        add_child(groves)
        for p: Array in [[26,-25],[32,-13]]:
            var grove := GatheringVisual.make("grove")
            groves.add_child(grove)
            grove.position = camp.site.ground(p[0],p[1])

func context() -> Dictionary:
    if projection.is_empty() or camp.player.locked or is_instance_valid(camp.partner) or not safe(camp.player): return {}
    var id: String = camp.session.view("tonsai").controlled
    if projection.actions.has(id):
        var action: Dictionary=projection.actions[id]
        if action.operation=="harvest":
            var source := target(action.target)
            return {"operation":"harvest","target":action.target,"label":"Hold · %s %d/%d" % [source.type.replace("_"," "),source.contacts,CampHarvesting.CONTACTS[source.type]]}
        return {"operation":"cancel", "target":"", "label":"Cancel gathering"}
    var carry := held(id)
    var harvest := harvest_context(carry)
    if projection.get("tools",{}).has(carry):
        if not harvest.is_empty(): return harvest
        return {"operation":"tool.return" if reachable(camp.player,"stockpile") else "tool.place","target":carry,"label":"Return Machete" if reachable(camp.player,"stockpile") else "Place Machete"}
    if not carry.is_empty():
        if reachable(camp.player,"stockpile"):
            return {"operation":"unload" if projection.baskets.has(carry) else "deposit", "target":carry if projection.baskets.has(carry) else "stockpile", "label":"Unload basket" if projection.baskets.has(carry) else "Deposit " + str(projection.items[carry].type).replace("_"," ")}
        if projection.items.has(carry) and CampGathering.COST.has(projection.items[carry].type):
            for basket: String in projection.baskets:
                if projection.baskets[basket].carrier == "" and reachable(camp.player,basket) and basket_load(basket) + int(CampGathering.COST[projection.items[carry].type]) <= 12:
                    return {"operation":"insert", "target":basket, "label":"Put in basket"}
        return {"operation":"place", "target":carry, "label":"Place " + ("basket" if projection.baskets.has(carry) else str(projection.items[carry].type).replace("_"," "))}
    var best := {}
    var distance := 2.0
    for field: String in ["items", "baskets"]:
        for key: String in projection[field]:
            var row: Dictionary = projection[field][key]
            if row.get("state", "ground") != "ground" or row.get("carrier", "") != "" or not reachable(camp.player,key): continue
            var d := camp.player.position.distance_to(ground(row.position))
            if d < distance:
                distance = d
                var unload: bool = field == "baskets" and not row.contents.is_empty() and reachable(camp.player,"stockpile") and ground(row.position).distance_to(ground(CampGathering.STOCKPILE)) <= 2.0
                best = {"operation":"unload" if unload else "pickup", "target":key, "label":"Unload basket" if unload else "Pick up " + ("basket · %d/12" % basket_load(key) if field == "baskets" else str(row.type).replace("_"," "))}
    if not best.is_empty(): return best
    for key: String in projection.get("tools",{}):
        if projection.tools[key].state!="carried" and reachable(camp.player,key): return {"operation":"tool.pickup","target":key,"label":"Pick up Machete"}
    return harvest

func perform(value: Dictionary) -> Dictionary:
    if value.is_empty(): return {}
    var view := camp.session.view("tonsai")
    var carry := held(view.controlled)
    var held_target: bool = value.target == carry and value.operation in ["place", "unload","tool.place","tool.return"]
    if value.operation in ["pickup","insert","tool.pickup","harvest"] and not target(value.target).is_empty():
        var toward := ground(target(value.target).position) - camp.player.global_position
        camp.player.set_heading(atan2(toward.x,toward.z))
    var accessible := safe(camp.player) if held_target else reachable(camp.player,value.target)
    if value.operation in ["tool.place","tool.return"]:
        accessible=accessible and clear_rest("machete",CampGathering.STOCKPILE if value.operation=="tool.return" else coords(camp.player.global_position))
    camp.local_host.observe_gathering(value.target,coords(camp.player.global_position),accessible,safe(camp.player),landing_clear(value.target) if value.operation=="harvest" else true)
    return camp.session.submit({"id":GameStateData.new_id(), "actor":view.controlled, "kind":"gather."+value.operation, "target":value.target, "expected_revision":view.revision})

func content_offset(basket: String, item: String) -> Vector3:
    var type: String=projection.items[item].type
    var index:=0
    var woods:=0
    for id: String in projection.baskets[basket].contents:
        if projection.items[id].type=="wood": woods+=1
        if id!=item and projection.items[id].type==type and projection.baskets[basket].contents.find(id)<projection.baskets[basket].contents.find(item): index+=1
    if type=="wood":
        return Vector3(0,.04+(index/2)*.13,(index%2-.5)*.2) if woods==4 else Vector3(0,.04,(index-(woods-1)/2.0)*.15)
    if woods==1: return Vector3((index%2-.5)*.234,.05+(index/2)*.23,.065)
    var triangle: Array[Vector2]=[Vector2(-.117,-.0675),Vector2(.117,-.0675),Vector2(0,.135)]
    var point: Vector2=triangle[index%3]
    return Vector3(point.x,(.24 if woods>1 else .05)+(index/3)*.23,point.y)

func landing_clear(id: String, maximum := false) -> bool:
    var row: Dictionary = projection.get("sources",{}).get(id,{})
    if row.is_empty(): return false
    var map := camp.navigation.get_navigation_map()
    if NavigationServer3D.map_get_iteration_id(map)==0: return false
    var count := int(CampHarvesting.YIELDS[row.type][1]) if maximum else CampHarvesting.roll(id,int(row.generation),"yield",CampHarvesting.YIELDS[row.type])
    for ordinal in count:
        if not clear_rest(row.type,CampHarvesting.landing(row,ordinal)): return false
    return true

func clear_rest(type: String, position: Array) -> bool:
    if not CampHarvesting.space_clear(projection.get("items",{}),str(_view.get("tribe","")),type,position): return false
    var map := camp.navigation.get_navigation_map()
    if NavigationServer3D.map_get_iteration_id(map)==0: return false
    var point := ground(position)
    var rotation := Basis(Vector3.UP,PI/2) if type=="bamboo" else Basis.IDENTITY
    var bounds: AABB=Transform3D(rotation,Vector3.ZERO)*GatheringVisual.bounds(type)
    var extents := bounds.size*.5
    var center := point+bounds.get_center()
    var rise := 0.0
    for offset: Vector3 in [Vector3.ZERO,Vector3(extents.x,0,extents.z),Vector3(-extents.x,0,-extents.z),Vector3(-extents.x,0,extents.z),Vector3(extents.x,0,-extents.z)]:
        var sample := camp.site.ground(center.x+offset.x,center.z+offset.z)
        rise=maxf(rise,sample.y-point.y)
        var nav := NavigationServer3D.map_get_closest_point(map,sample)
        if Vector2(sample.x-nav.x,sample.z-nav.z).length()>.3 or absf(sample.y-nav.y)>.6 or absf(sample.y-point.y)>.3 or camp.terrain.water.depth_at(sample)>.1: return false
    var shape := BoxShape3D.new()
    shape.size=bounds.size+Vector3(.06,.02,.06)
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape=shape
    query.transform=Transform3D(Basis.IDENTITY,center+Vector3.UP*(rise+.04))
    query.collision_mask=1|4
    if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): return false
    return true

func harvest_context(carry: String) -> Dictionary:
    var best := ""
    var distance := INF
    for id: String in projection.get("sources",{}):
        var row: Dictionary=projection.sources[id]
        if not reachable(camp.player,id): continue
        var d := camp.player.global_position.distance_to(ground(row.position))
        if d<distance: best=id;distance=d
    if best=="": return {}
    var row: Dictionary=projection.sources[best]
    if not row.active: return {"operation":"","target":best,"label":"Depleted · grows back at dawn"}
    if row.type!="coconut" and not projection.get("tools",{}).has(carry): return {"operation":"","target":best,"label":"Machete required"}
    if row.type=="coconut" and carry!="": return {}
    if not landing_clear(best): return {"operation":"","target":best,"label":"Landing area blocked"}
    return {"operation":"harvest","target":best,"label":"Hold · "+{"bamboo":"Chop Bamboo","wood":"Chop Deadwood","coconut":"Shake Palm","palm_frond":"Cut Frond"}[row.type]}

func start_press(value: Dictionary) -> void:
    if value.get("operation","")=="": return
    if value.operation!="harvest": perform(value); return
    if not _held_press.is_empty(): return
    _held_press=value.duplicate(true)
    _press_position=camp.player.global_position
    if not perform(value).get("ok",false): _held_press.clear(); return
    _press_deadline=int(camp.local_host._simulation.gathering_state.actions[_controlled].deadline)

func release_press() -> void:
    if _held_press.is_empty(): return
    _held_press.clear()
    perform({"operation":"cancel","target":""})

func continue_press() -> void:
    if _held_press.is_empty(): return
    if camp.local_host.paused or camp.player.locked or is_instance_valid(camp.partner) or camp.player.global_position.distance_to(_press_position)>.25 or not reachable(camp.player,_held_press.target) or not landing_clear(_held_press.target): release_press(); return
    var state: Dictionary=camp.local_host._simulation.gathering_state
    if state.actions.has(_controlled): return
    if camp.local_host.current_tick()<_press_deadline or not state.harvesting.sources[_held_press.target].active: _held_press.clear(); return
    if not perform(_held_press).get("ok",false): _held_press.clear(); return
    _press_deadline=int(state.actions[_controlled].deadline)

func _notification(what: int) -> void:
    if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]: release_press()

func update_harvest_presentation(_delta: float) -> void:
    var now := camp.local_host.current_tick()+camp.local_host._accumulator/SeasonSimulation.TICK_SECONDS
    for id: String in projection.get("sources",{}):
        if not props.has(id): continue
        var row: Dictionary=projection.sources[id]
        var living: Node3D=props[id].get_node("Living")
        living.visible=row.active or row.type=="coconut"
        living.rotation=Vector3.ZERO
        if row.type=="coconut":
            for child: Node3D in living.get_children():
                if child.name.begins_with("Fruit"): child.visible=row.active
            for action: Dictionary in projection.actions.values():
                if action.operation=="harvest" and action.target==id: living.rotation.z=sin((now-action.deadline)*TAU/float(action.cadence))*.035
    for id: String in projection.items:
        var row: Dictionary=projection.items[id]
        if row.state!="settling" or not props.has(id): continue
        var source: Dictionary=projection.sources[row.source]
        var phase := clampf(1.0-(row.settle_tick-now)/CampHarvesting.SETTLE,0,1)
        var origin := ground(source.position)+Vector3.UP*(2.2 if row.type=="coconut" else 1.2 if row.type=="bamboo" else .8)
        props[id].position=origin.lerp(rest_point(row.type,row.position),phase)+Vector3.UP*sin(phase*PI)*.25
        props[id].rotation.z=(1.0-phase)*PI/2 if row.type=="bamboo" else sin(phase*PI)*.4

func rest_point(type: String, position: Array) -> Vector3:
    var point := ground(position)
    var rotation := Basis(Vector3.UP,PI/2) if type=="bamboo" else Basis.IDENTITY
    var bounds: AABB=Transform3D(rotation,Vector3.ZERO)*GatheringVisual.bounds(type)
    var extents := bounds.size*.5
    var center := point+bounds.get_center()
    var height := point.y
    for offset: Vector3 in [Vector3(extents.x,0,extents.z),Vector3(-extents.x,0,-extents.z),Vector3(-extents.x,0,extents.z),Vector3(extents.x,0,-extents.z)]:
        height=maxf(height,camp.site.height(center.x+offset.x,center.z+offset.z))
    point.y=height
    return point

func refresh_presence() -> void:
    # Refresh from canonical state before every authoritative step, including catch-up.
    _view=camp.session.view("tonsai")
    projection=_view.get("gathering",{})
    _controlled=str(_view.controlled)
    for id: String in projection.get("actions",{}):
        var body := actor(id)
        if body!=null: check_presence(id,body,held(id),projection.actions[id])

func check_presence(id: String, body: CampHumanoidMotor, carry: String, action: Dictionary) -> void:
    var held_target: bool = action.target == carry and action.operation in ["place", "unload","tool.place","tool.return"]
    var accessible := safe(body) if held_target else reachable(body,action.target)
    if action.operation in ["tool.place","tool.return"]:
        accessible=accessible and clear_rest("machete",action.position if action.operation=="tool.place" else CampGathering.STOCKPILE)
    camp.local_host.gathering_presence(id,coords(body.global_position),safe(body),accessible,landing_clear(action.target) if action.operation=="harvest" else true)

## Informational eligibility query on a disposable ledger; authority executes again.
func unavailable(operation: String, id: String) -> String:
    if operation=="cancel": return ""
    if camp.player.locked or is_instance_valid(camp.partner): return "Finish the current interaction"
    var view := camp.session.view("tonsai")
    var carry := held(view.controlled)
    var held_target := id==carry and operation in ["place","unload","tool.place","tool.return"]
    var accessible := safe(camp.player) if held_target else reachable(camp.player,id)
    if operation=="tool.return": accessible=accessible and reachable(camp.player,"stockpile")
    if not accessible: return "Move within physical reach on safe ground"
    if operation in ["tool.place","tool.return"] and not clear_rest("machete",CampGathering.STOCKPILE if operation=="tool.return" else coords(camp.player.global_position)): return "Placement area blocked"
    if operation=="harvest":
        if not target(id).get("active",false): return "Depleted · regrows at dawn"
        if target(id).get("type")!="coconut" and not projection.get("tools",{}).has(carry): return "Machete required"
        if not landing_clear(id): return "Landing area blocked"
    var row := target(id)
    if operation in ["pickup","tool.pickup"] and not carry.is_empty(): return "Your hands are in use"
    if operation in ["pickup","tool.pickup"] and (row.get("carrier","")!="" or row.get("state","") in ["carried","settling"]): return "Object is in use or still moving"
    if operation=="insert":
        if not projection.items.has(carry): return "Carry a loose item first"
        var type: String = projection.items[carry].type
        if not CampGathering.COST.has(type): return "This item does not fit in a basket"
        if basket_load(id)+int(CampGathering.COST[type])>12: return "Basket capacity exceeded"
        if row.get("carrier","")!="": return "Basket is being carried"
    if operation=="unload" and row.get("contents",[]).is_empty(): return "Basket is empty"
    if operation in ["unload","deposit"] and not reachable(camp.player,"stockpile"): return "Move to the communal stockpile"
    for action: Dictionary in projection.get("actions",{}).values():
        if action.target==id: return "Object is reserved by an active task"
    var sim := camp.local_host._simulation
    if camp.local_host.controlled_activity().get("stage")!="waiting": return "Finish the current activity"
    var observation := {"location":"tonsai","target":id,"position":coords(camp.player.global_position),"accessible":true,"safe_land":true,"landing_clear":true}
    if not CampGathering.begin(sim.gathering_state.duplicate(true),sim.roster,str(view.controlled),operation,id,observation,sim.tick,sim.water_state.reservations): return "Unavailable · occupied, full, empty or hands in use"
    return ""
