extends SceneTree
## Phase 5E conversation UI (UI-owned). Drives the production components with
## fixture views of the UI_CONTRACT shape at the three iPhone landscape sizes.
## No simulation state is read; the fake camp/session expose only contract calls.

const SIZES := [Vector2i(956, 440), Vector2i(844, 390), Vector2i(812, 375)]
const TOKEN := "0123456789abcdef"
var failures := 0

class FakeCamp:
    extends RefCounted
    var views: Array[Dictionary] = []
    var results: Array[Dictionary] = []
    var acts: Array = []
    var ends := 0
    var reads := 0
    func conversation_view() -> Dictionary:
        reads += 1
        return views.pop_front() if views.size() > 1 else (views[0].duplicate(true) if not views.is_empty() else {})
    func conversation_act(intent: String, ref := "") -> Dictionary:
        acts.append([intent, ref])
        return results.pop_front() if not results.is_empty() else {"ok": true}
    var answers: Array = []
    var answer_result: Dictionary = {"ok": true}
    var distance := 0.0
    func conversation_distance() -> float:
        return distance
    func answer_invitation(token: String, answer: String) -> Dictionary:
        answers.append([token, answer])
        return answer_result
    var request_answers: Array = []
    var request_result: Dictionary = {"ok": true}
    func answer_request(exchange: String, answer: String) -> Dictionary:
        request_answers.append([exchange, answer])
        return request_result
    func begin_talk() -> bool:
        return true
    func end_talk() -> void:
        ends += 1

class FakeSession:
    extends RefCounted
    var mode := "relaxed"
    var refuse: Array = []
    func clock_mode() -> String:
        return mode
    func set_clock_mode(value: String) -> bool:
        if value not in ["relaxed", "live", "held"] or value in refuse:
            return false
        mode = value
        return true

## G2a group fixture: the G2A2_UI_CONTRACT group_view() shape and §4 methods only.
class FakeGroup:
    extends RefCounted
    var view: Dictionary = {}
    var calls: Array = []
    func group_view() -> Dictionary:
        return view.duplicate(true)
    func group_say(key: String, to := "", subject := "") -> Dictionary:
        calls.append(["say", key, to, subject])
        return {"ok": true, "reason": ""}
    func group_invite(id: String) -> Dictionary:
        calls.append(["invite", id])
        return {"ok": true, "reason": ""}
    func group_answer_join(id: String, accept: bool) -> Dictionary:
        calls.append(["answer_join", id, accept])
        return {"ok": false, "reason": "stale"} if id == "stale" else {"ok": true, "reason": ""}
    func group_listen() -> Dictionary:
        calls.append(["listen"])
        return {"ok": true, "reason": ""}
    func group_leave() -> Dictionary:
        calls.append(["leave"])
        view = {}
        return {"ok": true, "reason": ""}

static func open_fixture() -> Dictionary:
    var view := group_fixture()
    view.participants = view.participants.filter(func(p: Dictionary) -> bool: return p.id != "3")
    view.actions.insert(3, {"action": "invite", "id": "2", "name": "Kai"})
    return view

static func group_fixture() -> Dictionary:
    return {
        "active": true, "id": 7, "privacy": "overheard", "speaker": "9", "address": "",
        "participants": [{"id": "1", "name": "Sam", "role": "self"}, {"id": "4", "name": "Dana", "role": "participant"}, {"id": "9", "name": "Rae", "role": "participant"}, {"id": "3", "name": "Jo", "role": "participant"}],
        "nearby": [{"id": "6", "name": "Lee", "role": "overhearer"}, {"id": "2", "name": "Kai", "role": "observer"}],
        "events": [
            {"seq": 1, "kind": "join", "speaker": "9", "name": "Rae", "to": "", "text": "", "about": "", "reply_to": 0},
            {"seq": 2, "kind": "statement", "speaker": "1", "name": "Sam", "to": "", "text": "We should sort the water run before dark.", "about": "", "reply_to": 0},
            {"seq": 3, "kind": "agree", "speaker": "4", "name": "Dana", "to": "", "text": "Yeah, I'd go along with that.", "about": "", "reply_to": 2},
            {"seq": 4, "kind": "follow_up", "speaker": "4", "name": "Dana", "to": "", "text": "Who's carrying the jugs, though?", "about": "", "reply_to": 2},
            {"seq": 5, "kind": "interjection", "speaker": "9", "name": "Rae", "to": "1", "text": "I can take one if the path is clear.", "about": "", "reply_to": 4},
            {"seq": 6, "kind": "silence", "speaker": "3", "name": "Jo", "to": "", "text": "Jo stays quiet.", "about": "", "reply_to": 5, "privacy_note": "holding_back"},
            {"seq": 7, "kind": "MYSTERY_KIND", "speaker": "3", "name": "Jo", "to": "", "text": "UNKNOWN_KIND_TEXT", "about": "", "reply_to": 0},
            {"seq": 8, "kind": "inconsistency", "speaker": "3", "name": "Jo", "to": "4", "text": "Is that what you said earlier?", "about": "", "reply_to": 4},
            {"seq": 9, "kind": "join_request", "speaker": "6", "name": "Lee", "to": "", "text": "", "about": "", "reply_to": 0},
            {"seq": 10, "kind": "private_request", "speaker": "3", "name": "Jo", "to": "1", "text": "Could I have a word later?", "about": "", "reply_to": 0, "privacy_note": "wants_private_word"},
        ],
        "join_requests": [{"id": "6", "name": "Lee"}],
        "actions": [
            {"action": "say", "key": "chat", "label": "Thanks, Rae.", "subjects": [], "address": ["9"]},
            {"action": "say", "key": "plan", "label": "Let's all go together.", "subjects": [], "address": [""]},
            {"action": "say", "key": "ask_about", "label": "What do you make of someone?", "subjects": [{"id": "2", "name": "Kai"}, {"id": "6", "name": "Lee"}, {"id": "11", "name": "Ana"}, {"id": "12", "name": "Bo"}, {"id": "13", "name": "Cy"}, {"id": "14", "name": "Di"}, {"id": "15", "name": "Eli"}], "address": ["", "4", "9", "3"]},
            {"action": "answer_join", "id": "6", "name": "Lee"},
            {"action": "listen", "label": "Listen"},
            {"action": "leave"},
        ],
        "lull": false,
        "SECRET_INTENT": "SECRET_STRATEGY",
    }

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        printerr("FAIL: ", label)

