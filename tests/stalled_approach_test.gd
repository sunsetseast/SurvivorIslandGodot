extends SceneTree
## Observed stalled approach with spent contested-route budget; real hull and strokes.
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func run() -> void:
    var catalog := SurvivorContestantCatalog.new()
    if not catalog.available: catalog=load("res://tests/marooning_test.gd").fixture()
    for count_value: int in [2,3]:
        var start := Vector3(-1.431093,.55,108.2975)
        var setup := SurvivorNewSeasonSetup.new()
        setup.selected_id=18
        var division := SurvivorSeasonConfiguration.new()
        division.count=count_value
        division.seed_value=1372773787
        division.assign(catalog)
        var preview := MarooningPreview.new()
        preview.catalog=catalog
        preview.configuration=division.configuration(catalog,setup)
        root.add_child(preview)
        await process_frame
        preview.finish_intro()
        preview.session.start(false)
        var race := preview.session.race
        var tribe: String=race.actors[18].tribe
        var raft: Dictionary=race.rafts[tribe]
        # Explicit initial fixture: full crew already aboard the real loaded hull.
        raft.position=start
        raft.dock_side=-1.0 if start.x<race.reward_position.x else 1.0
        raft.heading=0.0
        raft.repaths=3
        raft.waypoints.clear()
        var omitted := false
        for id: int in race.actors:
            var actor: Dictionary=race.actors[id]
            actor.collect_until=INF
            if actor.tribe!=tribe: continue
            if count_value==2 and id!=18 and not omitted:
                omitted=true
                actor.place="shore"
                actor.mode="shore"
                actor.arrived=true
                actor.position=raft.shore_center
                continue
            actor.raft=tribe
            actor.place="aboard"
            actor.mode="aboard"
            raft.crew.append(id)
            actor.position=race.to_world(tribe,MarooningRace.seat(int(actor.seat_index)))
        for item_id: String in preview.session.scramble.items.keys().slice(0,24):
            var item: Dictionary=preview.session.scramble.items[item_id]
            item.state=MarooningScramble.State.SECURED
            item.tribe=tribe
            item.actor=0
            item["secured_at"]=-10.0
            item["location"]="raft"
        preview.session.sync_cargo()
        check(race.commit_launch(tribe,"technical_dock_fixture"),"Fixture has actual willing crew")
        raft.waypoints=[Vector3(-9.5,.55,108.3197),Vector3(-9.5,.55,126)]
        raft["dock_route"]=true
        check(raft.crew.size()==(8 if count_value==2 else 6),"Actual crew retained in both tribe formats")
        var crew: Array=raft.crew.duplicate()
        var cargo: Array=raft.cargo_ids.duplicate()
        race.reward.status="claimed"
        race.reward.location="shore"
        race.reward.tribe=tribe
        race.reward.actor=18
        race.reward.secured=true
        for frame in 7200:
            await physics_frame
            race.stroke(18)
            if raft.arrived: break
            if raft.crew!=crew:
                check(false,"Crew membership unchanged underway")
                break
        print("DOCK_PROGRESS ",JSON.stringify({"start":start,"end":raft.position,"elapsed":race.elapsed,"distance":raft.distance,"repaths":raft.repaths,"arrived":raft.arrived}))
        check(int(raft.get("dock_repaths",0))>0 and int(raft.get("dock_repaths",0))<=3 and raft.repaths<=6,"Dock recovery is separate and bounded")
        check(raft.arrived,"Real hull clears dock and physically reaches shore")
        check(raft.distance>40 and raft.max_speed>0,"Real paddle-driven journey distance")
        check(preview.session.recoveries.is_empty(),"No relocation/fade assist")
        check(preview.session.scramble.items.size()==50 and raft.cargo_ids==cargo,"Exact cargo ledger retained")
        for item_id: String in cargo:
            check(preview.session.scramble.items[item_id].tribe==tribe,"Cargo ownership retained")
        # Permanently denied clearance must exhaust the finite dock budget,
        # never ghost through an obstruction or retry without a bound.
        raft.position=start
        raft.heading=0.0
        raft.arrived=false
        raft.state="underway"
        raft.crew=crew.duplicate()
        raft.waypoints=[Vector3(-9.5,.55,108.3197),Vector3(-9.5,.55,126)]
        raft.repaths=3
        raft["dock_repaths"]=0
        raft["reverse_remaining"]=0.0
        raft["progress_position"]=start
        raft.blocked_seconds=0.0
        for id_value: Variant in crew:
            race.actors[int(id_value)].strokes=1
            race.actors[int(id_value)].stroke_at=race.elapsed
            race.actors[int(id_value)].power=100.0
        for step in 1200:
            race.move_raft(tribe,func(_actor: int,_action: String) -> bool: return false)
        check(raft.position==start and not raft.arrived,"Denied clearance cannot fabricate movement/arrival")
        check(raft.repaths==6 and int(raft.dock_repaths)==3,"Persistent obstruction exhausts bounded recovery")
        preview.queue_free()
        await process_frame
    print("Stalled approach: ",failures," failures")
    quit(1 if failures else 0)
