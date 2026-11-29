class_name GatheringJobs
extends RefCounted
## Decision-boundary logistics. One bounded route per actor; no offscreen physics.
static func route(s: Dictionary, roster: Dictionary, inventory: Dictionary, actor: String, tick: int, skill: float) -> Dictionary:
    var tribe: String = roster[actor].tribe
    var origin: Array = s.positions[actor]
    var carry := CampGathering.held(s, actor)
    if s.has("harvesting") and s.harvesting.tools.has(carry):
        var source := harvest(s,roster,inventory,actor,skill)
        # Ready goods are useful immediately; safely free the shared hands first.
        var ready := resource(s,inventory,roster,actor,skill)
        if ready!="" and not worth_finishing(s,actor,source,ready): return job("tool.place",carry,origin,origin,tick,.95)
        if source!="": return job("harvest",source,CampHarvesting.approach(s.harvesting.sources[source]),origin,tick,.95)
        return job("tool.return",carry,CampGathering.STOCKPILE,origin,tick,.95)
    var basket_ids: Array = s.baskets.keys()
    basket_ids.sort()
    if s.baskets.has(carry):
        if not s.baskets[carry].contents.is_empty(): return job("unload",carry,CampGathering.STOCKPILE,origin,tick,lerpf(.95,.72,CampGathering.load_units(s,carry)/12.0))
        var source := resource(s, inventory, roster, actor, skill)
        return job("place",carry,s.items[source].position if source != "" else CampGathering.STOCKPILE,origin,tick,.95)
    if s.items.has(carry):
        var speed: float = {"coconut":.95,"wood":.9,"bamboo":.78,"palm_frond":.78}[s.items[carry].type]
        if CampGathering.COST.has(s.items[carry].type):
            for id: String in basket_ids:
                var basket: Dictionary = s.baskets[id]
                if basket.tribe == tribe and basket.carrier == "" and CampGathering.distance(origin,basket.position) <= 6 and CampGathering.load_units(s,id)+int(CampGathering.COST[s.items[carry].type]) <= 12 and not reserved(s,id):
                    return job("insert",id,basket.position,origin,tick,speed)
        return job("deposit","stockpile",CampGathering.STOCKPILE,origin,tick,speed)
    var chosen := resource(s,inventory,roster,actor,skill)
    for id: String in basket_ids:
        var basket: Dictionary = s.baskets[id]
        if basket.tribe != tribe or basket.carrier != "" or reserved(s,id): continue
        var units := CampGathering.load_units(s,id)
        if units > 0 and (units >= 6 or chosen == "" or CampGathering.distance(basket.position,s.items[chosen].position) > 8): return job("pickup",id,basket.position,origin,tick,1.0)
    if chosen!="" and s.has("harvesting"):
        var partial := harvest(s,roster,inventory,actor,skill)
        if partial!="" and s.harvesting.sources[partial].type=="coconut" and worth_finishing(s,actor,partial,chosen): chosen=""
    if chosen == "" and s.has("harvesting"):
        var source := harvest(s,roster,inventory,actor,skill)
        if source=="": return {}
        if s.harvesting.sources[source].type=="coconut": return job("harvest",source,CampHarvesting.approach(s.harvesting.sources[source]),origin,tick,1.0)
        var tools: Array=s.harvesting.tools.keys()
        tools.sort_custom(func(a: String,b: String) -> bool:
            var da := GatheringPaths.distance(origin,s.harvesting.tools[a].position)
            var db := GatheringPaths.distance(origin,s.harvesting.tools[b].position)
            return da<db if da!=db else a<b)
        for id: String in tools:
            if s.harvesting.tools[id].tribe==tribe and s.harvesting.tools[id].owner=="" and not reserved(s,id): return job("tool.pickup",id,s.harvesting.tools[id].position,origin,tick,1.0)
        return {}
    if chosen == "": return {}
    # Occasionally transport an earned empty communal basket to a distant site.
    if (tick + actor.hash()) % 5 == 0:
        for id: String in basket_ids:
            var b: Dictionary = s.baskets[id]
            if b.tribe == tribe and b.carrier == "" and b.contents.is_empty() and not reserved(s,id) and CampGathering.distance(origin,b.position) < 3 and CampGathering.distance(b.position,s.items[chosen].position) > 5:
                return job("pickup",id,b.position,origin,tick,1.0)
    return job("pickup",chosen,s.items[chosen].position,origin,tick,1.0)

static func reserved(s: Dictionary, target: String) -> bool:
    for a: Dictionary in s.actions.values():
        if a.target == target: return true
    for r: Dictionary in s.routes.values():
        if r.target == target: return true
    return false

