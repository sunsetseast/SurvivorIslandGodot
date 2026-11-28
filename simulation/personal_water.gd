class_name PersonalWater
extends RefCounted
## Exact ml and objective contribution statistics; no social or roster mutation.
const CAPACITY := 1000
const DAILY_CAP := 12000
const LIMIT := 4_000_000_000

static func initial(roster: Dictionary) -> Dictionary:
    var state := {"version":1, "canteens":{}, "statistics":{}, "events":[], "completion":0, "reservations":{}}
    for actor: String in roster:
        state.canteens[actor] = CAPACITY
        state.statistics[actor] = {"delivered_ml":0, "services":0, "points_milli":0, "day":1, "daily_milli":0}
    return state

static func members(roster: Dictionary, actor: String) -> Array[String]:
    var result: Array[String] = []
    for id: String in roster:
        if roster[id].tribe == roster[actor].tribe and roster[id].status == "active": result.append(id)
    return result

static func needed(state: Dictionary, roster: Dictionary, actor: String, mode: String) -> bool:
    if mode == "personal": return int(state.canteens[actor]) < CAPACITY
    if mode != "tribal": return false
    for id: String in members(roster, actor):
        if id != actor and int(state.canteens[id]) < CAPACITY: return true
    return false

static func drink(state: Dictionary, conditions: Dictionary, actor: String) -> int:
    var deficit := LivingCampRules.MAXIMUM - int(conditions[actor].hydration)
    var benefit := 12 * LivingCampRules.SCALE
    var amount := mini(250, mini(int(state.canteens[actor]), (deficit * 250 + benefit - 1) / benefit))
    if amount <= 0: return 0
    state.canteens[actor] = int(state.canteens[actor]) - amount
    conditions[actor].hydration = mini(LivingCampRules.MAXIMUM, int(conditions[actor].hydration) + amount * benefit / 250)
    return amount

static func complete(state: Dictionary, roster: Dictionary, actor: String, mode: String, tick: int, day: int) -> Dictionary:
    if mode not in ["personal", "tribal"] or not roster.has(actor) or roster[actor].status != "active": return {}
    var recipients: Array = members(roster, actor) if mode == "tribal" else [actor]
    var other := 0
    var own := 0
    var delivered: Array[String] = []
    for id: String in recipients:
        var amount := CAPACITY - int(state.canteens[id])
        if id == actor: own = amount
        elif amount > 0:
            other += amount
            delivered.append(id)
    var stats: Dictionary = state.statistics[actor]
    if int(state.completion) >= LIMIT or int(stats.delivered_ml) > LIMIT - other or int(stats.services) >= LIMIT or int(stats.points_milli) > LIMIT - mini(other, DAILY_CAP):
        return {}
    for id: String in recipients: state.canteens[id] = CAPACITY
    state.completion = int(state.completion) + 1
    if other > 0:
        if stats.day != day:
            stats.day = day
            stats.daily_milli = 0
        var points := mini(other, DAILY_CAP - int(stats.daily_milli))
        stats.delivered_ml = int(stats.delivered_ml) + other
        stats.services = int(stats.services) + 1
        stats.points_milli = int(stats.points_milli) + points
        stats.daily_milli = int(stats.daily_milli) + points
        state.events.append({"id":state.completion, "actor":actor, "tribe":roster[actor].tribe,
            "type":"water_service", "ml":other, "recipients":delivered, "count":delivered.size(),
            "tick":tick, "day":day, "location":roster[actor].location})
        if state.events.size() > 128: state.events.pop_front()
    return {"own_ml":own, "delivered_ml":other, "completion":state.completion}

