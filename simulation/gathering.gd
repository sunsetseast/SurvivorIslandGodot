class_name CampGathering
extends RefCounted
## Bounded physical goods ledger. All mutations are owned by SeasonSimulation.
const MANIFEST_VERSION := 1
const TYPES := ["coconut", "wood", "bamboo", "palm_frond"]
const COST := {"coconut":2, "wood":3}
const HAND_REACH := .5
const BASE_WALK_SPEED := 1.96
const MAX_ACTIVE := 256
const LIMIT := 1_000_000_000
const STOCKPILE := [2.0, 0.0, -39.6]
const SITES := [[-12.0, -40.0], [-23.0, -28.0], [22.0, -27.0], [30.0, -15.0]]
const COUNTS := {"coconut":[6,9], "wood":[8,12], "bamboo":[3,4], "palm_frond":[5,7]}

static func initial(roster: Dictionary, inventory: Dictionary, day: int) -> Dictionary:
    var s := {"manifest_version":MANIFEST_VERSION, "routes":{}, "positions":{}, "sources":{}, "items":{}, "baskets":{}, "actions":{}, "statistics":{}, "produced":{}, "delivered":{}, "events":[], "sequence":0, "dawn":day}
    for actor: String in roster:
        s.positions[actor] = STOCKPILE.duplicate()
        s.statistics[actor] = {"gathered":zeros(), "delivered":zeros(), "trips":0}
    for tribe: String in inventory:
        s.produced[tribe] = zeros()
        s.delivered[tribe] = zeros()
        var members := roster.values().filter(func(p: Dictionary) -> bool: return p.tribe == tribe)
        var large := int(members.size() > 6)
        for type: String in TYPES:
            for index in int(COUNTS[type][large]):
                var site: Array = SITES[index % SITES.size()]
                var site_count := 2 if type in ["coconut","palm_frond","bamboo"] else SITES.size()
                if type == "bamboo": site = [[24.0,-25.0],[30.0,-15.0]][index%2]
                if type in ["coconut","palm_frond"]: site = [[18.0,-23.0],[-18.0,-5.0]][index % 2]
                var id := tribe + ":" + type + ":" + str(index)
                s.sources[id] = {"tribe":tribe, "type":type, "position":[site[0] + (index / site_count) * 1.5, 0.0, site[1] + TYPES.find(type) * 1.25], "generation":0, "available":false, "due":day}
                spawn(s, id)
        for id: String in inventory[tribe]:
            var row: Dictionary = inventory[tribe][id]
            if row.type != "basket" or row.source != "marooning" or not SurvivorOpeningHandoff.instances().has(id): continue
            for index in mini(64, int(row.quantity)):
                var key := basket_id(tribe, id, index)
                s.baskets[key] = {"tribe":tribe, "instance":id, "index":index, "carrier":"", "position":STOCKPILE.duplicate(), "contents":[]}
    return s

static func zeros() -> Dictionary:
    return {"coconut":0, "wood":0, "bamboo":0, "palm_frond":0}

static func basket_id(tribe: String, instance: String, index: int) -> String:
    return "basket-" + (tribe + ":" + instance + ":" + str(index)).sha256_text().left(24)

static func item_id(source: String, generation: int) -> String:
    return "world-" + (source + ":" + str(generation)).sha256_text().left(24)

static func spawn(s: Dictionary, id: String) -> void:
    var source: Dictionary = s.sources[id]
    if s.items.size() >= MAX_ACTIVE or int(source.generation) >= LIMIT or int(s.produced[source.tribe][source.type]) >= LIMIT: return
    source.generation = int(source.generation) + 1
    source.available = true
    s.items[item_id(id, source.generation)] = {"source":id, "generation":source.generation, "tribe":source.tribe, "type":source.type, "state":"ground", "owner":"", "collector":"", "position":source.position.duplicate()}
    s.produced[source.tribe][source.type] += 1

