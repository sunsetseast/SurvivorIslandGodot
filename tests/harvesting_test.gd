extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL: ",label)

func valid(sim: SeasonSimulation) -> bool:
    return SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid"

func action(sim: SeasonSimulation, operation: String, id: String, actor := "1") -> bool:
    var row := CampGathering.target(sim.gathering_state,id)
    var observation := {"location":sim.roster[actor].location,"target":id,"position":row.position.duplicate(),"safe_land":true,"accessible":true,"landing_clear":true}
    return CampGathering.begin(sim.gathering_state,sim.roster,actor,operation,id,observation,sim.tick,sim.water_state.reservations)

func finish(sim: SeasonSimulation, actor := "1") -> bool:
    if not sim.gathering_state.actions.has(actor): return false
    sim.tick=int(sim.gathering_state.actions[actor].deadline)
    sim.revision=maxi(sim.tick,sim.revision)
    return CampGathering.complete(sim.gathering_state,sim.roster,actor,sim.tick,sim.day(),sim.opening.tribal_inventory,sim.transaction_state,sim.season_id)

func _initialize() -> void:
    var catalog := OpeningFixture.catalog()
    for count_value in [2,3]:
        var config := OpeningFixture.config(catalog,count_value)
        var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
        var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
        sim.configure(config,catalog)
        check(sim.initialize_opening(packet,5),"legacy init")
        var previous := sim.snapshot()
        sim.upgrade_harvesting()
        var s: Dictionary = sim.gathering_state
        var h: Dictionary = s.harvesting
        check(valid(sim),"v6 initialization validates")
        check(previous.opening_history==sim.snapshot().opening_history and previous.tribal_inventory==sim.snapshot().tribal_inventory and previous.rng_state==sim.snapshot().rng_state,"migration preserves history stock rng")
        check(sim.snapshot().gathering_state.items==previous.gathering_state.items,"migration preserves loose items")
        var tribe: String = sim.roster["1"].tribe
        var tool := ""
        for id: String in h.tools:
            if h.tools[id].tribe==tribe: tool=id; break
        check(tool!="","canonical earned machete exists")
        if tool=="": continue
        check(action(sim,"tool.pickup",tool),"physical tool pickup begins")
        check(valid(sim),"tool reservation saves")
        check(finish(sim),"physical tool pickup completes")
        check(valid(sim),"tool held saves")
        check(CampGathering.held(s,"1")==tool,"unified carry slot")
        for type: String in CampHarvesting.CONTACTS:
            if type=="coconut":
                check(action(sim,"tool.place",tool) and finish(sim),"empty hands for shake")
            var source := ""
            for id: String in h.sources:
                if h.sources[id].tribe==tribe and h.sources[id].type==type: source=id; break
            var old_items: int = s.items.size()
            check(action(sim,"harvest",source),"begin "+type)
            check(valid(sim),"active contact saves "+type)
            CampGathering.cancel(s,"1")
            check(h.sources[source].contacts==0,"fractional contact discarded")
            var total := int(CampHarvesting.CONTACTS[type])
            for contact in total:
                check(action(sim,"harvest",source),"contact begin")
                check(finish(sim),"contact commits")
                check(valid(sim),"completed contact validates")
            check(not h.sources[source].active,"source depletes")
            var amount := CampHarvesting.roll(source,1,"yield",CampHarvesting.YIELDS[type])
            check(s.items.size()==old_items+amount,"whole deterministic yield")
            check(not action(sim,"harvest",source),"depleted no retry mint")
            sim.tick+=CampHarvesting.SETTLE
            sim.revision=sim.tick
            CampHarvesting.advance(s,sim.tick,sim.day())
            check(valid(sim),"settled outputs validate")
            check(SeasonSimulation.restore(sim.snapshot(),false).snapshot()==sim.snapshot(),"exact v6 restore")
            var bad := sim.snapshot()
            bad.gathering_state.harvesting.labor["1"][type]+=1
            check(SaveCodec.decode(SaveCodec.encode(bad,1,100)).status=="corrupt","labor corruption rejected")
            if type=="coconut": check(action(sim,"tool.pickup",tool) and finish(sim),"retrieve placed tool")
    check(CampHarvesting.cadence({"strength":10,"endurance":10,"laziness":1},LivingCampRules.initial(0)) < CampHarvesting.cadence({"strength":1,"endurance":1,"laziness":10},{"energy":1,"hydration":1,"nutrition":1}),"attributes and condition change bounded cadence")
    overlap_checks()
    failed_place_checks()
    default_checks()
    npc_checks()
    boundary_checks()
    ownership_checks()
    atomic_checks()
    print("Harvesting: %d checks, %d failures" % [checks,failures])
    quit(1 if failures else 0)

