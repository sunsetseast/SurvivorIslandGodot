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
    var size_before: int = sim.social_state.owners["1"].memories.size()
    var projected := sim.project(sim.player_id,location)
    projected.social_memory.clear()
    check(sim.social_state.owners["1"].memories.size()==size_before,"normal view copy isolated")

func action(sim: SeasonSimulation, actor: String, operation: String, target: String) -> bool:
    var row := CampGathering.target(sim.gathering_state,target)
    var location: String=sim.roster[actor].location
    if not CampGathering.begin(sim.gathering_state,sim.roster,actor,operation,target,{"location":location,"target":target,"position":row.position.duplicate(),"safe_land":true,"accessible":true},sim.tick,sim.water_state.reservations): return false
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
