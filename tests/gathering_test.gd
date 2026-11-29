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
            var positions := {}
            for row: Dictionary in s.sources.values():
                var key := str(row.tribe)+":"+str(row.type)+":"+str(row.position)
                check(not positions.has(key),"source instances have distinct per-type positions")
                positions[key]=true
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
            basket_boundaries(sim,teammate)
    npc_checks()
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

func npc_checks() -> void:
    var cast := OpeningFixture.catalog()
    var config := OpeningFixture.config(cast,3)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast)
    sim.initialize_opening(packet)
    var encoded := SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100))
    check(encoded.status=="valid","JSON continuation fixture validates")
    var twin := SeasonSimulation.restore(encoded.state)
    var started := Time.get_ticks_usec()
    for step in 6000:
        sim.advance("")
        twin.advance("")
        if step % 1000 == 0:
            check(valid(sim),"long duration finite NPC save")
            check(sim.snapshot() == twin.snapshot(),"NPC deterministic continuation")
    print("v5 abstract 18 actors mean usec/tick (two sims): ", float(Time.get_ticks_usec()-started)/12000)
    print("v5 save bytes: ",SaveCodec.encode(sim.snapshot(),1,100).length())
    var total := 0
    for values: Dictionary in sim.gathering_state.delivered.values():
        for quantity: int in values.values(): total += quantity
    check(total > 0,"NPC deposits finite physical goods")
    check(sim.gathering_state.events.size() <= 128,"bounded event history")
    check(SaveCodec.encode(sim.snapshot(),1,100).length() < SaveCodec.MAX_BYTES,"long duration save below byte cap")
    check(sim.project(sim.player_id,"tonsai").gathering.items.values().all(func(row: Dictionary) -> bool: return row.tribe == sim.roster["1"].tribe),"rival logistics private")
    var copy := SeasonSimulation.restore(sim.snapshot())
    check(copy.snapshot() == sim.snapshot(),"travel and loaded items restore exactly")
    var provider := LocalSaveProvider.new(LocalDataStore.new("gathering-"+GameStateData.new_id()))
    check(provider.write(1,sim.snapshot(),0).status=="valid","v5 generation verified write")
    var rollback := sim.snapshot()
    var modified := false
    for items: Dictionary in rollback.tribal_inventory.values():
        for id: String in items:
            if id.begins_with("pool-") and int(items[id].acquired_quantity)>0:
                items[id].acquired_quantity-=1
                items[id].quantity=mini(int(items[id].quantity),int(items[id].acquired_quantity))
                modified=true
                break
        if modified: break
    check(modified and provider.write(1,rollback,1).status=="conflict","stock acquisition rollback rejected")
    provider.erase(1)
    var malformed := sim.snapshot()
    malformed.gathering_state.items[123] = {}
    check(SaveCodec.decode(SaveCodec.encode(malformed,1,100)).status=="corrupt","malformed item identity rejected")

func basket_boundaries(sim: SeasonSimulation, teammate: String) -> void:
    var s := CampGathering.initial(sim.roster,sim.opening.tribal_inventory,1)
    var tribe: String = sim.roster["1"].tribe
    var basket := ""
    for id: String in s.baskets:
        if s.baskets[id].tribe == tribe: basket=id; break
    if basket.is_empty(): return
    var woods: Array = s.items.keys().filter(func(id: String) -> bool: return s.items[id].tribe == tribe and s.items[id].type == "wood")
    var obs := {"location":sim.roster["1"].location,"target":"","position":[],"accessible":true,"safe_land":true}
    for index in 5:
        var actor := "1" if index < 4 else teammate
        obs.target=woods[index]; obs.position=s.items[woods[index]].position
        check(CampGathering.begin(s,sim.roster,actor,"pickup",woods[index],obs,0,{}),"boundary pickup")
        CampGathering.complete(s,sim.roster,actor,5,1,sim.opening.tribal_inventory,sim.transaction_state,sim.season_id)
        if index < 3:
            obs.target=basket;obs.position=s.baskets[basket].position
            CampGathering.begin(s,sim.roster,actor,"insert",basket,obs,0,{})
            CampGathering.complete(s,sim.roster,actor,5,1,sim.opening.tribal_inventory,sim.transaction_state,sim.season_id)
    obs.target=basket;obs.position=s.baskets[basket].position
    check(CampGathering.begin(s,sim.roster,"1","insert",basket,obs,0,{}),"first final-slot insert")
    check(CampGathering.begin(s,sim.roster,teammate,"insert",basket,obs,0,{}),"concurrent final-slot insert")
    var race := sim.snapshot()
    race.gathering_state = SurvivorContestantCatalog._integers(s)
    var pending: Dictionary = race.gathering_state.actions
    var own: Dictionary = pending["1"]
    pending.erase("1")
    pending["1"] = own # Save key order must not decide who wins a same-tick race.
    for action: Dictionary in pending.values(): action.deadline = sim.tick + 5
    var encoded := SaveCodec.decode(SaveCodec.encode(race,1,100))
    check(encoded.status=="valid","in-flight contested basket JSON validates")
    if encoded.status=="valid":
        var live := SeasonSimulation.restore(race,false)
        var loaded := SeasonSimulation.restore(encoded.state,false)
        for step in 5:
            live.advance(str(sim.roster["1"].location))
            loaded.advance(str(sim.roster["1"].location))
        check(live.snapshot()==loaded.snapshot(),"same-tick basket race survives JSON round-trip deterministically")
    check(CampGathering.complete(s,sim.roster,"1",5,1,sim.opening.tribal_inventory,sim.transaction_state,sim.season_id),"first fills basket")
    check(not CampGathering.complete(s,sim.roster,teammate,5,1,sim.opening.tribal_inventory,sim.transaction_state,sim.season_id),"competing insert fails atomically")
    check(CampGathering.load_units(s,basket)==12 and CampGathering.held(s,teammate)==woods[4],"full basket retains rejected held item")
    var anchor: Array = s.baskets[basket].position.duplicate()
    s.baskets[basket].position = [float(anchor[0])+1.5,anchor[1],anchor[2]]
    obs.position = [float(anchor[0])+3.0,anchor[1],anchor[2]]
    check(not CampGathering.begin(s,sim.roster,"1","unload",basket,obs,0,{}),"grounded unload requires actor inside stockpile too")
    CampGathering.cancel(s,"1")
    s.baskets[basket].position=anchor
    obs.position=anchor
    check(CampGathering.begin(s,sim.roster,"1","pickup",basket,obs,0,{}),"any contributor can carry shared basket")
    CampGathering.complete(s,sim.roster,"1",5,1,sim.opening.tribal_inventory,sim.transaction_state,sim.season_id)
    check(not CampGathering.begin(s,sim.roster,teammate,"insert",basket,obs,0,{}),"no inserting into carried basket")
    check(CampGathering.begin(s,sim.roster,"1","unload",basket,obs,0,{}),"loaded carrier explicit unload")
    var sequence: int = sim.transaction_state.sequence
    sim.transaction_state.sequence=4_000_000_000
    var before: Dictionary = sim.opening.tribal_inventory.duplicate(true)
    check(not CampGathering.complete(s,sim.roster,"1",5,1,sim.opening.tribal_inventory,sim.transaction_state,sim.season_id),"whole basket preflight failure")
    check(CampGathering.load_units(s,basket)==12 and before==sim.opening.tribal_inventory and s.sequence==0,"failed whole unload preserves all goods credits and stock")
    sim.transaction_state.sequence=sequence