static func dawn(s: Dictionary, day: int, roster: Dictionary) -> void:
    if day <= int(s.dawn): return
    s.dawn = day
    var budgets := {}
    for tribe: String in s.produced:
        var large := roster.values().filter(func(p: Dictionary) -> bool: return p.tribe == tribe).size() > 6
        budgets[tribe] = {"coconut":4 if large else 3,"wood":4 if large else 3,"bamboo":1,"palm_frond":3 if large else 2}
    # Oldest eligible slot wins even at the shared active cap. Neither dictionary
    # insertion order nor JSON key sorting may change the replenished source.
    var due: Array = s.sources.keys().filter(func(id: String) -> bool: return not s.sources[id].available and int(s.sources[id].due) <= day)
    due.sort_custom(func(a: String,b: String) -> bool: return int(s.sources[a].due)<int(s.sources[b].due) if s.sources[a].due!=s.sources[b].due else a<b)
    for id: String in due:
        if s.items.size() >= MAX_ACTIVE: break
        var source: Dictionary = s.sources[id]
        if int(budgets[source.tribe][source.type]) <= 0: continue
        var before: int = s.items.size()
        spawn(s,id)
        if s.items.size() > before: budgets[source.tribe][source.type] -= 1

static func held(s: Dictionary, actor: String) -> String:
    if s.has("harvesting"):
        var tool := CampHarvesting.held(s.harvesting,actor)
        if tool != "": return tool
    for id: String in s.items:
        if s.items[id].state == "carried" and s.items[id].owner == actor: return id
    for id: String in s.baskets:
        if s.baskets[id].carrier == actor: return id
    return ""

static func load_units(s: Dictionary, basket: String) -> int:
    var result := 0
    for id: String in s.baskets[basket].contents: result += int(COST[s.items[id].type])
    return result

static func point(value: Variant) -> bool:
    if value is not Array or value.size() != 3: return false
    for n: Variant in value:
        if not GameStateData.number(n, -1000, 1000): return false
    return true

static func distance(a: Array, b: Array) -> float:
    return Vector2(float(a[0]) - float(b[0]), float(a[2]) - float(b[2])).length()

static func target(s: Dictionary, id: String) -> Dictionary:
    if id == "stockpile": return {"position":STOCKPILE}
    if s.has("harvesting"):
        if s.harvesting.tools.has(id): return s.harvesting.tools[id]
        if s.harvesting.sources.has(id): return s.harvesting.sources[id]
    return s.items.get(id, s.baskets.get(id, {}))

static func cancel(s: Dictionary, actor: String) -> void:
    s.actions.erase(actor)

static func begin(s: Dictionary, roster: Dictionary, actor: String, operation: String, id: String, observation: Dictionary, tick: int, equipment: Dictionary, contact_ticks := CampHarvesting.CADENCE) -> bool:
    if s.has("harvesting") and (operation == "harvest" or operation.begins_with("tool.")):
        return CampHarvesting.begin(s,roster,actor,operation,id,observation,tick,equipment,contact_ticks)
    if not roster.has(actor) or roster[actor].status != "active" or s.actions.has(actor) or equipment.has(actor): return false
    if s.has("harvesting") and (s.harvesting.sources.has(id) or s.harvesting.tools.has(id)): return false
    var row := target(s, id)
    if row.is_empty() or observation.get("location") != roster[actor].location or observation.get("target") != id or observation.get("accessible") != true or observation.get("safe_land") != true or not point(observation.get("position")) or distance(observation.position, row.position) > (HAND_REACH if operation in ["pickup","insert"] else 2.0) and not (held(s, actor) == id and operation in ["place", "unload"]): return false
    if row.get("tribe", roster[actor].tribe) != roster[actor].tribe: return false
    var carry := held(s, actor)
    match operation:
        "pickup":
            if carry != "" or id == "stockpile" or row.get("state", "ground") != "ground" or row.get("carrier", "") != "": return false
            for action: Dictionary in s.actions.values():
                if action.target == id: return false
        "place":
            if carry == "" or carry != id: return false
        "insert":
            if not s.items.has(carry) or not s.baskets.has(id) or row.carrier != "" or not COST.has(s.items[carry].type) or load_units(s, id) + int(COST[s.items[carry].type]) > 12: return false
            for action: Dictionary in s.actions.values():
                if action.target == id and action.operation in ["pickup", "unload"]: return false
        "deposit":
            if id != "stockpile" or not s.items.has(carry): return false
        "unload":
            if not s.baskets.has(id) or row.contents.is_empty() or row.carrier not in ["", actor] or distance(observation.position, STOCKPILE) > 2 or (row.carrier == "" and distance(row.position, STOCKPILE) > 2): return false
            for action: Dictionary in s.actions.values():
                if action.target == id: return false
        _: return false
    s.positions[actor] = observation.position.duplicate()
    s.actions[actor] = {"operation":operation, "target":id, "held":carry, "position":observation.position.duplicate(), "deadline":tick + 5}
    return true

