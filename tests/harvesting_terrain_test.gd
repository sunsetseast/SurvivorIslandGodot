extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("run")
func run() -> void:
    var catalog_existed := FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH)
    var catalog_before := FileAccess.get_file_as_string(SurvivorContestantCatalog.PRIVATE_PATH) if FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH) else ""
    var site := TonsaiSiteData.new()
    if not site.load_inputs(): quit(1); return
    var region := NavigationRegion3D.new()
    root.add_child(region)
    region.navigation_mesh=load("res://tonsai/generated/navigation.res")
    var map := region.get_navigation_map()
    for attempt in 300:
        await physics_frame
        if NavigationServer3D.map_get_iteration_id(map)>0 and NavigationServer3D.map_get_closest_point(map,site.ground(2,-39.6)).distance_to(site.ground(2,-39.6))<1.2: break
        OS.delay_msec(2)
    # A terrain manifest needs tribe counts, not an on-disk contestant catalogue.
    # Keep this fixture isolated from later private-portrait regression checks.
    var roster := {}
    for index in 18: roster[str(index+1)]={"tribe":"habitat-"+str(index/9)}
    var h := CampHarvesting.initial(roster,{"habitat-0":{},"habitat-1":{}},1)
    if h.sources.size()!=36:
        failures+=1
        printerr("FAIL: terrain fixture must cover maximum nine-member source counts")
    for id: String in h.sources:
        var row: Dictionary = h.sources[id]
        var points: Array = [row.position,CampHarvesting.approach(row)]
        for ordinal in int(CampHarvesting.YIELDS[row.type][1]): points.append(CampHarvesting.landing(row,ordinal))
        for point: Array in points:
            var p := site.ground(point[0],point[2])
            var origin := site.ground(CampGathering.STOCKPILE[0],CampGathering.STOCKPILE[2])
            var path := NavigationServer3D.map_get_path(map,origin,p,true)
            var length := 0.0
            for index in range(1,path.size()): length+=Vector2(path[index].x-path[index-1].x,path[index].z-path[index-1].z).length()
            if path.is_empty() or absf(length-GatheringPaths.distance(CampGathering.STOCKPILE,point))>.75:
                failures+=1
                print("DISTANCE ",id," ",point," ",length)
            var closest := NavigationServer3D.map_get_closest_point(map,p)
            if Vector2(p.x-closest.x,p.z-closest.z).length()>.25 or absf(p.y-closest.y)>.6:
                failures+=1
                print("BLOCKED ",id," ",point," nearest ",closest)
    var catalog_after := FileAccess.get_file_as_string(SurvivorContestantCatalog.PRIVATE_PATH) if FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH) else ""
    if FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH)!=catalog_existed or catalog_after!=catalog_before:
        failures+=1
        printerr("FAIL: terrain fixture must not change contestant catalogue")
    print("Harvest candidate terrain failures: ",failures)
    region.queue_free()
    quit(1 if failures else 0)