func atomic_checks() -> void:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,3)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,6)
    var s: Dictionary = sim.gathering_state
    var tribe: String = sim.roster["1"].tribe
    var source := ""
    for id: String in s.harvesting.sources:
        if s.harvesting.sources[id].tribe==tribe and s.harvesting.sources[id].type=="coconut": source=id; break
    check(action(sim,"harvest",source) and finish(sim),"partial progress contact")
    var saved := sim.snapshot()
    var provider := LocalSaveProvider.new(LocalDataStore.new("harvest-"+GameStateData.new_id()))
    check(provider.write(1,saved,0).status=="valid","v6 local readback")
    var teammate: String = PersonalWater.members(sim.roster,"1")[1]
    check(action(sim,"harvest",source,teammate),"second actor resumes")
    check(not action(sim,"harvest",source),"source contention excluded")
    var items: Dictionary = s.items.duplicate(true)
    while s.items.size()<CampGathering.MAX_ACTIVE:
        s.items["cap-fixture-"+str(s.items.size())]={"tribe":tribe,"state":"ground","position":[100,0,100]}
    check(not finish(sim,teammate),"full output rejected at cap")
    check(s.harvesting.sources[source].contacts==2 and s.harvesting.sources[source].active,"completed contacts retained after blocked production")
    var labor: Dictionary = s.harvesting.labor.duplicate(true)
    s.items=items
    check(action(sim,"harvest",source,teammate) and finish(sim,teammate),"production retries when cap frees")
    check(labor==s.harvesting.labor,"retry awards no extra labor")
    check(valid(sim),"atomic retry strict save")
    var old := SeasonSimulation.restore(saved,false)
    old.revision=sim.revision
    check(provider.write(1,sim.snapshot(),1).status=="valid","forward counters accepted")
    check(provider.write(1,old.snapshot(),2).status=="conflict","labor rollback rejected")
    provider.erase(1)
    var corrupt := sim.snapshot()
    corrupt.gathering_state.harvesting.sources[source].due+=1
    check(SaveCodec.decode(SaveCodec.encode(corrupt,1,100)).status=="corrupt","regeneration deadline tampering rejected")
    var output := ""
    for id: String in s.items:
        if s.items[id].get("source")==source: output=id; break
    sim.tick+=CampHarvesting.SETTLE
    sim.revision=sim.tick
    CampHarvesting.advance(s,sim.tick,sim.day())
    check(action(sim,"pickup",output) and finish(sim),"harvest output uses canonical pickup")
    check(not s.harvesting.sources[source].active,"pickup does not reactivate harvest source")
    var row := CampGathering.target(s,"stockpile")
    var observation := {"location":sim.roster["1"].location,"target":"stockpile","position":row.position,"safe_land":true,"accessible":true,"landing_clear":true}
    check(CampGathering.begin(s,sim.roster,"1","deposit","stockpile",observation,sim.tick,{}) and finish(sim),"harvest output uses canonical deposit")
    check(s.delivered[tribe].coconut==1 and valid(sim),"harvest conservation after delivery")

func ownership_checks() -> void:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,3)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,5)
    var tribe: String = sim.roster["1"].tribe
    var instance := CampResources.starting_id(tribe,"machete")
    var activity: Dictionary = sim.camps[sim.roster["1"].location].people["1"]
    activity.activity="work"
    activity.stage="occupied"
    activity.deadline=20
    check(sim.reserve_equipment("1",instance,0),"legacy machete work lease")
    sim.upgrade_harvesting()
    var tool := CampHarvesting.tool_id(tribe,instance,0)
    var s: Dictionary = sim.gathering_state
    check(CampGathering.held(s,"1")==tool and not sim.water_state.reservations.has("1"),"migration bridges lease to persistent ownership")
    sim.reconcile_equipment()
    check(CampGathering.held(s,"1")==tool,"generic reconciliation retains physical tool")
    check(not sim.reserve_equipment("1",instance,0),"legacy double lease forbidden")
    activity.activity=""
    activity.stage="waiting"
    check(not action(sim,"pickup",tool),"generic tool pickup rejected")
    check(not action(sim,"place",tool),"generic tool placement rejected")
    check(valid(sim),"bridged tool strict save")
    s.positions["1"]=[-12,0,-40]
    sim.conditions["1"].hydration=LivingCampRules.SCALE
    sim.advance_locations([])
    check(CampGathering.held(s,"1")=="" and s.harvesting.tools[tool].state=="ground" and s.harvesting.tools[tool].position==[-12,0,-40],"urgent needs drops tool on last safe land")
    check(valid(sim),"urgent drop remains savable")

