class_name CampHarvesting
extends RefCounted
## Scene-free harvesting domain. Outputs enter CampGathering's single goods ledger.
## The physical adapter supplies the entire validated landing template, never yield.
const VERSION := 1
const CONTACTS := {"bamboo":4, "wood":3, "coconut":2, "palm_frond":2}
const COUNTS := {"bamboo":[4,6], "wood":[3,4], "coconut":[3,4], "palm_frond":[3,4]}
const YIELDS := {"bamboo":[2,3], "wood":[2,4], "coconut":[1,3], "palm_frond":[1,2]}
const DAYS := {"bamboo":[5,8], "wood":[3,5], "coconut":[2,4], "palm_frond":[3,5]}
const CADENCE := 6
const SETTLE := 4

static func tool_id(tribe: String, instance: String, index: int) -> String:
    return "tool-" + (tribe+":"+instance+":"+str(index)).sha256_text().left(24)

static func output_id(source: String, generation: int, ordinal: int) -> String:
    return "harvest-" + (source+":"+str(generation)+":"+str(ordinal)).sha256_text().left(24)

static func roll(id: String, generation: int, domain: String, bounds: Array) -> int:
    return int(bounds[0]) + ("survivor:harvest-v1:"+domain+":"+id+":"+str(generation)).sha256_text().left(12).hex_to_int() % (int(bounds[1])-int(bounds[0])+1)

static func initial(roster: Dictionary, inventory: Dictionary, day: int) -> Dictionary:
    var h := {"version":VERSION,"sources":{},"tools":{},"labor":{},"production":{},"produced":{},"events":[],"sequence":0,"dawn":day,"initialized_day":day}
    for actor: String in roster:
        h.labor[actor] = CampGathering.zeros()
        h.production[actor] = CampGathering.zeros()
    for tribe: String in inventory:
        h.produced[tribe] = CampGathering.zeros()
        var large := int(roster.values().filter(func(p: Dictionary) -> bool: return p.tribe == tribe).size() > 6)
        for type: String in CONTACTS:
            for index in int(COUNTS[type][large]):
                var id := tribe+":harvest:"+type+":"+str(index)
                # Curated anchors: full output footprints verified against Tonsai land/nav/collision.
                var base: Array = CampGathering.SITES[index % CampGathering.SITES.size()]
                if index==0 and type=="bamboo": base=[base[0],base[1]-2.0]
                if index==4 and type=="bamboo": base=[-28.0,base[1]]
                if index==2 and type=="bamboo": base=[base[0]-2.0,base[1]-1.0]
                if index==0 and type in ["wood","coconut"]: base=[-23.0,base[1]]
                h.sources[id] = {"tribe":tribe,"type":type,"position":[base[0]+3.0,0.0,base[1]+index*1.5+CONTACTS.keys().find(type)*4.0],"generation":1,"contacts":0,"active":true,"due":day,"produced":0,"depleted_day":0}
        for instance: String in inventory[tribe]:
            var row: Dictionary = inventory[tribe][instance]
            if row.type != "machete" or row.source not in ["starting_equipment","marooning"]: continue
            if row.source=="marooning" and not SurvivorOpeningHandoff.instances().has(instance): continue
            for index in int(row.quantity):
                h.tools[tool_id(tribe,instance,index)] = {"tribe":tribe,"instance":instance,"index":index,"state":"storage","owner":"","position":CampGathering.STOCKPILE.duplicate()}
    return h

static func cadence(attributes: Dictionary, condition: Dictionary) -> int:
    # Quantize ratings once, then calculate bounded integer contact ticks.
    var strength := roundi(LivingCampRules.rating(attributes,"strength")*1000)
    var endurance := roundi(LivingCampRules.rating(attributes,"endurance")*1000)
    var drive := 1100-roundi(LivingCampRules.rating(attributes,"laziness")*1000)
    var skill := (4*strength+3*endurance+3*drive)/10
    var minimum := mini(int(condition.energy),mini(int(condition.hydration),int(condition.nutrition)))
    var condition_milli := 500+500*minimum/LivingCampRules.MAXIMUM
    var effort_milli := (750+skill/2)*condition_milli/1000
    return clampi((CADENCE*1000+effort_milli-1)/effort_milli,4,12)

