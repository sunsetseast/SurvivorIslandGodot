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

## An NPC the engine will let approach the player now (available, in presence).

## Open a practical-request conversation through the approach card (engine fixture
## plus accept). `skip` are NPCs who already declined today.
func ensure_practical_needs(sim: SeasonSimulation, me_id: String) -> void:
    for id: String in sim.roster:
        if id == me_id or not sim.roster.has(id) or sim.roster[id].tribe != sim.roster[me_id].tribe:
            continue
        if sim.water_state.canteens.has(id):
            sim.water_state.canteens[id] = 0
    sim._tick_memo.clear()
    sim._tick_memo_at = -1

func open_practical(sim: SeasonSimulation, me_id: String, skip: Array) -> Dictionary:
    if sim.social_exchange.invitations.has(me_id):
        sim.social_exchange.invitations.erase(me_id)
    sim.social_physical_locations = [sim.roster[me_id].location]
    sim.dynamics_observer = func(_a: String, _b: String, _l: String, _m: String) -> bool: return true
    ensure_practical_needs(sim, me_id)
    for npc: TonsaiNpc in camp.inhabitants:
        if not sim.roster.has(npc.contestant):
            continue
        var need: Dictionary = SocialInitiative.practical_need(sim, npc.contestant, me_id)
        if need.is_empty() or ("%s:%s" % [npc.contestant, need.category]) in skip:
            continue
        # This UI fixture teleports an idle speaker. A private-cast worker may
        # still own a gathering route even after the camp activity is interrupted.
        # Preserve production unavailability; cancel only the fixture's empty route.
        if sim.gathering_state.routes.has(npc.contestant):
            check(not SocialInitiative.available(sim, npc.contestant), "a gathering route keeps a natural worker unavailable")
        if CampGathering.held(sim.gathering_state, npc.contestant) != "" or sim.gathering_state.actions.has(npc.contestant):
            continue
        sim.camps[sim.roster[npc.contestant].location].interrupt(npc.contestant, sim.tick)
        sim.gathering_state.routes.erase(npc.contestant)
        npc.delay = 1000
        npc.position = camp.player.position + Vector3(.8, .1, 0)
        if not SocialInitiative.available(sim, npc.contestant) or not sim._direct_presence(npc.contestant, me_id):
            continue
        sim.social_exchange.intentions.erase(npc.contestant)
        sim.social_exchange.intentions[npc.contestant] = {"m": "practical", "to": me_id, "st": "seek", "ev": "d" + str(sim.day()), "s": str(need.category), "at": sim.tick, "n": 0, "r": -1, "day": sim.day()}
        if not sim._intention_try(npc.contestant):
            sim.social_exchange.intentions.erase(npc.contestant)
            continue
        camp.hud.conversation.refresh()
        await frames(2)
        var card: ConversationApproachCard = camp.hud.conversation_card
        if card == null or card.state != "waiting":
            sim.social_exchange.intentions.erase(npc.contestant)
            continue
        card.armed_at_msec = 0
        card.press("accept")
        await frames(3)
        var view := camp.conversation_view()
        if bool(view.get("active", false)) and not (view.get("request", {}) as Dictionary).is_empty():
            return {"npc": npc, "category": str(need.category), "exchange": str(view.get("exchange", "")), "step": int(view.get("step", 0))}
        if camp.hud.conversation_panel.is_open():
            camp.end_talk()
            await frames(2)
    return {}