func boundary_checks() -> void:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,6)
    var s: Dictionary=sim.gathering_state
    var tribe: String=sim.roster["1"].tribe
    var source := ""
    for id: String in s.harvesting.sources:
        if s.harvesting.sources[id].tribe==tribe and s.harvesting.sources[id].type=="coconut": source=id;break
    var request := {"id":GameStateData.new_id(),"actor":"1","kind":"gather.harvest","target":source,"expected_revision":sim.revision}
    var obs := {"location":sim.roster["1"].location,"target":source,"position":s.harvesting.sources[source].position,"accessible":true,"safe_land":true,"landing_clear":false}
    check(not sim.command(sim.player_id,request,obs).ok,"unsafe whole template denied")
    obs.landing_clear=true
    check(sim.command(sim.player_id,request,obs).ok,"trusted production command starts")
    check(not sim.command(sim.player_id,request,obs).ok,"stale revision cannot repeat contact")
    check(finish(sim),"first contact production command")
    var before: Dictionary=s.harvesting.labor.duplicate(true)
    check(not CampGathering.complete(s,sim.roster,"1",sim.tick,sim.day(),sim.opening.tribal_inventory,sim.transaction_state,sim.season_id) and before==s.harvesting.labor,"duplicate deadline cannot grant labor")
    check(action(sim,"harvest",source) and finish(sim),"second contact depletes")
    var clean := sim.snapshot()
    var output := ""
    for id: String in s.items:
        if s.items[id].get("source")==source: output=id;break
    for field: String in ["ordinal","generation","producer","position","settle_tick"]:
        var bad := clean.duplicate(true)
        var row: Dictionary=bad.gathering_state.items[output]
        match field:
            "ordinal": row.ordinal=4
            "generation": row.generation=0
            "producer": row.producer="not-a-member"
            "position": row.position=[0,0,0]
            "settle_tick": row.settle_tick=sim.tick+100
        check(SaveCodec.decode(SaveCodec.encode(bad,1,100)).status=="corrupt","corrupt harvest "+field+" rejected")
    var other := ""
    for id: String in s.harvesting.sources:
        if id!=source and s.harvesting.sources[id].tribe==tribe and s.harvesting.sources[id].type=="coconut": other=id;break
    check(action(sim,"harvest",other) and finish(sim),"overflow fixture retains first real contact")
    var production: int=s.harvesting.production["1"].coconut
    var amount_before: int=s.items.size()
    s.harvesting.production["1"].coconut=CampGathering.LIMIT
    check(action(sim,"harvest",other) and not finish(sim) and s.items.size()==amount_before,"production counter overflow rejects whole yield")
    var labor_after: int=s.harvesting.labor["1"].coconut
    s.harvesting.production["1"].coconut=production
    check(action(sim,"harvest",other) and finish(sim) and s.harvesting.labor["1"].coconut==labor_after,"overflow retry creates yield without extra labor")
    var old_due: int=s.harvesting.sources[source].due
    var future: Dictionary=s.duplicate(true)
    CampHarvesting.advance(future,sim.tick+4,old_due)
    check(future.harvesting.sources[source].generation==2,"due source matures once")
    CampHarvesting.advance(future,sim.tick+4,old_due)
    check(future.harvesting.sources[source].generation==2,"duplicate dawn cannot mature again")
    var premature := sim.snapshot()
    premature.gathering_state=future.duplicate(true)
    premature.gathering_state.harvesting.dawn=sim.day()
    premature.tick=sim.tick+4
    premature.revision=maxi(int(premature.revision),int(premature.tick))
    check(SaveCodec.decode(SaveCodec.encode(premature,1,100)).status=="corrupt","future regeneration cannot be rewound into an earlier day")
    # Conservative serialization upper bound, deliberately not a playable state.
    var bound: Dictionary=s.harvesting.duplicate(true)
    for field: String in ["labor","production","produced"]:
        for row: Dictionary in bound[field].values():
            for type: String in row: row[type]=CampGathering.LIMIT
    for row: Dictionary in bound.sources.values():
        row.generation=CampGathering.LIMIT;row.produced=CampGathering.LIMIT;row.due=CampGathering.LIMIT;row.depleted_day=CampGathering.LIMIT
    var event := {"id":CampGathering.LIMIT,"actor":"18","source":s.harvesting.sources.keys()[0],"kind":"production","amount":4,"tick":SeasonSimulation.MAX_TICK,"day":1_000_000}
    bound.events.clear()
    for index in 128: bound.events.append(event.duplicate(true))
    # Include JSON wrapper escaping and conservative 256 per-item provenance additions.
    var overhead := JSON.stringify(JSON.stringify(bound)).length()+256*220+18*200
    print("v6 conservative extra-state byte bound: ",overhead)
    check(overhead<SaveCodec.MAX_BYTES-SaveCodec.V5_MAX_BYTES,"v6 maximum-shape extension fits independent headroom")