static func held(h: Dictionary, actor: String) -> String:
    for id: String in h.tools:
        if h.tools[id].owner == actor: return id
    return ""

static func begin(s: Dictionary, roster: Dictionary, actor: String, operation: String, id: String, observation: Dictionary, tick: int, equipment: Dictionary, contact_ticks := CADENCE) -> bool:
    var h: Dictionary = s.harvesting
    if contact_ticks<4 or contact_ticks>12: return false
    if not roster.has(actor) or roster[actor].status != "active" or equipment.has(actor) or s.actions.has(actor): return false
    var row: Dictionary = h.sources.get(id,h.tools.get(id,{}))
    if row.is_empty() or row.tribe != roster[actor].tribe or observation.get("location") != roster[actor].location or observation.get("target") != id or observation.get("accessible") != true or observation.get("safe_land") != true or not CampGathering.point(observation.get("position")): return false
    var carry := CampGathering.held(s,actor)
    if CampGathering.distance(observation.position,row.position) > 2.0 and not (carry == id and operation in ["tool.place","tool.return"]): return false
    for action: Dictionary in s.actions.values():
        if action.target == id: return false
    match operation:
        "harvest":
            if not h.sources.has(id) or not row.active or observation.get("landing_clear")!=true: return false
            if row.type == "coconut":
                if carry != "": return false
            elif not h.tools.has(carry): return false
        "tool.pickup":
            if not h.tools.has(id) or carry != "" or row.state not in ["storage","ground"] or CampGathering.distance(observation.position,row.position) > CampGathering.HAND_REACH: return false
        "tool.place", "tool.return":
            if not h.tools.has(id) or carry != id: return false
            if operation == "tool.return" and CampGathering.distance(observation.position,CampGathering.STOCKPILE) > 2.0: return false
        _: return false
    s.positions[actor] = observation.position.duplicate()
    s.actions[actor] = {"operation":operation,"target":id,"held":carry,"position":observation.position.duplicate(),"deadline":tick+(contact_ticks if operation == "harvest" else 5)}
    if operation=="harvest": s.actions[actor]["cadence"]=contact_ticks
    return true

static func complete(s: Dictionary, roster: Dictionary, actor: String, tick: int, day: int) -> bool:
    if not s.actions.has(actor) or tick < int(s.actions[actor].deadline): return false
    var a: Dictionary = s.actions[actor]
    s.actions.erase(actor)
    if not roster.has(actor) or roster[actor].status != "active" or CampGathering.held(s,actor) != a.held: return false
    var h: Dictionary = s.harvesting
    if a.operation != "harvest":
        if not h.tools.has(a.target): return false
        var tool: Dictionary = h.tools[a.target]
        match a.operation:
            "tool.pickup":
                if tool.owner != "" or tool.state not in ["storage","ground"]: return false
                tool.state = "carried"
                tool.owner = actor
            "tool.place", "tool.return":
                if tool.owner != actor: return false
                tool.state = "storage" if a.operation == "tool.return" else "ground"
                tool.owner = ""
                tool.position = CampGathering.STOCKPILE.duplicate() if a.operation == "tool.return" else a.position.duplicate()
            _: return false
        return true
    var row: Dictionary = h.sources.get(a.target,{})
    if row.is_empty() or not row.active: return false
    var type: String = row.type
    if (a.held != "" if type == "coconut" else not h.tools.has(a.held)): return false
    # Each contact is retained; a blocked final production can retry without labor.
    if int(row.contacts) < int(CONTACTS[type]):
        if int(h.labor[actor][type]) >= CampGathering.LIMIT or int(h.sequence) >= CampGathering.LIMIT: return false
        row.contacts += 1
        h.labor[actor][type] += 1
        event(h,actor,a.target,"contact",1,tick,day)
    if row.contacts != CONTACTS[type]: return true
    return produce(s,actor,a.target,tick,day)