func frames(count: int) -> void:
    for i in count:
        await process_frame

static func choice(intent: String, label: String, category: String, follow := false, subjects: Array = []) -> Dictionary:
    return {"intent": intent, "label": label, "category": category, "follow_up": follow, "subjects": subjects}

static func fixture_view(transcript_rows := 2) -> Dictionary:
    var transcript: Array = []
    for i in transcript_rows:
        transcript.append({"speaker": "c_mara" if i % 2 == 0 else "c_you", "intent": "check_in", "response": "engage", "text": "Line %s from the fixture." % i if i % 2 else "Fixture reply number %s, kept short." % i})
    return {
        "active": true, "phase": "camp_life", "exchange": TOKEN, "step": 2, "with": "c_mara", "privacy": "open",
        "beats_left": 4, "nearby": false, "follow_ups": ["get_to_know", "joke"],
        "options": {"check_in": [""], "SECRET_OPTION": ["r-hidden"]},
        "choices": [
            choice("get_to_know", "Get to know them", "connect", true),
            choice("joke", "Make a joke", "connect", true),
            choice("check_in", "Check in", "connect"),
            choice("encourage", "Encourage", "connect"),
            choice("camp", "How's camp?", "camp_work"),
            choice("water", "Where's the water?", "camp_work"),
            choice("practical_request", "Ask for help with {subject}", "camp_work", false, [{"ref": "r-77", "label": "the shelter"}]),
            choice("read_person:trust", "Do you trust {subject}?", "read", false, [{"ref": "r-41", "label": "Jon"}, {"ref": "r-42", "label": "Ana"}]),
            choice("camp_mood", "How's the mood?", "read"),
        ],
        "transcript": transcript, "exits": ["end", "topic"],
        "knowledge": {"history": [{"id": "SECRET_MEMORY", "text": "SECRET_KNOWLEDGE"}]},
    }

func texts(node: Node, out: PackedStringArray) -> PackedStringArray:
    if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
        return out
    if node is Label:
        out.append((node as Label).text)
    elif node is Button:
        out.append((node as Button).text)
    for child in node.get_children():
        texts(child, out)
    return out

func buttons(node: Node, out: Array[Button]) -> Array[Button]:
    if node is Button and (node as Button).is_visible_in_tree():
        out.append(node)
    for child in node.get_children():
        buttons(child, out)
    return out

func check_targets(node: Control, label: String, window: Vector2i, viewport: Vector2) -> void:
    var pt_per_dp := float(window.y) / viewport.y
    for button in buttons(node, []):
        var r := button.get_global_rect()
        check(r.size.x >= 87.5 and r.size.y >= 87.5, "%s: %s target %s is at least 88 dp" % [label, button.text, r.size])
        check(r.size.y * pt_per_dp >= 44.0, "%s: %s target is at least 44 pt" % [label, button.text])
    var rect := node.get_global_rect()
    check(node.get_combined_minimum_size().x <= ConversationStyle.DOCK_WIDTH + .5, "%s: content fits the 700 dp dock (%s)" % [label, node.get_combined_minimum_size()])
    check(Rect2(Vector2.ZERO, viewport).encloses(rect), "%s: inside the safe rect %s" % [label, rect])
    check(rect.position.x >= viewport.x * ConversationStyle.CLAIM_SPLIT, "%s: left edge clear of the move-stick claim split" % label)
    var stick_zone := Rect2(0, viewport.y * .39, viewport.x * .47, viewport.y * .61)
    check(not stick_zone.intersects(rect), "%s: does not cover the stick zone" % label)
    # Orbit (x >= 47%): the dock may not take the whole zone. A free band above it,
    # and the strip between the claim split and the dock, stay live for new look fingers.
    var orbit := Rect2(viewport.x * ConversationStyle.CLAIM_SPLIT, 0, viewport.x * (1.0 - ConversationStyle.CLAIM_SPLIT), viewport.y)
    var band_above := (rect.position.y - orbit.position.y) / viewport.y
    check(band_above >= .25, "%s: at least 25%% of the height stays free above the dock for camera orbit (%.2f)" % [label, band_above])
    check(rect.size.y <= viewport.y * .72, "%s: dock is at most 72%% of the screen height (%.2f)" % [label, rect.size.y / viewport.y])
    check(rect.position.x - orbit.position.x >= 0.0 and orbit.intersection(rect).get_area() < orbit.get_area() * .62, "%s: dock covers under 62%% of the orbit zone (%.2f)" % [label, orbit.intersection(rect).get_area() / orbit.get_area()])
    check(rect.position.y >= 104.0, "%s: clear of the top-right HUD row" % label)

## TonsaiCampHud._layout passes touch.safe.grow(-16) to layout_in.
static func padded(viewport: Vector2) -> Rect2:
    return Rect2(Vector2.ZERO, viewport).grow(-16.0)