static func complete(s: Dictionary, roster: Dictionary, actor: String, tick: int, day: int, inventory: Dictionary, ledger: Dictionary, season: String) -> bool:
    if not s.actions.has(actor) or tick < int(s.actions[actor].deadline): return false
    if s.has("harvesting") and (s.actions[actor].operation == "harvest" or str(s.actions[actor].operation).begins_with("tool.")):
        return CampHarvesting.complete(s,roster,actor,tick,day)
    var action: Dictionary = s.actions[actor]
    s.actions.erase(actor)
    var id: String = action.target
    var row := target(s, id)
    if row.is_empty() or held(s, actor) != action.held: return false
    var carry: String = action.held
    match action.operation:
        "pickup":
            if held(s, actor) != "" or row.get("carrier", "") != "" or row.get("state", "ground") != "ground": return false
            if s.baskets.has(id): row.carrier = actor
            else:
                row.state = "carried"
                row.owner = actor
                if row.collector == "": row.collector = actor
                var source: Dictionary = s.sources.get(row.source,{})
                if not source.is_empty() and source.available and item_id(row.source, source.generation) == id:
                    source.available = false
                    source.due = day + 2
        "place":
            row.position = action.position.duplicate()
            if s.baskets.has(id): row.carrier = ""
            else:
                row.state = "ground"
                row.owner = ""
        "insert":
            if row.carrier != "" or not s.items.has(carry) or load_units(s, id) + int(COST[s.items[carry].type]) > 12: return false
            s.items[carry].state = "in_basket"
            s.items[carry].owner = id
            row.contents.append(carry)
        "deposit", "unload":
            var ids: Array = [carry] if action.operation == "deposit" else row.contents.duplicate()
            if ids.is_empty(): return false
            # Preflight stock, sequence and ALL statistics on copies. Commit once.
            var stock := inventory.duplicate(true)
            var sequence := ledger.duplicate(true)
            var stats: Dictionary = s.statistics.duplicate(true)
            var delivered: Dictionary = s.delivered.duplicate(true)
            var events: Array = []
            var tribe: String = roster[actor].tribe
            if int(s.sequence) > LIMIT - ids.size() or int(stats[actor].trips) >= LIMIT: return false
            for item: String in ids:
                var resource: Dictionary = s.items[item]
                var type: String = resource.type
                var collector: String = resource.collector
                if int(stats[collector].gathered[type]) >= LIMIT or int(stats[actor].delivered[type]) >= LIMIT or int(delivered[tribe][type]) >= LIMIT: return false
                if not CampResources.transact(stock, sequence, season, tribe, int(sequence.sequence) + 1, "acquire", {"type":type, "quantity":1, "source":"camp_gameplay"}, true, true): return false
                stats[collector].gathered[type] += 1
                stats[actor].delivered[type] += 1
                delivered[tribe][type] += 1
                events.append({"id":int(s.sequence) + events.size() + 1, "tick":tick, "day":day, "location":roster[actor].location, "tribe":tribe, "resource":type, "amount":1, "collector":collector, "transporter":actor})
            stats[actor].trips += 1
            inventory.clear()
            inventory.merge(stock)
            ledger.sequence = sequence.sequence
            s.statistics = stats
            s.delivered = delivered
            s.sequence += ids.size()
            s.events.append_array(events)
            while s.events.size() > 128: s.events.pop_front()
            for item: String in ids: s.items.erase(item)
            if action.operation == "unload": row.contents.clear()
    return true

