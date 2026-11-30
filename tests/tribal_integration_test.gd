extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func make(catalog: SurvivorContestantCatalog, count_value: int, seed_value: int) -> SeasonSimulation:
    var division := SurvivorSeasonConfiguration.new()
    division.seed_value=seed_value
    division.count=count_value
    division.assign(catalog)
    var setup := SurvivorNewSeasonSetup.new()
    setup.selected_id=1
    var config := division.configuration(catalog,setup)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),seed_value)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,7)
    return sim
func _initialize() -> void:
    var catalog := OpeningFixture.catalog()
    for count_value in [2,3]:
        for seed_value in [42,91,177]:
            var old := make(catalog,count_value,seed_value)
            var sim := SeasonSimulation.restore(old.snapshot(),true,8)
            var old_cost := 0
            var cost := 0
            # More than three semantic days, identical no-evidence physical camp.
            # Other camps continue conservatively offscreen.
            for i in 9000:
                var started := Time.get_ticks_usec()
                old.advance("tonsai")
                old_cost+=Time.get_ticks_usec()-started
                started=Time.get_ticks_usec()
                sim.advance("tonsai")
                cost+=Time.get_ticks_usec()-started
                if i in [0,100,2639,2879,5759,8999]:
                    var snapshot := sim.snapshot()
                    var decoded := SaveCodec.decode(SaveCodec.encode(snapshot,1,100))
                    check(decoded.status=="valid","multi-day valid")
                    if decoded.status=="valid":
                        var restored := SeasonSimulation.restore(decoded.state,false)
                        restored.advance("tonsai")
                        var continued := SeasonSimulation.restore(snapshot,false)
                        continued.advance("tonsai")
                        check(JSON.stringify(restored.snapshot())==JSON.stringify(continued.snapshot()),"JSON exact continuation")
            var fixture := FileAccess.open("user://tribal-fixture.json",FileAccess.WRITE)
            fixture.store_string(SaveCodec.encode(sim.snapshot(),1,100))
            fixture.close()
            var actual := sim.snapshot()
            actual.erase("tribal_dynamics")
            actual.social_state=old.snapshot().social_state
            actual.ruleset_version=7
            if sim.tribal_dynamics.issued==0: check(actual==old.snapshot(),"objective drift absent without requests")
            print("Objective deliveries v7/v8 ",old.gathering_state.statistics," / ",sim.gathering_state.statistics)
            var maximum := [0,0,0,0]
            var observed := 0
            var samples := [[],[],[],[]]
            for bucket: Dictionary in sim.social_state.owners.values():
                for edge: Dictionary in bucket.edges.values():
                    if edge.scores!=[500,500,500,0]: observed+=1
                    for j in 4:
                        maximum[j]=maxi(int(maximum[j]),int(edge.scores[j]))
                        samples[j].append(int(edge.scores[j]))
            print("Paired tribes=",count_value," seed=",seed_value," ticks=9000 v7_us=",old_cost/9000.0," v8_us=",cost/9000.0," bytes=",SaveCodec.encode(old.snapshot(),1,100).length(),"/",SaveCodec.encode(sim.snapshot(),1,100).length()," changed_edges=",observed," maxima=",maximum)
            var distribution := []
            for j in 4:
                samples[j].sort()
                var total := 0
                for value: int in samples[j]: total+=value
                distribution.append({"neutral":samples[j].count(0 if j==3 else 500),"mean":float(total)/306,"p50":samples[j][153],"p90":samples[j][275],"p99":samples[j][302],"max":samples[j][305]})
            var encounters := 0
            var categories := [0,0,0,0,0,0]
            var roles := {}
            for owner: String in sim.tribal_dynamics.pairs:
                for subject: String in sim.tribal_dynamics.pairs[owner]:
                    var row: Dictionary=sim.tribal_dynamics.pairs[owner][subject]
                    if row.first.cue=="encounter": encounters+=1
                    for j in 6: categories[j]+=int(row.counts[j])
                    for role: String in TribalDynamics.roles(sim.tribal_dynamics,owner,subject,sim.day()): roles[role]=int(roles.get(role,0))+1
            var responses := {"accepted":0,"declined":0}
            var expectations := {"accepted":0,"fulfilled":0,"expired":0,"unconfirmed":0}
            for attempt: Dictionary in sim.tribal_dynamics.attempts.values(): responses[attempt.response]+=1
            for record: Dictionary in sim.tribal_dynamics.agreements.values():
                expectations[record.status]+=1
                if not record.observed: expectations.unconfirmed+=1
            print("Latest attempt responses=",responses," latest expectations=",expectations)
            print("Tribal eligible=",144 if count_value==2 else 90," all=306 encounters=",encounters," categories=",categories," issued=",sim.tribal_dynamics.issued," roles=",roles)
            print("Distribution ",count_value,"/",seed_value," ",JSON.stringify(distribution))
            check(maximum[0]<1000 and maximum[1]<1000 and maximum[2]<1000,"no immediate saturation")
    print("Tribal integration checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
