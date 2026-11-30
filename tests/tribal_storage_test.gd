extends SceneTree
class FailureStore extends LocalDataStore:
    var fail := false
    func write(key: String, value: String) -> bool:
        return false if fail else super.write(key,value)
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
    # Construct every eligible edge at its bounded maximum extension shape.
    var bound := sim.tribal_dynamics.duplicate(true)
    for owner: String in sim.roster:
        for subject: String in sim.roster:
            if owner==subject or sim.roster[owner].tribe!=sim.roster[subject].tribe: continue
            var row := TribalDynamics.pair(bound,owner,subject)
            row.first={"cue":"encounter","tick":SeasonSimulation.MAX_TICK,"day":1000000,"mode":"retained_participant"}
            row.counts=[1000000,1000000,1000000,1000000,1000000,1000000]
            row.last=[1000000,1000000,1000000,1000000,1000000,1000000]
            row.resources=[1000000,1000000,1000000,1000000]
            row.daily=[8,8,8,8,8,8]
            row.day=1000000
            for source: String in sim.gathering_state.harvesting.sources:
                if sim.gathering_state.harvesting.sources[source].tribe==sim.roster[owner].tribe: row.episodes[source+":4000000000"]=1
            for category: String in TribalDynamics.CATEGORIES: bound.attempts[owner+":"+subject+":"+category]={"day":1000000,"tick":SeasonSimulation.MAX_TICK,"response":"accepted"}
        bound.accepted[owner]=[1000000,2]
    # Agreement strings/time bounds conservatively add 20 KB to escaped pairs.
    var bytes := JSON.stringify(JSON.stringify(bound)).length()+26000
    print("v8 maximum escaped extension bound bytes=",bytes)
    check(SaveCodec.MAX_BYTES+974176+bytes<SaveCodec.V8_MAX_BYTES,"combined v6/v7/v8 maximum fits dedicated v8 cap")
    var store := FailureStore.new("tribal-storage-"+GameStateData.new_id())
    var provider := LocalSaveProvider.new(store)
    var started := Time.get_ticks_usec()
    for slot in range(1,4):
        check(provider.write(slot,sim.snapshot(),0).status=="valid","first generation")
        check(provider.write(slot,sim.snapshot(),1).status=="valid","second generation")
        check(provider.inspect(slot).state==sim.snapshot(),"exact two-generation readback")
    print("Six native generation writes+reads usec=",Time.get_ticks_usec()-started," single bytes=",SaveCodec.encode(sim.snapshot(),1,100).length())
    store.fail=true
    check(provider.write(1,sim.snapshot(),2).status=="write_failed","storage failure")
    check(provider.inspect(1).save_revision==2 and provider.inspect(1).state==sim.snapshot(),"prior generation survives failed write")
    store.fail=false
    for slot in range(1,4): provider.erase(slot)
    print("Tribal storage checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
