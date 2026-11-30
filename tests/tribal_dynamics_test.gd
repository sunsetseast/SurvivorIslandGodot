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
    for tribes in [2,3]:
        var config := OpeningFixture.config(catalog,tribes)
        var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
        var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
        sim.configure(config,catalog)
        sim.initialize_opening(packet,7)
        var baseline := sim.snapshot()
        sim.upgrade_dynamics()
        var migrated := sim.snapshot()
        migrated.erase("tribal_dynamics")
        migrated.ruleset_version=7
        check(migrated==baseline,"migration exact v7 preservation")
        check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","v8 initial codec")
        check(SeasonSimulation.restore(baseline,true,8).snapshot()==sim.snapshot(),"opt-in migration")
        var owner: String=sim.roster.keys()[0]
        var subject: String=PersonalWater.members(sim.roster,owner)[1]
        var retained_social := sim.social_state.duplicate(true)
        SocialState.remember(retained_social,sim.roster,owner,subject,5,"talk:"+"retained".sha256_text(),sim.tick,sim.day(),sim.roster[owner].location,"participant",0,"",0,"camp")
        var original_social := retained_social.duplicate(true)
        var retained := TribalDynamics.initial(retained_social,sim.roster,sim.tick)
        check(retained_social==original_social,"retained evidence migration never reapplies scores or memory")
        check(retained.pairs[owner][subject].first=={"cue":"dialogue","tick":sim.tick,"day":sim.day(),"mode":"retained_participant"},"earliest retained cue is factual, true first meeting unknown")
        check(TribalDynamics.valid(retained,sim.roster,sim.tick,sim.day(),sim.gathering_state.harvesting.sources),"retained cue validates")
        var d: Dictionary=sim.tribal_dynamics
        check(TribalDynamics.influence(d,sim.social_state,owner,subject,"materials")==500,"unknown neutral decision baseline")
        TribalDynamics.first(d,sim.social_state,owner,subject,"encounter",0,1,"physical")
        check(sim.social_state.owners[owner].edges[subject].scores==[500,500,500,20],"encounter familiarity only")
        var first: Dictionary=d.pairs[owner][subject].first.duplicate(true)
        for i in 200:
            TribalDynamics.first(d,sim.social_state,owner,subject,"help",0,1,"physical")
        check(d.pairs[owner][subject].first==first and sim.social_state.owners[owner].edges[subject].scores[3]==20,"immutable one-time first")
        var source: String=sim.gathering_state.harvesting.sources.keys().filter(func(key: String) -> bool: return sim.gathering_state.harvesting.sources[key].tribe==sim.roster[owner].tribe)[0]
        for i in 200:
            TribalDynamics.observed(d,sim.social_state,owner,subject,0,0,1,"physical",source,1,2)
        TribalDynamics.observed(d,sim.social_state,owner,subject,1,0,1,"physical",source,1,2)
        check(d.pairs[owner][subject].counts.slice(0,2)==[1,1],"swing and production share episode")
        TribalDynamics.observed(d,sim.social_state,owner,subject,2,0,1,"physical","",0,6)
        check("material_provider" in TribalDynamics.roles(d,owner,subject,1),"production plus delivery provider")
        check(TribalDynamics.roles(d,subject,owner,1).is_empty(),"owner-specific recognition")
        check(TribalDynamics.roles(d,owner,subject,5).is_empty(),"attention fades")
        check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","evidence codec")
        check(SeasonSimulation.restore(sim.snapshot(),false).snapshot()==sim.snapshot(),"exact continuation")
        for field: String in ["first","counts","owner","foreign","time"]:
            var bad := sim.snapshot()
            var row: Dictionary=bad.tribal_dynamics.pairs[owner][subject]
            match field:
                "first": row.first.cue="leader"
                "counts": row.counts[0]=-1
                "owner": bad.tribal_dynamics.pairs.erase(owner)
                "foreign": row["hidden_scores"]=[1000]
                "time": row.first.tick=1
            check(SaveCodec.decode(SaveCodec.encode(bad,1,100)).status=="corrupt","malformed "+field)
        var provider := LocalSaveProvider.new(LocalDataStore.new("tribal-"+GameStateData.new_id()))
        check(provider.write(1,sim.snapshot(),0).status=="valid","local v8 write")
        var rollback := sim.snapshot()
        rollback.tribal_dynamics.pairs[owner].erase(subject)
        check(provider.write(1,rollback,1).status=="conflict","first/counter rollback denied")
        provider.erase(1)
    print("Tribal dynamics checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