func npc_checks() -> void:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,3)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,true,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,6)
    var copy := SeasonSimulation.restore(sim.snapshot(),false)
    for index in 9000:
        sim.advance_locations([])
        copy.advance_locations([])
        if index%1000==0:
            check(valid(sim),"NPC v6 strict save during actual jobs")
            var decoded := SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100))
            if decoded.status=="valid": copy=SeasonSimulation.restore(decoded.state,false)
    check(sim.snapshot()==copy.snapshot(),"v6 multi-day seeded JSON continuation")
    var produced := 0
    var delivered := 0
    for row: Dictionary in sim.gathering_state.harvesting.produced.values():
        for amount: int in row.values(): produced+=amount
    for row: Dictionary in sim.gathering_state.delivered.values():
        for amount: int in row.values(): delivered+=amount
    check(produced>0,"NPCs retrieve tools and harvest offscreen")
    check(delivered>0,"NPCs transport real goods")
    print("v6 offscreen produced ",produced," delivered ",delivered," active ",sim.gathering_state.items.size()," save bytes ",SaveCodec.encode(sim.snapshot(),1,100).length())

func default_checks() -> void:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    check(sim.initialize_opening(packet,6) and sim.ruleset_version==6,"explicit legacy gameplay initializes v6")
    var legacy := SeasonSimulation.new(sim.player_id,sim.season_id,42)
    legacy.configure(config,catalog)
    legacy.initialize_opening(packet,5)
    var snapshot := legacy.snapshot()
    var restored := SeasonSimulation.restore(snapshot,true,6)
    check(restored.ruleset_version==6 and restored.snapshot().opening_history==snapshot.opening_history and restored.tick==legacy.tick and restored.rng.state==legacy.rng.state,"explicit v5 load migrates once to v6")
    check(valid(restored),"normal migration validates")
    check(SeasonSimulation.restore(restored.snapshot(),true,6).snapshot()==restored.snapshot(),"explicit v6 load never reinitializes tools/sources")

func failed_place_checks() -> void:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,3)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,true,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,6)
    var actor: String=PersonalWater.members(sim.roster,"1")[1]
    var s: Dictionary=sim.gathering_state
    var tool := CampHarvesting.tool_id(sim.roster[actor].tribe,CampResources.starting_id(sim.roster[actor].tribe,"machete"),0)
    check(action(sim,"tool.pickup",tool,actor) and finish(sim,actor),"fallback fixture acquires canonical tool")
    var session := LocalGameSession.new(sim,sim.player_id)
    session.bind_physical_location(sim.roster[actor].location)
    s.routes[actor]=GatheringJobs.job("tool.place",tool,s.positions[actor],s.positions[actor],sim.tick,1.0)
    check(not session.report_gathering_arrival(actor,s.positions[actor],false,true) and s.routes[actor].operation=="tool.return","unsafe NPC tool placement replans to physical storage")
    check(CampGathering.held(s,actor)==tool and valid(sim),"failed placement retains tool and codec-valid return route")

func overlap_checks() -> void:
    for type: String in ["bamboo","palm_frond"]:
        var catalog := OpeningFixture.catalog()
        var config := OpeningFixture.config(catalog,3)
        var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,true,"unclaimed").result(),config,catalog)
        var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
        sim.configure(config,catalog)
        sim.initialize_opening(packet,6)
        var s: Dictionary=sim.gathering_state
        var tribe: String=sim.roster["1"].tribe
        var source := ""
        var loose := ""
        for id: String in s.harvesting.sources:
            if s.harvesting.sources[id].tribe==tribe and s.harvesting.sources[id].type==type: source=id;break
        for id: String in s.items:
            if s.items[id].tribe==tribe and s.items[id].type==type: loose=id;break
        check(action(sim,"pickup",loose) and finish(sim),"overlap fixture uses canonical pickup")
        var point := CampHarvesting.landing(s.harvesting.sources[source],0)
        point[2 if type=="bamboo" else 0]+=.8
        var obs := {"location":sim.roster["1"].location,"target":loose,"position":point,"accessible":true,"safe_land":true}
        check(CampGathering.begin(s,sim.roster,"1","place",loose,obs,sim.tick,{}) and finish(sim),"canonical long resource placed .8m from output")
        var tool := CampHarvesting.tool_id(tribe,CampResources.starting_id(tribe,"machete"),0)
        check(action(sim,"tool.pickup",tool) and finish(sim),"overlap worker holds canonical machete")
        var before: int=s.items.size()
        for contact in int(CampHarvesting.CONTACTS[type]):
            check(action(sim,"harvest",source),"authoritative overlap contact starts")
            var result := finish(sim)
            check(not result if contact==int(CampHarvesting.CONTACTS[type])-1 else result,"whole output blocks on mesh overlap")
        check(s.items.size()==before and s.harvesting.sources[source].active and valid(sim),"blocked batch retains progress ownership conservation and valid save")
