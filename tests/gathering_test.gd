extends SceneTree
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL: ", label)

func _initialize() -> void:
    var cast := OpeningFixture.catalog()
    for count_value in [2, 3]:
        var config := OpeningFixture.config(cast, count_value)
        for empty in [true, false]:
            var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config, cast, empty, "unclaimed").result(), config, cast)
            var sim := SeasonSimulation.new("a".repeat(32), "b".repeat(32), 42)
            sim.configure(config, cast)
            check(sim.initialize_opening(packet), "fresh v5")
            var s: Dictionary = sim.gathering_state
            var tribe: String = sim.roster["1"].tribe
            var location: String = sim.roster["1"].location
            check(sim.ruleset_version == 5 and s.baskets.is_empty() == empty, "earned baskets only")
            check(valid(sim), "initial strict codec")
            var old_water := sim.water_state.duplicate(true)
            var old_history: Dictionary = sim.opening.opening_history.duplicate(true)
            var wood := ""
            for id: String in s.items:
                if s.items[id].tribe == tribe and s.items[id].type == "wood": wood = id; break
            var position: Array = s.items[wood].position.duplicate()
            var obs := {"location":location, "target":wood, "position":position, "accessible":true, "safe_land":true}
            var req := {"id":GameStateData.new_id(), "actor":"1", "kind":"gather.pickup", "target":wood, "expected_revision":sim.revision}
            check(sim.command(sim.player_id, req, obs).ok, "production pickup starts")
            check(CampGathering.held(s, "1") == "", "no early pickup")
            var teammate: String = PersonalWater.members(sim.roster, "1")[1]
            check(not CampGathering.begin(s, sim.roster, teammate, "pickup", wood, obs, sim.tick, {}), "exclusive pickup race")
            check(valid(sim), "reservation roundtrip")
            CampGathering.cancel(s, "1")
            check(CampGathering.held(s, "1") == "" and s.items.has(wood), "cancel retains world item")
            req.id = GameStateData.new_id(); req.expected_revision = sim.revision
            check(sim.command(sim.player_id, req, obs).ok, "restart")
            check(CampGathering.complete(s, sim.roster, "1", 5, sim.day(), sim.opening.tribal_inventory, sim.transaction_state, sim.season_id), "timed completion")
            check(CampGathering.held(s, "1") == wood and s.items[wood].collector == "1", "held with collector")
            check(not sim.resource_transaction("1", tribe, 1, "acquire", {"type":"wood", "quantity":1, "source":"camp_gameplay"}), "no generic mint")
            obs.target = "stockpile"; obs.position = position
            check(not CampGathering.begin(s, sim.roster, "1", "deposit", "stockpile", obs, 0, {}), "distant delivery denied")
            obs.position = CampGathering.STOCKPILE.duplicate()
            check(CampGathering.begin(s, sim.roster, "1", "deposit", "stockpile", obs, 0, {}), "stockpile delivery begins")
            sim.transaction_state.sequence = 4_000_000_000
            var before: Dictionary = sim.opening.tribal_inventory.duplicate(true)
            check(not CampGathering.complete(s, sim.roster, "1", 5, 1, sim.opening.tribal_inventory, sim.transaction_state, sim.season_id), "failed preflight")
            check(before == sim.opening.tribal_inventory and s.items.has(wood) and s.sequence == 0, "failed delivery atomic")
            sim.transaction_state.sequence = 0
            check(CampGathering.begin(s, sim.roster, "1", "deposit", "stockpile", obs, 0, {}), "retry delivery")
            check(CampGathering.complete(s, sim.roster, "1", 5, 1, sim.opening.tribal_inventory, sim.transaction_state, sim.season_id), "direct delivery")
            check(s.statistics["1"].gathered.wood == 1 and s.statistics["1"].delivered.wood == 1 and s.statistics["1"].trips == 1, "collector and transport distinct")
            check(old_water == sim.water_state and old_history == sim.opening.opening_history, "water and opening untouched")
            sim.tick = 5; sim.revision = maxi(sim.revision, 5)
            check(valid(sim), "deposited strict codec")
            var copy := SeasonSimulation.restore(sim.snapshot())
            check(copy.snapshot() == sim.snapshot(), "exact v5 restore")
            var corrupted := sim.snapshot()
            corrupted.gathering_state.produced[tribe].wood += 1
            check(SaveCodec.decode(SaveCodec.encode(corrupted, 1, 100)).status == "corrupt", "conservation corruption rejected")
            var previous: int = s.items.size()
            CampGathering.dawn(s, 2, sim.roster)
            check(s.items.size() == previous, "two day minimum")
            CampGathering.dawn(s, 3, sim.roster)
            check(s.items.size() == previous + 1, "due source respawns once")
            CampGathering.dawn(s, 3, sim.roster)
            check(s.items.size() == previous + 1, "same dawn no refill")
            basket_checks(sim, teammate)
    print("Gathering: %d checks, %d failures" % [checks, failures])
    quit(1 if failures else 0)

func valid(sim: SeasonSimulation) -> bool:
    return SaveCodec.decode(SaveCodec.encode(sim.snapshot(), 1, 100)).status == "valid"

func basket_checks(sim: SeasonSimulation, teammate: String) -> void:
    var s: Dictionary = sim.gathering_state
    var tribe: String = sim.roster["1"].tribe
    var basket := ""
    for id: String in s.baskets:
        if s.baskets[id].tribe == tribe: basket = id; break
    if basket == "": return
    var b: Dictionary = s.baskets[basket]
    for cycle in 1100:
        var source := tribe + ":wood:0"
        var item := ""
        for id: String in s.items:
            if s.items[id].source == source: item = id; break
        if item == "":
            CampGathering.spawn(s, source)
            item = CampGathering.item_id(source, s.sources[source].generation)
        var obs := {"location":sim.roster[teammate].location, "target":item, "position":s.items[item].position, "accessible":true, "safe_land":true}
        check(CampGathering.begin(s, sim.roster, teammate, "pickup", item, obs, 0, {}), "basket contributor pickup")
        CampGathering.complete(s, sim.roster, teammate, 5, sim.day(), sim.opening.tribal_inventory, sim.transaction_state, sim.season_id)
        obs.target = basket; obs.position = b.position
        check(CampGathering.begin(s, sim.roster, teammate, "insert", basket, obs, 0, {}), "contributor inserts")
        check(CampGathering.complete(s, sim.roster, teammate, 5, sim.day(), sim.opening.tribal_inventory, sim.transaction_state, sim.season_id), "atomic insert")
        check(CampGathering.begin(s, sim.roster, "1", "unload", basket, obs, 0, {}), "other actor unloads grounded basket")
        check(CampGathering.complete(s, sim.roster, "1", 5, sim.day(), sim.opening.tribal_inventory, sim.transaction_state, sim.season_id), "whole basket delivery")
    check(s.items.size() < CampGathering.MAX_ACTIVE and sim.opening.tribal_inventory[tribe].size() <= 262, "1100 bounded cycles")
    check(s.statistics[teammate].gathered.wood == 1100 and s.statistics["1"].delivered.wood == 1101, "original collector and final transporter")
