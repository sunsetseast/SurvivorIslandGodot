class_name GatheringJobs
extends RefCounted
## Decision-boundary logistics. One bounded route per actor; no offscreen physics.
static func route(s: Dictionary, roster: Dictionary, inventory: Dictionary, actor: String, tick: int, skill: float) -> Dictionary:
    var tribe: String = roster[actor].tribe
    var origin: Array = s.positions[actor]
    var carry := CampGathering.held(s, actor)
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

static func arrived(s: Dictionary, roster: Dictionary, actor: String, position: Array, safe: bool, tick: int, equipment: Dictionary) -> bool:
    if not s.routes.has(actor): return false
    var r: Dictionary = s.routes[actor]
    if r.stage != "travel" or not safe or CampGathering.distance(position,r.position) > 1.5: return false
    var observation := {"location":roster[actor].location,"target":r.target,"position":position,"accessible":true,"safe_land":true}
    if not CampGathering.begin(s,roster,actor,r.operation,r.target,observation,tick,equipment):
        s.routes.erase(actor)
        return false
    s.positions[actor] = position.duplicate()
    r.stage = "occupied"
    r.deadline = tick + 5
    return true
