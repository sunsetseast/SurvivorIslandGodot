extends SceneTree
var checks:=0
var failures:=0
var camp: TonsaiCamp
var fixture: TonsaiIdolFixture
var host: LocalGameSession
var owner: String
var finger:=100
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize() -> void:call_deferred("run")
func frames(count := 3) -> void:
    for i in count:await physics_frame
func touch(point: Vector2, pressed: bool, id := 100, canceled := false) -> void:
    var event:=InputEventScreenTouch.new();event.index=id;event.position=point;event.pressed=pressed;event.canceled=canceled
    root.push_input(event,true)
func drag(point: Vector2, id := 100) -> void:
    var event:=InputEventScreenDrag.new();event.index=id;event.position=point;root.push_input(event,true)
func tap(button: Button) -> void:
    check(button!=null and button.is_visible_in_tree(),"tap target visible: "+(button.text if button!=null else "missing"))
    if button==null:return
    var point:=button.get_global_rect().get_center()
    touch(point,true);await frames(2);touch(point,false);await frames(3)
func find_button(parent: Node, text: String) -> Button:
    for child in parent.get_children():
        if child is Button and child.text==text:return child
        var found:=find_button(child,text)
        if found!=null:return found
    return null
func fits(panel: IslandActionPanel, label: String) -> void:
    var rect:=Rect2(Vector2.ZERO,Vector2(root.size))
    check(rect.encloses(panel.get_global_rect()),label+" fits viewport")
    check(panel.get_global_rect().encloses(panel.close_button.get_global_rect()),label+" close always visible")
