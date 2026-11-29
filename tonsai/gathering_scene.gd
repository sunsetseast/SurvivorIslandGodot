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

func _ready() -> void:
    process_priority = 2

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
    if destination.distance_to(body.global_position) > (2.0 if id == "stockpile" else CampGathering.HAND_REACH): return false
    var query := PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP*.8, destination + Vector3.UP*.3, 1|4)
    query.exclude = [body.get_rid()]
    return body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func target(id: String) -> Dictionary:
    if id == "stockpile": return {"position":CampGathering.STOCKPILE}
    return projection.get("items", {}).get(id, projection.get("baskets", {}).get(id, {}))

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
        camp.local_host.report_gathering_position(id,coords(body.global_position),safe(body))
        var carry := held(id)
        if not carry.is_empty() and (body.swimming() or camp.terrain.water.depth_at(body.global_position)>.4):
            # The last position was recorded only after land/nav validation. Keep the
            # same object/contents there if gravity or restored motion crosses water.
            camp.local_host.release_unsafe_gathering_load(id)
            body.carry_blocks_water=false
            body.carry_blocks_sprint=false
            return
        var type := "basket" if projection.baskets.has(carry) else str(projection.items.get(carry, {}).get("type", ""))
        body.carry_blocks_water = not carry.is_empty()
        body.carry_blocks_sprint = not carry.is_empty()
        var load := basket_load(carry) if type == "basket" else 0
        body.movement_speed_multiplier = lerpf(.95,.72,load/12.0) if type == "basket" else .95 if type == "coconut" else .9 if type == "wood" else .78 if not type.is_empty() else 1.0
        var action: Dictionary = projection.actions.get(id, {})
        if not action.is_empty():
            var held_target: bool = action.target == carry and action.operation in ["place", "unload"]
            camp.local_host.gathering_presence(id, coords(body.global_position), safe(body), (safe(body) if held_target else reachable(body, action.target)))
        var modifier: GatheringGrip = modifiers.get(id)
        if modifier == null:
            modifier = GatheringGrip.new()
            body.presentation.skeleton.add_child(modifier)
            modifiers[id] = modifier
        modifier.active = body.global_position.distance_to(camp.player.global_position) < 32
        var goal := 0.0
        if not action.is_empty(): goal = smoothstep(0,1,1.0 - maxf(0,float(action.deadline) - camp.local_host.current_tick())/5.0)
        _bend[id] = move_toward(float(_bend.get(id,0)),goal,delta*4)
        modifier.bend = _bend[id]
        modifier.forward_direction=Vector3(sin(body.travel_heading),0,cos(body.travel_heading))
        modifier.grips.clear()
        if not carry.is_empty() and props.has(carry):
            var prop: Node3D = props[carry]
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
            for grip: Vector3 in GatheringVisual.grip(type): modifier.grips.append(prop.to_global(grip))
        elif not action.is_empty() and action.operation in ["pickup","unload"] and props.has(action.target):
            var prop: Node3D = props[action.target]
            var resource := "basket" if projection.baskets.has(action.target) else str(projection.items[action.target].type)
            if resource=="bamboo": modifier.grips.append(prop.to_global(Vector3(0,.12,0)))
            else:
                for grip: Vector3 in GatheringVisual.grip(resource): modifier.grips.append(prop.to_global(grip))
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
    for field: String in ["items", "baskets"]:
        for id: String in projection[field]:
            alive[id] = true
            var row: Dictionary = projection[field][id]
            var type := "basket" if field == "baskets" else str(row.type)
            if not props.has(id):
                props[id] = GatheringVisual.make(type)
                add_child(props[id])
            var node: Node3D = props[id]
            if field == "baskets" and row.carrier == "" or field == "items" and row.state == "ground":
                node.scale = Vector3.ONE
                node.position = ground(row.position)
                node.rotation = Vector3(0,PI/2 if type=="bamboo" else 0,0)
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
    if projection.actions.has(id): return {"operation":"cancel", "target":"", "label":"Cancel gathering"}
    var carry := held(id)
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
    return best

func perform(value: Dictionary) -> Dictionary:
    if value.is_empty(): return {}
    var view := camp.session.view("tonsai")
    var carry := held(view.controlled)
    var held_target: bool = value.target == carry and value.operation in ["place", "unload"]
    if value.operation in ["pickup","insert"] and not target(value.target).is_empty():
        var toward := ground(target(value.target).position) - camp.player.global_position
        camp.player.set_heading(atan2(toward.x,toward.z))
    camp.local_host.observe_gathering(value.target,coords(camp.player.global_position),safe(camp.player) if held_target else reachable(camp.player,value.target),safe(camp.player))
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