static func approach(row: Dictionary) -> Array:
    return [float(row.position[0]),float(row.position[1]),float(row.position[2])-(.45 if row.type=="coconut" else .65)]

static func landing(row: Dictionary, ordinal: int) -> Array:
    if row.type=="bamboo":
        return [float(row.position[0])+1.5+ordinal*.65,float(row.position[1]),float(row.position[2])+1.5]
    if row.type=="palm_frond":
        return [float(row.position[0])+1.5,float(row.position[1]),float(row.position[2])+1.5+ordinal*1.4]
    return [float(row.position[0])+(ordinal+1)*.65,float(row.position[1]),float(row.position[2])+1.0]

# Conservative XZ bounds of existing ground meshes, including the pole's 90° yaw.
# Shared by physical validation and scene-free production; no new save fields.
const FOOTPRINTS := {"bamboo":Rect2(-.061,-1.213,.122,2.426),"palm_frond":Rect2(-.732,-.502,1.464,1.004),"wood":Rect2(-.231,-.08,.462,.16),"coconut":Rect2(-.116,-.109,.232,.218)}
static func space_clear(items: Dictionary, tribe: String, type: String, position: Array) -> bool:
    if not FOOTPRINTS.has(type): return true
    var proposed: Rect2=FOOTPRINTS[type]
    proposed.position+=Vector2(position[0],position[2])
    for item: Dictionary in items.values():
        if item.tribe!=tribe or item.state not in ["ground","settling"]: continue
        var occupied: Rect2=FOOTPRINTS[item.type]
        occupied.position+=Vector2(item.position[0],item.position[2])
        if proposed.intersects(occupied) or CampGathering.distance(position,item.position)<.45: return false
    return true

static func produce(s: Dictionary, actor: String, id: String, tick: int, day: int) -> bool:
    var h: Dictionary = s.harvesting
    var row: Dictionary = h.sources[id]
    var type: String = row.type
    var count := roll(id,int(row.generation),"yield",YIELDS[type])
    if s.items.size()+count > CampGathering.MAX_ACTIVE or int(h.sequence) >= CampGathering.LIMIT or int(row.generation) >= CampGathering.LIMIT: return false
    for total: Dictionary in [s.produced[row.tribe],h.produced[row.tribe],h.production[actor]]:
        if int(total[type]) > CampGathering.LIMIT-count: return false
    var outputs := {}
    for ordinal in count:
        var key := output_id(id,int(row.generation),ordinal)
        var position := landing(row,ordinal)
        if s.items.has(key) or not CampGathering.point(position): return false
        if not space_clear(s.items,row.tribe,type,position) or not space_clear(outputs,row.tribe,type,position): return false
        outputs[key] = {"source":id,"generation":row.generation,"tribe":row.tribe,"type":type,"state":"settling","owner":"","collector":"","position":position,"ordinal":ordinal,"producer":actor,"settle_tick":tick+SETTLE}
    s.items.merge(outputs)
    s.produced[row.tribe][type] += count
    h.produced[row.tribe][type] += count
    h.production[actor][type] += count
    row.produced += count
    row.active = false
    row.depleted_day=day
    row.due = day+roll(id,int(row.generation),"due",DAYS[type])
    event(h,actor,id,"production",count,tick,day)
    return true

static func event(h: Dictionary, actor: String, source: String, kind: String, amount: int, tick: int, day: int) -> void:
    h.sequence += 1
    h.events.append({"id":h.sequence,"actor":actor,"source":source,"kind":kind,"amount":amount,"tick":tick,"day":day})
    while h.events.size() > 128: h.events.pop_front()

