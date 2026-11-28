extends SceneTree
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL: ", label)

func _initialize() -> void:
    var inventory := {"own":{}, "rival":{}}
    var ledger := {"sequence":0}
    CampResources.initialize_equipment(inventory)
    var original := inventory.duplicate(true)
    CampResources.initialize_equipment(inventory)
    check(original == inventory, "starting gear exactly once")
    for cycle in 1100:
        check(CampResources.transact(inventory, ledger, "season", "own", int(ledger.sequence) + 1, "acquire", {"type":"wood", "quantity":5, "source":"camp_gameplay"}, true), "pooled acquisition")
        var id := CampResources.pool_id("season", "own", "wood", "camp_gameplay")
        check(CampResources.transact(inventory, ledger, "season", "own", int(ledger.sequence) + 1, "consume", {"instance":id, "quantity":5}, true), "pooled consumption")
    check(inventory.own.size() == 3 and inventory.rival.size() == 2, "bounded stock records and tribe isolation")
    check(CampResources.valid(inventory, {"own":"a", "rival":"b"}, ledger, true) and CampResources.valid_runtime(inventory, "season"), "strict runtime stock")
    var before := inventory.duplicate(true)
    var seq := int(ledger.sequence) + 1
    for type: String in ["pot", "machete", "offshore_fishing_reward", "blanket", "water"]:
        check(not CampResources.transact(inventory, ledger, "season", "own", seq, "acquire", {"type":type, "quantity":1, "source":"camp_gameplay"}, true), "cannot mint " + type)
    for operation: String in ["consume", "transfer", "adjust"]:
        check(not CampResources.transact(inventory, ledger, "season", "own", seq, operation, {"instance":CampResources.starting_id("own", "pot"), "quantity":1, "destination":"own"}, true), "cannot destroy gear")
    check(inventory == before and ledger.sequence == seq - 1, "rejections atomic")
    var pool := CampResources.pool_id("season", "own", "wood", "camp_gameplay")
    inventory.own[pool].acquired_quantity = CampResources.MAX_QUANTITY
    before = inventory.duplicate(true)
    check(not CampResources.transact(inventory, ledger, "season", "own", seq, "acquire", {"type":"wood", "quantity":1, "source":"camp_gameplay"}, true) and before == inventory, "overflow atomic")
    print("Equipment/water: %d checks, %d failures" % [checks, failures])
    quit(1 if failures else 0)
