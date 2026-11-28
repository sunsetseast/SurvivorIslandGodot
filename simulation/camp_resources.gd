class_name CampResources
extends RefCounted
## Atomic primitives over the season's canonical inventory, never a second store.
const MAX_QUANTITY := 1_000_000_000

static func definition(type: String) -> Dictionary:
    if type == "offshore_fishing_reward": return SurvivorOpeningHandoff.reward_record()
    return MarooningSupplyCatalog.definitions().get(type, {})

static func unit(type: String) -> String:
    if type == "water": return "ml"
    if type == "rice": return "g"
    return str(definition(type).get("unit", ""))

static func migrate(inventory: Dictionary) -> void:
    for items: Dictionary in inventory.values():
        for item: Dictionary in items.values():
            item.quantity = roundi(float(item.quantity) * (1000 if item.unit in ["kg", "litre"] else 1))
            item.unit = unit(item.type)
            item["acquired_quantity"] = int(definition(item.type).quantity) * (1000 if item.unit in ["g", "ml"] else 1)

static func transact(inventory: Dictionary, ledger: Dictionary, season: String, tribe: String, sequence: int, operation: String, args: Dictionary, sustainable := false) -> bool:
    if not inventory.has(tribe) or sequence > 4_000_000_000 or sequence != int(ledger.sequence) + 1:
        return false
    var quantity: Variant = args.get("quantity")
    if not GameStateData.integer(quantity, 1, MAX_QUANTITY): return false
    var items: Dictionary = inventory[tribe]
    var instance: String = str(args.get("instance", ""))
    var source: Dictionary = items.get(instance, {})
    if sustainable:
        return _transact_pooled(items, ledger, season, tribe, sequence, operation, args, source)
    var generated := "camp-" + (season + ":" + str(sequence)).sha256_text().left(24)
    match operation:
        "acquire":
            var type := str(args.get("type", ""))
            if items.size() >= 256 or definition(type).is_empty() or items.has(generated) or args.get("source") not in ["camp_gameplay", "development_fixture"]: return false
            items[generated] = {"type":type, "quantity":int(quantity), "unit":unit(type), "source":args.source,
                "definition_version":1, "acquired_quantity":int(quantity)}
        "consume", "adjust", "transfer":
            if source.is_empty() or int(source.quantity) < int(quantity): return false
            if operation == "transfer":
                # Only same-tribe splitting is permitted in Phase 5A.
                if items.size() >= 256 or args.get("destination") != tribe or items.has(generated): return false
                var moved := source.duplicate(true)
                moved.quantity = int(quantity)
                moved.acquired_quantity = int(quantity)
                items[generated] = moved
            source.quantity = int(source.quantity) - int(quantity)
        _: return false
    ledger.sequence = sequence
    return true

static func valid(inventory: Variant, tribes: Dictionary, ledger: Variant, sustainable := false) -> bool:
    if inventory is not Dictionary or inventory.size() != tribes.size() or ledger is not Dictionary or not GameStateData.integer(ledger.get("sequence"), 0, 4_000_000_000): return false
    var ids := {}
    for tribe: String in tribes:
        if inventory.get(tribe) is not Dictionary or inventory[tribe].size() > (258 if sustainable else 256): return false
        for id: Variant in inventory[tribe]:
            if id is not String or id.length() > 64 or ids.has(id): return false
            ids[id] = true
            if not sustainable and inventory[tribe][id].get("source") == "starting_equipment": return false
            var item: Variant = inventory[tribe][id]
            if item is not Dictionary or definition(str(item.get("type", ""))).is_empty() or item.get("unit") != unit(item.type) \
                    or item.get("definition_version") != 1 or item.get("source") not in ["marooning", "offshore_reward", "camp_gameplay", "development_fixture", "starting_equipment"] \
                    or not GameStateData.integer(item.get("acquired_quantity"), 0, MAX_QUANTITY) or not GameStateData.integer(item.get("quantity"), 0, item.acquired_quantity): return false
    return true

# Runtime definitions are independent of the immutable competitive catalog.
const CONSUMABLES := ["water", "rice", "coconut", "fruit", "rope", "bamboo", "wood"]
const EQUIPMENT := ["machete", "pot", "tools", "basket"]
const GATHERABLE := ["coconut", "fruit", "wood", "bamboo"]
const RUNTIME_VERSION := 1

static func runtime_definition(type: String) -> Dictionary:
    var category := "legacy"
    if type in CONSUMABLES: category = "consumable"
    elif type in EQUIPMENT: category = "reusable_equipment"
    elif type == "canteen": category = "permanent_personal"
    return {"version":RUNTIME_VERSION, "category":category, "unit":"ml" if type == "canteen" else unit(type)}

