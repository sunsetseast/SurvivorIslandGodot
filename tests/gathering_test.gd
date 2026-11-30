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
            check(sim.initialize_opening(packet,5), "fresh v5")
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
            var copy := SeasonSimulation.restore(sim.snapshot(),false)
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
    migration_byte_headroom()
    dawn_order()
    basket_job_order()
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
    sim.initialize_opening(packet,5)
    var encoded := SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100))
    check(encoded.status=="valid","JSON continuation fixture validates")
    var twin := SeasonSimulation.restore(encoded.state,false)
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
    var copy := SeasonSimulation.restore(sim.snapshot(),false)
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
    check(CampGathering.release_to_last_land(s,"1"),"unsafe basket release uses existing physical gear")
    check(CampGathering.held(s,"1")=="" and CampGathering.load_units(s,basket)==12 and s.sequence==0,"unsafe loaded basket release retains every item and gives no credit")
    check(not CampGathering.release_to_last_land(s,"1"),"repeated unsafe release cannot duplicate goods")
    check(CampGathering.valid(s,sim.roster,sim.opening.tribal_inventory,1,5),"released loaded basket remains canonical")

func basket_job_order() -> void:
    var roster := {"worker":{"tribe":"own","location":"tonsai","status":"active","controller":"ai"}}
    var inventory := {"own":{}}
    for index in 4:
        var id := "basket-%02d" % index
        inventory.own[id]=SurvivorOpeningHandoff.item_record(SurvivorOpeningHandoff.instances()[id])
    var s := CampGathering.initial(roster,inventory,1)
    var ids: Array=s.baskets.keys()
    ids.sort()
    ids.reverse()
    var reverse := {}
    for id: String in ids: reverse[id]=s.baskets[id]
    s.baskets=reverse
    var restored: Dictionary=SurvivorContestantCatalog._integers(JSON.parse_string(JSON.stringify(s)))
    var tick := 5-int("worker".hash()%5)
    var live:=GatheringJobs.route(s,roster,inventory,"worker",tick,.5)
    var loaded:=GatheringJobs.route(restored,roster,inventory,"worker",tick,.5)
    check(live.get("operation")=="pickup" and s.baskets.has(live.get("target")),"four earned baskets reach actual NPC gear decision")
    check(SurvivorContestantCatalog._integers(live)==loaded,"NPC shared basket selection survives JSON key sorting")

func dawn_order() -> void:
    var roster: Dictionary={"worker":{"tribe":"z","location":"tonsai","status":"active","controller":"ai"},"other":{"tribe":"a","location":"rival","status":"active","controller":"ai"}}
    var inventory: Dictionary={"z":{},"a":{}}
    var ledger: Dictionary={"sequence":0}
    var s:=CampGathering.initial(roster,inventory,1)
    var source: String="z:wood:0"
    while s.items.size()<CampGathering.MAX_ACTIVE-1:
        var id:=CampGathering.item_id(source,s.sources[source].generation)
        collect_and_drop(s,roster,inventory,ledger,"worker",id,1)
        CampGathering.spawn(s,source)
    collect_and_drop(s,roster,inventory,ledger,"other",CampGathering.item_id("a:wood:0",1),1)
    collect_and_drop(s,roster,inventory,ledger,"worker",CampGathering.item_id("z:coconut:0",1),2)
    var restored: Dictionary=SurvivorContestantCatalog._integers(JSON.parse_string(JSON.stringify(s)))
    CampGathering.dawn(s,4,roster)
    CampGathering.dawn(restored,4,roster)
    check(s.items.size()==CampGathering.MAX_ACTIVE,"last active slot replenishes without erasing items")
    check(s.sources["a:wood:0"].available and not s.sources["z:coconut:0"].available,"globally oldest eligible source wins last active slot")
    check(SurvivorContestantCatalog._integers(s)==restored,"active-cap dawn remains deterministic after JSON sorting")

func collect_and_drop(s: Dictionary, roster: Dictionary, inventory: Dictionary, ledger: Dictionary, actor: String, id: String, day: int) -> void:
    var obs: Dictionary={"location":roster[actor].location,"target":id,"position":s.items[id].position,"accessible":true,"safe_land":true}
    check(CampGathering.begin(s,roster,actor,"pickup",id,obs,0,{}),"stress pickup reserves real source")
    check(CampGathering.complete(s,roster,actor,5,day,inventory,ledger,"fixture"),"stress pickup commits")
    check(CampGathering.begin(s,roster,actor,"place",id,obs,0,{}),"stress placement starts")
    check(CampGathering.complete(s,roster,actor,5,day,inventory,ledger,"fixture"),"stress placement retains detached item")