func approacher(sim: SeasonSimulation, me_id: String, skip: Array) -> TonsaiNpc:
    for npc: TonsaiNpc in camp.inhabitants:
        if npc.contestant in skip or not sim.roster.has(npc.contestant):
            continue
        sim.camps[sim.roster[npc.contestant].location].interrupt(npc.contestant, sim.tick)
        npc.delay = 1000
        npc.position = camp.player.position + Vector3(.8, .1, 0).rotated(Vector3.UP, float(skip.size()) * 1.7)
        if SocialInitiative.available(sim, npc.contestant) and sim._direct_presence(npc.contestant, me_id):
            return npc
    return null

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    root.size = Vector2i(956, 440)
    var speaker_font := ConversationStyle.speaker_font()
    var font_changes := [0]
    var changed := func() -> void: font_changes[0] += 1
    speaker_font.changed.connect(changed)
    for i in 20:
        check(ConversationStyle.speaker_font() == speaker_font, "speaker font identity stays stable")
    check(font_changes[0] == 0, "font lookup during drawing never invalidates the font")
    speaker_font.changed.disconnect(changed)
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
    var entries := panel.choices._actions.filter(func(a: Dictionary) -> bool: return a.kind == "entry")
    check(entries.size() >= 1 and entries.size() <= ConversationSelectionAdapter.PRIMARY_MAX, "1-5 primary suggestions from the real view (%s)" % entries.size())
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

    # Camera orbit still works with the M2 sheet open: a look finger in the lane
    # between the claim split and the sheet (UI_UX.md §7).
    var yaw_before: float = camp.player.rendered_yaw()
    var orbit_point := Vector2((viewport.x * .47 + rect.position.x) * .5, viewport.y * .25)
    check(not rect.has_point(orbit_point) and orbit_point.x > viewport.x * .47, "orbit start point is in the camera lane beside the sheet")
    touch(7, orbit_point, true)
    check(camp.hud.touch.look_finger == 7, "CampTouch claims the look finger beside the sheet")
    drag(7, orbit_point + Vector2(60, 0), Vector2(60, 0))
    await frames(4)
    check(not is_equal_approx(camp.player.rendered_yaw(), yaw_before), "a look finger beside the sheet orbits the camera while talking")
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
        if action.get("kind", "") == "entry" and not bool(action.choice.get("needs_subject", false)):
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

    # ---- M3 approach card at the real camp (UI_CONTRACT 5).
    var card: ConversationApproachCard = null
    for child in camp.hud.get_children():
        if child is ConversationApproachCard:
            card = child
    check(card != null and card == camp.hud.conversation_card, "the camp built the approach card and the HUD holds it")
    card.reduced_motion = true
    var me_id := sim.contestant_for(sim.player_id)
    var location: String = sim.roster[me_id].location
    sim.social_physical_locations = [location]
    sim.dynamics_observer = func(_a: String, _b: String, _l: String, _m: String) -> bool: return true
    var near := Vector3(.8, .1, 0)
    helper.position = camp.player.position + near
    await frames(3)
    sim.social_exchange.intentions[helper.contestant] = {"m": "get_acquainted", "to": me_id, "st": "seek", "ev": "d" + str(sim.day()), "s": "", "at": sim.tick, "n": 0, "r": -1, "day": sim.day()}
    check(sim._intention_try(helper.contestant), "fixture: an NPC approaches the player")
    controller.refresh()
    await frames(2)
    var invitation: Dictionary = camp.conversation_view().get("invitation", {})
    check(not invitation.is_empty() and str(invitation.get("from", "")) == helper.contestant, "the real view carries the invitation")
    check(card.visible and card.state == "waiting" and card.name_label.text == helper.display_name, "the card renders from the view's invitation")
    check(not panel.is_open() and card.opener.text == str(invitation.get("label", "")), "a pending card leaves the panel closed and shows the engine's label")
    check(card.chip.visible and ConversationStyle.FAMILIARITY.values().has(card.chip.word.text), "familiarity chip shows new/met/familiar: %s" % [card.chip.word.text])
    check(card.get_global_rect().position.x >= viewport.x * .47 and not Rect2(0, viewport.y * .39, viewport.x * .47, viewport.y * .61).intersects(card.get_global_rect()), "the card is clear of the stick zone: %s" % [card.get_global_rect()])
    camp.hud.refresh()
    check(not camp.hud.run_button.visible and not camp.hud.nearby_button.visible, "Run, Dive and Talk-to hide under the card")
    check(is_equal_approx(card.distance, camp.conversation_distance()) and card.distance < 1.0, "the card reads camp.conversation_distance: %s" % [card.distance])
    # A card further away than the stay-close line asks the player to stay close.
    helper.position = camp.player.position + Vector3(SeasonSimulation.REACH * .9, 0, 0)
    controller.refresh()
    check(card.chip.word.text == "Stay close", "Stay close appears from conversation_distance while the card is pending: %s" % [card.chip.word.text])
    helper.position = camp.player.position + near
    # Held: bar frozen, never offered in a shared world.
    var progress_before := float(camp.conversation_view().invitation.progress)
    check(camp.session.shared_world == false and camp.session.set_clock_mode("held"), "a solo local world accepts Held")
    controller.refresh()
    var bar_before := card.lapse.ratio
    var held_tick: int = sim.tick
    await frames(40)
    controller.refresh()
    check(sim.tick == held_tick and card.lapse.held and is_equal_approx(card.lapse.ratio, bar_before) and is_equal_approx(float(camp.conversation_view().invitation.progress), progress_before), "Held: the world, the lapse bar and the engine's progress all stand still")
    camp.session.set_clock_mode("relaxed")
    controller.refresh()
    for i in 12:
        sim.advance(location)
    controller.refresh()
    check(not card.lapse.held and card.lapse.ratio < bar_before - .01, "Relaxed: the bar moves again")
    camp.session.shared_world = true
    controller.probe_clock_modes()
    check(not controller.offered_modes.has("held") and camp.session.clock_mode() == "relaxed", "a shared world never offers Held, and probing leaves the clock alone: %s" % [controller.offered_modes])
    camp.session.shared_world = false
    controller.probe_clock_modes()
    check(controller.offered_modes.has("held"), "Held is offered again in a solo world")
    # Later: one answer, the card leaves quietly, the view says why.
    card.armed_at_msec = 0
    card.press("later")
    controller.refresh()
    await frames(2)
    check(not card.visible and card.state == "hidden" and not panel.is_open(), "an answered card hides with no moved-on note")
    var closed: Dictionary = camp.conversation_view().get("invitation_closed", {})
    check(str(closed.get("status", "")) == "later" and not camp.conversation_view().has("invitation"), "the view reports invitation_closed: later")
    controller.refresh()
    check(not card.visible, "a persisting invitation_closed does not bring the card back")
    var stale: Dictionary = camp.answer_invitation(str(invitation.token), "accept")
    check(not stale.get("ok", true) and stale.get("reason", "") == "stale", "answering a closed card is stale")

    # Accept: invited conversation opens with the NPC's opener as transcript[0].
    sim.social_exchange.intentions.erase(helper.contestant)
    var second := approacher(sim, me_id, [helper.contestant])
    check(second != null, "fixture: a second NPC can approach")
    await frames(2)
    sim.social_exchange.intentions[second.contestant] = {"m": "get_acquainted", "to": me_id, "st": "seek", "ev": "d" + str(sim.day()), "s": "", "at": sim.tick, "n": 0, "r": -1, "day": sim.day()}
    check(sim._intention_try(second.contestant), "fixture: a second NPC approaches (available %s, present %s)" % [SocialInitiative.available(sim, second.contestant), sim._direct_presence(second.contestant, me_id)])
    controller.refresh()
    check(card.visible and card.name_label.text == second.display_name, "a new card appears for the next approach")
    card.armed_at_msec = 0
    var closes_before := closes.size()
    card.press("accept")
    await frames(3)
    check(panel.is_open() and panel.invited and not card.visible, "accept opens the panel as an invited conversation and hides the card")
    var invited_view := camp.conversation_view()
    check(str(invited_view.get("with", "")) == second.contestant and not (invited_view.transcript as Array).is_empty(), "the view opens with the inviter's opener")
    check(panel.transcript.visible_texts()[0] == str((invited_view.get("transcript", [{}]) as Array)[0].get("text", "")), "the panel shows the NPC's opener as the first line")
    camp.hud.refresh()
    check(not camp.hud.run_button.visible, "HUD stays docked-clear in the invited conversation")
    panel.arm(Time.get_ticks_msec() - 1000)
    panel.end_button.pressed.emit()
    await frames(2)
    check(closes.size() == closes_before + 1 and not panel.invited, "the invited conversation closes once and clears the flag")

    # Lapse: an unanswered card closes by itself and shows the soft note once.
    var third := approacher(sim, me_id, [helper.contestant, second.contestant])
    check(third != null, "fixture: a third NPC can approach")
    await frames(2)
    sim.social_exchange.intentions[third.contestant] = {"m": "get_acquainted", "to": me_id, "st": "seek", "ev": "d" + str(sim.day()), "s": "", "at": sim.tick, "n": 0, "r": -1, "day": sim.day()}
    check(sim._intention_try(third.contestant), "fixture: a third NPC approaches")
    controller.refresh()
    check(card.visible and card.state == "waiting", "the third card is waiting")
    for i in ConversationTuning.INVITATION_LAPSE_TICKS + 4:
        sim.advance(location)
    controller.refresh()
    check(str(camp.conversation_view().get("invitation_closed", {}).get("status", "")) == "lapsed", "the engine reports lapsed")
    check(card.state == "note" and card.opener.text == third.display_name + " moved on" and not card.action_row.visible, "a lapsed card becomes a soft moved-on note")
    controller.refresh()
    check(card.state == "note", "polling does not retrigger the note")
    card.hide_card()
    controller.refresh()
    check(not card.visible, "the closed record does not resurrect the card")
    camp.hud.refresh()
    check(camp.hud.run_button.visible or camp.player.swimming(), "HUD buttons return once the card is gone")

    # ---- Rev 4: practical request answers (UI_CONTRACT §5.3).
    ensure_practical_needs(sim, me_id)
    var declined_ids: Array = []
    var expected_labels := {"water": "I'll get water", "materials": "I'll find some"}
    # Decline, then defer, then agree (agree leaves the player busy). Each one
    # answers through the panel, stays open, leaves step alone, and drops the rows.
    for answer in ["defer", "decline", "agree"]:
        var opened: Dictionary = await open_practical(sim, me_id, declined_ids)
        if opened.is_empty():
            var why: Array = []
            for n: TonsaiNpc in camp.inhabitants:
                var shortfall: Dictionary = SocialInitiative.practical_need(sim, n.contestant, me_id) if sim.roster.has(n.contestant) else {}
                why.append("%s need=%s avail=%s present=%s" % [n.contestant, shortfall, SocialInitiative.available(sim, n.contestant) if sim.roster.has(n.contestant) else false, sim._direct_presence(n.contestant, me_id) if sim.roster.has(n.contestant) else false])
            check(false, "a practical request opened for %s (%s)" % [answer, why])
        if opened.is_empty():
            continue
        var req_npc: TonsaiNpc = opened.npc
        var category: String = opened.category
        var labels := panel.choices.visible_labels()
        var agree_text := str(expected_labels.get(category, "I'll help"))
        check(labels.size() >= 3 and labels[0] == agree_text and labels[1] == "Not this time" and labels[2] == "Maybe later", "request shown for %s (%s): %s" % [answer, category, labels])
        check(panel.choices.rows[0].custom_minimum_size.y == ConversationStyle.TOUCH_MIN, "request rows keep the 88-unit target")
        var request_step := int(opened.step)
        var lines_before := (camp.conversation_view().get("transcript", []) as Array).size()
        panel.choices.armed_at_msec = 0
        var index: int = int({"agree": 0, "decline": 1, "defer": 2}[answer])
        panel.choices.activate(index)
        panel.choices.activate(index)
        await frames(3)
        var answered := camp.conversation_view()
        check(bool(answered.get("active", false)) and panel.is_open(), "%s keeps the conversation open" % answer)
        check(int(answered.get("step", -1)) == request_step, "%s does not advance step (%s -> %s)" % [answer, request_step, answered.get("step", -1)])
        check(not answered.has("request") and agree_text not in panel.choices.visible_labels(), "%s drops the request rows: %s" % [answer, panel.choices.visible_labels()])
        check((answered.get("transcript", []) as Array).size() == lines_before + 1 and panel.transcript.last_line() == str((answered.transcript as Array).back().text), "%s shows one NPC reply in the transcript" % answer)
        if answer == "agree":
            check(panel.agreed_category == category and panel.context_chip.word.text == "Agreed: " + category, "agree shows the Agreed chip: %s" % [panel.context_chip.word.text])
            check(not PackedStringArray(panel.context_chip.word.text.split(" ")).has("240") and not str(panel.transcript.last_line()).contains("240"), "deadline_ticks is not shown as a number")
            var stale_result: Dictionary = camp.answer_request(str(opened.exchange), "decline")
            var stale_lines := (camp.conversation_view().get("transcript", []) as Array).size()
            controller.refresh()
            await frames(1)
            check(not stale_result.get("ok", true) and stale_result.get("reason", "") == "stale" and panel.is_open() and (camp.conversation_view().get("transcript", []) as Array).size() == stale_lines, "a stale request answer is quiet and changes nothing")
        else:
            check(panel.agreed_category.is_empty(), "%s does not show an Agreed chip" % answer)
        if answer == "decline":
            declined_ids.append("%s:%s" % [req_npc.contestant, category])
        panel.arm(Time.get_ticks_msec() - 1000)
        panel.end_button.pressed.emit()
        await frames(2)
        if camp.conversation_view().get("active", false):
            camp.end_talk()
            await frames(4)
        check(not panel.is_open() and not camp.conversation_view().get("active", false), "%s can still end the conversation" % answer)


    camp.queue_free()
    await process_frame
    if generated_catalog:
        DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("conversation_camp_test failures: ", failures)
    quit(1 if failures else 0)
