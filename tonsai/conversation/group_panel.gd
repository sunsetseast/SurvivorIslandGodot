class_name ConversationGroupPanel
extends VBoxContainer
## Phase 5G G2a group conversation (UI-owned). Renders only the plain-data
## `group_view()` shape from docs/phase5g/G2A2_UI_CONTRACT.md and calls only its
## §4 session methods. `source` is any object exposing those methods (the live
## island session, or a contract-shaped fixture in tests), so it is replaceable.
## One strip carries the participants and the address target: "Everyone" plus a
## chip per participant, each with its own accent; the latest speaker is marked.
## Labels display verbatim; no reason, motive, score or intent id is ever shown.

signal acted

const ACCENTS := [Color("#1f5f5b"), Color("#9a3b1f"), Color("#5e3a72"), Color("#4f6420"), Color("#2b4a7a"), Color("#7a5a12")]
const SYSTEM_KINDS := ["join", "leave", "join_request", "declined", "silence"]
const SPOKEN_KINDS := ["statement", "question", "agree", "disagree", "interjection", "follow_up", "uncertain"]

var source: Object
var address := ""
var page := "home"
var picking := {}
var strip := HFlowContainer.new()
var transcript := RichTextLabel.new()
var prompt := PanelContainer.new()
var prompt_text := Label.new()
var accept_button: Button
var decline_button: Button
var options := VBoxContainer.new()
var scroll := ScrollContainer.new()
var back_button: Button
var status := Label.new()
var chips: Dictionary = {}
var _view: Dictionary = {}
var _group_id := -1
var _accents: Dictionary = {}
var _names: Dictionary = {}
## Pacing: events up to `_shown_seq` are drawn; later ones are revealed one at a
## time in `beat` order using the engine's `delay_ms` hint (shortened, capped).
## Revealing never disables the choices, and any player action reveals the rest.
const PACE_SCALE := 0.5
const PACE_MIN_MS := 150
const PACE_MAX_MS := 900
var pacing := true
var _shown_seq := -1
var _pace_running := false
var _pace_gen := 0
var _styles := M2ConversationStyle

func _init() -> void:
    size_flags_vertical = SIZE_EXPAND_FILL
    size_flags_horizontal = SIZE_EXPAND_FILL
    add_theme_constant_override("separation", 6)
    strip.add_theme_constant_override("h_separation", 6)
    strip.add_theme_constant_override("v_separation", 4)
    add_child(strip)
    var body := HBoxContainer.new()
    body.size_flags_vertical = SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 10)
    add_child(body)
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel", _styles.inset())
    card.size_flags_horizontal = SIZE_EXPAND_FILL
    body.add_child(card)
    transcript.bbcode_enabled = true
    transcript.scroll_active = true
    transcript.scroll_following = true
    transcript.selection_enabled = false
    transcript.size_flags_vertical = SIZE_EXPAND_FILL
    transcript.add_theme_color_override("default_color", IslandTheme.INK)
    transcript.add_theme_font_override("normal_font", _styles.body_font())
    transcript.add_theme_font_size_override("normal_font_size", 18)
    transcript.add_theme_font_size_override("bold_font_size", 15)
    transcript.add_theme_font_size_override("italics_font_size", 15)
    transcript.add_theme_constant_override("line_separation", 3)
    transcript.gui_input.connect(func(event: InputEvent) -> void:
        if event is InputEventScreenDrag:
            transcript.get_v_scroll_bar().value -= event.relative.y
            transcript.accept_event())
    card.add_child(transcript)
    var right := VBoxContainer.new()
    right.size_flags_horizontal = SIZE_EXPAND_FILL
    right.size_flags_stretch_ratio = 0.95
    right.add_theme_constant_override("separation", 6)
    body.add_child(right)
    prompt.add_theme_stylebox_override("panel", _styles.flat(_styles.CHIP_FILL, _styles.BRONZE, 1, 6, 10, 4))
    var prompt_row := HBoxContainer.new()
    prompt_row.add_theme_constant_override("separation", 6)
    prompt.add_child(prompt_row)
    prompt_text.size_flags_horizontal = SIZE_EXPAND_FILL
    prompt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    prompt_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _styles.style_label(prompt_text, 15, _styles.PARCHMENT)
    prompt_row.add_child(prompt_text)
    accept_button = _button(prompt_row, "Join us", "join:accept", "pill", 15)
    decline_button = _button(prompt_row, "Not now", "join:decline", "pill", 15)
    for item: Button in [accept_button, decline_button]:
        item.size_flags_horizontal = SIZE_SHRINK_END
        item.autowrap_mode = TextServer.AUTOWRAP_OFF
    prompt.hide()
    right.add_child(prompt)
    scroll.size_flags_vertical = SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    right.add_child(scroll)
    options.size_flags_horizontal = SIZE_EXPAND_FILL
    options.add_theme_constant_override("separation", 6)
    scroll.add_child(options)
    back_button = _button(right, "Back", "group:back", "pill", 15)
    back_button.pressed.connect(func() -> void: page = "home"; picking = {}; _render())
    back_button.hide()
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _styles.style_label(status, 13, _styles.CHIP_TEXT)
    status.hide()
    right.add_child(status)
    accept_button.pressed.connect(func() -> void: _answer(true))
    decline_button.pressed.connect(func() -> void: _answer(false))