func migration_byte_headroom() -> void:
    # Bounded structural stress fixture, not evidence of a real opening/playthrough.
    var cast:=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast,3)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var old:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    old.configure(config,cast)
    old.initialize_opening(packet,3)
    for tribe: String in old.opening.tribal_inventory:
        var actor: String=old.roster.keys().filter(func(id: String) -> bool: return old.roster[id].tribe==tribe)[0]
        while old.opening.tribal_inventory[tribe].size()<256:
            check(old.resource_transaction(actor,tribe,int(old.transaction_state.sequence)+1,"acquire",{"type":"wood","quantity":CampResources.MAX_QUANTITY,"source":"camp_gameplay"}),"authentic v3 high-provenance acquisition")
    old.upgrade_equipment_water()
    var state:=old.snapshot()
    check(state.tribal_inventory.values().all(func(items: Dictionary) -> bool: return items.size()==258),"rare full v4 provenance rows retained")
    var row: Dictionary={"source":"supplies","at":state.opening_history.elapsed,"actor":"1","action":"x".repeat(64),"witness_candidates":old.roster.keys().filter(func(id: String) -> bool: return id!="1"),"instance":"wood-00","outcome":"x".repeat(64),"victim":"0"}
    var base:=SaveCodec.encode(state,1,100).length()
    state.opening_history.events.append(row)
    var step:=SaveCodec.encode(state,1,100).length()-base
    var count:=mini(SurvivorOpeningHandoff.MAX_EVENTS-state.opening_history.events.size(),maxi(0,(1_000_000-base-1500)/step-1))
    for index in count: state.opening_history.events.append(row.duplicate(true))
    var raw:=SaveCodec.encode(state,1,100)
    var decoded:=SaveCodec.decode(raw)
    print("Legacy/v5 byte-headroom fixture v4: ",raw.length())
    check(raw.length()>950_000 and decoded.status=="valid","near-limit v4 history and full inventory are authentic-schema valid")
    if decoded.status!="valid": return
    var too_large:=state.duplicate(true)
    for index in 10: too_large.opening_history.events.append(row.duplicate(true))
    check(SaveCodec.decode(SaveCodec.encode(too_large,1,100)).status=="corrupt","legacy byte cap remains unchanged")
    var migrated:=SeasonSimulation.restore(decoded.state,true,5)
    var next:=SaveCodec.encode(migrated.snapshot(),1,100)
    print("Legacy/v5 byte-headroom fixture v5: ",next.length())
    check(SaveCodec.decode(next).status=="valid","v5 migration retains all near-limit v4 history without exceeding codec headroom")
    var provider:=LocalSaveProvider.new(LocalDataStore.new("headroom-"+GameStateData.new_id()))
    check(provider.write(1,state,0).status=="valid","near-limit v4 slot writes and reads back")
    check(provider.write(1,migrated.snapshot(),1).status=="valid","near-limit v4-to-v5 slot migration writes and reads back")
    provider.erase(1)

    var history: Dictionary = migrated.snapshot().opening_history.duplicate(true)
    migrated.upgrade_harvesting()
    var v6 := SaveCodec.encode(migrated.snapshot(),1,100)
    print("Legacy/v6 byte-headroom fixture v6: ",v6.length())
    check(SaveCodec.decode(v6).status=="valid" and migrated.snapshot().opening_history==history,"near-cap v5-to-v6 migration preserves exact history")
    var v6_provider:=LocalSaveProvider.new(LocalDataStore.new("v6-headroom-"+GameStateData.new_id()))
    check(v6_provider.write(1,migrated.snapshot(),0).status=="valid","near-cap v6 local readback")
    migrated.upgrade_social()
    var v7 := SaveCodec.encode(migrated.snapshot(),1,100)
    print("Legacy/v7 byte-headroom fixture v7: ",v7.length())
    check(SaveCodec.decode(v7).status=="valid" and migrated.snapshot().opening_history==history,"near-cap v6-to-v7 preserves exact history")
    check(v6_provider.write(1,migrated.snapshot(),1).status=="valid","near-cap v6-to-v7 local readback")
    check(v6_provider.inspect(1).state==migrated.snapshot(),"near-cap v7 exact local readback")
    var prior_v7 := migrated.snapshot()
    migrated.upgrade_dynamics()
    var v8 := SaveCodec.encode(migrated.snapshot(),1,100)
    print("Legacy/v8 byte-headroom fixture v8: ",v8.length())
    var restored_v7 := migrated.snapshot()
    restored_v7.erase("tribal_dynamics")
    restored_v7.ruleset_version=7
    check(restored_v7==prior_v7 and SaveCodec.decode(v8).status=="valid","v8 migration preserves authentic large v7 state")
    check(v6_provider.write(1,migrated.snapshot(),2).status=="valid","large v7-to-v8 local write")
    check(v6_provider.inspect(1).state==migrated.snapshot(),"large v8 exact readback")
    v6_provider.erase(1)