static func valid(s: Variant, roster: Dictionary, inventory: Dictionary, day: int, tick: int) -> bool:
    if s is not Dictionary or s.size() != (14 if s.has("harvesting") else 13) or s.get("manifest_version") != MANIFEST_VERSION: return false
    for key: String in ["sources", "items", "baskets", "actions", "statistics", "produced", "delivered", "routes", "positions"]:
        if s.get(key) is not Dictionary: return false
        for id: Variant in s[key]:
            if id is not String or id.length() > 128: return false
    if s.items.size() > MAX_ACTIVE or s.actions.size() > roster.size() or s.statistics.size() != roster.size() or not GameStateData.integer(s.get("dawn"), 1, day) or not GameStateData.integer(s.get("sequence"), 0, LIMIT) or s.get("events") is not Array or s.events.size() > 128: return false
    if s.positions.size() != roster.size() or s.routes.size() > roster.size(): return false
    for actor: String in roster:
        if not point(s.positions.get(actor)): return false
    for actor: String in s.routes:
        var r: Variant = s.routes[actor]
        if not roster.has(actor) or roster[actor].controller != "ai" or r is not Dictionary or r.size() != 5 or not point(r.get("position")) or r.get("stage") not in ["travel", "occupied"] or r.get("operation") not in (["pickup","place","insert","deposit","unload","harvest","tool.pickup","tool.place","tool.return"] if s.has("harvesting") else ["pickup","place","insert","deposit","unload"]) or target(s,str(r.get("target"))).is_empty() or not GameStateData.integer(r.get("deadline"),0,tick+5000): return false
        var row := target(s,r.target)
        if row.get("tribe",roster[actor].tribe) != roster[actor].tribe: return false
        if r.operation in ["deposit","unload","tool.return"] and distance(r.position,STOCKPILE) > .001: return false
        if r.operation in ["pickup","insert","tool.pickup"] and distance(r.position,row.position) > .001: return false
        if r.operation == "place" and distance(r.position,STOCKPILE) > .001:
            if not s.sources.values().any(func(source: Dictionary) -> bool: return distance(source.position,r.position) < .001): return false
        if r.operation=="harvest" and (not s.has("harvesting") or not s.harvesting.sources.has(r.target) or distance(r.position,CampHarvesting.approach(row))>.001): return false
        if r.operation=="tool.place" and distance(r.position,s.positions[actor])>.001: return false
        if r.stage == "occupied" and not s.actions.has(actor): return false
    if s.has("harvesting") and not CampHarvesting.valid(s.harvesting,s,roster,inventory,day,tick): return false
    var template := initial(roster, inventory, 1)
    if s.sources.size() != template.sources.size() or s.baskets.size() != template.baskets.size() or s.produced.size() != inventory.size() or s.delivered.size() != inventory.size(): return false
    var generations := {}
    var counted := {}
    var carriers := {}
    var collected := {}
    var transported := {}
    for tribe: String in inventory:
        generations[tribe] = zeros()
        counted[tribe] = zeros()
        collected[tribe] = zeros()
        transported[tribe] = zeros()
        for field: String in ["produced", "delivered"]:
            if s[field].get(tribe) is not Dictionary or s[field][tribe].size() != 4: return false
            for type: String in TYPES:
                if not GameStateData.integer(s[field][tribe].get(type), 0, LIMIT): return false
    for id: String in template.sources:
        var row: Variant = s.sources.get(id)
        var expected: Dictionary = template.sources[id]
        if row is not Dictionary or row.size() != expected.size(): return false
        for field: String in ["tribe", "type", "position"]:
            if (not point(row.get(field)) or Vector3(float(row[field][0]), float(row[field][1]), float(row[field][2])) != Vector3(float(expected[field][0]), float(expected[field][1]), float(expected[field][2]))) if field == "position" else row.get(field) != expected[field]: return false
        if row.get("available") is not bool or not GameStateData.integer(row.get("generation"), 1, LIMIT) or not GameStateData.integer(row.get("due"), 1, day + 2): return false
        if row.available and (not s.items.has(item_id(id, row.generation)) or s.items[item_id(id, row.generation)].get("state") != "ground" or s.items[item_id(id, row.generation)].get("collector") != ""): return false
        generations[row.tribe][row.type] += int(row.generation)
    for id: String in s.baskets:
        var row: Variant = s.baskets[id]
        var expected: Dictionary = template.baskets.get(id, {})
        if row is not Dictionary or row.size() != 6 or expected.is_empty() or not point(row.get("position")) or row.get("contents") is not Array or row.contents.size() > 6: return false
        for field: String in ["tribe", "instance", "index"]:
            if (not point(row.get(field)) or Vector3(float(row[field][0]), float(row[field][1]), float(row[field][2])) != Vector3(float(expected[field][0]), float(expected[field][1]), float(expected[field][2]))) if field == "position" else row.get(field) != expected[field]: return false
        if row.get("carrier") != "":
            if not roster.has(row.get("carrier")) or roster[row.carrier].tribe != row.tribe or carriers.has(row.carrier): return false
            carriers[row.carrier] = id
        var cost := 0
        var seen := {}
        for item: Variant in row.contents:
            if item is not String or seen.has(item) or not s.items.has(item) or not COST.has(s.items[item].get("type")) or s.items[item].get("owner") != id or s.items[item].get("state") != "in_basket": return false
            seen[item] = true
            cost += int(COST[s.items[item].type])
        if cost > 12: return false
    for id: String in s.items:
        var row: Variant = s.items[id]
        if row is not Dictionary or row.size() != (11 if row.has("ordinal") else 8) or not (s.sources.has(row.get("source")) or s.get("harvesting",{}).get("sources",{}).has(row.get("source"))) or not point(row.get("position")): return false
        if row.has("ordinal"):
            if not s.has("harvesting") or not CampHarvesting.valid_item(id,row,s.harvesting,roster,tick): return false
            if row.get("collector") != "" and (not roster.has(row.collector) or roster[row.collector].tribe != row.tribe): return false
        else:
            var source: Dictionary = s.sources[row.source]
            if row.get("tribe") != source.tribe or row.get("type") != source.type or not GameStateData.integer(row.get("generation"), 1, source.generation) or id != item_id(row.source, row.generation): return false
            if row.get("collector") != "" and (not roster.has(row.get("collector")) or roster[row.collector].tribe != row.tribe): return false
            if row.get("collector") == "":
                if row.get("state") != "ground" or not source.available or row.generation != source.generation or distance(row.position,source.position) > .001: return false
        match row.get("state"):
            "ground", "settling":
                if row.get("state")=="settling" and not row.has("ordinal"): return false
                if row.get("owner") != "": return false
            "carried":
                if not roster.has(row.get("owner")) or roster[row.owner].tribe != row.tribe or carriers.has(row.owner) or row.collector == "": return false
                carriers[row.owner] = id
            "in_basket":
                if not s.baskets.has(row.get("owner")) or not s.baskets[row.owner].contents.has(id) or row.collector == "": return false
            _: return false
        counted[row.tribe][row.type] += 1
    var trips := 0
    for actor: String in roster:
        var row: Variant = s.statistics.get(actor)
        if row is not Dictionary or row.size() != 3 or not GameStateData.integer(row.get("trips"), 0, LIMIT): return false
        trips += int(row.trips)
        for field: String in ["gathered", "delivered"]:
            if row.get(field) is not Dictionary or row[field].size() != 4: return false
            for type: String in TYPES:
                if not GameStateData.integer(row[field].get(type), 0, LIMIT): return false
                var totals: Dictionary = collected if field == "gathered" else transported
                totals[roster[actor].tribe][type] += int(row[field][type])
    var total := 0
    for tribe: String in inventory:
        for type: String in TYPES:
            if generations[tribe][type] + int(s.get("harvesting",{}).get("produced",{}).get(tribe,{}).get(type,0)) != s.produced[tribe][type]: return false
            if s.produced[tribe][type] != counted[tribe][type] + s.delivered[tribe][type] or s.delivered[tribe][type] != collected[tribe][type] or s.delivered[tribe][type] != transported[tribe][type]: return false
            total += int(s.delivered[tribe][type])
    if total != s.sequence or trips > total: return false
    var reserved := {}
    for actor: String in s.actions:
        var a: Variant = s.actions[actor]
        if not roster.has(actor) or a is not Dictionary or a.size() != (6 if a.get("operation")=="harvest" else 5) or not point(a.get("position")) or not GameStateData.integer(a.get("deadline"), tick, tick + (12 if a.get("operation")=="harvest" else 5)) or a.get("held") != held(s, actor) or target(s, str(a.get("target"))).is_empty(): return false
        if a.get("operation") not in ["pickup", "place", "insert", "deposit", "unload", "harvest", "tool.pickup", "tool.place", "tool.return"]: return false
        if a.operation=="harvest" and not GameStateData.integer(a.get("cadence"),4,12): return false
        var trial: Dictionary = s.duplicate(true)
        trial.actions.erase(actor)
        if not begin(trial, roster, actor, a.operation, a.target, {"location":roster[actor].location, "target":a.target, "position":a.position, "accessible":true, "safe_land":true,"landing_clear":true}, int(a.deadline) - (int(a.cadence) if a.operation=="harvest" else 5), {},int(a.cadence) if a.operation=="harvest" else CampHarvesting.CADENCE): return false
        if a.operation in ["pickup", "unload"]:
            if reserved.has(a.target): return false
            reserved[a.target] = true
    var previous := maxi(0, int(s.sequence) - 128)
    for e: Variant in s.events:
        if e is not Dictionary or e.size() != 9 or e.get("id") != previous + 1 or not roster.has(e.get("collector")) or not roster.has(e.get("transporter")) or e.get("tribe") != roster[e.collector].tribe or e.tribe != roster[e.transporter].tribe or e.get("location") != roster[e.transporter].location or e.get("resource") not in TYPES or e.get("amount") != 1 or not GameStateData.integer(e.get("tick"), 0, tick) or not GameStateData.integer(e.get("day"), 1, day): return false
        previous += 1
    return previous == s.sequence

static func release_to_last_land(s: Dictionary, actor: String) -> bool:
    var id:=held(s,actor)
    if id.is_empty() or not point(s.positions.get(actor)): return false
    cancel(s,actor)
    s.routes.erase(actor)
    if s.has("harvesting") and s.harvesting.tools.has(id):
        s.harvesting.tools[id].state="ground"
        s.harvesting.tools[id].owner=""
        s.harvesting.tools[id].position=s.positions[actor].duplicate()
    elif s.baskets.has(id):
        s.baskets[id].carrier=""
        s.baskets[id].position=s.positions[actor].duplicate()
    else:
        s.items[id].state="ground"
        s.items[id].owner=""
        s.items[id].position=s.positions[actor].duplicate()
    return true
