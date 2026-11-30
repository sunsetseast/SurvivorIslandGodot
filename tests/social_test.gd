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
        check(SeasonSimulation.restore(before).snapshot()==sim.snapshot(),"normal migration enables v7 exactly once")
        var old := before.duplicate(true)
        old.social_state=s
        check(SaveCodec.decode(SaveCodec.encode(old,1,100)).status=="corrupt","foreign state rejected")
        var roster := sim.roster.duplicate(true)
        for id: String in roster: roster[id].attributes={}
        var owner: String=roster.keys()[0]
        var subject: String=roster.keys()[1]
        var source: String=sim.gathering_state.harvesting.sources.keys()[0]
        var members := PersonalWater.members(roster,owner)
        var interpretation_roster := roster.duplicate(true)
        interpretation_roster[members[0]].attributes={"laziness":1,"connections":10,"likeability":10}
        interpretation_roster[members[2]].attributes={"laziness":10,"connections":1,"likeability":1}
        var interpreted := SocialState.initial(interpretation_roster,0,sim.social_cursors())
        for witness: String in [members[0],members[2]]:
            SocialState.remember(interpreted,interpretation_roster,witness,members[1],1,"harvest:1",0,1,roster[witness].location,"physical",2,source,1)
        check(interpreted.owners[members[0]].edges[members[1]].scores==[504,500,519,2] and interpreted.owners[members[2]].edges[members[1]].scores==[503,500,513,2],"same work interpreted differently without strategic trust")
        check(SocialState.projection(interpreted,members[0])==SocialState.projection(interpreted,members[2]),"facts do not disclose personality interpretation")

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
        var first := "talk:"+"old-receipt".sha256_text()
        SocialState.remember(s,roster,owner,subject,5,first,14000,2,roster[owner].location,"participant",0,"",0,"camp")
        for i in 110:
            SocialState.remember(s,roster,owner,subject,5,"talk:"+str(i).sha256_text(),14001+i,2,roster[owner].location,"participant",0,"",0,"camp")
        check(not s.owners[owner].memories.any(func(m: Dictionary) -> bool: return m.key==first),"receipt evicted from ring")
        var scores: Array=edge.scores.duplicate()
        SocialState.remember(s,roster,owner,subject,5,first,15000,3,roster[owner].location,"participant",0,"",0,"camp")
        check(edge.scores==scores,"evicted receipt cannot farm on a later day")

        var bad := sim.snapshot()
        bad.social_state.owners[owner].edges[subject].scores[0]=1001
        check(SaveCodec.decode(SaveCodec.encode(bad,1,100)).status=="corrupt","bad scores rejected")
    migration_receipts(catalog)
    size_bound(catalog)
    print("Social checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)

func size_bound(catalog: SurvivorContestantCatalog) -> void:
    for count_value in [2,3]:
        var config := OpeningFixture.config(catalog,count_value)
        var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
        var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
        sim.configure(config,catalog)
        check(sim.initialize_opening(packet) and sim.ruleset_version==7,"normal gameplay v7")
        # Conservative maximal structure, not a playable state. All bounded strings
        # use their longest permitted ASCII form; include outer JSON escaping.
        var bound: Dictionary=sim.social_state.duplicate(true)
        bound.sequence=SocialState.LIMIT
        bound.initialized_tick=SeasonSimulation.MAX_TICK
        for key: String in bound.cursors: bound.cursors[key]=SocialState.LIMIT
        for owner: String in bound.owners:
            var bucket: Dictionary=bound.owners[owner]
            bucket.sequence=SocialState.LIMIT
            for subject: String in bucket.edges:
                var e: Dictionary=bucket.edges[subject]
                e.scores=[1000,1000,1000,1000]
                e.positive=SocialState.CAPS.duplicate()
                e.negative=SocialState.CAPS.duplicate()
                e.day=1_000_000
                e.cooldowns=[SeasonSimulation.MAX_TICK,SeasonSimulation.MAX_TICK,SeasonSimulation.MAX_TICK]
                for source: String in sim.gathering_state.harvesting.sources:
                    if sim.gathering_state.harvesting.sources[source].tribe==sim.roster[owner].tribe and sim.roster[owner].tribe==sim.roster[subject].tribe:
                        e.episodes[source]={"generation":SocialState.LIMIT,"reward":[20,20,20,20]}
                for topic: String in CampSimulation.TOPICS: e.topics[topic]=true
            for i in 96:
                bucket.memories.append({"id":SocialState.LIMIT,"subject":"18","kind":5,"key":"talk:"+"f".repeat(64),"tick":SeasonSimulation.MAX_TICK,"day":1_000_000,"location":"longest_location_identifier","mode":"participant","confidence":1000,"salience":12,"amount":128,"resources":15})
        var overhead := JSON.stringify(JSON.stringify(bound)).length()+1000
        print("v7 conservative escaped extension bound (",count_value," tribes): ",overhead)
        check(overhead<SaveCodec.V7_MAX_BYTES-SaveCodec.MAX_BYTES,"maximum-shape fits version-specific headroom")
        var provider := LocalSaveProvider.new(LocalDataStore.new("social-"+GameStateData.new_id()))
        check(provider.write(1,sim.snapshot(),0).status=="valid","local v7 writes")
        var bad := sim.snapshot()
        bad.social_state.initialized_tick=1
        bad.tick=1
        bad.revision=1
        check(provider.write(1,bad,1).status=="conflict","initialized tick rollback/replacement denied")
        check(provider.inspect(1).state==sim.snapshot(),"local exact readback")
        provider.erase(1)
        for field: String in ["owner","self","score","positive","negative","day","cooldown","topic","source","cursor","tick","sequence","filter","memory","foreign"]:
            var bad_state := sim.snapshot()
            var social: Dictionary=bad_state.social_state
            var owner: String=sim.roster.keys()[0]
            var subject: String=sim.roster.keys()[1]
            var edge: Dictionary=social.owners[owner].edges[subject]
            match field:
                "owner": social.owners["alien"]=social.owners[owner]; social.owners.erase(owner)
                "self": social.owners[owner].edges[owner]=edge; social.owners[owner].edges.erase(subject)
                "score": edge.scores[0]=1001
                "positive": edge.positive[0]=26
                "negative": edge.negative[1]=16
                "day": edge.day=sim.day()+1
                "cooldown": edge.cooldowns[0]=sim.tick+1
                "topic": edge.topics["gossip"]=true
                "source": edge.episodes["foreign"]={"generation":1,"reward":[0,0,0,0]}
                "cursor": social.cursors.water=-1
                "tick": social.initialized_tick=sim.tick+1
                "sequence": social.sequence=-1
                "filter": edge.receipts="z".repeat(512)
                "memory": social.owners[owner].memories.append({"mode":"hearsay"})
                "foreign": social["opponent_knowledge"]={}
            check(SaveCodec.decode(SaveCodec.encode(bad_state,1,100)).status=="corrupt","corrupt social "+field+" rejected")

func migration_receipts(catalog: SurvivorContestantCatalog) -> void:
    var config := OpeningFixture.config(catalog,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,6)
    var subject: String=PersonalWater.members(sim.roster,"1")[1]
    var location: String=sim.roster["1"].location
    sim.camps[location].respond("1",subject,"camp",0,"c".repeat(32))
    var old := sim.snapshot()
    check(SaveCodec.decode(SaveCodec.encode(old,1,100)).status=="valid","legacy accepted journal validates")
    sim.upgrade_social()
    var edge: Dictionary=sim.social_state.owners["1"].edges[subject]
    check(edge.scores==[500,500,500,0] and sim.social_state.owners["1"].memories.is_empty(),"legacy reply never credited retroactively")
    SocialState.remember(sim.social_state,sim.roster,"1",subject,5,"talk:"+("1:"+"c".repeat(32)).sha256_text(),0,1,location,"participant",0,"",0,"camp")
    check(edge.scores==[500,500,500,0] and sim.social_state.owners["1"].memories.is_empty(),"legacy receipt guard seeded without synthetic memory")
    var recency := {"confidence":1000,"day":1}
    check(SocialState.recency(recency,2)==800 and recency=={"confidence":1000,"day":1},"semantic recency read-only")
