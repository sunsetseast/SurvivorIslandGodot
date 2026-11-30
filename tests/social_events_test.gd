extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func _initialize() -> void:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,7)
    var actor := "1"
    var location: String=sim.roster[actor].location
    var observer := ""
    var absent := ""
    for id: String in sim.roster:
        if id==actor or sim.roster[id].location!=location: continue
        if observer=="": observer=id
        else: absent=id; break
    var calls := [0]
    sim.social_observer=func(owner: String, worker: String, place: String, at: int, anchor: Array) -> bool:
        calls[0]+=1
        return owner==observer and worker==actor and place==location and at==sim.tick+1 and anchor.size()==3
    var source := ""
    for id: String in sim.gathering_state.harvesting.sources:
        var row: Dictionary=sim.gathering_state.harvesting.sources[id]
        if row.tribe==sim.roster[actor].tribe and row.type=="coconut": source=id; break
    var target := CampGathering.target(sim.gathering_state,source)
    check(CampGathering.begin(sim.gathering_state,sim.roster,actor,"harvest",source,{"location":location,"target":source,"position":target.position,"safe_land":true,"accessible":true,"landing_clear":true},sim.tick,sim.water_state.reservations),"begin actual harvest")
    while sim.gathering_state.actions.has(actor): sim.advance(location)
    var edge: Dictionary=sim.social_state.owners[observer].edges[actor]
    check(edge.scores==[502,500,512,2],"committed contact witness")
    check(sim.social_state.owners[absent].edges[actor].scores==[500,500,500,0],"absent neutral")
    check(calls[0]>0,"event callback used")
    var snapshot := sim.snapshot()
    check(SaveCodec.decode(SaveCodec.encode(snapshot,1,100)).status=="valid","event state saves")
    var restored := SeasonSimulation.restore(snapshot,false)
    check(restored.social_state==sim.social_state and not restored.social_observer.is_valid(),"restore no replay or callback")
    check(sim.project(sim.player_id,location,false).social_memory==[],"knowledge disabled")
    var view := sim.project(sim.player_id,location)
    check(not view.has("edges") and not view.has("social_state"),"no opinion scores in view")
    check(view.social_memory[0].id==1 and not view.social_memory[0].has("key"),"view has only owner-local ID, no global source cursor")
    var social_before := JSON.stringify(sim.social_state)
    sim.project(sim.player_id,location)
    check(JSON.stringify(sim.social_state)==social_before,"projection pure")
    # Missing physical callback denies witnesses even with real work.
    sim.social_observer=Callable()
    check(CampGathering.begin(sim.gathering_state,sim.roster,actor,"harvest",source,{"location":location,"target":source,"position":target.position,"safe_land":true,"accessible":true,"landing_clear":true},sim.tick,sim.water_state.reservations),"second actual harvest")
    while sim.gathering_state.actions.has(actor): sim.advance(location)
    check(edge.scores==[502,500,512,2],"no physical fallback")
    check(sim.social_state.owners[actor].memories.size()==3,"own contact and production")
    check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","production state saves")
    water_and_talk(catalog,config,packet,observer,absent)
    delivery(catalog,config,packet,observer,absent)
    abstract_parity(catalog,config,packet,observer,absent)
    catch_up(catalog,config,packet,observer)
    blocked_production(catalog,config,packet,observer)
    print("Social event checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)

func water_and_talk(catalog: SurvivorContestantCatalog, config: Dictionary, packet: Dictionary, observer: String, absent: String) -> void:
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,7)
    var location: String=sim.roster["1"].location
    var camp: CampSimulation=sim.camps[location]
    for id: String in camp.people:
        camp.interrupt(id,sim.tick)
        camp.people[id].deadline=sim.tick+600
    sim.water_state.canteens[observer]=0
    sim.water_state.canteens[absent]=0
    sim.social_observer=func(owner: String, _actor: String, _location: String, at: int, _anchor: Array) -> bool: return owner==observer and at==sim.tick
    var observation := {"location":location,"site":"spring","distance":1,"accessible":true}
    var request := {"id":"c".repeat(32),"actor":"1","kind":"camp.start","site":"spring","mode":"tribal","expected_revision":sim.revision}
    check(sim.command(sim.player_id,request,observation).ok,"accepted tribal service")
    while camp.people["1"].stage=="occupied": sim.advance(location)
    check(sim.social_state.owners[observer].edges["1"].scores==[510,508,514,4],"benefited and witnessed replaces observed vector")
    check(sim.water_state.canteens[absent]==1000 and sim.social_state.owners[absent].edges["1"].scores==[500,500,500,0] and sim.social_state.owners[absent].memories.is_empty(),"remote beneficiary has water without provider knowledge")
    sim.social_observer=Callable()
    var own: Array=sim.social_state.owners["1"].memories.duplicate(true)
    sim.water_state.canteens["1"]=0
    request.id="d".repeat(32)
    request.mode="personal"
    request.expected_revision=sim.revision
    check(sim.command(sim.player_id,request,observation).ok,"personal fill starts")
    while camp.people["1"].stage=="occupied": sim.advance(location)
    check(sim.social_state.owners["1"].memories==own and sim.social_state.cursors.water==sim.water_state.completion,"personal refill no evidence but advances cursor")
    check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","water state saves")
    var talk := {"id":"e".repeat(32),"actor":"1","target":observer,"kind":"talk.begin"}
    check(sim.command(sim.player_id,talk,{"location":location,"target":observer,"distance":1,"accessible":true}).ok,"existing conversation opens")
    check(sim.social_state.owners["1"].memories==own,"opening gives no social reward")
    talk.id="f".repeat(32)
    talk.kind="talk.respond"
    talk.topic="camp"
    check(sim.command(sim.player_id,talk,{}).ok,"accepted reply")
    var edge: Dictionary=sim.social_state.owners["1"].edges[observer]
    check(edge.scores==[505,500,500,12],"participant reply vector")
    var after: Array = edge.scores.duplicate()
    check(sim.command(sim.player_id,talk,{}).ok and edge.scores==after,"receipt replay no reward")
    talk.id="a1".repeat(16)
    check(sim.command(sim.player_id,talk,{}).ok and edge.scores==after,"same topic spam no reward")
    check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","conversation evidence saves")
    var provider := LocalSaveProvider.new(LocalDataStore.new("social-events-"+GameStateData.new_id()))
    check(provider.write(1,sim.snapshot(),0).status=="valid","eventful local save")
    var bad := sim.snapshot()
    bad.social_state.owners["1"].edges[observer].receipts="0".repeat(512)
    check(provider.write(1,bad,1).status=="conflict","durable receipt guard cannot roll back")
    provider.erase(1)
    var size_before: int = sim.social_state.owners["1"].memories.size()
    var projected := sim.project(sim.player_id,location)
    projected.social_memory.clear()
    check(sim.social_state.owners["1"].memories.size()==size_before,"normal view copy isolated")

