extends "social_events_test.gd"
func _initialize() -> void:
    var catalog:=OpeningFixture.catalog()
    var config:=OpeningFixture.config(catalog,2)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog))
    var tribe:String=sim.roster["1"].tribe
    var location:String=sim.roster["1"].location
    var observer:String=PersonalWater.members(sim.roster,"1")[1]
    for id:String in sim.camps[location].people:
        sim.camps[location].interrupt(id,0)
        sim.camps[location].people[id].deadline=600
    for actor:String in ["1",observer]:
        var tool:=""
        for id:String in sim.gathering_state.harvesting.tools:
            var row:Dictionary=sim.gathering_state.harvesting.tools[id]
            if row.tribe==tribe and row.owner=="": tool=id;break
        check(action(sim,actor,"tool.pickup",tool),"equip through production completion")
        sim.gathering_state.routes.erase(actor)
        CampGathering.cancel(sim.gathering_state,actor)
    for pair:Array in [[observer,tribe+":harvest:bamboo:1",12],["1",tribe+":harvest:bamboo:5",4]]:
        var point:=CampHarvesting.approach(sim.gathering_state.harvesting.sources[pair[1]])
        sim.gathering_state.routes[pair[0]]=GatheringJobs.job("harvest",pair[1],point,point,sim.tick,1.0)
        check(GatheringJobs.arrived(sim.gathering_state,sim.roster,pair[0],point,true,sim.tick,sim.water_state.reservations,pair[2],true),"verified arrived work at distinct anchors")
    sim.gathering_state.routes.erase("1")
    var saved:=sim.snapshot()
    check(SaveCodec.decode(SaveCodec.encode(saved,1,100)).status=="valid","pending work save")
    var physical:=SeasonSimulation.restore(saved,false)
    physical.social_observer=func(owner:String,_actor:String,_loc:String,_at:int,_p:Array)->bool: return owner==observer
    var abstract:=SeasonSimulation.restore(saved,false)
    var travel:=SeasonSimulation.restore(saved,false)
    travel.gathering_state.routes[observer].stage="travel"
    travel.gathering_state.actions.erase(observer)
    var unknown:=SeasonSimulation.restore(saved,false)
    unknown.gathering_state.routes[observer].position[0]+=.1
    for i in 4:
        physical.advance(location)
        abstract.advance_locations([])
        travel.advance_locations([])
        unknown.advance_locations([])
    var bucket:Dictionary=abstract.social_state.owners[observer]
    check(bucket.edges["1"].scores==[502,500,512,2],"nearby offscreen harvest noticed")
    check(bucket.edges["1"].scores==physical.social_state.owners[observer].edges["1"].scores,"equivalent physical abstract scoring")
    check(bucket.memories.back().resources==4 and bucket.memories.back().subject=="1","observed bamboo category retained")
    check(travel.social_state.owners[observer].edges["1"].scores==[500,500,500,0],"travel destination grants no knowledge")
    check(unknown.social_state.owners[observer].edges["1"].scores==[500,500,500,0],"unknown/mismatched occupied position grants no evidence")
    check(not SocialVisibility.clear([999,0,999],[0,0,0]),"unknown relation denies")
    check(not SocialVisibility.clear([2,999,-39.6],[2,0,-39.6]),"untrusted elevation denied")
    var blocked:=false
    for a:Array in GatheringPaths.ANCHORS:
        for b:Array in GatheringPaths.ANCHORS:
            if Vector3(a[0],a[1],a[2]).distance_to(Vector3(b[0],b[1],b[2]))<=8 and not SocialVisibility.clear(a,b): blocked=true;break
        if blocked:break
    check(blocked,"prevalidated manifest contains obstructed nearby relations")
    var view:=SocialState.projection(abstract.social_state,observer)
    check(view.back().resources==4 and not view.back().has("key") and not view.back().has("collector") and not view.back().has("producer"),"owned category privacy")
    var decoded:=SaveCodec.decode(SaveCodec.encode(abstract.snapshot(),1,100))
    check(decoded.status=="valid","categorized memory validates")
    var restored:=SeasonSimulation.restore(decoded.state,false)
    restored.advance_locations([])
    abstract.advance_locations([])
    check(JSON.stringify(restored.snapshot())==JSON.stringify(abstract.snapshot()),"categorized deterministic continuation")
    var legacy:=abstract.snapshot()
    for b:Dictionary in legacy.social_state.owners.values():
        for m:Dictionary in b.memories:m.erase("resources")
    check(SaveCodec.decode(SaveCodec.encode(legacy,1,100)).status=="valid","old v7 unknown categories preserved")
    var corrupt:=abstract.snapshot()
    corrupt.social_state.owners[observer].memories.back().resources=16
    check(SaveCodec.decode(SaveCodec.encode(corrupt,1,100)).status=="corrupt","foreign resource category rejected")
    physical.social_observer=Callable()
    print("Social follow-up checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
