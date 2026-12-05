extends SceneTree
## Observed concurrent-arrival CI stall: valid touching courses, spent dock
## budget. Controlled initial geometry; real accepted strokes and SAT authority.
var checks:=0
var failures:=0
func check(ok: bool,label: String)->void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize()->void:
    for crew_size in [2,8]:run_case(crew_size)
    run_case(2,true)
    if checks==0:failures+=1;printerr("FAIL: No yielding fixture completed")
    print("Raft yielding: %d checks, %d failures"%[checks,failures])
    quit(1 if failures else 0)
func run_case(first_crew: int,denied:=false)->void:
    var helper=load("res://tests/race_test.gd").new()
    var race: MarooningRace=helper.fixture();helper.free()
    race.reward_position=Vector3(0,.55,115)
    race.reward.status="claimed";race.reward.location="shore"
    var poses: Array=[Vector3(-17.71415,.55,150.0161),Vector3(-8.771096,.55,150.6963)]
    var headings: Array=[atan2(1.37743,.5939),atan2(-1.480321,.2422)]
    var stops: Array=[Vector3(0,.55,156),Vector3(-60,.55,156)]
    var tribes: Array=race.rafts.keys()
    for id: int in race.actors:
        race.actors[id].place="shore";race.actors[id].arrived=true
    for i in 2:
        var raft: Dictionary=race.rafts[tribes[i]]
        raft.position=poses[i];raft.heading=headings[i];raft.state="underway";raft.stop_position=stops[i];raft.waypoints=[]
        raft.strategy_at=INF # geometry fixture: crew membership is the input
        raft["dock_route"]=true;raft["dock_repaths"]=3;raft.repaths=3
        for id: int in race.actors:
            if race.actors[id].tribe!=tribes[i] or raft.crew.size()>=(first_crew if i==0 else 6):continue
            raft.crew.append(id);race.actors[id].place="aboard";race.actors[id].raft=tribes[i];race.actors[id].arrived=false
        race.update_mass(raft)
    for tribe: String in tribes:check(race.vessel_clear(tribe,race.rafts[tribe].position),"fixture starts without hull penetration")
    var clear:=true
    var free_motion:=false
    # No accepted paddle power must not move a yielded hull.
    for id: int in race.actors:race.actors[id].paddling=false
    for frame in 60:race.advance(1.0/60)
    for i in 2:free_motion=free_motion or race.rafts[tribes[i]].position.distance_to(poses[i])>.001
    check(not free_motion,"no free movement without accepted strokes")
    check(not race.events.any(func(e: Dictionary)->bool:return e.action=="vessel_yield"),"no yielded manoeuvre is consumed without a paddle input")
    for id: int in race.actors:race.actors[id].paddling=true
    var access: Callable=(func(_id: int,action: String)->bool:return action!="vessel") if denied else Callable()
    for frame in 7200:
        race.stroke(1);race.advance(1.0/60,access)
        for tribe: String in tribes:clear=clear and race.vessel_clear(tribe,race.rafts[tribe].position)
    var yields: Array=race.events.filter(func(e: Dictionary)->bool:return e.action=="vessel_yield")
    check(clear,"all accepted poses retain conservative hull separation")
    check(yields.size()==(0 if denied else 1),"no peer yield for permanently denied world clearance" if denied else "one deterministic yield, not unbounded retries")
    for i in 2:
        var raft: Dictionary=race.rafts[tribes[i]]
        check(raft.repaths==3+raft.get("yielded_to",{}).size() and raft.dock_repaths==3,"total manoeuvres reported; finite dock/static recovery budgets unchanged")
        check(not raft.arrived if denied else raft.arrived,"obstruction is respected" if denied else "both real paddle-driven hulls reach their stops")
        if denied:check(raft.position.distance_to(poses[i])<.001,"permanently blocked hull never ghosts or relocates")
        else:check(raft.distance>10,"arrival requires actual travelled distance")
    check(race.reward.status=="claimed" and race.reward.location=="shore","yield cannot create or move the reward")