func action(sim: SeasonSimulation, actor: String, operation: String, target: String) -> bool:
    var row := CampGathering.target(sim.gathering_state,target)
    var location: String=sim.roster[actor].location
    if not CampGathering.begin(sim.gathering_state,sim.roster,actor,operation,target,{"location":location,"target":target,"position":row.position.duplicate(),"safe_land":true,"accessible":true,"landing_clear":true},sim.tick,sim.water_state.reservations): return false
    while sim.gathering_state.actions.has(actor): sim.advance(location)
    return true

func delivery(catalog: SurvivorContestantCatalog, config: Dictionary, packet: Dictionary, observer: String, collector: String) -> void:
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,7)
    var location: String=sim.roster["1"].location
    for id: String in sim.camps[location].people:
        sim.camps[location].interrupt(id,sim.tick)
        sim.camps[location].people[id].deadline=sim.tick+600
    var item := ""
    for id: String in sim.gathering_state.items:
        if sim.gathering_state.items[id].tribe==sim.roster["1"].tribe: item=id; break
    check(action(sim,collector,"pickup",item) and action(sim,collector,"place",item),"unseen prior collector handles goods")
    check(action(sim,"1","pickup",item),"actual transporter collects item")
    sim.social_observer=func(owner: String, _actor: String, _location: String, _at: int, _anchor: Array) -> bool: return owner==observer
    check(action(sim,"1","deposit","stockpile"),"actual physical delivery")
    check(sim.social_state.owners[observer].edges["1"].scores==[504,503,518,3],"delivery credits visible transporter")
    check(sim.social_state.owners[observer].edges[collector].scores==[500,500,500,0],"no hidden collector attribution")
    check(sim.social_state.owners[observer].memories.size()==1 and sim.social_state.owners[observer].memories[0].subject=="1","only visible fact retained")
    check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","delivery state saves")
    var basket := ""
    for id: String in sim.gathering_state.baskets:
        if sim.gathering_state.baskets[id].tribe==sim.roster["1"].tribe: basket=id; break
    check(basket!="","earned basket fixture exists")
    if basket!="":
        while sim.tick<140: sim.advance(location)
        for i in 2:
            var wood := ""
            for id: String in sim.gathering_state.items:
                var row: Dictionary=sim.gathering_state.items[id]
                if row.tribe==sim.roster["1"].tribe and row.type==("wood" if i==0 else "coconut") and row.state=="ground": wood=id; break
            check(action(sim,collector,"pickup",wood) and action(sim,collector,"insert",basket),"unseen collector fills basket")
        check(action(sim,"1","unload",basket),"whole basket transaction commits")
        check(sim.social_state.owners[observer].memories.size()==2 and sim.social_state.owners[observer].memories.back().amount==2,"two units one observed delivery episode")
        check(sim.social_state.owners[observer].memories.back().resources==3,"mixed visible wood/coconut categories only")
        check(sim.social_state.owners[observer].edges["1"].scores==[508,506,536,6],"no per-item social multiplier")
        check(sim.social_state.owners[observer].edges[collector].scores==[500,500,500,0],"basket hides prior collector")
        check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","basket social state saves")

    sim.social_observer=Callable()

