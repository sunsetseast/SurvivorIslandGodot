extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func make() -> SeasonSimulation:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,8)
    return sim
func _initialize() -> void:
    for witnessed in [false,true]:
        var sim := make()
        var owner: String=sim.contestant_for(sim.player_id)
        var helper: String=PersonalWater.members(sim.roster,owner).filter(func(id: String) -> bool: return id!=owner)[0]
        var location: String=sim.roster[helper].location
        var camp: CampSimulation=sim.camps[location]
        sim.social_physical_locations.assign([location])
        sim.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String) -> bool: return true
        sim.social_observer=func(_a: String,_b: String,_l: String,_t: int,_anchor: Array) -> bool: return witnessed
        for actor: String in sim.roster:
            sim.camps[sim.roster[actor].location].people[actor].deadline=600
            sim.conditions[actor]={"energy":LivingCampRules.MAXIMUM,"hydration":LivingCampRules.MAXIMUM,"nutrition":LivingCampRules.MAXIMUM,"health":LivingCampRules.MAXIMUM}
        sim.water_state.canteens[owner]=0
        sim._profiles[helper].work=1.0
        sim.conditions[helper].hydration=60*LivingCampRules.SCALE
        camp.people[helper].last_activity="work"
        check(sim.practical_request(owner,helper,"water").begins_with("Yes"),"water consent")
        camp.people[helper].deadline=0
        var accepted_save := sim.snapshot()
        var provider := LocalSaveProvider.new(LocalDataStore.new("tribal-between-"+GameStateData.new_id()))
        check(provider.write(1,accepted_save,0).status=="valid","accepted checkpoint before completion")
        var prior: int=sim.water_state.completion
        var started := false
        for i in 180:
            sim.advance(location)
            if camp.people[helper].stage=="travel":
                check(camp.people[helper].activity=="spring","existing scheduler chose practical spring")
                started=sim.observe_travel(location,helper,"spring",true)
            if sim.water_state.completion>prior: break
        check(started and sim.water_state.completion>prior,"real positive tribal service")
        var record: Dictionary=sim.tribal_dynamics.agreements[helper]
        check(record.status=="fulfilled" and record.observed==witnessed,"objective fulfillment and scoped observation")
        var view: Array=TribalDynamics.projection(sim.tribal_dynamics,owner,sim.tick)
        check(view[0].status==("fulfilled" if witnessed else "accepted_unconfirmed"),"no remote completion notice")
        check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","fulfilled save valid")
        var forged := sim.snapshot()
        forged.tribal_dynamics.agreements[helper].outcome_tick-=1
        check(SaveCodec.decode(SaveCodec.encode(forged,1,100)).status=="corrupt","retained outcome tick provenance enforced")
        forged=sim.snapshot()
        var other_helper: String=PersonalWater.members(sim.roster,helper).filter(func(id: String) -> bool: return id not in [owner,helper])[0]
        forged.tribal_dynamics.agreements[other_helper]=forged.tribal_dynamics.agreements[helper].duplicate(true)
        forged.tribal_dynamics.agreements.erase(helper)
        forged.tribal_dynamics.agreements[other_helper].helper=other_helper
        check(SaveCodec.decode(SaveCodec.encode(forged,1,100)).status=="corrupt","retained outcome actor provenance enforced")
        var restored := SeasonSimulation.restore(sim.snapshot(),false)
        check(restored.snapshot()==sim.snapshot(),"fulfilled exact reload")
        var before := sim.tribal_dynamics.duplicate(true)
        sim._social_commits(sim.tick)
        check(sim.tribal_dynamics==before,"outcome cursor prevents duplicate fulfillment")
        sim.tick=int(record.deadline)+1
        check(TribalDynamics.projection(sim.tribal_dynamics,owner,sim.tick)[0].status==("fulfilled" if witnessed else "expired_unconfirmed"),"unconfirmed timeout private")
        sim.tick=int(record.outcome_tick)
        var next_requester: String=PersonalWater.members(sim.roster,helper).filter(func(id: String) -> bool: return id not in [owner,helper])[0]
        sim.water_state.canteens[next_requester]=0
        check(sim.practical_request(next_requester,helper,"water").begins_with("Yes"),"second requester after actual completion")
        check(provider.write(1,sim.snapshot(),1).status=="valid","completion plus new acceptance between saves is legal")
        provider.erase(1)
    # No physical callback and no abstract camp means no new evidence or request.
    var v8 := make()
    var data := v8.snapshot()
    data.erase("tribal_dynamics")
    data.ruleset_version=7
    var v7 := SeasonSimulation.restore(data,false)
    var locations: Array[String]=[]
    locations.assign(v8.camps.keys())
    for i in 600:
        v7.advance_locations(locations)
        v8.advance_locations(locations)
    data=v8.snapshot()
    data.erase("tribal_dynamics")
    data.ruleset_version=7
    check(data==v7.snapshot(),"no eligible presence preserves entire v7 state and RNG")
    print("Tribal cooperation checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