func _button(parent: Control, label: String, key: String, kind := "parchment", font := 17) -> Button:
    var item := Button.new()
    item.text = label
    item.set_meta("qa", key)
    item.size_flags_horizontal = SIZE_EXPAND_FILL
    item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    item.alignment = HORIZONTAL_ALIGNMENT_LEFT if kind == "parchment" else HORIZONTAL_ALIGNMENT_CENTER
    _styles.style_button(item, kind, font)
    parent.add_child(item)
    return item

## The contract view from the source, or {} when no group is active.
func read_view() -> Dictionary:
    if source == null or not source.has_method("group_view"):
        return {}
    var view: Variant = source.group_view()
    return view if view is Dictionary and bool(view.get("active", false)) else {}

## Cheap change signature for a poller: group, last event, requests, actions.
func signature() -> String:
    var view := read_view()
    if view.is_empty():
        return ""
    var events: Array = view.get("events", [])
    return JSON.stringify([view.get("id", 0), events.back().get("seq", 0) if not events.is_empty() else 0, view.get("participants", []).size(), view.get("join_requests", []), view.get("speaker", ""), view.get("privacy", ""), view.get("actions", []).size()])

func refresh() -> bool:
    var view := read_view()
    if view.is_empty():
        _view = {}
        _group_id = -1
        visible = false
        return false
    if int(view.get("id", 0)) != _group_id:
        _group_id = int(view.get("id", 0))
        _accents.clear()
        page = "home"
        picking = {}
        address = str(view.get("address", ""))
        _shown_seq = -1
        _pace_gen += 1
        _pace_running = false
    _view = view
    visible = true
    _render()
    return true

func self_id() -> String:
    for person: Dictionary in _view.get("participants", []):
        if str(person.get("role", "")) == "self":
            return str(person.get("id", ""))
    return ""

func npc_participants() -> Array:
    return _view.get("participants", []).filter(func(person: Dictionary) -> bool: return str(person.get("role", "")) == "participant")

func accent_of(id: String) -> Color:
    if not _accents.has(id):
        _accents[id] = ACCENTS[_accents.size() % ACCENTS.size()]
    return _accents[id]

func name_of(id: String) -> String:
    return str(_names.get(id, ""))

func _render() -> void:
    _names.clear()
    for person: Dictionary in _view.get("participants", []) + _view.get("nearby", []) + _view.get("join_requests", []):
        _names[str(person.get("id", ""))] = str(person.get("name", ""))
    for event: Dictionary in _view.get("events", []):
        if not str(event.get("speaker", "")).is_empty() and not _names.has(str(event.speaker)):
            _names[str(event.speaker)] = str(event.get("name", ""))
    for person: Dictionary in npc_participants():
        accent_of(str(person.id))
    var ids: Array = npc_participants().map(func(person: Dictionary) -> String: return str(person.id))
    if not address.is_empty() and not ids.has(address):
        address = ""
    _render_strip(ids)
    _render_transcript()
    _render_prompt()
    _render_options()

func _render_strip(ids: Array) -> void:
    for child: Node in strip.get_children():
        strip.remove_child(child)
        child.queue_free()
    chips.clear()
    var lead := Label.new()
    lead.text = "To"
    lead.custom_minimum_size.y = _styles.TOUCH_MIN
    lead.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _styles.style_label(lead, 14, _styles.CHIP_TEXT)
    strip.add_child(lead)
    _chip("", "Everyone", _styles.BRONZE)
    var speaker := str(_view.get("speaker", ""))
    for id: String in ids:
        var chip := _chip(id, name_of(id), accent_of(id))
        if id == speaker:
            chip.text = "▸ " + chip.text
            chip.set_meta("speaking", true)