static func advance(s: Dictionary, tick: int, day: int) -> void:
    var h: Dictionary = s.harvesting
    for item: Dictionary in s.items.values():
        if item.state == "settling" and tick >= int(item.settle_tick): item.state = "ground"
    if day <= int(h.dawn): return
    h.dawn = day
    var budgets := {}
    var ids: Array = h.sources.keys()
    ids.sort_custom(func(a: String,b: String) -> bool: return int(h.sources[a].due)<int(h.sources[b].due) if h.sources[a].due != h.sources[b].due else a<b)
    for id: String in ids:
        var row: Dictionary = h.sources[id]
        var key: String = row.tribe+":"+row.type
        if row.active or int(row.due)>day or budgets.has(key) or int(row.generation)>=CampGathering.LIMIT: continue
        row.generation += 1
        row.contacts = 0
        row.active = true
        budgets[key] = true

static func valid(h: Variant, s: Dictionary, roster: Dictionary, inventory: Dictionary, day: int, tick: int) -> bool:
    if h is not Dictionary or h.size()!=10 or h.get("version")!=VERSION: return false
    if not GameStateData.integer(h.get("initialized_day"),1,day): return false
    var template := initial(roster,inventory,int(h.initialized_day))
    for field: String in ["sources","tools","labor","production","produced"]:
        if h.get(field) is not Dictionary or h[field].size()!=template[field].size(): return false
    if not GameStateData.integer(h.get("dawn"),maxi(int(h.initialized_day),day-1),day) or not GameStateData.integer(h.get("sequence"),0,CampGathering.LIMIT) or h.get("events") is not Array or h.events.size()!=mini(int(h.sequence),128): return false
    var contacts := CampGathering.zeros()
    var labor := CampGathering.zeros()
    var produced := {}
    var credited := {}
    for tribe: String in inventory:
        produced[tribe]=CampGathering.zeros()
        credited[tribe]=CampGathering.zeros()
    for id: String in template.sources:
        var row: Variant = h.sources.get(id)
        if row is not Dictionary or row.size()!=9: return false
        for field: String in ["tribe","type","position"]:
            if field=="position":
                if not CampGathering.point(row.get(field)) or Vector3(row.position[0],row.position[1],row.position[2])!=Vector3(template.sources[id].position[0],template.sources[id].position[1],template.sources[id].position[2]): return false
            elif row.get(field)!=template.sources[id][field]: return false
        var type: String = row.type
        if row.get("active") is not bool or not GameStateData.integer(row.get("generation"),1,CampGathering.LIMIT) or not GameStateData.integer(row.get("contacts"),0,CONTACTS[type]) or not GameStateData.integer(row.get("due"),1,day+int(DAYS[type][1])) or not GameStateData.integer(row.get("produced"),0,CampGathering.LIMIT): return false
        if not GameStateData.integer(row.get("depleted_day"),0,day): return false
        if row.active and row.generation==1:
            if row.depleted_day!=0 or row.due!=h.initialized_day: return false
        else:
            var generation := int(row.generation)-int(row.active)
            if int(row.depleted_day)<int(h.initialized_day) or int(row.due)!=int(row.depleted_day)+roll(id,generation,"due",DAYS[type]): return false
        if int(row.generation)>1+(day-int(h.initialized_day))/int(DAYS[type][0]): return false
        if row.active and int(row.generation)>1 and int(row.due)>day: return false
        if not row.active and row.contacts!=CONTACTS[type]: return false
        var cycles := int(row.generation)-int(row.active)
        if int(row.produced)<cycles*int(YIELDS[type][0]) or int(row.produced)>cycles*int(YIELDS[type][1]): return false
        contacts[type] += (int(row.generation)-1)*int(CONTACTS[type])+int(row.contacts)
        produced[row.tribe][type] += int(row.produced)
    for actor: String in roster:
        for field: String in ["labor","production"]:
            var row: Variant = h[field].get(actor)
            if row is not Dictionary or row.size()!=4: return false
            for type: String in CONTACTS:
                if not GameStateData.integer(row.get(type),0,CampGathering.LIMIT): return false
                if field=="labor": labor[type]+=int(row[type])
                else: credited[roster[actor].tribe][type]+=int(row[type])
    if contacts!=labor or produced!=h.produced or credited!=produced: return false
    var carriers := {}
    for actor: String in roster:
        for row: Dictionary in s.items.values():
            if row.state=="carried" and row.owner==actor: carriers[actor]=true
        for row: Dictionary in s.baskets.values():
            if row.carrier==actor: carriers[actor]=true
    for id: String in template.tools:
        var row: Variant = h.tools.get(id)
        if row is not Dictionary or row.size()!=6 or not CampGathering.point(row.get("position")) or row.get("state") not in ["storage","ground","carried"]: return false
        for field: String in ["tribe","instance","index"]:
            if row.get(field)!=template.tools[id][field]: return false
        if row.state=="carried":
            if not roster.has(row.get("owner")) or roster[row.owner].tribe!=row.tribe or roster[row.owner].status!="active" or carriers.has(row.owner): return false
            carriers[row.owner]=true
        elif row.get("owner")!="": return false
        if row.state=="storage" and Vector3(row.position[0],row.position[1],row.position[2])!=Vector3(CampGathering.STOCKPILE[0],CampGathering.STOCKPILE[1],CampGathering.STOCKPILE[2]): return false
    var expected_sequence := 0
    for type: String in CONTACTS: expected_sequence+=int(labor[type])
    for row: Dictionary in h.sources.values(): expected_sequence+=int(row.generation)-int(row.active)
    if expected_sequence!=h.sequence: return false
    var previous := maxi(0,int(h.sequence)-128)
    for e: Variant in h.events:
        if e is not Dictionary or e.size()!=7 or e.get("id")!=previous+1 or not roster.has(e.get("actor")) or not h.sources.has(e.get("source")) or roster[e.actor].tribe!=h.sources[e.source].tribe or e.get("kind") not in ["contact","production"] or not GameStateData.integer(e.get("tick"),0,tick) or not GameStateData.integer(e.get("day"),1,day): return false
        if not GameStateData.integer(e.get("amount"),1,1 if e.kind=="contact" else int(YIELDS[h.sources[e.source].type][1])): return false
        previous+=1
    return true

