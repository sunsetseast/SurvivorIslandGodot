extends SceneTree
## Phase 5E conversation UI integration (UI-owned): boots the real camp on a v9
## test-pathway season with the technical fixture cast (no private models), then
## drives only the UI contract: begin_talk, panel choices, conversation_act, a
## walk-away close and End. Asserts one close each, no lock, no pause, and that
## camera-orbit fingers still work while the panel is open.
var failures := 0
var generated_catalog := false
var camp: TonsaiCamp
var closes: Array = []

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        printerr("FAIL: ", label)

func frames(count_value: int) -> void:
    for i in count_value:
        await physics_frame
        camp.local_host.step(1.0 / 60)

func touch(id: int, point: Vector2, pressed: bool) -> void:
    var event := InputEventScreenTouch.new()
    event.index = id
    event.position = point
    event.pressed = pressed
    root.push_input(event, true)

func drag(id: int, point: Vector2, relative: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index = id
    event.position = point
    event.relative = relative
    root.push_input(event, true)

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    root.size = Vector2i(956, 440)
    var cast := SurvivorContestantCatalog.new()
    if not cast.available:
        if FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH):
            quit(1)
            return
        generated_catalog = true
        cast = OpeningFixture.catalog()
    var config := OpeningFixture.config(cast, 2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config, cast).result(), config, cast)
    var sim := SeasonSimulation.new("a".repeat(32), "b".repeat(32), 42)
    sim.configure(config, cast)
    sim.initialize_opening(packet, ConversationTuning.RULESET_VERSION)
    camp = load("res://tonsai/camp.tscn").instantiate()
    camp.session = LocalGameSession.new(sim, sim.player_id)
    root.add_child(camp)
    await frames(10)
    check(camp.conversation_v9(), "camp reports v9")
    check(not camp.dialogue_holds(), "v9 dialogue holds nothing")
    check(camp.hud.conversation != null and camp.hud.conversation_panel != null, "engineering hookup installed the controller and panel")
    var panel: ConversationPanel = camp.hud.conversation_panel
    var controller: ConversationController = camp.hud.conversation
    panel.reduced_motion = true
    panel.dismissed.connect(func(status: String) -> void: closes.append(status))
    var helper: TonsaiNpc = camp.inhabitants[0]
    for npc: TonsaiNpc in camp.inhabitants:
        npc.delay = 1000
        sim.camps[sim.roster[npc.contestant].location].interrupt(npc.contestant, sim.tick)
    for attempt in 200:
        var anchor: Vector3 = camp.destinations[&"spring"]
        if anchor.distance_to(NavigationServer3D.map_get_closest_point(camp.navigation.get_navigation_map(), anchor)) < 1.2:
            break
        OS.delay_msec(2)
        await physics_frame
    var point: Vector3 = camp.destinations[&"spring"]
    camp.player.position = point + Vector3.UP * .1
    helper.position = point + Vector3(.8, .1, 0)
    await frames(3)
    check(not panel.is_open(), "panel starts hidden")
    camp.hud.refresh()
    var drink_was_offered := camp.hud.drink_button.visible
    var sip_was_offered := camp.hud.sip_button.visible
    check(drink_was_offered, "Fill my canteen is offered at the spring before talking")
    check(camp.begin_talk(), "begin_talk opens a v9 conversation")
    await frames(2)
    check(is_instance_valid(camp.partner), "camp has a partner")
    check(panel.is_open() and panel.visible and panel.state == "active", "panel opened from the open event")
    check(not camp.player.locked, "no player lock in v9")
    check(not camp.local_host.paused, "no world pause in v9")
    check(camp.hud.dialog.visible == false, "legacy v8 dialog stays hidden")
    check(panel.end_button.is_visible_in_tree(), "End visible")
    check(panel.choices.visible_labels().size() >= 1 and panel.choices.visible_labels().size() <= 4, "1-4 choice rows from the real view")
    var view := camp.conversation_view()
    check(view.get("active", false) and view.has("choices") and not view.has("invitation"), "real view carries choices")
    check(view.get("transcript", []) is Array and (view.transcript as Array).size() >= 1, "the view opens with a transcript row")
    var opener: Dictionary = view.transcript[0]
    check(str(opener.get("intent", "")) in ["_greet", "_recall"] and not str(opener.get("text", "")).is_empty(), "opening row is a partner greet or recall with text")
    var shown := panel.transcript.visible_texts()
    check(shown.size() >= 1 and shown[0] == str(opener.text), "the panel shows the opening line: %s" % [shown])
    for choice: Dictionary in view.choices:
        check(not choice.get("label", "").is_empty(), "choice has a label")
    check(panel.speaker_label.text == helper.display_name, "speaker name resolved through the public roster")
    camp.hud.refresh()
    check(camp.hud.nearby_button.visible == false and not camp.hud.run_button.visible, "dock-overlapped HUD buttons hide while talking")
    check(not camp.hud.gather_button.visible and not camp.hud.place_button.visible and not camp.hud.rest_button.visible and not camp.hud.drink_button.visible and not camp.hud.tribe_water_button.visible and not camp.hud.sip_button.visible and not camp.hud.fruit_button.visible and not camp.hud.eat_button.visible, "gather, rest, drink and other refused practical actions hide while talking")

    # Geometry at the real HUD: clear of the stick claim zone.
    var viewport := root.get_visible_rect().size
    var rect := panel.get_global_rect()
    check(rect.position.x >= viewport.x * .47, "panel left edge right of the 47%% claim split (%s)" % rect)
    check(Rect2(0, viewport.y * .39, viewport.x * .47, viewport.y * .61).intersects(rect) == false, "panel clear of the stick zone")

    # Camera orbit above the dock still works with the panel open.
    var yaw_before: float = camp.player.rendered_yaw()
    var orbit_point := Vector2(viewport.x * .64, 120.0)
    check(not rect.has_point(orbit_point), "orbit start point is above the dock")
    touch(7, orbit_point, true)
    check(camp.hud.touch.look_finger == 7, "CampTouch claims the look finger above the dock")
    drag(7, orbit_point + Vector2(60, 0), Vector2(60, 0))
    await frames(4)
    check(not is_equal_approx(camp.player.rendered_yaw(), yaw_before), "a look finger above the dock orbits the camera while talking")
    touch(7, orbit_point + Vector2(60, 0), false)
    # A look finger that starts in the orbit area keeps ownership across the panel.
    yaw_before = camp.player.rendered_yaw()
    touch(8, orbit_point, true)
    drag(8, rect.get_center(), Vector2(0, 90))
    drag(8, rect.get_center() + Vector2(-40, 0), Vector2(-90, 0))
    await frames(4)
    check(not is_equal_approx(camp.player.rendered_yaw(), yaw_before), "an owned look finger keeps orbiting when it crosses the panel")
    touch(8, rect.get_center(), false)
    # Stick finger in the claim zone moves the player without closing the panel.
    var stick := Vector2(viewport.x * .12, viewport.y * .8)
    touch(9, stick, true)
    drag(9, stick + Vector2(0, -50), Vector2(0, -50))
    await frames(2)
    check(camp.hud.touch.move_finger == 9, "the stick claims a finger in its zone while the panel is open")
    touch(9, stick, false)

    # One beat through the panel. The earlier "step 0 -> 2, committed_first_tap=false"
    # log was a test bug: activate() submits an act, the controller refreshes the
    # new beat (which clears `committed`), and a second activate then fired a
    # second act. The engine increments `step` (`live.beats`) by one per talk.act;
    # opening is step 0. Count acts on the panel signal, and tap once.
    var acts: Array = []
    panel.act_requested.connect(func(intent: String, ref: String) -> void: acts.append([intent, ref]))
    panel.arm(Time.get_ticks_msec() - 1000)
    var transcript_before := panel.transcript.visible_texts().size()
    var step_before := int(camp.conversation_view().step)
    var subjectless := -1
    for i in panel.choices._actions.size():
        var action: Dictionary = panel.choices._actions[i]
        if action.get("kind", "") == "entry" and (action.choice.get("subjects", []) as Array).is_empty():
            subjectless = i
            break
    check(subjectless >= 0, "opening list has a subject-less choice to submit in one tap")
    panel.choices.activate(subjectless)
    await frames(2)
    var after := camp.conversation_view()
    check(acts.size() == 1, "one tap commits exactly one act: %s" % [acts])
    check(int(after.get("step", -1)) == step_before + 1, "one act advances step by 1 (%s -> %s)" % [step_before, after.get("step")])
    check((after.get("transcript", []) as Array).size() > transcript_before and not panel.transcript.last_line().is_empty(), "the panel appends the partner's reply")
    check(closes.is_empty(), "no close from an ordinary beat")

    # Clock mode through the panel reaches the session.
    if panel.is_open():
        panel.choices.reset()
        panel.pace_button.pressed.emit()
        panel.choices.activate(2)
        check(camp.session.clock_mode() == "held" and panel.pace_button.text == "Held", "Held selected through session.set_clock_mode")
        controller.request_clock_mode("relaxed")
        check(camp.session.clock_mode() == "relaxed", "Relaxed restored")

    # Walk away: one clean close, no lock.
    camp.player.position = point + Vector3(30, 0, 0)
    for i in 120:
        await frames(1)
        if not panel.is_open() or panel.state == "closing":
            break
    check(panel.state == "closing" or not panel.is_open(), "walking away closes the panel (state %s)" % panel.state)
    check(panel.state == "hidden" or panel.banner.word.text.ends_with("walked away"), "neutral walked-away banner")
    check(not camp.player.locked and camp.partner == null, "no lock and no partner after walking away")
    check(not sim._live.has(sim.contestant_for(sim.player_id)), "the exchange ended in the simulation")
    panel.close_button.pressed.emit()
    panel.close_button.pressed.emit()
    await frames(2)
    check(closes.size() == 1, "exactly one close for the walk-away: %s" % [closes])
    check(closes == ["left"], "walk-away reports status left")

    # End path: reopen, press End, one more close.
    camp.player.position = point + Vector3.UP * .1
    helper.position = point + Vector3(.8, .1, 0)
    await frames(30)
    var reopened := camp.begin_talk()
    await frames(2)
    check(reopened and panel.is_open(), "a second conversation opens after a close")
    panel.arm(Time.get_ticks_msec() - 1000)
    panel.end_button.pressed.emit()
    await frames(2)
    check(not panel.is_open() and closes.size() == 2 and closes[1] == "ended", "End closes once with 'ended': %s" % [closes])
    check(not camp.player.locked and camp.partner == null, "no lock after End")
    camp.hud.refresh()
    check(camp.hud.run_button.visible or camp.player.swimming(), "HUD buttons return after the close")
    check((not drink_was_offered or camp.hud.drink_button.visible) and (not sip_was_offered or camp.hud.sip_button.visible), "drink and sip return after the conversation ends")
    camp.end_talk()
    await frames(2)
    check(closes.size() == 2, "a stray end_talk after the close adds no second close")

    camp.queue_free()
    await process_frame
    if generated_catalog:
        DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("conversation_camp_test failures: ", failures)
    quit(1 if failures else 0)