func _chip(id: String, label: String, accent: Color) -> Button:
    var chip := Button.new()
    chip.text = label
    chip.toggle_mode = true
    chip.button_pressed = id == address
    chip.set_meta("qa", "address:" + (id if not id.is_empty() else "everyone"))
    _styles.style_button(chip, "pill", 15)
    for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
        var box: StyleBoxFlat = chip.get_theme_stylebox(state).duplicate()
        box.border_color = accent.lightened(0.35)
        box.set_border_width_all(1)
        box.border_width_bottom = 4
        if state in ["pressed", "hover_pressed"]:
            box.bg_color = _styles.PARCHMENT
            box.border_color = accent
        chip.add_theme_stylebox_override(state, box)
    chip.add_theme_color_override("font_pressed_color", IslandTheme.INK)
    chip.add_theme_color_override("font_hover_pressed_color", IslandTheme.INK)
    chip.custom_minimum_size = Vector2(64, _styles.TOUCH_MIN)
    chip.pressed.connect(func() -> void: select_address(id))
    strip.add_child(chip)
    chips[id] = chip
    return chip

## UI-only: picks who the next line goes to ("" = the whole group). Sends nothing.
func select_address(id: String) -> void:
    address = id
    page = "home"
    picking = {}
    _render()

static func _plain(text: String) -> String:
    return text.replace("[", "[lb]")

func transcript_bbcode() -> String:
    var parts := PackedStringArray()
    var last := ""
    var me := self_id()
    for event: Dictionary in _view.get("events", []):
        if _shown_seq >= 0 and int(event.get("seq", 0)) > _shown_seq:
            continue
        var kind := str(event.get("kind", ""))
        var speaker := str(event.get("speaker", ""))
        var text := str(event.get("text", "")).strip_edges()
        if kind in SYSTEM_KINDS:
            var who := str(event.get("name", "")) if not str(event.get("name", "")).is_empty() else name_of(speaker)
            var cue := str({"join": "%s joined.", "leave": "%s left.", "join_request": "%s would like to join.", "declined": "%s won't be joining."}.get(kind, "")).replace("%s", who)
            if not cue.is_empty() and not cue.trim_suffix(".") in text and not (not who.is_empty() and text.contains(who)):
                text = cue if text.is_empty() else cue + " " + text
            if text.is_empty():
                continue
            parts.append("[center][i][color=#%s]%s[/color][/i][/center]" % [_styles.DIM_INK.to_html(false), _plain(text)])
            last = ""
            continue
        if not kind in SPOKEN_KINDS or text.is_empty():
            continue
        var to := str(event.get("to", ""))
        var key := speaker + ">" + to
        if key != last:
            var mine := speaker == me
            var color: Color = _styles.MINE_INK if mine else accent_of(speaker)
            var head := "You" if mine else str(event.get("name", name_of(speaker)))
            if not to.is_empty():
                head += " → " + ("you" if to == me else name_of(to))
            parts.append("[b][color=#%s]%s[/color][/b]" % [color.to_html(false), _plain(head.to_upper())])
            last = key
        parts.append(("[color=#%s]%s[/color]" % [_styles.MINE_INK.to_html(false), _plain(text)]) if speaker == me else _plain(text))
    return "\n".join(parts)

func _pending_events() -> Array:
    var pending: Array = _view.get("events", []).filter(func(event: Dictionary) -> bool: return int(event.get("seq", 0)) > _shown_seq)
    pending.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        if int(a.get("update", 0)) != int(b.get("update", 0)):
            return int(a.get("update", 0)) < int(b.get("update", 0))
        if int(a.get("beat", 0)) != int(b.get("beat", 0)):
            return int(a.get("beat", 0)) < int(b.get("beat", 0))
        return int(a.get("seq", 0)) < int(b.get("seq", 0)))
    return pending

func _latest_seq() -> int:
    var latest := 0
    for event: Dictionary in _view.get("events", []):
        latest = maxi(latest, int(event.get("seq", 0)))
    return latest

## Reveals everything already on screen at once, then paces only new events.
func reveal_all() -> void:
    _pace_gen += 1
    _pace_running = false
    _shown_seq = _latest_seq()

func _pace_delay(event: Dictionary) -> float:
    var hint := float(event.get("delay_ms", 0))
    if hint <= 0.0:
        return 0.0
    return clampf(hint * PACE_SCALE, PACE_MIN_MS, PACE_MAX_MS) / 1000.0

func _pace() -> void:
    if _pace_running or not is_inside_tree():
        return
    _pace_running = true
    var gen := _pace_gen
    while gen == _pace_gen and is_inside_tree():
        var pending := _pending_events()
        if pending.is_empty():
            break
        var wait := _pace_delay(pending[0])
        if wait > 0.0:
            await get_tree().create_timer(wait).timeout
            if gen != _pace_gen or not is_inside_tree():
                break
            pending = _pending_events()
            if pending.is_empty():
                break
        _shown_seq = maxi(_shown_seq, int(pending[0].get("seq", 0)))
        _render_transcript()
    if gen == _pace_gen:
        _pace_running = false