static func valid_item(id: String, row: Dictionary, h: Dictionary, roster: Dictionary, tick: int) -> bool:
    var source: Dictionary = h.sources.get(str(row.get("source")),{})
    if row.size()!=11 or source.is_empty() or row.get("tribe")!=source.tribe or row.get("type")!=source.type or not GameStateData.integer(row.get("generation"),1,source.generation) or not GameStateData.integer(row.get("ordinal"),0,roll(row.source,int(row.generation),"yield",YIELDS[source.type])-1) or not GameStateData.integer(row.get("settle_tick"),SETTLE,tick+SETTLE): return false
    if id!=output_id(row.source,int(row.generation),int(row.ordinal)) or not roster.has(row.get("producer")) or roster[row.producer].tribe!=row.tribe: return false
    if int(row.generation)==int(source.generation) and source.active: return false
    if row.get("collector")=="":
        if not CampGathering.point(row.get("position")): return false
        var expected := landing(source,int(row.ordinal))
        if Vector3(row.position[0],row.position[1],row.position[2])!=Vector3(expected[0],expected[1],expected[2]): return false
        if row.get("state")=="ground" and int(row.settle_tick)>tick: return false
    if row.get("state")=="settling" and (int(row.settle_tick)<=tick or row.get("collector")!="" or row.get("owner")!=""): return false
    return true