static func valid(state: Variant, roster: Dictionary, inventory: Dictionary, world: Dictionary, tick: int, day: int) -> bool:
    if state is not Dictionary or state.size() != 6 or state.get("version") != 1 or not GameStateData.integer(state.get("completion"), 0, LIMIT): return false
    if state.get("canteens") is not Dictionary or state.canteens.size() != roster.size() or state.get("statistics") is not Dictionary or state.statistics.size() != roster.size(): return false
    for actor: String in roster:
        if not GameStateData.integer(state.canteens.get(actor), 0, CAPACITY): return false
        var stats: Variant = state.statistics.get(actor)
        if stats is not Dictionary or stats.size() != 5: return false
        for key: String in ["delivered_ml", "services", "points_milli", "daily_milli", "day"]:
            if not GameStateData.integer(stats.get(key), 1 if key == "day" else 0, day if key == "day" else DAILY_CAP if key == "daily_milli" else LIMIT): return false
        if stats.points_milli > stats.delivered_ml or stats.daily_milli > stats.points_milli or stats.services > state.completion: return false
        var person: Dictionary = world[roster[actor].location].people[actor]
        for key: Variant in person:
            if key not in ["activity", "deadline", "stage", "journal", "site", "last_activity", "remaining", "water_mode", "water_ticks", "needs_presence", "water_result"]: return false
        if person.has("needs_presence") and (person.needs_presence != true or roster[actor].controller != "human" or person.stage != "occupied" or not person.has("remaining")): return false
        if person.has("remaining") and person.stage != "travel" and not person.get("needs_presence", false): return false
        if person.has("water_result"):
            var result: Variant = person.water_result
            if result is not Dictionary or (not result.is_empty() and (result.size() != 3 or not GameStateData.integer(result.get("own_ml"), 0, CAPACITY) or not GameStateData.integer(result.get("delivered_ml"), 0, 17000) or not GameStateData.integer(result.get("completion"), 1, state.completion))): return false
        if person.activity == "spring":
            if person.get("water_mode") not in ["personal", "tribal"] or not GameStateData.integer(person.get("water_ticks"), 16, 64) or person.water_ticks not in [16, 48, 64]: return false
            if person.water_mode == "tribal" and person.water_ticks != (48 if members(roster, actor).size() <= 6 else 64): return false
            if (person.water_mode == "personal") != (person.water_ticks == 16): return false
            if person.stage == "occupied" and (person.deadline - tick > person.water_ticks or person.deadline <= tick): return false
            if person.has("remaining") and person.remaining > person.water_ticks: return false
        elif person.has("water_mode") or person.has("water_ticks"): return false
    if state.get("events") is not Array or state.events.size() > 128: return false
    var previous := 0
    for event: Variant in state.events:
        if event is not Dictionary or event.size() != 10 or not GameStateData.integer(event.get("id"), previous + 1, state.completion) or not roster.has(event.get("actor")): return false
        previous = int(event.id)
        var actor: String = event.actor
        if event.get("tribe") != roster[actor].tribe or event.get("location") != roster[actor].location or event.get("type") != "water_service" or not GameStateData.integer(event.get("ml"), 1, 17000) or not GameStateData.integer(event.get("tick"), 0, tick) or not GameStateData.integer(event.get("day"), 1, day): return false
        if event.get("recipients") is not Array or event.get("count") != event.recipients.size() or event.recipients.is_empty() or event.ml > event.count * CAPACITY: return false
        var seen := {}
        for id: Variant in event.recipients:
            if id == actor or not roster.has(id) or roster[id].tribe != roster[actor].tribe or seen.has(id): return false
            seen[id] = true
    if state.get("reservations") is not Dictionary or state.reservations.size() > roster.size(): return false
    var reserved := {}
    for actor: Variant in state.reservations:
        if not roster.has(actor): return false
        var reservation: Variant = state.reservations[actor]
        if reservation is not Dictionary or reservation.size() != 5 or reservation.get("actor") != actor or reservation.get("tribe") != roster[actor].tribe: return false
        var person: Dictionary = world[roster[actor].location].people[actor]
        if roster[actor].status != "active" or person.stage not in ["travel", "occupied"] or person.activity != "work" or reservation.get("activity") != person.activity: return false
        var item: Variant = inventory[roster[actor].tribe].get(reservation.get("instance"))
        if item is not Dictionary or item.type not in ["machete", "tools"] or not GameStateData.integer(reservation.get("unit_index"), 0, int(item.quantity) - 1): return false
        var key := str(reservation.instance) + ":" + str(reservation.unit_index)
        if reserved.has(key): return false
        reserved[key] = true
    return true