func run() -> void:
    root.size=Vector2i(956,440);root.content_scale_size=root.size
    var cast:=SurvivorContestantCatalog.new("res://diagnostics/idol_cast.json") if FileAccess.file_exists("res://diagnostics/idol_cast.json") else SurvivorContestantCatalog.new()
    var generated:=not cast.available
    if generated:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast);sim.initialize_opening(packet,9)
    host=LocalGameSession.new(sim,sim.player_id);host.enable_island_conversations()
    host.physical_idols=PhysicalIdols.new(host,PhysicalIdols.fixture())
    owner=sim.contestant_for(sim.player_id)
    camp=load("res://tonsai/camp.tscn").instantiate();camp.session=host;root.add_child(camp)
    await frames(30)
    for npc in camp.inhabitants:npc.delay=10000
    for child in camp.get_children():
        if child is TonsaiIdolFixture:fixture=child
    var saves: Array[int]=[0,0]
    fixture.add_testing_action("Save fixture",func() -> void:saves[0]+=1,true)
    fixture.add_testing_action("Load fixture",func() -> void:saves[1]+=1,true)
    check(not fixture.panel.visible and not fixture.testing.visible,"exploration starts without empty diagnostic panels")
    check(camp.interaction._bounds["cache-1"].size.z<.4,"partial cover is separate from package pick bounds")
    var shortcut_pressed: Array[bool]=[false]
    find_button(fixture.testing,"Go to discovery area").pressed.connect(func() -> void:shortcut_pressed[0]=true)
    for dims: Vector2i in [Vector2i(956,440),Vector2i(844,390),Vector2i(812,375)]:
        root.size=dims;root.content_scale_size=dims;await frames(5)
        camp.hud.touch._resize();camp.hud._layout();fixture._layout()
        await tap(fixture.testing_button)
        fixture._layout();await frames(5);fits(fixture.testing,"testing "+str(dims))
        var scroll:=fixture.testing.scroll
        check(scroll.get_v_scroll_bar().max_value>scroll.get_v_scroll_bar().page,"long testing menu actually overflows")
        var before:=camp.player.sensitivity
        var yaw:=camp.player.yaw
        shortcut_pressed[0]=false
        for pass_index in 2:
            var swipe_point:=fixture.testing.scroll.get_global_rect().get_center()
            touch(swipe_point,true)
            for i in 8:
                drag(swipe_point-Vector2(0,float(i+1)*12));await frames(1)
            touch(swipe_point-Vector2(0,96),false);await frames(4)
        check(scroll.scroll_vertical>40,"real touch drag scrolls testing menu "+str(dims))
        check(not shortcut_pressed[0],"scroll never activates the testing shortcut")
        check(camp.player.sensitivity==before,"scroll never activates settings")
        check(is_equal_approx(camp.player.yaw,yaw) and camp.hud.touch.look_finger<0,"scroll does not claim camera")
        for label: String in ["Save fixture","Load fixture"]:
            var pinned:=find_button(fixture.testing,label)
            check(fixture.testing.get_global_rect().encloses(pinned.get_global_rect()),"save/load remain visible after scrolling "+str(dims))
            await tap(pinned)
        check(saves[0]>0 and saves[0]==saves[1],"pinned save/load taps activate exactly once")
        var controller_before:=camp.player.controller_b
        await tap(camp.hud.controller_button)
        check(camp.player.controller_b!=controller_before,"existing controller preference activates after scrolling")
        await tap(camp.hud.controller_button)
        check(camp.player.controller_b==controller_before,"both controller modes retained")
        await tap(fixture.testing.close_button)
        check(not fixture.testing.visible,"fixed close dismisses after scrolling")
        await tap(fixture.possessions_button)
        await frames(3);fixture._layout();fits(fixture.panel,"empty belongings "+str(dims))
        check(fixture.panel.scroll.get_v_scroll_bar().max_value<=fixture.panel.scroll.get_v_scroll_bar().page,"empty belongings never needs scrolling")
        check(fixture.panel.size.y<135,"empty belongings shrinks to its content after wrapping")
        await tap(fixture.panel.close_button)
    # Disabled ordinary two-action list must also fit the smallest landscape.
    var spring: Vector3=camp.destinations[&"spring"]
    camp.player.set_process(false);camp.player.set_physics_process(false)
    camp.player.global_position=spring+Vector3(0,.03,3)
    camp.player.camera.global_position=spring+Vector3(0,2,5);camp.player.camera.look_at(spring+Vector3.UP*.45)
    await frames(3)
    camp.interaction._owner=owner;camp.interaction._select("spring")
    camp.interaction._inspected="spring";camp.interaction._signature="";camp.interaction._process(.3)
    await frames(5)
    check(camp.interaction.panel.visible,"ordinary spring inspection visible")
    check(camp.interaction.options("spring").size()==2,"ordinary spring has two contextual actions")
    check(camp.interaction.panel.scroll.get_v_scroll_bar().max_value<=camp.interaction.panel.scroll.get_v_scroll_bar().page,"two disabled ordinary actions fit 812x375 without scroll")
    camp.interaction.details.text="Detailed contents\n".repeat(12)
    camp.interaction.panel.layout_in(camp.interaction.layout_surface(Vector2(812,375)))
    await frames(5)
    for action in camp.interaction.panel.footer.get_children():
        check(camp.interaction.panel.get_global_rect().encloses(action.get_global_rect()),"short-list actions stay pinned even with long details")
    camp.interaction.clear_selection()
    root.size=Vector2i(956,440);root.content_scale_size=root.size;await frames(5)
    var point: Vector3=fixture.nodes["cache-2"].global_position
    camp.player.set_process(false);camp.player.set_physics_process(false)
    camp.player.global_position=point+Vector3(0,.03,.65)
    camp.player.camera.global_position=point+Vector3(0,1.5,2.5);camp.player.camera.look_at(point+Vector3.UP*.2)
    await frames(3)
    var interaction:=camp.interaction;interaction._owner=owner
    print("CAVITY_UI_PROBE ",interaction.blocked()," ",interaction.visible_object("cache-2")," ",camp.player.camera.global_position," ",interaction.anchor("cache-2"))
    var screen:=camp.player.camera.unproject_position(point+Vector3.UP*.60)
    touch(screen,true);await frames(1);touch(screen,false);await frames(4)
    interaction._process(.3)
    check(interaction.registry.selected=="cache-2","real world touch selects actual cavity geometry")
    await frames(4)
    await tap(find_button(interaction.panel,"Inspect"));interaction._process(.3);await frames(3)
    fits(interaction.panel,"one-action cavity")
    check(interaction.panel.scroll.get_v_scroll_bar().max_value<=interaction.panel.scroll.get_v_scroll_bar().page,"one cavity action fully visible without scroll")
    await tap(find_button(interaction.panel,"Examine cavity"));interaction._process(.3);await frames(4)
    check(host.physical_idols.knows(owner,"cache-2"),"UI examination discovers actual contents")
    check(interaction.panel.scroll.get_v_scroll_bar().max_value<=interaction.panel.scroll.get_v_scroll_bar().page,"two cavity actions fully visible without scroll")
    await tap(find_button(interaction.panel,"Retrieve wrapped object"));interaction._process(.3);await frames(3)
    check("cache-2-package" in host.physical_idols.inventory(owner),"UI retrieves actual wrapped package")
    check("cache-2-idol" not in host.physical_idols.inventory(owner),"retrieval remains opaque")
    camp.player.global_position+=Vector3(0,0,2);await frames(3)
    await tap(fixture.possessions_button)
    await tap(find_button(fixture.panel,"Wrapped package"))
    await tap(find_button(fixture.panel,"Open package"))
    check(host.physical_idols.inventory(owner).size()==3,"delayed UI opening yields independent components")
    await tap(find_button(fixture.panel,"Rules note"))
    await tap(find_button(fixture.panel,"Read note"))
    check(host.physical_idols.knows(owner,"cache-2-note:read"),"UI reading records private knowledge")
    if fixture.art!=null:
        check(fixture.art.panel.visible,"original note presents after UI reading")
        check(not fixture.possessions_button.visible and not fixture.testing_button.visible and camp.interaction.blocked(),"item view hides overlapping shortcuts and world focus")
        await tap(find_button(fixture.art.panel,"Back"))
        check(fixture.panel.visible and not fixture.art.panel.visible,"art back returns to selected possession")
        check(fixture.possessions_button.visible and not camp.hud.inspection_open,"dismissing item view restores contextual controls")
    else:
        check(fixture.panel.visible and "Congratulations" in fixture._notice,"public fallback shows authoritative readable note")
    await tap(fixture.panel.close_button)
    var npc: TonsaiNpc=camp.inhabitants[0]
    npc.global_position=camp.player.global_position+Vector3(.4,0,0)
    npc.set_physics_process(false)
    await frames(3)
    await tap(fixture.possessions_button)
    await tap(find_button(fixture.panel,"Give…"))
    await tap(find_button(fixture.panel,"Give to "+npc.display_name))
    check(host.physical_idols.state.items["cache-2-note"].owner==npc.contestant,"UI transfers note independently")
    check(host.physical_idols.state.items["cache-2-idol"].owner==owner,"note transfer preserves separate idol ownership")
    check(host.physical_idols.knows(owner,"cache-2-note:read"),"note transfer retains prior private knowledge")
    await tap(fixture.panel.close_button)
    await tap(fixture.testing_button)
    var scroll:=fixture.testing.scroll
    var spot:=find_button(fixture.testing,"Go to discovery area").get_global_rect().get_center()
    touch(spot,true,401);drag(spot-Vector2(0,60),401);await frames(2)
    touch(spot-Vector2(0,60),false,401,true);await frames(2)
    check(scroll._finger<0 and camp.hud.touch.look_finger<0,"canceled UI swipe clears both ownership paths")
    touch(spot,true,-2147483648);drag(spot-Vector2(0,25),-2147483648);await frames(1)
    check(scroll._finger==2147483648,"UI scroll preserves the complete touch identifier domain")
    scroll._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
    check(scroll._finger<0,"high-bit touch cancels on focus loss")
    touch(spot-Vector2(0,25),false,-2147483648,true);await frames(1)
    touch(spot,true,402);await frames(1)
    scroll._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
    check(scroll._finger<0,"focus loss cancels UI scroll ownership")
    touch(spot,false,402,true);await frames(1)
    touch(spot,true,403);await frames(1)
    scroll.get_viewport().size_changed.emit()
    check(scroll._finger<0,"resize cancels UI scroll ownership")
    touch(spot,false,403,true);await frames(1)
    await tap(fixture.testing.close_button)
    # Both independent owners remain available outside the compact action sheet.
    camp.player.set_process(true);camp.player.set_physics_process(true);camp.player.sync_camera()
    var start:=camp.player.global_position;var yaw:=camp.player.yaw
    var left:=Vector2(100,root.size.y-65);var right:=Vector2(460,240)
    touch(left,true,301);drag(left+Vector2(0,-35),301)
    touch(right,true,302);drag(right+Vector2(50,0),302)
    await frames(20)
    check(camp.player.global_position.distance_to(start)>.1,"ordinary left-finger movement preserved")
    check(not is_equal_approx(camp.player.yaw,yaw),"independent right-finger camera preserved")
    touch(right+Vector2(50,0),false,302);touch(left,false,301);await frames(3)
    check(camp.hud.touch.move_finger<0 and camp.hud.touch.look_finger<0,"both touch owners release")
    # Associated clue uses the same physical operations and describes the revised scene.
    point=fixture.nodes["clue-site"].global_position
    camp.player.set_process(false);camp.player.set_physics_process(false)
    camp.player.global_position=point+Vector3(0,.03,.3)
    camp.player.camera.global_position=point+Vector3(0,1.5,2.5);camp.player.camera.look_at(point+Vector3.UP*.06)
    await frames(3)
    interaction._select("clue-site");interaction._process(.3);await frames(3)
    await tap(find_button(interaction.panel,"Inspect"));interaction._process(.3);await frames(3)
    await tap(find_button(interaction.panel,"Examine"));interaction._process(.3);await frames(3)
    await tap(find_button(interaction.panel,"Retrieve"));await frames(3)
    await tap(fixture.possessions_button)
    await tap(find_button(fixture.panel,"Written clue"))
    await tap(find_button(fixture.panel,"Read clue"))
    check(host.physical_idols.knows(owner,"clue:read"),"associated clue read through the same private UI")
    check("hollow stump" in host.physical_idols.note_text("clue") and "fallen roots" in host.physical_idols.note_text("clue"),"clue describes actual replacement scenery")
    # Shared movement-side taps must permit deliberate physical selection.
    camp.interaction.clear_selection();fixture.panel.hide();fixture.testing.hide()
    if fixture.art!=null:fixture.art.close()
    camp.hud.touch.cancel()
    var world_taps: Array=[]
    camp.hud.touch.world_tapped.connect(func(p: Vector2) -> void:world_taps.append(p))
    var left_tap:=Vector2(root.size.x*.30,root.size.y*.60)
    touch(left_tap,true,401);touch(left_tap,false,401)
    check(world_taps.size()==1,"stationary movement-side touch permits physical selection")
    touch(left_tap,true,402);drag(left_tap+Vector2(30,0),402);touch(left_tap+Vector2(30,0),false,402)
    check(world_taps.size()==1 and camp.hud.touch.move_finger<0,"movement drag is not selection and releases")
    touch(left_tap,true,403);touch(left_tap,false,403,true)
    check(world_taps.size()==1,"cancelled movement-side touch never selects")
    var right_tap:=Vector2(root.size.x*.7,root.size.y*.6)
    touch(right_tap,true,404);touch(left_tap,true,405);touch(left_tap,false,405)
    check(world_taps.size()==1,"second thumb during camera control never selects")
    touch(right_tap,false,404,true)
    camp.free();host.close_island_conversations()
    if generated:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("Mobile discovery UI: ",checks," checks; ",failures," failures")
    quit(1 if failures else 0)