static func starting_id(tribe: String, type: String) -> String:
    return "starting-" + (tribe + ":" + type).sha256_text().left(24)

static func pool_id(season: String, tribe: String, type: String, source: String) -> String:
    return "pool-" + (season + ":" + tribe + ":" + type + ":" + unit(type) + ":" + source).sha256_text().left(24)

static func initialize_equipment(inventory: Dictionary) -> void:
    for tribe: String in inventory:
        for type: String in ["machete", "pot"]:
            var id := starting_id(tribe, type)
            if not inventory[tribe].has(id):
                inventory[tribe][id] = {"type":type, "quantity":1, "unit":unit(type),
                    "source":"starting_equipment", "definition_version":1, "acquired_quantity":1}

static func _transact_pooled(items: Dictionary, ledger: Dictionary, season: String, tribe: String, sequence: int, operation: String, args: Dictionary, source: Dictionary) -> bool:
    var quantity := int(args.quantity)
    if operation == "acquire":
        var type := str(args.get("type", ""))
        var provenance := str(args.get("source", ""))
        if type not in GATHERABLE or provenance not in ["camp_gameplay", "development_fixture"]: return false
        var id := pool_id(season, tribe, type, provenance)
        var item: Dictionary = items.get(id, {})
        if item.is_empty():
            if items.size() >= 258: return false
            item = {"type":type, "quantity":0, "unit":unit(type), "source":provenance, "definition_version":1, "acquired_quantity":0}
        if int(item.acquired_quantity) > MAX_QUANTITY - quantity or int(item.quantity) > MAX_QUANTITY - quantity: return false
        item.quantity = int(item.quantity) + quantity
        item.acquired_quantity = int(item.acquired_quantity) + quantity
        items[id] = item
    elif operation in ["consume", "adjust", "transfer"]:
        if source.is_empty() or source.type not in CONSUMABLES or int(source.quantity) < quantity: return false
        if operation == "transfer":
            # Preserve authentic v3 splits; new splits keep original acquisition intact.
            if args.get("destination") != tribe: return false
            var id := pool_id(season, tribe, source.type, str(source.source))
            if str(args.instance) == id: return false
            var target: Dictionary = items.get(id, {})
            if target.is_empty():
                if items.size() >= 258: return false
                target = {"type":source.type, "quantity":0, "unit":source.unit, "source":source.source, "definition_version":1, "acquired_quantity":0}
            if int(target.acquired_quantity) > MAX_QUANTITY - quantity: return false
            target.quantity = int(target.quantity) + quantity
            target.acquired_quantity = int(target.acquired_quantity) + quantity
            items[id] = target
        source.quantity = int(source.quantity) - quantity
    else: return false
    ledger.sequence = sequence
    return true

static func valid_runtime(inventory: Dictionary, season: String) -> bool:
    for tribe: String in inventory:
        for type: String in ["machete", "pot"]:
            if inventory[tribe].get(starting_id(tribe, type)) != {"type":type, "quantity":1, "unit":unit(type), "source":"starting_equipment", "definition_version":1, "acquired_quantity":1}: return false
        for id: String in inventory[tribe]:
            var item: Dictionary = inventory[tribe][id]
            if item.source == "starting_equipment":
                if item.type not in ["machete", "pot"] or id != starting_id(tribe, item.type): return false
            elif id.begins_with("pool-"):
                if item.type not in CONSUMABLES or item.source not in ["camp_gameplay", "development_fixture", "marooning"] or id != pool_id(season, tribe, item.type, item.source): return false
            elif not id.begins_with("camp-") and not SurvivorOpeningHandoff.instances().has(id) and id != SurvivorOpeningHandoff.REWARD_ID: return false
    return true

static func consolidate(inventory: Dictionary, season: String) -> void:
    for tribe: String in inventory:
        var items: Dictionary = inventory[tribe]
        for id: String in items.keys():
            var item: Dictionary = items[id]
            if not id.begins_with("camp-") or item.type not in CONSUMABLES: continue
            var pooled := pool_id(season, tribe, item.type, item.source)
            if not items.has(pooled):
                items[pooled] = item.duplicate(true)
            else:
                # Retain an unmergeable authentic record rather than truncate provenance.
                if int(items[pooled].acquired_quantity) > MAX_QUANTITY - int(item.acquired_quantity): continue
                items[pooled].quantity = int(items[pooled].quantity) + int(item.quantity)
                items[pooled].acquired_quantity = int(items[pooled].acquired_quantity) + int(item.acquired_quantity)
            items.erase(id)
