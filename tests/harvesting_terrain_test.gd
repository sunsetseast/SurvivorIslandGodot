extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("run")
func run() -> void:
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
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,2)
    var roster := SurvivorSeasonConfiguration.roster_for(config,catalog,"a".repeat(32))
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog).result(),config,catalog)
    var h := CampHarvesting.initial(roster,packet.tribal_inventory,1)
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
    print("Harvest candidate terrain failures: ",failures)
    region.queue_free()
    quit(1 if failures else 0)