func group_section() -> void:
    root.size = Vector2i(956, 440)
    var fake := FakeGroup.new()
    var panel := ConversationGroupPanel.new()
    panel.source = fake
    panel.size = Vector2(620, 330)
    root.add_child(panel)
    check(not panel.refresh() and not panel.visible and panel.signature() == "", "no group: the group panel stays hidden")
    fake.view = group_fixture()
    check(panel.refresh() and panel.signature() != "", "group view renders")
    await frames(2)
    # Header: one placeholder portrait per NPC participant, the speaker ringed; no textures.
    check(panel.portraits.keys() == ["4", "9", "3"], "three portraits in join order: %s" % [panel.portraits.keys()])
    check((panel.portraits["9"] as ConversationGroupPortrait).speaking and not (panel.portraits["4"] as ConversationGroupPortrait).speaking, "the latest speaker is ringed")
    check((panel.portraits["4"] as ConversationGroupPortrait).display_name == "Dana", "portraits carry public names only")
    var accents := {}
    for id: String in ["4", "9", "3"]: accents[panel.accent_of(id).to_html()] = true
    check(accents.size() == 3, "each participant has its own accent")
    # Privacy pill: overheard names the listener; private counts the player.
    check(panel.pill_text.text.begins_with("Overheard · Lee nearby") and panel.privacy_glyph() == "ear", "overheard pill: %s" % panel.pill_text.text)
    var quiet := group_fixture()
    quiet.privacy = "private"
    quiet.nearby = []
    fake.view = quiet
    panel.refresh()
    check(panel.pill_text.text.begins_with("Private · just the 4 of us") and panel.privacy_glyph() == "lock", "private pill counts the player: %s" % panel.pill_text.text)
    fake.view = group_fixture()
    panel.refresh()
    # Icons are real touch targets.
    for key: String in ["clock", "history", "minimize", "end"]:
        var icon: Button = panel.icons[key]
        check(icon.size.x >= M2ConversationStyle.TOUCH_MIN - .5 and icon.size.y >= M2ConversationStyle.TOUCH_MIN - .5, "icon %s is a full touch target (%s)" % [key, icon.size])
    var fired := []
    panel.clock_pressed.connect(func() -> void: fired.append("clock"))
    panel.history_pressed.connect(func() -> void: fired.append("history"))
    panel.minimize_pressed.connect(func() -> void: fired.append("minimize"))
    panel.end_pressed.connect(func() -> void: fired.append("end"))
    for key: String in ["clock", "history", "minimize", "end"]: (panel.icons[key] as Button).emit_signal("pressed")
    check(fired == ["clock", "history", "minimize", "end"], "round icons raise the clock, history, minimize and end signals")
    # Reply-to selector: Everyone + one chip per NPC; sits above the options.
    check(panel.chips.keys() == ["", "4", "9", "3"] and panel.chips[""].button_pressed, "selector: Everyone (default) + 3 NPC chips: %s" % [panel.chips.keys()])
    check(panel.reply_row.get_index() < panel.options.get_index(), "the selector is directly above the reply options")
    check(not panel.heard_note.visible, "no heard-by-all note while replying to Everyone")
    for chip: Button in panel.chips.values():
        check(chip.size.y >= M2ConversationStyle.TOUCH_MIN - .5, "chip %s is a full touch target" % chip.text)
    # Ordered stream: speaker labels once per run, NPC->NPC target, system lines inline, new kinds, unknown kinds ignored.
    var bb := panel.transcript_bbcode()
    var plain := panel.transcript.get_parsed_text()
    var order := [plain.find("Rae joined."), plain.find("We should sort"), plain.find("Dana"), plain.find("go along"), plain.find("Who's carrying"), plain.find("Rae → you"), plain.find("Jo stays quiet"), plain.find("Jo → Dana"), plain.find("Lee would like to join")]
    var sorted := order.duplicate(); sorted.sort()
    check(not order.has(-1) and order == sorted, "events render in seq order: %s" % [order])
    check(bb.count("● Dana") == 1, "consecutive lines by one speaker share one label")
    check(bb.contains("You[/color]") and bb.contains("→ Everyone"), "player lines are labelled You → Everyone")
    check(bb.contains("[color=#%s]● Dana" % panel.accent_of("4").to_html(false)), "speaker label uses the participant accent")
    check(plain.contains("● Jo → Dana"), "NPC→NPC lines read like Jo → Dana")
    check(bb.contains("Is that what you said earlier?") and bb.contains("(holding back)") and bb.contains("(would like a private word)"), "new kinds and privacy notes render")
    check(not bb.contains("UNKNOWN_KIND_TEXT") and not bb.contains("SECRET") and not bb.contains("MYSTERY"), "unknown kinds and keys are ignored")
    check(ConversationGroupPanel._plain("a [b] c") == "a [lb]b] c", "line text is shown verbatim, not as markup")
    check(panel.transcript.scroll_following, "transcript auto-follows the latest line")
    check(panel.pill_text.text.ends_with("Jo wants a word"), "a wants_private_word note on the latest line joins the pill: %s" % panel.pill_text.text)
    # Options follow the address target; labels verbatim.
    var labels := texts(panel.options, PackedStringArray())
    check(labels == PackedStringArray(["Let's all go together.", "What do you make of someone?"]), "Everyone shows group-addressable lines: %s" % [labels])
    panel.chips["9"].emit_signal("pressed")
    check(panel.address == "9" and fake.calls.is_empty() and panel.heard_note.visible and panel.heard_note.text == "heard by all", "choosing a chip is UI-only and notes that everyone hears it")
    labels = texts(panel.options, PackedStringArray())
    check(labels[0] == "Thanks, Rae." and labels[1] == "What do you make of someone?" and not labels.has("Let's all go together."), "Rae shows lines addressable to her: %s" % [labels])
    (panel.options.get_child(0) as Button).emit_signal("pressed")
    check(fake.calls.back() == ["say", "chat", "9", ""], "say maps to group_say(key, to=participant): %s" % [fake.calls.back()])
    check(not panel.transcript_bbcode().contains("Everyone ·") and not texts(panel.options, PackedStringArray()).has("Back to everyone"), "no Back-to-everyone tile; Everyone is a chip")
    panel.chips[""].emit_signal("pressed")
    (panel.options.get_child(0) as Button).emit_signal("pressed")
    check(fake.calls.back() == ["say", "plan", "", ""], "Everyone maps to to=\"\": %s" % [fake.calls.back()])
    # Subject picker: every {id, name} reachable (7 names over two pages), Back is UI-only.
    (panel.options.get_child(1) as Button).emit_signal("pressed")
    labels = texts(panel.options, PackedStringArray())
    check(panel.page == "subject" and labels.slice(0, 6) == PackedStringArray(["Kai", "Lee", "Ana", "Bo", "Cy", "Di"]) and panel.back_button.is_visible_in_tree() and not panel.reply_row.visible, "the picker shows names, hides the selector: %s" % [labels])
    var more: Button
    for button in buttons(panel.options, []):
        if button.text.begins_with("More names"): more = button
    check(more != null, "a second page of names is offered")
    more.emit_signal("pressed")
    labels = texts(panel.options, PackedStringArray())
    check(labels.has("Eli") and not labels.has("Kai"), "page two reaches the remaining name: %s" % [labels])
    panel.back_button.emit_signal("pressed")
    check(panel.page == "home" and panel.reply_row.visible and fake.calls.size() == 2, "Back is UI-only")
    (panel.options.get_child(1) as Button).emit_signal("pressed")
    for button in buttons(panel.options, []):
        if button.text == "Lee": button.emit_signal("pressed")
    check(fake.calls.back() == ["say", "ask_about", "", "6"], "subject passes through: %s" % [fake.calls.back()])
    # Invite, listen and join request (a group with room: two NPCs).
    fake.view = open_fixture()
    panel.refresh()
    labels = texts(panel.options, PackedStringArray())
    check(labels.has("Ask Kai to join"), "a group with room offers invites: %s" % [labels])
    var invite: Button
    for button in buttons(panel.options, []):
        if button.text == "Ask Kai to join": invite = button
    invite.emit_signal("pressed")
    check(fake.calls.back() == ["invite", "2"], "invite maps to group_invite")
    check(panel.listen_button.visible and panel.listen_button.text == "Listen", "Listen shows while the engine lists the action")
    panel.listen_button.emit_signal("pressed")
    check(fake.calls.back() == ["listen"] and panel.listen_button.visible, "Listen maps to group_listen and is repeatable")
    check(panel.prompt.visible and panel.prompt_text.text == "Lee would like to join." and not panel.accept_button.disabled, "join bar shows beside the choices")
    panel.accept_button.emit_signal("pressed")
    check(fake.calls.back() == ["answer_join", "6", true], "accept maps to group_answer_join(id, true)")
    panel.decline_button.emit_signal("pressed")
    check(fake.calls.back() == ["answer_join", "6", false], "decline maps to group_answer_join(id, false)")
    # Feature detection: no listen action, lull -> no Listen, a quiet note.
    var calm := group_fixture()
    calm.actions = calm.actions.filter(func(a: Dictionary) -> bool: return a.action != "listen")
    calm.lull = true
    fake.view = calm
    panel.refresh()
    check(not panel.listen_button.visible and panel.heard_note.visible and panel.heard_note.text == "the conversation is quiet", "lull hides Listen and shows the quiet state")
    var old := group_fixture()
    old.actions = old.actions.filter(func(a: Dictionary) -> bool: return a.action != "listen")
    old.erase("lull")
    for event: Dictionary in old.events: event.erase("privacy_note")
    fake.view = old
    panel.refresh()
    check(not panel.listen_button.visible and panel.transcript.get_parsed_text().contains("● Jo → Dana"), "an engine without the additions still renders")
    # Full group (3 NPCs): no invites, join request cannot be accepted.
    check(panel.is_full() and not texts(panel.options, PackedStringArray()).has("Ask Kai to join") and panel.accept_button.disabled and panel.prompt_text.text.contains("full"), "a full group hides invites and disables accepting")
    # Join and leave update the header and selector; a departed address falls back to Everyone.
    panel.select_address("3")
    var next := group_fixture()
    next.participants = next.participants.filter(func(p: Dictionary) -> bool: return p.id != "3")
    next.participants.append({"id": "6", "name": "Lee", "role": "participant"})
    next.join_requests = []
    next.actions = next.actions.filter(func(a: Dictionary) -> bool: return a.action != "answer_join")
    next.events.append({"seq": 21, "kind": "join", "speaker": "6", "name": "Lee", "to": "", "text": "", "about": "", "reply_to": 0})
    next.events.append({"seq": 22, "kind": "leave", "speaker": "3", "name": "Jo", "to": "", "text": "", "about": "", "reply_to": 0})
    next.speaker = "6"
    fake.view = next
    panel.refresh()
    bb = panel.transcript_bbcode()
    check(panel.chips.keys() == ["", "4", "9", "6"] and panel.address == "" and panel.chips[""].button_pressed and panel.portraits.keys() == ["4", "9", "6"], "leave drops the chip and portrait and resets the address; join adds them: %s" % [panel.chips.keys()])
    check(bb.contains("Lee joined.") and bb.contains("Jo left.") and not panel.prompt.visible, "join/leave render as named inline lines; prompt clears")
    check(panel.accent_of("4").to_html() == accents.keys()[0], "accents stay stable across joins")
    for text: String in texts(panel, PackedStringArray()):
        check(not text.contains("SECRET") and not text.contains("ask_about") and not text.contains("answer_join"), "no intent id or hidden key in the UI: %s" % text)
    # Pacing: new events from one update appear one after another in beat order; a player action reveals the rest.
    var paced := next.duplicate(true)
    paced.events.append({"seq": 31, "kind": "statement", "speaker": "1", "name": "Sam", "to": "", "text": "I'll take the big jug.", "about": "", "reply_to": 0, "update": 3, "beat": 1, "delay_ms": 0})
    paced.events.append({"seq": 33, "kind": "agree", "speaker": "6", "name": "Lee", "to": "", "text": "Lee agrees.", "about": "", "reply_to": 11, "update": 3, "beat": 3, "delay_ms": 700})
    paced.events.append({"seq": 32, "kind": "agree", "speaker": "4", "name": "Dana", "to": "", "text": "Dana agrees.", "about": "", "reply_to": 11, "update": 3, "beat": 2, "delay_ms": 700})
    fake.view = paced
    panel.refresh()
    bb = panel.transcript_bbcode()
    check(bb.contains("big jug") and not bb.contains("Dana agrees.") and not bb.contains("Lee agrees."), "player line shows at once; reactions wait for their beat")
    check(panel.options.get_child_count() > 0 and not (panel.options.get_child(0) as Button).disabled, "choices stay usable while reactions are pending")
    await create_timer(0.45).timeout
    bb = panel.transcript_bbcode()
    check(bb.contains("Dana agrees.") and not bb.contains("Lee agrees."), "beat 2 reveals before beat 3")
    await create_timer(0.5).timeout
    check(panel.transcript_bbcode().contains("Lee agrees."), "beat 3 reveals after its delay")
    var more_events := paced.duplicate(true)
    more_events.events.append({"seq": 34, "kind": "follow_up", "speaker": "9", "name": "Rae", "to": "", "text": "Rae presses.", "about": "", "reply_to": 13, "update": 3, "beat": 4, "delay_ms": 1500})
    fake.view = more_events
    panel.refresh()
    check(not panel.transcript_bbcode().contains("Rae presses."), "a later reaction waits")
    panel.reveal_all()
    check(panel.transcript_bbcode().contains("Rae presses."), "a player action reveals pending reactions at once")
    check(panel.leave().ok and fake.calls.back() == ["leave"] and not panel.visible, "leave maps to group_leave and the group view closes")
    root.remove_child(panel)
    panel.free()
    await frames(1)

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    root.content_scale_size = Vector2i(1280, 720)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
    var host := Control.new()
    host.mouse_filter = Control.MOUSE_FILTER_IGNORE
    host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    host.theme = IslandTheme.create()
    root.add_child(host)
    var panel := ConversationPanel.new()
    panel.reduced_motion = true
    panel.name_resolver = func(id: String) -> String: return {"c_mara": "Mara"}.get(id, "")
    host.add_child(panel)
    var card := ConversationApproachCard.new()
    card.reduced_motion = true
    host.add_child(card)

    for window: Vector2i in SIZES:
        root.size = window
        await frames(3)
        var viewport := root.get_visible_rect().size
        check(absf(viewport.y - 720.0) < 1.0, "%s maps to a 720-high design viewport" % window)
        panel.layout_in(padded(viewport), viewport)
        var wide := fixture_view()
        wide.nearby = true
        wide.privacy = "aside"
        panel.render(wide)
        panel.set_clock_mode("relaxed")
        panel.layout_in(padded(viewport), viewport)
        await frames(3)
        var tag := "panel %s" % window
        check(panel.visible and panel.state == "active", tag + ": opens on an active view")
        check(panel.size.x <= ConversationStyle.DOCK_WIDTH + .5, tag + ": dock width capped at 700")
        check_targets(panel, tag, window, viewport)
        var scroll_rect := panel.choices.get_global_rect()
        var shown := 0
        for row in panel.choices.rows:
            if row.is_visible_in_tree() and scroll_rect.encloses(row.get_global_rect().grow(-1)):
                shown += 1
        check(shown <= ConversationStyle.VISIBLE_ROWS, tag + ": at most four visible choice rows (%s)" % shown)
        panel.choices.mode = "categories"
        panel.choices._rebuild()
        await frames(1)
        check_targets(panel, tag + " categories", window, viewport)
        panel.choices.reset()
        card.layout_in(padded(viewport), viewport)
        card.show_invitation({"token": "tok-1", "from": "c_mara", "label": "Got a minute? I want to ask you something."}, "Mara")
        card.layout_in(padded(viewport), viewport)
        await frames(3)
        check_targets(card, "card %s" % window, window, viewport)
        card.hide_card()
        panel.dismiss()
        await frames(1)

    root.size = SIZES[0]
    await frames(2)
    var viewport0 := root.get_visible_rect().size
    panel.layout_in(padded(viewport0), viewport0)

    # Opening: follow-ups first, then "More topics"; never more than four rows.
    var seen_acts: Array = []
    panel.act_requested.connect(func(i: String, r: String) -> void: seen_acts.append([i, r]))
    var ends := [0]
    panel.end_requested.connect(func() -> void: ends[0] += 1)
    var dismissals: Array = []
    panel.dismissed.connect(func(s: String) -> void: dismissals.append(s))
    var view := fixture_view()
    panel.render(view)
    var opening := panel.choices.visible_labels()
    check(opening.size() == 3 and opening[0] == "Get to know them" and opening[1] == "Make a joke" and opening[2].begins_with("More topics"), "opening shows follow-ups then More topics: %s" % opening)
    # Arming: an immediate tap is ignored.
    panel.choices.activate(0)
    check(seen_acts.is_empty(), "taps inside the 150 ms arming window are ignored")
    panel.arm(Time.get_ticks_msec() - 1000)
    # Every offered entry is reachable through categories, in contract order.
    panel.choices.activate(2)
    var cats := panel.choices.visible_labels()
    check(cats.size() == 3 and cats[0].begins_with("Connect") and cats[1].begins_with("Camp & Work") and cats[2].begins_with("Read the Camp"), "categories in CATEGORIES order, only offered ones: %s" % cats)
    check(panel.back_button.visible, "Back is shown below the first level")
    var reachable: Array[String] = []
    for c in 3:
        panel.choices.mode = "categories"
        panel.choices._rebuild()
        panel.choices.activate(c)
        for i in panel.choices._actions.size():
            reachable.append(str(panel.choices._actions[i].choice.intent))
    var offered: Array[String] = []
    for entry: Dictionary in view.choices:
        offered.append(str(entry.intent))
    check(reachable == offered, "no entry hidden or reordered: %s" % [reachable])
    # Subject picker renders the engine's subject labels and submits the ref.
    panel.choices.mode = "categories"
    panel.choices._rebuild()
    panel.choices.activate(2)
    check(panel.choices.visible_labels()[0] == "Do you trust …?  ›", "subject intent shows a drill-in row")
    panel.choices.activate(0)
    check(panel.choices.visible_labels() == PackedStringArray(["Do you trust Jon?", "Do you trust Ana?"]), "subject labels come from subjects[].label")
    panel.choices.activate(1)
    panel.choices.activate(0)
    check(seen_acts == [["read_person:trust", "r-42"]], "one commit with the subject ref; double tap ignored: %s" % [seen_acts])
    check(panel.choices.rows[0].disabled, "rows lock until the next view")
    panel.render(view)
    check(panel.choices.rows[0].disabled, "re-reading the same beat does not unlock a committed row")
    view.step = int(view.step) + 1
    panel.render(view)
    check(not panel.choices.rows[0].disabled and panel.choices.mode == "opening", "the next beat unlocks and returns to the opening list")

    # Privacy: nothing hidden or opaque reaches the screen.
    var all := " ".join(texts(panel, PackedStringArray()))
    for secret in [TOKEN, "r-41", "r-42", "r-77", "SECRET", "c_mara", "read_person", "engage", "camp_life"]:
        check(not all.contains(secret), "never displays %s" % secret)
    check(all.contains("Mara") and all.contains("Fixture reply number 0"), "shows resolved name and transcript text")

    # Chips: icon + word, never numbers.
    view.nearby = true
    panel.render(view)
    check(panel.context_chip.visible and panel.context_chip.word.text == "In view", "nearby cue chip")
    view.nearby = false
    view.beats_left = 1
    panel.render(view)
    check(panel.context_chip.word.text == "Wrapping up", "soft wrap-up cue instead of a beat count")
    check(not panel.context_chip.set_cue("live", "3 left") and not panel.context_chip.visible, "chips refuse words with digits")
    view.privacy = "aside"
    panel.render(view)
    check(panel.mode_chip.word.text == "Aside", "privacy mode chip")

    # Transcript recycles a fixed pool of 12 rows.
    var before := panel.transcript.get_child(0).get_child_count()
    panel.render(fixture_view(20))
    check(panel.transcript.get_child(0).get_child_count() == before and before == 12, "transcript pool stays at 12 rows")
    check(panel.transcript.visible_texts().size() == 12 and panel.transcript.visible_texts()[11].contains("19"), "latest 12 lines shown")

    # End is visible in every state, collapsed included.
    panel._toggle_collapse()
    check(panel.state == "collapsed" and panel.end_button.is_visible_in_tree() and panel.reply_button.is_visible_in_tree(), "collapsed keeps End and Reply")
    var fresh := fixture_view(20)
    fresh.transcript.append({"speaker": "c_mara", "intent": "joke", "response": "engage", "text": "A new line arrives."})
    panel.render(fresh)
    check(panel.state == "active", "a new partner line expands the panel")
    panel.end_button.pressed.emit()
    check(ends[0] == 1, "End requests talk.end")

    # Pace chip: three modes in CLOCK_ORDER; the controller applies them.
    var camp := FakeCamp.new()
    var session := FakeSession.new()
    var controller := ConversationController.new()
    root.add_child(controller)
    var prefs: Array = []
    controller.setup(camp, session, panel, card)
    controller.clock_preference_changed.connect(func(m: String) -> void: prefs.append(m))
    panel.pace_button.pressed.emit()
    var paces := panel.choices.visible_labels()
    check(paces.size() == 3 and paces[0].contains("Relaxed") and paces[1].begins_with("Live") and paces[2].begins_with("Held"), "pace options: %s" % paces)
    panel.choices.activate(2)
    check(session.mode == "held" and panel.pace_button.text == "Held" and prefs == ["held"], "Held applied through session.set_clock_mode and stored as a preference")
    check(not controller.request_clock_mode("turbo"), "unknown clock modes rejected")
    controller.apply_clock_preference("bogus")
    check(session.mode == "relaxed", "invalid stored preference falls back to Relaxed")

    # Controller: stale re-reads silently; walk-away closes once through finish().
    panel.dismiss()
    dismissals.clear()
    camp.views = [fixture_view()]
    controller.refresh()
    panel.arm(Time.get_ticks_msec() - 1000)
    camp.results = [{"ok": false, "reason": "stale"}]
    var reads := camp.reads
    controller.act("check_in", "")
    check(camp.acts == [["check_in", ""]] and camp.reads == reads + 1 and panel.state == "active", "stale re-reads the view with no message")
    camp.views = [{"active": false, "phase": "camp_life", "closed": {"with": "c_mara", "status": "left"}}]
    controller.refresh()
    check(panel.state == "closing" and panel.banner.word.text == "Mara walked away" and panel.close_button.is_visible_in_tree() and panel.end_button.is_visible_in_tree(), "left shows a neutral banner with Close and End")
    panel.finish("interrupted")
    panel.close_button.pressed.emit()
    panel.close_button.pressed.emit()
    check(dismissals == ["left"], "one dismissal per close: %s" % [dismissals])
    camp.views = [fixture_view()]
    controller.refresh()
    camp.views = [{"active": false, "phase": "camp_life", "closed": {"with": "c_mara", "status": "ended"}}]
    controller.end()
    check(camp.ends == 1 and panel.state == "hidden" and dismissals == ["left", "ended"], "End closes immediately through the same path")
    camp.views = [fixture_view()]
    controller.refresh()
    camp.results = [{"ok": false, "reason": "left"}]
    controller.act("check_in", "")
    check(panel.state == "hidden" and dismissals.back() == "left", "rejection 'left' closes quietly")
    camp.views = [{}]
    controller.refresh()
    check(panel.state == "hidden", "an empty (v1-v8) view never opens the panel")

    # Approach card: reserved M3 shape, three answers, brush_off quieter and last.
    var answers: Array = []
    card.answered.connect(func(t: String, a: String) -> void: answers.append([t, a]))
    card.layout_in(padded(viewport0), viewport0)
    card.show_invitation({"token": "tok-9", "from": "c_mara", "label": "Got a minute?"}, "Mara")
    await frames(2)
    check(not card.press("accept") and answers.is_empty(), "card ignores taps while arming")
    card.armed_at_msec = 0
    var labels: Array = card.buttons.map(func(b: Button) -> String: return b.text)
    check(labels == ["Talk now", "Give me a minute", "Not right now"], "card actions: %s" % [labels])
    check(card.buttons[2].get_global_rect().position.x > card.buttons[1].get_global_rect().end.x + 8, "brush_off sits behind a gap and divider")
    check(card.buttons.size() == 3, "exactly three answers")
    card.press("later")
    card.press("brush_off")
    check(answers == [["tok-9", "later"]], "one answer per invitation: %s" % [answers])
    card.show_invitation({"token": "tok-10", "from": "c_mara", "label": "Got a minute?"}, "Mara")
    card.set_lapse(.4)
    card.show_lapsed()
    check(card.opener.text == "Mara moved on" and not card.lapse.visible, "lapse becomes a moved-on note")
    card.hide_card()
    var answer_set: Array = card.buttons.map(func(b: Button) -> String: return str(b.get_meta("answer")))
    check(answer_set == ["accept", "later", "brush_off"], "answers are accept, later, brush_off: %s" % [answer_set])
    card.show_invitation({"token": "tok-11", "from": "c_mara", "label": "Got a minute?", "progress": .25, "remaining_ticks": 60}, "Mara")
    check(is_equal_approx(card.lapse.ratio, .75), "lapse bar follows invitation.progress without digits")
    card.show_invitation({"token": "tok-11", "from": "c_mara", "label": "Got a minute?", "progress": .5}, "Mara", true)
    check(card.lapse.held and not texts(card, PackedStringArray()).has("60"), "Held draws a static bar and no countdown text")
    card.armed_at_msec = 0
    card.press("brush_off")
    check(answers.back() == ["tok-11", "brush_off"], "brush_off answers once")
    var card_text := " ".join(texts(card, PackedStringArray()))
    check(not card_text.contains("tok-") and not card_text.contains("c_mara"), "card never shows token or ids")


    # Polling: the HUD re-reads every 0.35 s. An unchanged beat must not reset the
    # player's place; a new step does.
    panel.dismiss()
    panel.render(fixture_view())
    panel.arm(Time.get_ticks_msec() - 1000)
    panel.choices.activate(2)
    panel.choices.activate(0)
    check(panel.choices.mode == "category", "drilled into a category")
    panel.render(fixture_view())
    check(panel.choices.mode == "category", "re-reading the same beat keeps the category")
    panel.choices.back()
    panel.choices.back()
    panel.pace_button.pressed.emit()
    panel.render(fixture_view())
    check(panel.choices.mode == "pace", "re-reading keeps the pace list open")
    var next := fixture_view()
    next.step = 3
    panel.render(next)
    check(panel.choices.mode == "opening", "a new step returns to the opening list")
    panel.choices.activate(0)
    check(panel.choices.committed, "committed after one tap")
    camp.views = [next]
    controller.handle_result({"ok": false, "reason": "unavailable"})
    check(not panel.choices.committed and not panel.choices.rows[0].disabled, "unavailable unlocks the rows and re-reads")
    # Context cues from the rev 2 planned fields; none shows a number.
    var cue := fixture_view()
    cue.erase("nearby")
    cue.familiarity = "met"
    panel.render(cue)
    check(panel.context_chip.word.text == "You've met", "familiarity chip: met")
    cue.familiarity = "mystery"
    panel.render(cue)
    check(not panel.context_chip.visible, "unknown familiarity values render nothing")
    panel.set_distance(.85)
    check(panel.context_chip.word.text == "Stay close", "stay-close cue from camp.conversation_distance")
    panel.set_distance(.3)
    check(not (panel.context_chip.visible and panel.context_chip.word.text == "Stay close"), "cue clears when the partner returns")
    panel.dismiss()


    # ---- M3: card from the view, closing, cues, Held, offered modes.
    var camp3 := FakeCamp.new()
    var sess3 := FakeSession.new()
    sess3.refuse = ["held"]
    var panel3 := ConversationPanel.new()
    panel3.reduced_motion = true
    panel3.name_resolver = func(id: String) -> String: return {"c_mara": "Mara"}.get(id, "")
    host.add_child(panel3)
    var card3 := ConversationApproachCard.new()
    card3.reduced_motion = true
    host.add_child(card3)
    var ctl3 := ConversationController.new()
    root.add_child(ctl3)
    ctl3.setup(camp3, sess3, panel3, card3)
    ctl3.apply_clock_preference("held")
    check(ctl3.offered_modes == ["relaxed", "live"] and sess3.mode == "relaxed" and panel3.pace_button.text == "Relaxed", "a refused stored Held falls back to Relaxed: %s" % [ctl3.offered_modes])
    panel3.render(fixture_view())
    panel3.arm(Time.get_ticks_msec() - 1000)
    panel3.pace_button.pressed.emit()
    var offered3 := panel3.choices.visible_labels()
    check(offered3.size() == 2 and not " ".join(offered3).contains("Held"), "Held is never offered when the session refuses it: %s" % [offered3])
    panel3.dismiss()
    var shared := FakeSession.new()
    shared.refuse = ["relaxed", "held"]
    var ctl4 := ConversationController.new()
    root.add_child(ctl4)
    ctl4.setup(FakeCamp.new(), shared, panel3, null)
    ctl4.apply_clock_preference("relaxed")
    check(ctl4.offered_modes == ["live"] and shared.mode == "live", "a remote-style session that accepts only Live ends on Live: %s" % [ctl4.offered_modes])
    sess3.refuse = ["held", "live"]
    check(not ctl3.request_clock_mode("live") and not ctl3.offered_modes.has("live"), "a mode refused later is withdrawn from the list")
    sess3.refuse = ["held"]
    ctl3.offered_modes = ["relaxed", "live"]
    panel3.set_offered_modes(ctl3.offered_modes)

    var inv := {"token": "tok-A", "from": "c_mara", "label": "Got a minute?", "progress": .25, "remaining_ticks": 60}
    var base := {"active": false, "phase": "camp_life", "familiarity": "new"}
    camp3.views = [base.merged({"invitation": inv}, true)]
    camp3.distance = .3
    ctl3.refresh()
    check(card3.state == "waiting" and card3.visible and card3.name_label.text == "Mara" and card3.opener.text == "Got a minute?", "the card renders from the view's invitation")
    check(card3.chip.visible and card3.chip.word.text == "New to you", "familiarity chip on the card: new")
    camp3.views = [base.merged({"invitation": inv, "familiarity": "familiar"}, true)]
    ctl3.refresh()
    check(card3.chip.word.text == "Old friends", "familiarity chip updates on a later poll")
    camp3.distance = .9
    ctl3.refresh()
    check(card3.chip.word.text == "Stay close", "Stay close uses camp.conversation_distance while a card is pending")
    check(not panel3.is_open(), "a pending card does not open the panel")
    # Held freezes the bar at its true position and dims it; the UI never invents motion.
    sess3.mode = "held"
    camp3.views = [base.merged({"invitation": inv.merged({"progress": .5}, true)}, true)]
    ctl3.refresh()
    check(card3.lapse.held and is_equal_approx(card3.lapse.ratio, .5), "Held: the lapse bar stands at its true position")
    ctl3.refresh()
    check(is_equal_approx(card3.lapse.ratio, .5), "Held: polling again does not move it")
    sess3.mode = "relaxed"
    # Player answers: one call with the token, card hides without a note.
    card3.armed_at_msec = 0
    camp3.views = [base.merged({"invitation": inv}, true)]
    ctl3.refresh()
    camp3.views = [base.merged({"invitation_closed": {"from": "c_mara", "status": "later"}}, true)]
    card3.press("later")
    check(camp3.answers == [["tok-A", "later"]], "one answer with the card's token: %s" % [camp3.answers])
    check(card3.state == "hidden" and not card3.visible, "an answered card hides without a moved-on note")
    ctl3.refresh()
    check(card3.state == "hidden", "invitation_closed persisting in the view does not bring the card back")
    # A card that closes on its own shows the soft note once.
    camp3.views = [base.merged({"invitation": inv}, true)]
    ctl3.refresh()
    camp3.views = [base.merged({"invitation_closed": {"from": "c_mara", "status": "lapsed"}}, true)]
    ctl3.refresh()
    check(card3.state == "note" and card3.opener.text == "Mara moved on" and not card3.action_row.visible and not card3.chip.visible, "a lapsed card becomes a soft moved-on note")
    ctl3.refresh()
    check(card3.state == "note", "the note is not re-triggered by polling")
    card3.hide_card()
    # Accept: the result carries invited; the panel opens from the view.
    camp3.views = [base.merged({"invitation": inv}, true)]
    ctl3.refresh()
    card3.armed_at_msec = 0
    camp3.answer_result = {"ok": true, "event": {"type": "conversation_opened", "with": "c_mara", "invited": true, "reply": "Hi", "recall": false}}
    var opened := fixture_view()
    opened.transcript = [{"speaker": "c_mara", "intent": "get_to_know", "response": "engage", "text": "Mind if I ask you something?"}]
    camp3.views = [opened]
    card3.press("accept")
    check(panel3.is_open() and panel3.invited and card3.state == "hidden", "accept opens the panel (invited) and hides the card")
    check(panel3.transcript.last_line() == "Mind if I ask you something?", "the invited opener is transcript[0]")
    panel3.dismiss()
    check(not panel3.invited, "invited resets on close")
    # Stale answer: card hides quietly and the view is re-read.
    camp3.views = [base.merged({"invitation": inv}, true)]
    ctl3.refresh()
    card3.armed_at_msec = 0
    camp3.answer_result = {"ok": false, "reason": "stale"}
    camp3.views = [base]
    card3.press("brush_off")
    check(card3.state == "hidden", "a stale answer hides the card quietly")
    # The pace list shows only offered modes on the real panel too.
    check(card3.lapse.custom_minimum_size.y == 8, "lapse bar stays thin")


    # ---- Rev 4: practical request answers (UI_CONTRACT §5.3).
    # A fresh panel so an earlier clock-mode controller sharing panel3 cannot
    # refresh an empty view over the request answers.
    var panel4 := ConversationPanel.new()
    panel4.reduced_motion = true
    panel4.name_resolver = func(id: String) -> String: return {"c_mara": "Mara"}.get(id, "")
    host.add_child(panel4)
    var ctlr := ConversationController.new()
    root.add_child(ctlr)
    ctlr.setup(camp3, sess3, panel4, card3)
    var req_view := fixture_view()
    req_view.step = 2
    req_view.transcript = [{"speaker": "c_mara", "intent": "practical_request", "response": "engage", "text": "Could you fetch some water?"}]
    req_view.request = {"category": "water", "answers": ["agree", "decline", "defer"]}
    camp3.views = [req_view]
    camp3.request_answers.clear()
    camp3.acts.clear()
    camp3.distance = 0.0
    ctlr.refresh()
    var req_labels := panel4.choices.visible_labels()
    check(panel4.is_open() and req_labels.size() == 4 and req_labels[0] == "I'll get water" and req_labels[1] == "Not this time" and req_labels[2] == "Maybe later" and req_labels[3].begins_with("More topics"), "request rows take priority in the 4-row cap: %s" % [req_labels])
    check(panel4.choices.rows[0].custom_minimum_size.y == ConversationStyle.TOUCH_MIN, "request rows keep the 88-unit target")
    var req_acts: Array = []
    panel4.request_chosen.connect(func(ex: String, ans: String) -> void: req_acts.append([ex, ans]))
    panel4.arm(Time.get_ticks_msec() + 10000)
    panel4.choices.activate(0)
    check(req_acts.is_empty() and camp3.request_answers.is_empty(), "request taps inside the arming window are ignored")
    panel4.choices.armed_at_msec = 0
    var after := fixture_view()
    after.step = 2
    after.transcript = [req_view.transcript[0], {"speaker": "c_mara", "intent": "practical_request", "response": "engage", "text": "Thank you, that would help."}]
    camp3.request_result = {"ok": true, "event": {"type": "request_answered", "with": "c_mara", "exchange": TOKEN, "answer": "agree", "outcome": "agreed", "category": "water", "reply": "Thank you, that would help.", "deadline_ticks": 240}}
    camp3.views = [after]
    panel4.arm(Time.get_ticks_msec() - 1000)
    panel4.choices.activate(0)
    panel4.choices.activate(1)
    check(req_acts == [[TOKEN, "agree"]] and camp3.request_answers == [[TOKEN, "agree"]] and camp3.acts.is_empty(), "one request commit; a second tap is ignored: %s acts=%s" % [req_acts, camp3.acts])
    check(panel4.is_open() and int(after.step) == 2, "the conversation stays open and step is unchanged")
    check(not panel4.choices.visible_labels().has("I'll get water"), "request rows are gone after answering: %s" % [panel4.choices.visible_labels()])
    check(panel4.transcript.last_line() == "Thank you, that would help.", "the transcript shows the NPC's reply")
    check(panel4.agreed_category == "water" and panel4.context_chip.visible and panel4.context_chip.word.text == "Agreed: water", "agreed shows a non-color Agreed: water chip")
    check(not texts(panel4, PackedStringArray()).has("240"), "deadline_ticks is not shown as a number")
    panel4.dismiss()
    check(panel4.agreed_category.is_empty(), "the agreed chip clears when the conversation ends")
    var mat := fixture_view()
    mat.request = {"category": "materials", "answers": ["agree", "decline", "defer"]}
    camp3.views = [mat]
    camp3.request_result = {"ok": false, "reason": "stale"}
    camp3.request_answers.clear()
    ctlr.refresh()
    var mat_labels := panel4.choices.visible_labels()
    check(mat_labels[0] == "I'll find some" and mat_labels[1] == "Not this time" and mat_labels[2] == "Maybe later", "materials labels: %s" % [mat_labels])
    panel4.arm(Time.get_ticks_msec() - 1000)
    panel4.choices.activate(2)
    check(camp3.request_answers == [[TOKEN, "defer"]] and panel4.is_open() and panel4.choices.visible_labels()[2] == "Maybe later" and not panel4.choices.committed, "a stale request answer is quiet and the rows unlock: %s" % [panel4.choices.visible_labels()])
    panel4.dismiss()
    # Follow-ups reuse the ordinary approach card; nothing extra is added.
    card3.show_invitation({"token": "tok-thanks", "from": "c_mara", "label": "Thanks for getting the water.", "progress": 0.0, "remaining_ticks": 80}, "Mara", false, "met")
    check(card3.state == "waiting" and card3.opener.text == "Thanks for getting the water." and card3.buttons.size() == 3 and card3.chip.word.text == "You've met", "thank_for_help already renders on the ordinary card")
    card3.show_invitation({"token": "tok-check", "from": "c_mara", "label": "Did you get to that water?", "progress": 0.2}, "Mara", false, "met")
    check(card3.state == "waiting" and card3.opener.text == "Did you get to that water?" and card3.buttons.size() == 3, "check_in already renders on the ordinary card")
    card3.hide_card()

    await group_section()
    print("conversation_ui_test: ", "PASS" if failures == 0 else "FAIL (%s)" % failures)
    quit(1 if failures else 0)