func abstract_parity(catalog: SurvivorContestantCatalog, config: Dictionary, packet: Dictionary, observer: String, absent: String) -> void:
    var baseline := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    baseline.configure(config,catalog)
    baseline.initialize_opening(packet,7)
    var location: String=baseline.roster["1"].location
    var camp: CampSimulation=baseline.camps[location]
    for id: String in camp.people:
        camp.interrupt(id,0)
        camp.people[id].deadline=600
    baseline.water_state.canteens[observer]=0
    baseline.water_state.canteens[absent]=0
    check(camp.start("1","spring",0,baseline.rng) and baseline._water_activity("1","tribal"),"shared service fixture begins")
    camp._reserve(observer,"spring",0)
    baseline._water_activity(observer,"tribal")
    check(baseline.observe_travel(location,observer,"spring",true),"verified arrival at shared spring")
    var physical := SeasonSimulation.restore(baseline.snapshot(),false)
    var abstract := SeasonSimulation.restore(baseline.snapshot(),false)
    var traveling := SeasonSimulation.restore(baseline.snapshot(),false)
    traveling.camps[location].people[observer].stage="travel"
    traveling.camps[location].people[observer].deadline=600
    physical.social_observer=func(owner: String, _actor: String, _location: String, _at: int, _anchor: Array) -> bool: return owner==observer
    for i in 64:
        physical.advance(location)
        abstract.advance_locations([])
        traveling.advance_locations([])
    var edge: Dictionary=abstract.social_state.owners[observer].edges["1"]
    check(edge.scores==[510,508,514,4] and edge.scores==physical.social_state.owners[observer].edges["1"].scores,"equivalent occupied-anchor witness semantics")
    check(abstract.social_state.owners[observer].memories[0].mode=="abstract" and physical.social_state.owners[observer].memories[0].mode=="physical","distinct owned provenance")
    check(traveling.social_state.owners[observer].edges["1"].scores==[500,500,500,0],"scheduled travel cannot witness")
    check(SaveCodec.decode(SaveCodec.encode(abstract.snapshot(),1,100)).status=="valid","abstract owned state saves")
    physical.social_observer=Callable()

