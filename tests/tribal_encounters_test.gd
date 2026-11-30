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
    sim.initialize_opening(packet,8)
    var owner: String=sim.contestant_for(sim.player_id)
    var helper: String=PersonalWater.members(sim.roster,owner).filter(func(id: String) -> bool: return id!=owner)[0]
    var location: String=sim.roster[owner].location
    sim.social_physical_locations.assign([location])
    sim.dynamics_observer=func(a: String,b: String,_location: String,_mode: String) -> bool: return a==owner and b==helper
    sim.tick=8
    sim._encounters()
    check(sim.tribal_dynamics.pairs[owner].is_empty(),"first sample no meeting")
    sim.tick=16
    sim._encounters()
    check(sim.tribal_dynamics.pairs[owner][helper].first.cue=="encounter","second valid sample")
    check(sim.tribal_dynamics.pairs[helper].is_empty(),"one-sided meeting")
    check(not sim._direct_presence(owner,helper),"mutual presence required")
    sim.dynamics_observer=func(_a: String,_b: String,_location: String,_mode: String) -> bool: return true
    sim._profiles[helper].work=1.0
    for actor: String in [owner,helper]: sim.conditions[actor]={"energy":LivingCampRules.MAXIMUM,"hydration":LivingCampRules.MAXIMUM,"nutrition":LivingCampRules.MAXIMUM,"health":LivingCampRules.MAXIMUM}
    check(sim._direct_presence(owner,helper),"trusted direct physical presence")
    var begin := {"id":GameStateData.new_id(),"actor":owner,"target":helper,"kind":"talk.begin"}
    check(sim.command(sim.player_id,begin,{"location":location,"target":helper,"distance":1.0,"accessible":true}).ok,"player opens real talk")
    var request := {"id":GameStateData.new_id(),"actor":owner,"target":helper,"kind":"talk.practical","category":"materials","expected_revision":sim.revision-1}
    check(not sim.command(sim.player_id,request,{}).ok,"stale command revision rejected")
    request.expected_revision=sim.revision
    var result := sim.command(sim.player_id,request,{})
    check(result.ok and result.event.type=="practical_reply","dedicated command response")
    var reply: String=result.event.reply
    check(sim.command(sim.player_id,request,{})==result,"same command returns receipt without effects")
    request.id=GameStateData.new_id()
    check(not sim.command(sim.player_id,request,{}).ok,"old revision with new id rejected")
    sim.command(sim.player_id,{"id":GameStateData.new_id(),"actor":owner,"target":helper,"kind":"talk.end"},{})
    check(reply.begins_with("Yes"),"voluntary willing helper accepts feasible work")
    check(sim.tribal_dynamics.issued==1 and TribalDynamics.busy(sim.tribal_dynamics,owner,sim.tick),"one commitment per participant")
    var counts: Dictionary=sim.tribal_dynamics.duplicate(true)
    sim.practical_request(owner,helper,"materials")
    check(sim.tribal_dynamics==counts,"busy replay no new evidence")
    sim.revision=sim.tick
    check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","accepted request roundtrip")
    check(not sim.project(sim.player_id,location,false).has("tribal_dynamics"),"no hidden dynamics projection")
    var session := LocalGameSession.new(sim,sim.player_id)
    session.bind_physical_location(location)
    check(not sim.dynamics_observer.is_valid() and sim.encounter_samples.is_empty(),"scene bind discards transient sight")
    check(not sim._direct_presence(owner,helper),"missing loaded callback denies presence")
    session.bind_dynamics_observer(func(_a: String,_b: String,_l: String,_m: String) -> bool: return true)
    sim.encounter_samples["partial"]=sim.tick
    session.set_paused(true)
    check(sim.encounter_samples.is_empty(),"suspend discards sight")
    sim.tick+=241
    sim.revision=sim.tick
    TribalDynamics.expire(sim.tribal_dynamics,sim.tick)
    check(sim.tribal_dynamics.agreements[helper].status=="expired","clean timeout")
    check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","expired request roundtrip")
    print("Tribal encounter/consent checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
