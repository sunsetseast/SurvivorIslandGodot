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
    for count_value in [2,3]:
        var config := OpeningFixture.config(catalog,count_value)
        var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
        var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
        sim.configure(config,catalog)
        check(sim.initialize_opening(packet,6),"v6 init")
        var before := sim.snapshot()
        sim.upgrade_social()
        var s: Dictionary=sim.social_state
        check(s.owners.size()==18,"owners")
        for owner: String in sim.roster:
            check(s.owners[owner].edges.size()==17 and not s.owners[owner].edges.has(owner),"directed edges")
        var migrated := sim.snapshot()
        migrated.erase("social_state")
        migrated.ruleset_version=6
        check(migrated==before,"lossless migration")
        check(SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100)).status=="valid","v7 codec")
        check(SeasonSimulation.restore(before,true,7).snapshot()==sim.snapshot(),"restore migration")
        var old := before.duplicate(true)
        old.social_state=s
        check(SaveCodec.decode(SaveCodec.encode(old,1,100)).status=="corrupt","foreign state rejected")
        var roster := sim.roster.duplicate(true)
        for id: String in roster: roster[id].attributes={}
        var owner: String=roster.keys()[0]
        var subject: String=roster.keys()[1]
        var source: String=sim.gathering_state.harvesting.sources.keys()[0]
        # Neutral tuning uses missing-attribute fallback .5.
        SocialState.remember(s,roster,owner,subject,0,"harvest:1",0,1,roster[owner].location,"physical",1,source,1)
        var edge: Dictionary=s.owners[owner].edges[subject]
        check(edge.scores==[502,500,512,2],"labor vector")
        SocialState.remember(s,roster,owner,subject,1,"harvest:2",0,1,roster[owner].location,"physical",2,source,1)
        check(edge.scores==[503,500,516,2],"weighted production upgrade")
        SocialState.remember(s,roster,owner,subject,1,"harvest:2",0,1,roster[owner].location,"physical",2,source,1)
        check(edge.scores==[503,500,516,2],"duplicate evidence")
        check(s.owners[subject].edges[owner].scores==[500,500,500,0],"asymmetric")
        for i in 110:
            SocialState.remember(s,roster,owner,subject,2,"delivery:"+str(i),120+i*120,1,roster[owner].location,"physical",1)
        check(s.owners[owner].memories.size()==96,"bounded ring")
        check(edge.scores==[525,515,545,40],"daily caps")
        var view := SocialState.projection(s,owner)
        view.clear()
        check(s.owners[owner].memories.size()==96,"copy projection")
        SocialState.apply(edge,[-100,-100,-100,-100],1)
        check(edge.scores==[500,500,500,0],"signed separate caps")
        SocialState.apply(edge,[2,0,12,2],2)
        check(edge.scores==[502,500,512,2],"day reset without decay")
        var bad := sim.snapshot()
        bad.social_state.owners[owner].edges[subject].scores[0]=1001
        check(SaveCodec.decode(SaveCodec.encode(bad,1,100)).status=="corrupt","bad scores rejected")
    print("Social checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