func catch_up(catalog: SurvivorContestantCatalog, config: Dictionary, packet: Dictionary, observer: String) -> void:
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,7)
    var session := LocalGameSession.new(sim,sim.player_id)
    var location: String=sim.roster["1"].location
    session.bind_physical_location(location)
    for id: String in sim.camps[location].people:
        sim.camps[location].interrupt(id,0)
        sim.camps[location].people[id].deadline=600
    var source := ""
    for id: String in sim.gathering_state.harvesting.sources:
        var row: Dictionary=sim.gathering_state.harvesting.sources[id]
        if row.tribe==sim.roster["1"].tribe and row.type=="coconut": source=id; break
    var target := CampGathering.target(sim.gathering_state,source)
    var observation := {"location":location,"target":source,"position":target.position,"safe_land":true,"accessible":true,"landing_clear":true}
    var guards: Array=[]
    var witnessed: Array=[]
    session.gathering_guard=func() -> void: guards.append(sim.tick)
    session.bind_social_observer(func(owner: String, actor: String, place: String, at: int, anchor: Array) -> bool:
        if owner==observer:
            witnessed.append(at)
            return actor=="1" and place==location and at==sim.tick+1 and anchor==target.position
        return false)
    check(CampGathering.begin(sim.gathering_state,sim.roster,"1","harvest",source,observation,sim.tick,sim.water_state.reservations,4),"catch-up contact begins")
    session.step(1.0)
    check(guards==[0,1,2,3] and witnessed==[4],"each semantic catch-up step guarded, exact event callback without render")
    var scores: Array=sim.social_state.owners[observer].edges["1"].scores.duplicate()
    session.bind_physical_location(location)
    check(not sim.social_observer.is_valid(),"rebind invalidates prior scene observer")
    check(CampGathering.begin(sim.gathering_state,sim.roster,"1","harvest",source,observation,sim.tick,sim.water_state.reservations,4),"catch-up production begins")
    session.step(1.0)
    check(sim.social_state.owners[observer].edges["1"].scores==scores,"missing callback no stale catch-up witness")
    var before := JSON.stringify(sim.social_state)
    sim._social_commits(sim.tick)
    check(JSON.stringify(sim.social_state)==before,"consumed ring never reassigned witnesses")
    session.gathering_guard=Callable()

func blocked_production(catalog: SurvivorContestantCatalog, config: Dictionary, packet: Dictionary, observer: String) -> void:
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,7)
    var location: String=sim.roster["1"].location
    for id: String in sim.camps[location].people:
        sim.camps[location].interrupt(id,0)
        sim.camps[location].people[id].deadline=600
    sim.social_observer=func(owner: String, _actor: String, _location: String, _at: int, _anchor: Array) -> bool: return owner==observer
    var source := ""
    for id: String in sim.gathering_state.harvesting.sources:
        var row: Dictionary=sim.gathering_state.harvesting.sources[id]
        if row.tribe==sim.roster["1"].tribe and row.type=="coconut": source=id; break
    sim.roster[observer].status="inactive"
    check(action(sim,"1","harvest",source),"first unobserved work completes")
    check(sim.social_state.owners[observer].edges["1"].scores==[500,500,500,0],"inactive avatar cannot notice")
    sim.roster[observer].status="active"
    var person: Dictionary=sim.camps[location].people[observer]
    person.activity="shelter"
    person.stage="occupied"
    check(not sim._social_available(observer,"1"),"genuinely resting/sleeping cannot notice")
    person.activity=""
    person.stage="waiting"
    var fake: Array[String]=[]
    while sim.gathering_state.items.size()<CampGathering.MAX_ACTIVE:
        var id := "capacity-fixture-"+str(fake.size())
        fake.append(id)
        sim.gathering_state.items[id]={"tribe":sim.roster["1"].tribe,"state":"ground","position":[900,0,900]}
    check(action(sim,"1","harvest",source),"blocked outcome boundary processed")
    var bucket: Dictionary=sim.social_state.owners[observer]
    check(bucket.memories.size()==1 and bucket.memories[0].kind==0 and bucket.edges["1"].scores==[502,500,512,2],"blocked final production retains labor evidence only")
    for id: String in fake: sim.gathering_state.items.erase(id)
    check(action(sim,"1","harvest",source),"production retry commits")
    check(bucket.memories.size()==2 and bucket.memories.back().kind==1 and bucket.edges["1"].scores==[503,500,516,2],"production upgrade without repeated labor reward")
    check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","blocked/retry social continuation saves")
    sim.social_observer=Callable()