func _render_transcript() -> void:
    if _shown_seq < 0 or not pacing:
        _shown_seq = _latest_seq()
    elif not _pending_events().is_empty():
        _pace()
    var text := transcript_bbcode()
    if transcript.text != text:
        transcript.text = text
        _follow.call_deferred()

## Auto-follow: the newest line stays in view after each layout pass.
func _follow() -> void:
    if is_instance_valid(transcript) and transcript.is_inside_tree():
        transcript.scroll_to_line(maxi(0, transcript.get_line_count() - 1))

func pending_join() -> Dictionary:
    for action: Dictionary in _view.get("actions", []):
        if str(action.get("action", "")) == "answer_join":
            return action
    return {}

func _render_prompt() -> void:
    var request := pending_join()
    prompt.visible = not request.is_empty()
    if prompt.visible:
        prompt_text.text = "%s would like to join." % str(request.get("name", name_of(str(request.get("id", "")))))

func _answer(accept: bool) -> void:
    var request := pending_join()
    if request.is_empty():
        return
    reveal_all()
    _result(source.group_answer_join(str(request.id), accept))

func says_for_address() -> Array:
    return _view.get("actions", []).filter(func(action: Dictionary) -> bool:
        return str(action.get("action", "")) == "say" and (action.get("address", [""]) as Array).has(address))

func _render_options() -> void:
    for child: Node in options.get_children():
        options.remove_child(child)
        child.queue_free()
    scroll.scroll_vertical = 0
    back_button.visible = page == "subject"
    if page == "subject":
        for entry: Variant in picking.get("subjects", []):
            # Contract: subjects are {id, name}; a bare id is still accepted.
            var sid := str(entry.get("id", "")) if entry is Dictionary else str(entry)
            var label := str(entry.get("name", "")) if entry is Dictionary else ""
            if label.is_empty():
                label = name_of(sid)
            if sid.is_empty() or label.is_empty():
                continue
            var row := _button(options, label, "subject:" + sid)
            row.pressed.connect(_say.bind(str(picking.key), sid))
        return
    for action: Dictionary in says_for_address():
        var row := _button(options, str(action.get("label", "")), "say:" + str(action.get("key", "")))
        if (action.get("subjects", []) as Array).is_empty():
            row.pressed.connect(_say.bind(str(action.key), ""))
        else:
            row.pressed.connect(func() -> void: page = "subject"; picking = action; _render())
    for action: Dictionary in _view.get("actions", []):
        if str(action.get("action", "")) == "invite":
            var row := _button(options, "Ask %s to join" % str(action.get("name", "")), "invite:" + str(action.get("id", "")), "pill", 15)
            row.pressed.connect(func() -> void: _result(source.group_invite(str(action.id))))
    if options.get_child_count() == 0:
        var empty := Label.new()
        empty.text = "Listen for a moment."
        empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        _styles.style_label(empty, 15, _styles.CHIP_TEXT)
        options.add_child(empty)

func _say(key: String, subject: String) -> void:
    reveal_all()
    _result(source.group_say(key, address, subject))

func leave() -> Dictionary:
    if source == null or not source.has_method("group_leave"):
        return {"ok": false, "reason": "no_group"}
    var result: Dictionary = source.group_leave()
    _result(result)
    return result

func _result(result: Variant) -> void:
    var ok: bool = result is Dictionary and bool(result.get("ok", false))
    status.visible = not ok
    status.text = "" if ok else "That isn't available right now. Try another thought."
    if ok:
        page = "home"
        picking = {}
    refresh()
    acted.emit()

## Text for the existing context line: only what the player can perceive.
func privacy_text() -> String:
    var hearing: PackedStringArray = []
    var watching: PackedStringArray = []
    for person: Dictionary in _view.get("nearby", []):
        match str(person.get("role", "")):
            "overhearer": hearing.append(str(person.get("name", "")))
            "observer": watching.append(str(person.get("name", "")))
    if hearing.is_empty() and watching.is_empty():
        return "Just the group"
    var bits: PackedStringArray = []
    if not hearing.is_empty():
        bits.append("%s can hear you" % ", ".join(hearing))
    if not watching.is_empty():
        bits.append("%s can see you" % ", ".join(watching))
    return " · ".join(bits)

func summary() -> String:
    return ", ".join(npc_participants().map(func(person: Dictionary) -> String: return str(person.get("name", ""))))
