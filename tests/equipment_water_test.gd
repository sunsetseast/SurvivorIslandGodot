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
    check(SurvivorOpeningHandoff.summary({"water":{"type":"water", "quantity":1250, "unit":"ml"}, "rice":{"type":"rice", "quantity":0, "unit":"g"}}).contains("1.25 L"), "base-unit summary uses litres")
    check(not CampResources.valid({"own":{"bad":null}, "rival":{}}, {"own":"a", "rival":"b"}, ledger, true), "malformed stock rejects without crash")
    water_acceptance()
    print("Equipment/water: %d checks, %d failures" % [checks, failures])
    quit(1 if failures else 0)

func request(sim: SeasonSimulation, kind: String, mode := "personal", site := "spring") -> Dictionary:
    return {"id":GameStateData.new_id(), "actor":"1", "kind":kind, "site":site, "mode":mode, "expected_revision":sim.revision}

func roundtrip(sim: SeasonSimulation) -> SeasonSimulation:
    var saved := SaveCodec.decode(SaveCodec.encode(sim.snapshot(), 1, 100))
    check(saved.status == "valid", "v4 codec valid")
    return SeasonSimulation.restore(saved.state) if saved.status == "valid" else null

func water_acceptance() -> void:
    var cast := OpeningFixture.catalog()
    for count_value in [2, 3]:
        var config := OpeningFixture.config(cast, count_value)
        var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config, cast).result(), config, cast)
        var sim := SeasonSimulation.new("a".repeat(32), "b".repeat(32), 42)
        sim.configure(config, cast)
        check(sim.initialize_opening(packet), "fresh v4")
        check(sim.ruleset_version == 4 and sim.water_state.canteens.size() == 18 and sim.water_state.canteens.values().all(func(ml: int) -> bool: return ml == 1000), "eighteen full canteens")
        var twin := roundtrip(sim)
        check(twin != null and twin.snapshot() == sim.snapshot(), "exact v4 roundtrip")
        var own: String = sim.roster["1"].tribe
        var members := PersonalWater.members(sim.roster, "1")
        var camp: CampSimulation = sim.camps[sim.roster["1"].location]
        var location: String = sim.roster["1"].location
        var obs := {"location":location, "site":"spring", "distance":1, "accessible":true}
        var session := LocalGameSession.new(sim, sim.player_id)
        session.bind_physical_location(location)
        sim.conditions["1"].hydration = LivingCampRules.MAXIMUM
        check(sim.drink_canteen("1") == 0 and sim.water_state.canteens["1"] == 1000, "full hydration no waste")
        sim.conditions["1"].hydration -= 1
        check(sim.drink_canteen("1") == 1 and sim.conditions["1"].hydration == LivingCampRules.MAXIMUM, "ceil sip volume at deficit")
        sim.conditions["1"].hydration = 0
        sim.water_state.canteens["1"] = 100
        check(sim.drink_canteen("1") == 100 and sim.conditions["1"].hydration == 100 * 12 * LivingCampRules.SCALE / 250, "partial drink exact")
        check(sim.drink_canteen("1") == 0, "empty drink no benefit")
        var req := request(sim, "camp.drink")
        check(not sim.command(sim.player_id, req, {"location":location, "safe_land":false}).ok, "unsafe land denied")
        check(not sim.command("foreign", req, {"location":location, "safe_land":true}).ok, "wrong owner denied")
        # Well refill never consumes communal water or hydrates.
        var stock: Dictionary = sim.opening.tribal_inventory.duplicate(true)
        check(sim.command(sim.player_id, request(sim, "camp.start"), obs).ok, "personal fill starts")
        var hydration: int = sim.conditions["1"].hydration
        check(camp.people["1"].deadline - sim.tick == 16, "personal duration 16")
        for step in 15: sim.advance(location)
        check(sim.water_state.canteens["1"] == 0, "no early reward")
        var active := roundtrip(sim)
        check(active != null, "progress saved")
        if active != null:
            var loaded := LocalGameSession.new(active, active.player_id)
            loaded.bind_physical_location(location)
            loaded.reconcile_player_presence("spring", true)
            active.advance(location)
            check(active.water_state.canteens["1"] == 1000, "resumed last tick completes")
        sim.advance(location)
        check(sim.water_state.canteens["1"] == 1000 and sim.conditions["1"].hydration <= hydration, "fill separate from hydration")
        check(stock == sim.opening.tribal_inventory and sim.water_state.statistics["1"].services == 0, "well does not consume reserve or credit personal")
        sim.water_state.canteens["1"] = 0
        check(sim.command(sim.player_id, request(sim, "camp.start"), obs).ok, "interruptible fill")
        sim.advance(location)
        check(sim.command(sim.player_id, request(sim, "camp.stop"), {}).ok and sim.water_state.canteens["1"] == 0, "cancel grants nothing")
        for member: String in members: sim.water_state.canteens[member] = 0
        check(sim.command(sim.player_id, request(sim, "camp.start", "tribal"), obs).ok, "tribal fill starts")
        var duration := 48 if members.size() <= 6 else 64
        check(camp.people["1"].deadline - sim.tick == duration, "tribe-size duration")
        # Hold NPC decisions so only this completion changes the measured deficits.
        for id: String in sim.roster:
            if id != "1":
                sim.camps[sim.roster[id].location].interrupt(id, sim.tick)
                sim.camps[sim.roster[id].location].people[id].deadline = sim.tick + 300
        for step in duration: sim.advance(location)
        var delivered := (members.size() - 1) * 1000
        check(sim.water_state.statistics["1"].delivered_ml == delivered and sim.water_state.statistics["1"].services == 1, "actual other deficits credited")
        check(sim.water_state.events.size() == 1 and sim.water_state.events[0].ml == delivered, "bounded objective event")
        var receipt := request(sim, "camp.drink")
        sim.conditions["1"].hydration = 0
        check(sim.command(sim.player_id, receipt, {"location":location, "safe_land":true}).ok, "owned safe drink")
        var after: int = sim.water_state.canteens["1"]
        sim.command(sim.player_id, receipt, {"location":location, "safe_land":true})
        check(sim.water_state.canteens["1"] == after, "drink retry idempotent")
        var resumed := roundtrip(sim)
        if resumed != null:
            check(not resumed.command(sim.player_id, receipt, {"location":location, "safe_land":true}).ok, "stale receipt after load")
            check(resumed.water_state == sim.water_state, "aggregates and completion preserved")
        # Fill competitions credit only actual current deficits.
        PersonalWater.complete(sim.water_state, sim.roster, "1", "tribal", sim.tick, sim.day())
        check(sim.water_state.statistics["1"].delivered_ml == delivered, "zero-deficit completion no credit")
        for service in 140:
            for id: String in members: sim.water_state.canteens[id] = 0
            PersonalWater.complete(sim.water_state, sim.roster, "1", "tribal", sim.tick, sim.day())
        check(sim.water_state.events.size() == 128 and sim.water_state.statistics["1"].daily_milli == 12000, "event ring and daily points cap")
        var points: int = sim.water_state.statistics["1"].points_milli
        for id: String in members: sim.water_state.canteens[id] = 0
        sim.calendar_seconds = 79200
        PersonalWater.complete(sim.water_state, sim.roster, "1", "tribal", sim.tick, sim.day())
        check(sim.water_state.statistics["1"].points_milli == points + delivered, "dawn reset")
        check(roundtrip(sim) != null, "bounded history persists")
        # Real command boundaries, shared capacity and competing completions.
        for id: String in members: camp.interrupt(id, sim.tick)
        for id: String in members: sim.water_state.canteens[id] = 1000
        check(not sim.command(sim.player_id, request(sim, "camp.start", "tribal"), obs).ok, "tribal requires another deficit")
        sim.water_state.canteens["1"] = 0
        var stale := request(sim, "camp.start")
        stale.expected_revision -= 1
        check(not sim.command(sim.player_id, stale, obs).ok, "stale start denied")
        check(not sim.command(sim.player_id, request(sim, "camp.start"), {"location":location, "site":"shelter", "distance":1, "accessible":true}).ok, "wrong well site denied")
        for id: String in members: sim.water_state.canteens[id] = 0
        for id: String in members.slice(1, 4):
            camp._reserve(id, "spring", sim.tick)
            sim._water_activity(id, "tribal")
        check(not sim.command(sim.player_id, request(sim, "camp.start"), obs).ok, "shared well capacity three")
        for id: String in members.slice(1, 4): camp.interrupt(id, sim.tick)
        var teammate: String = members[1]
        camp._reserve(teammate, "spring", sim.tick)
        sim._water_activity(teammate, "tribal")
        check(sim.observe_travel(location, teammate, "spring", true), "NPC same tribal service arrival")
        check(sim.command(sim.player_id, request(sim, "camp.start", "tribal"), obs).ok, "simultaneous tribal fills")
        var before_services := int(sim.water_state.statistics["1"].delivered_ml) + int(sim.water_state.statistics[teammate].delivered_ml)
        var duration_same := int(camp.people["1"].water_ticks)
        for step in duration_same: sim.advance(location)
        var added := int(sim.water_state.statistics["1"].delivered_ml) + int(sim.water_state.statistics[teammate].delivered_ml) - before_services
        check(added == delivered, "competing completion delivers and credits only once")
        # Finite legacy reserve supports an exact partial refill without hydration/credit.
        camp.interrupt("1", sim.tick)
        for item: Dictionary in sim.opening.tribal_inventory[own].values():
            if item.type == "water": item.quantity = 0
        sim.opening.tribal_inventory[own]["water-00"].quantity = 123
        sim.water_state.canteens["1"] = 900
        hydration = int(sim.conditions["1"].hydration)
        check(sim.refill_reserve("1") == 100 and sim.opening.tribal_inventory[own]["water-00"].quantity == 23 and sim.conditions["1"].hydration == hydration, "finite partial reserve no hydration")
        sim.water_state.canteens["1"] = 0
        check(sim.refill_reserve("1") == 23 and sim.refill_reserve("1") == 0, "reserve depletes exactly")
        sim.conditions["1"].nutrition = LivingCampRules.MAXIMUM
        stock = sim.opening.tribal_inventory.duplicate(true)
        check(not sim.recover("1", "coconut") and not sim.recover("1", "fruit") and not sim.recover("1", "rice") and stock == sim.opening.tribal_inventory, "full food no waste and raw rice forbidden")
        # Travel failure and conversation return shared well slots without rewards.
        sim.water_state.canteens[teammate] = 0
        camp.interrupt(teammate, sim.tick)
        camp._reserve(teammate, "spring", sim.tick)
        sim._water_activity(teammate, "personal")
        check(sim.observe_travel(location, teammate, "spring", false) and sim.water_state.canteens[teammate] == 0, "failed travel no water")
        camp._reserve(teammate, "spring", sim.tick)
        sim._water_activity(teammate, "personal")
        var talk := {"id":GameStateData.new_id(), "actor":"1", "kind":"talk.begin", "target":teammate}
        check(sim.command(sim.player_id, talk, {"location":location, "target":teammate, "distance":1, "accessible":true}).ok and camp.people[teammate].stage == "waiting" and sim.water_state.canteens[teammate] == 0, "dialogue cancels without reward")
        check(not sim.command(sim.player_id, request(sim, "camp.drink"), {"location":location, "safe_land":true}).ok, "dialogue drinking locked")
        sim.command(sim.player_id, {"id":GameStateData.new_id(), "actor":"1", "kind":"talk.end", "target":teammate}, {})
        # Purposeful equipment exclusivity and direct interruption release.
        for id: String in members: camp.interrupt(id, sim.tick)
        camp._reserve("1", "work", sim.tick)
        camp._reserve(members[1], "work", sim.tick)
        var machete := CampResources.starting_id(own, "machete")
        check(sim.reserve_equipment("1", machete, 0), "reserve own tool for work")
        check(not sim.reserve_equipment(members[1], machete, 0), "exclusive unit")
        check(roundtrip(sim) != null, "equipment reservation persists")
        camp.interrupt("1", sim.tick)
        sim.reconcile_equipment()
        check(sim.reserve_equipment(members[1], machete, 0), "interrupt returns tool")
        var corrupt := sim.snapshot()
        corrupt.water_state.canteens["1"] = 1001
        check(SaveCodec.decode(SaveCodec.encode(corrupt, 1, 100)).status == "corrupt", "reject invalid ml")
        # Authentic v3 migration retains depletion, transactions, conditions and RNG.
        var old := SeasonSimulation.new(sim.player_id, sim.season_id, 42)
        old.configure(config, cast)
        old.initialize_opening(packet, 3)
        old.resource_transaction("1", own, 1, "consume", {"instance":"water-00", "quantity":9999})
        old.advance("")
        var old_snapshot := old.snapshot()
        var upgraded := SeasonSimulation.restore(old_snapshot)
        check(upgraded.ruleset_version == 4 and upgraded.conditions == old.conditions and upgraded.rng.state == old.rng.state and upgraded.calendar_seconds == old.calendar_seconds and upgraded.transaction_state == old.transaction_state, "v3 migration retains condition clock RNG ledger")
        check(upgraded.opening.tribal_inventory[own]["water-00"].quantity == 1 and upgraded.opening.opening_history == old.opening.opening_history, "legacy depletion and history preserved")
        check(roundtrip(upgraded) != null, "migrated v3 persists")
        var v2 := old_snapshot.duplicate(true)
        v2.ruleset_version = 2
        v2.tribal_inventory = packet.tribal_inventory.duplicate(true)
        for key: String in ["calendar_seconds", "conditions", "transaction_state"]: v2.erase(key)
        var from_v2 := SeasonSimulation.restore(v2)
        check(from_v2.ruleset_version == 4 and roundtrip(from_v2) != null, "authentic v2 migration through v3")
        var empty_packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config, cast, true, "unclaimed").result(), config, cast)
        var empty_sim := SeasonSimulation.new(sim.player_id, sim.season_id, 42)
        empty_sim.configure(config, cast)
        check(empty_sim.initialize_opening(empty_packet) and empty_sim.opening.tribal_inventory.values().all(func(items: Dictionary) -> bool: return items.size() == 2), "empty cargo still gets baseline gear")
        check(roundtrip(empty_sim) != null, "empty cargo v4 persists")
        var provider := LocalSaveProvider.new(LocalDataStore.new("water-" + GameStateData.new_id()))
        check(provider.write(1, sim.snapshot(), 0).status == "valid", "v4 verified checkpoint")
        var rollback := sim.snapshot()
        rollback.water_state.completion = 0
        check(provider.write(1, rollback, 1).status == "conflict", "completion rollback rejected")
        provider.erase(1)
        # Deterministic NPC continuation in both tribe sizes.
        twin = SeasonSimulation.restore(upgraded.snapshot())
        for step in 500:
            upgraded.advance("")
            twin.advance("")
        check(upgraded.snapshot() == twin.snapshot(), "v4 seeded NPC continuation")
        check(roundtrip(upgraded) != null, "NPC activities save strictly")