static func resource(s: Dictionary, inventory: Dictionary, roster: Dictionary, actor: String, skill: float) -> String:
    var tribe: String = roster[actor].tribe
    var totals := CampGathering.zeros()
    for row: Dictionary in inventory[tribe].values():
        if totals.has(row.type): totals[row.type] += int(row.quantity)
    var members := PersonalWater.members(roster,actor).size()
    var best := ""
    var value := -INF
    # Sort nearby viable IDs once at decision boundary; evaluate at most eight.
    var ids: Array = s.items.keys().filter(func(id: String) -> bool: return s.items[id].tribe == tribe and s.items[id].state == "ground" and not reserved(s,id))
    ids.sort_custom(func(a: String,b: String) -> bool:
        var da := CampGathering.distance(s.positions[actor],s.items[a].position)
        var db := CampGathering.distance(s.positions[actor],s.items[b].position)
        return da < db if da != db else a < b)
    for id: String in ids.slice(0,8):
        var type: String = s.items[id].type
        var goal := members * (2 if type == "wood" else 1)
        if totals[type] >= goal: continue
        var score := float(goal-totals[type])/goal * (1.0+skill) / (1.0+CampGathering.distance(s.positions[actor],s.items[id].position)*.06)
        if score > value: best=id; value=score
    return best

static func job(operation: String, target: String, position: Array, origin: Array, tick: int, speed: float) -> Dictionary:
    return {"operation":operation, "target":target, "position":position.duplicate(), "stage":"travel", "deadline":tick+maxi(1,ceili(GatheringPaths.distance(origin,position)/(CampGathering.BASE_WALK_SPEED*SeasonSimulation.TICK_SECONDS*speed)))}

static func arrived(s: Dictionary, roster: Dictionary, actor: String, position: Array, safe: bool, tick: int, equipment: Dictionary, contact_ticks := CampHarvesting.CADENCE, landing_clear := false) -> bool:
    if not s.routes.has(actor): return false
    var r: Dictionary = s.routes[actor]
    if r.stage != "travel" or not safe or CampGathering.distance(position,r.position) > 1.5: return false
    var observation := {"location":roster[actor].location,"target":r.target,"position":position,"accessible":true,"safe_land":true,"landing_clear":landing_clear}
    if not CampGathering.begin(s,roster,actor,r.operation,r.target,observation,tick,equipment,contact_ticks):
        s.routes.erase(actor)
        return false
    s.positions[actor] = position.duplicate()
    r.stage = "occupied"
    r.deadline = s.actions[actor].deadline
    return true

static func harvest(s: Dictionary, roster: Dictionary, inventory: Dictionary, actor: String, skill: float) -> String:
    var tribe: String=roster[actor].tribe
    var totals := CampGathering.zeros()
    for row: Dictionary in inventory[tribe].values():
        if totals.has(row.type): totals[row.type]+=int(row.quantity)
    var carry := CampHarvesting.held(s.harvesting,actor)
    var available_tool := carry!=""
    for id: String in s.harvesting.tools:
        if s.harvesting.tools[id].tribe==tribe and s.harvesting.tools[id].owner=="" and not reserved(s,id): available_tool=true;break
    var best := ""
    var value := -INF
    var ids: Array=s.harvesting.sources.keys()
    ids.sort()
    for id: String in ids:
        var row: Dictionary=s.harvesting.sources[id]
        if row.tribe!=tribe or not row.active or reserved(s,id) or (row.type=="coconut" and carry!=""): continue
        if row.type!="coconut" and not available_tool: continue
        var goal := PersonalWater.members(roster,actor).size()*(2 if row.type=="wood" else 1)
        if int(totals[row.type])>=goal: continue
        var effort := maxi(0,int(CampHarvesting.CONTACTS[row.type])-int(row.contacts))*CampHarvesting.CADENCE
        var travel := GatheringPaths.distance(s.positions[actor],row.position)+GatheringPaths.distance(row.position,CampGathering.STOCKPILE)
        var score := float(goal-int(totals[row.type]))/goal*(1.0+skill)/(1.0+travel*.08+effort*.12)
        if int(row.contacts)>0: score*=1.5
        if score>value: value=score;best=id
    return best

static func worth_finishing(s: Dictionary, actor: String, source: String, ready: String) -> bool:
    if source=="" or ready=="": return false
    var row: Dictionary=s.harvesting.sources[source]
    if int(row.contacts)==0: return false
    var origin: Array=s.positions[actor]
    var speed := CampGathering.BASE_WALK_SPEED*SeasonSimulation.TICK_SECONDS
    var pickup_trip := (GatheringPaths.distance(origin,s.items[ready].position)+GatheringPaths.distance(s.items[ready].position,CampGathering.STOCKPILE))/speed+10
    var harvest_trip := (GatheringPaths.distance(origin,CampHarvesting.approach(row))+GatheringPaths.distance(CampHarvesting.landing(row,0),CampGathering.STOCKPILE))/speed+maxi(0,int(CampHarvesting.CONTACTS[row.type])-int(row.contacts))*CampHarvesting.CADENCE+CampHarvesting.SETTLE+15
    # Ready cargo retains preference unless finishing partial work is clearly cheaper.
    return harvest_trip<pickup_trip*.85
