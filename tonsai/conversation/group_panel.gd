class_name ConversationGroupPanel
extends VBoxContainer
## Phase 5G G2a group conversation (UI-owned). Renders only the plain-data
## `group_view()` shape from docs/phase5g/G2A2_UI_CONTRACT.md (§2-§6) and calls
## only its session methods. `source` is any object exposing them (the live
## island session, or a contract-shaped fixture in tests), so it is replaceable.
##
## Layout, top to bottom: header (placeholder portraits with the current speaker
## ringed, privacy pill, four round icons), one continuous transcript with every
## line attributed, an optional join bar, the "Reply to" selector with Listen,
## and the reply options. Labels display verbatim; no reason, motive, score or
## intent id is ever shown. Portraits are neutral initials until real art lands.

signal acted
signal clock_pressed
signal history_pressed
signal minimize_pressed
signal end_pressed

const ACCENTS := [Color("#1f5f5b"), Color("#9a3b1f"), Color("#5e3a72"), Color("#4f6420"), Color("#2b4a7a"), Color("#7a5a12")]
const SYSTEM_KINDS := ["join", "leave", "join_request", "declined", "silence"]
const SPOKEN_KINDS := ["statement", "question", "agree", "disagree", "interjection", "follow_up", "uncertain",
    "challenge", "defend", "clarify", "reference", "change_subject", "private_request", "callback", "inconsistency"]
const NOTES := {"holding_back": "holding back", "wants_private_word": "would like a private word", "changes_subject": "changes the subject"}
const MAX_NPCS := 3
const PAGE_CELLS := 4
const PICK_CELLS := 6
## Pacing: events up to `_shown_seq` are drawn; later ones are revealed one at a
## time in `beat` order using the engine's `delay_ms` hint (shortened, capped).
## Revealing never disables the choices, and any player action reveals the rest.
const PACE_SCALE := 0.5
const PACE_MIN_MS := 150
const PACE_MAX_MS := 900

var source: Object
var address := ""
var page := "home"
var picking := {}
var clock_mode := "relaxed"
var pacing := true
var header := HBoxContainer.new()
var people := HBoxContainer.new()
var pill := PanelContainer.new()
var pill_glyph := ConversationGlyph.new("lock", 20)
var pill_text := Label.new()
var icons: Dictionary = {}
var transcript := RichTextLabel.new()
var prompt := PanelContainer.new()
var prompt_text := Label.new()
var accept_button: Button
var decline_button: Button
var reply_row := HBoxContainer.new()
var heard_note := Label.new()
var listen_button: Button
var selector := HBoxContainer.new()
var options := GridContainer.new()
var status := Label.new()
var chips: Dictionary = {}
var portraits: Dictionary = {}
var option_page := 0
var pick_page := 0
var _view: Dictionary = {}
var _group_id := -1
var _accents: Dictionary = {}
var _names: Dictionary = {}
var _shown_seq := -1
var _pace_running := false
var _pace_gen := 0
var _styles := M2ConversationStyle

func _init() -> void:
    size_flags_vertical = SIZE_EXPAND_FILL
    size_flags_horizontal = SIZE_EXPAND_FILL
    add_theme_constant_override("separation", 5)
    header.add_theme_constant_override("separation", 6)
    add_child(header)
    people.add_theme_constant_override("separation", 2)
    header.add_child(people)
    pill.add_theme_stylebox_override("panel", _styles.flat(_styles.CHIP_FILL, _styles.BRONZE, 1, 16, 8, 3))
    pill.size_flags_vertical = SIZE_SHRINK_CENTER
    pill.size_flags_horizontal = SIZE_EXPAND_FILL
    pill.mouse_filter = MOUSE_FILTER_IGNORE
    var pill_row := HBoxContainer.new()
    pill_row.add_theme_constant_override("separation", 6)
    pill_row.mouse_filter = MOUSE_FILTER_IGNORE
    pill.add_child(pill_row)
    pill_row.add_child(pill_glyph)
    pill_text.size_flags_horizontal = SIZE_EXPAND_FILL
    pill_text.clip_text = true
    pill_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    _styles.style_label(pill_text, 13, _styles.PARCHMENT)
    pill_row.add_child(pill_text)
    header.add_child(pill)
    for entry: Array in [["clock", "relaxed", clock_pressed], ["history", "history", history_pressed], ["minimize", "minimize", minimize_pressed], ["end", "end", end_pressed]]:
        icons[entry[0]] = _icon(entry[0], entry[1], entry[2])
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel", _styles.flat(_styles.PARCHMENT, _styles.PARCHMENT_EDGE, 1, 4, 14, 4))
    card.size_flags_vertical = SIZE_EXPAND_FILL
    card.custom_minimum_size.y = 64
    add_child(card)
    transcript.bbcode_enabled = true
    transcript.scroll_active = true
    transcript.scroll_following = true
    transcript.selection_enabled = false
    transcript.size_flags_vertical = SIZE_EXPAND_FILL
    transcript.add_theme_color_override("default_color", IslandTheme.INK)
    transcript.add_theme_font_override("normal_font", _styles.body_font())
    transcript.add_theme_font_override("bold_font", _styles.body_font())
    transcript.add_theme_font_size_override("normal_font_size", 17)
    transcript.add_theme_font_size_override("bold_font_size", 14)
    transcript.add_theme_font_size_override("italics_font_size", 14)
    transcript.add_theme_constant_override("line_separation", 2)
    transcript.gui_input.connect(func(event: InputEvent) -> void:
        if event is InputEventScreenDrag:
            transcript.get_v_scroll_bar().value -= event.relative.y
            transcript.accept_event())
    card.add_child(transcript)
    prompt.add_theme_stylebox_override("panel", _styles.flat(_styles.WOOD, GOLD, 1, 6, 10, 2))
    var prompt_row := HBoxContainer.new()
    prompt_row.add_theme_constant_override("separation", 6)
    prompt.add_child(prompt_row)
    prompt_text.size_flags_horizontal = SIZE_EXPAND_FILL
    prompt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    prompt_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _styles.style_label(prompt_text, 15, Color("#f3e3c0"))
    prompt_row.add_child(prompt_text)
    accept_button = _button(prompt_row, "Let them join", "join:accept", "pill", 14)
    decline_button = _button(prompt_row, "Not now", "join:decline", "pill", 14)
    for item: Button in [accept_button, decline_button]:
        item.size_flags_horizontal = SIZE_SHRINK_END
        item.autowrap_mode = TextServer.AUTOWRAP_OFF
    prompt.hide()
    add_child(prompt)
    reply_row.add_theme_constant_override("separation", 6)
    add_child(reply_row)
    var lead_box := VBoxContainer.new()
    lead_box.add_theme_constant_override("separation", 0)
    lead_box.alignment = BoxContainer.ALIGNMENT_CENTER
    var lead := Label.new()
    lead.text = "Reply to"
    _styles.style_label(lead, 14, _styles.CHIP_TEXT)
    lead_box.add_child(lead)
    heard_note.text = "heard by all"
    _styles.style_label(heard_note, 11, _styles.CHIP_TEXT)
    heard_note.hide()
    lead_box.add_child(heard_note)
    reply_row.add_child(lead_box)
    selector.add_theme_constant_override("separation", 4)
    reply_row.add_child(selector)
    var spacer := Control.new()
    spacer.size_flags_horizontal = SIZE_EXPAND_FILL
    reply_row.add_child(spacer)
    listen_button = _button(reply_row, "Listen", "listen", "pill", 14)
    listen_button.size_flags_horizontal = SIZE_SHRINK_END
    listen_button.autowrap_mode = TextServer.AUTOWRAP_OFF
    listen_button.hide()
    listen_button.pressed.connect(_listen)
    options.columns = 2
    options.add_theme_constant_override("h_separation", 6)
    options.add_theme_constant_override("v_separation", 6)
    options.size_flags_horizontal = SIZE_EXPAND_FILL
    add_child(options)
    _styles.style_label(status, 13, _styles.CHIP_TEXT)
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.hide()
    add_child(status)
    accept_button.pressed.connect(func() -> void: _answer(true))
    decline_button.pressed.connect(func() -> void: _answer(false))

const GOLD := Color("#f6c453")

func _icon(key: String, glyph_kind: String, signal_ref: Signal) -> Button:
    var item := Button.new()
    item.set_meta("qa", key)
    _styles.style_button(item, "pill", 14)
    item.custom_minimum_size = Vector2(_styles.TOUCH_MIN, _styles.TOUCH_MIN)
    item.size_flags_vertical = SIZE_SHRINK_CENTER
    var glyph := ConversationGlyph.new(glyph_kind, 22)
    glyph.size = Vector2(22, 22)
    var center := func() -> void: glyph.position = (item.size - glyph.size) * .5
    item.resized.connect(center)
    center.call_deferred()
    glyph.name = "glyph"
    item.add_child(glyph)
    item.pressed.connect(func() -> void: signal_ref.emit())
    header.add_child(item)
    return item

func _button(parent: Control, label: String, key: String, kind := "parchment", font := 15) -> Button:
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
    return JSON.stringify([view.get("id", 0), events.back().get("seq", 0) if not events.is_empty() else 0, view.get("participants", []).size(), view.get("join_requests", []), view.get("speaker", ""), view.get("privacy", ""), view.get("actions", []).size(), view.get("lull", false), clock_mode])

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
        option_page = 0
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

func has_action(kind: String) -> bool:
    return not action_of(kind).is_empty()

func action_of(kind: String) -> Dictionary:
    for action: Dictionary in _view.get("actions", []):
        if str(action.get("action", "")) == kind:
            return action
    return {}

func is_full() -> bool:
    return npc_participants().size() >= MAX_NPCS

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
    _render_header(ids)
    _render_transcript()
    _render_prompt()
    _render_reply(ids)
    _render_options()

func _render_header(ids: Array) -> void:
    for child: Node in people.get_children():
        people.remove_child(child)
        child.queue_free()
    portraits.clear()
    var speaker := str(_view.get("speaker", ""))
    for id: String in ids:
        var portrait := ConversationGroupPortrait.new()
        portrait.set_person(name_of(id), accent_of(id), id == speaker)
        people.add_child(portrait)
        portraits[id] = portrait
    pill_glyph.set_kind(privacy_glyph())
    pill_text.text = privacy_pill()
    (icons.clock.get_node("glyph") as ConversationGlyph).set_kind(clock_mode if clock_mode in ["relaxed", "live", "held"] else "relaxed")

## "lock" / "ear" / "nearby" (eye) for the privacy pill.
func privacy_glyph() -> String:
    return {"private": "lock", "overheard": "ear", "observed": "nearby"}.get(str(_view.get("privacy", "private")), "lock")

## Pill wording: "Private · just the N of us" (N counts the player), otherwise who is
## nearby. A pending `wants_private_word` note on the latest line is appended.
func privacy_pill() -> String:
    var base := ""
    match str(_view.get("privacy", "private")):
        "private":
            base = "Private · just the %d of us" % _view.get("participants", []).size()
        "overheard":
            base = "Overheard · %s nearby" % _nearby_names("overhearer")
        _:
            base = "Seen · %s nearby" % _nearby_names("observer")
    var events: Array = _view.get("events", [])
    if not events.is_empty() and str(events.back().get("privacy_note", "")) == "wants_private_word":
        base += " · %s wants a word" % str(events.back().get("name", name_of(str(events.back().get("speaker", "")))))
    return base

func _nearby_names(role: String) -> String:
    var names: PackedStringArray = []
    for person: Dictionary in _view.get("nearby", []):
        if str(person.get("role", "")) == role:
            names.append(str(person.get("name", "")))
    if names.is_empty():
        for person: Dictionary in _view.get("nearby", []):
            names.append(str(person.get("name", "")))
    return ", ".join(names) if not names.is_empty() else "someone"

func _render_reply(ids: Array) -> void:
    for child: Node in selector.get_children():
        selector.remove_child(child)
        child.queue_free()
    chips.clear()
    _chip("", "Everyone", _styles.BRONZE)
    for id: String in ids:
        _chip(id, name_of(id), accent_of(id))
    var listen := action_of("listen")
    var quiet := bool(_view.get("lull", false)) and listen.is_empty()
    heard_note.text = "heard by all" if not address.is_empty() else "the conversation is quiet"
    heard_note.visible = not address.is_empty() or quiet
    listen_button.visible = not listen.is_empty()
    if not listen.is_empty():
        listen_button.text = str(listen.get("label", "Listen"))
    reply_row.visible = page != "subject"

func _chip(id: String, label: String, accent: Color) -> Button:
    var chip := Button.new()
    chip.text = label
    chip.toggle_mode = true
    chip.button_pressed = id == address
    chip.set_meta("qa", "address:" + (id if not id.is_empty() else "everyone"))
    _styles.style_button(chip, "pill", 14)
    for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
        var box: StyleBoxFlat = chip.get_theme_stylebox(state).duplicate()
        box.border_color = accent.lightened(0.35)
        box.set_border_width_all(1)
        box.border_width_bottom = 4
        box.content_margin_left = 10
        box.content_margin_right = 10
        if state in ["pressed", "hover_pressed"]:
            box.bg_color = _styles.PARCHMENT
            box.border_color = accent
        chip.add_theme_stylebox_override(state, box)
    chip.add_theme_color_override("font_pressed_color", IslandTheme.INK)
    chip.add_theme_color_override("font_hover_pressed_color", IslandTheme.INK)
    chip.custom_minimum_size = Vector2(60, _styles.TOUCH_MIN)
    chip.pressed.connect(func() -> void: select_address(id))
    selector.add_child(chip)
    chips[id] = chip
    return chip

## UI-only: picks who the next line goes to ("" = the whole group). Sends nothing.
## The people still present hear it either way, so the selector says so.
func select_address(id: String) -> void:
    address = id
    page = "home"
    picking = {}
    option_page = 0
    _render()

static func _plain(text: String) -> String:
    return text.replace("[", "[lb]")

func transcript_bbcode() -> String:
    var parts := PackedStringArray()
    var last := ""
    var me := self_id()
    var dim := _styles.DIM_INK.to_html(false)
    for event: Dictionary in _view.get("events", []):
        if _shown_seq >= 0 and int(event.get("seq", 0)) > _shown_seq:
            continue
        var kind := str(event.get("kind", ""))
        var speaker := str(event.get("speaker", ""))
        var text := str(event.get("text", "")).strip_edges()
        var note: String = NOTES.get(str(event.get("privacy_note", "")), "")
        if kind in SYSTEM_KINDS:
            var who := str(event.get("name", "")) if not str(event.get("name", "")).is_empty() else name_of(speaker)
            var cue := str({"join": "%s joined.", "leave": "%s left.", "join_request": "%s would like to join.", "declined": "%s won't be joining."}.get(kind, "")).replace("%s", who)
            if not cue.is_empty() and not cue.trim_suffix(".") in text and not (not who.is_empty() and text.contains(who)):
                text = cue if text.is_empty() else cue + " " + text
            if text.is_empty():
                continue
            if not note.is_empty():
                text += " (%s)" % note
            parts.append("[center][i][color=#%s]%s[/color][/i][/center]" % [dim, _plain(text)])
            last = ""
            continue
        if not kind in SPOKEN_KINDS or text.is_empty():
            continue
        var to := str(event.get("to", ""))
        var mine := speaker == me
        var key := speaker + ">" + to
        if key != last:
            var color: Color = _styles.MINE_INK if mine else accent_of(speaker)
            var head := "You" if mine else str(event.get("name", name_of(speaker)))
            var tail := ""
            if mine and to.is_empty():
                tail = " → Everyone"
            elif not to.is_empty():
                tail = " → " + ("you" if to == me else name_of(to))
                if mine:
                    tail += " · heard by all"
            var line := "[b][color=#%s]● %s[/color][color=#%s]%s[/color][/b]" % [color.to_html(false), _plain(head), dim, _plain(tail)]
            parts.append("[right]%s[/right]" % line if mine else line)
            last = key
        var body := _plain(text)
        if not note.is_empty():
            body += " [i][color=#%s](%s)[/color][/i]" % [dim, note]
        parts.append("[right][color=#%s]%s[/color][/right]" % [_styles.MINE_INK.to_html(false), body] if mine else body)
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
    return action_of("answer_join")

func _render_prompt() -> void:
    var request := pending_join()
    prompt.visible = not request.is_empty() and page != "subject"
    if request.is_empty():
        return
    var who := str(request.get("name", name_of(str(request.get("id", "")))))
    var full := is_full()
    prompt_text.text = "%s would like to join." % who if not full else "%s would like to join, but the group is full." % who
    accept_button.disabled = full

func _answer(accept: bool) -> void:
    var request := pending_join()
    if request.is_empty():
        return
    reveal_all()
    _result(source.group_answer_join(str(request.id), accept))

func says_for_address() -> Array:
    return _view.get("actions", []).filter(func(action: Dictionary) -> bool:
        return str(action.get("action", "")) == "say" and (action.get("address", [""]) as Array).has(address))

func _clear_options() -> void:
    for child: Node in options.get_children():
        options.remove_child(child)
        child.queue_free()

## Reply options, at most PAGE_CELLS per page; "More ›" cycles so nothing is unreachable.
func _render_options() -> void:
    _clear_options()
    options.columns = 2
    if page == "subject":
        _render_picker()
        return
    var items: Array = []
    for action: Dictionary in says_for_address():
        items.append({"label": str(action.get("label", "")), "key": "say:" + str(action.get("key", "")), "kind": "parchment", "action": action})
    for action: Dictionary in _view.get("actions", []):
        if str(action.get("action", "")) == "invite" and not is_full():
            items.append({"label": "Ask %s to join" % str(action.get("name", "")), "key": "invite:" + str(action.get("id", "")), "kind": "pill", "action": action})
    if items.is_empty():
        var empty := Label.new()
        empty.text = "The conversation has gone quiet." if bool(_view.get("lull", false)) else "Listen for a moment."
        empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        _styles.style_label(empty, 15, _styles.CHIP_TEXT)
        options.add_child(empty)
        return
    var pages := 1 if items.size() <= PAGE_CELLS else ceili(items.size() / float(PAGE_CELLS - 1))
    option_page = option_page % pages
    var cells := items if pages == 1 else items.slice(option_page * (PAGE_CELLS - 1), (option_page + 1) * (PAGE_CELLS - 1))
    for item: Dictionary in cells:
        var row := _button(options, str(item.label), str(item.key), str(item.kind), 15)
        var action: Dictionary = item.action
        match str(action.get("action", "")):
            "invite":
                row.pressed.connect(func() -> void: reveal_all(); _result(source.group_invite(str(action.id))))
            _:
                if (action.get("subjects", []) as Array).is_empty():
                    row.pressed.connect(_say.bind(str(action.key), ""))
                else:
                    row.pressed.connect(func() -> void: page = "subject"; picking = action; pick_page = 0; _render())
    if pages > 1:
        var more := _button(options, "More ›", "more", "pill", 15)
        more.pressed.connect(func() -> void: option_page += 1; _render())

## Subject picker: PICK_CELLS names per page in three columns, plus Back and More.
## Every `{id, name}` entry is reachable; a bare id falls back to a participant name.
func picker_entries() -> Array:
    var out: Array = []
    for entry: Variant in picking.get("subjects", []):
        var sid := str(entry.get("id", "")) if entry is Dictionary else str(entry)
        var label := str(entry.get("name", "")) if entry is Dictionary else ""
        if label.is_empty():
            label = name_of(sid)
        if not sid.is_empty() and not label.is_empty():
            out.append({"id": sid, "name": label})
    return out

func _render_picker() -> void:
    options.columns = 3
    var entries := picker_entries()
    var pages := maxi(1, ceili(entries.size() / float(PICK_CELLS)))
    pick_page = pick_page % pages
    for entry: Dictionary in entries.slice(pick_page * PICK_CELLS, (pick_page + 1) * PICK_CELLS):
        var row := _button(options, str(entry.name), "subject:" + str(entry.id), "parchment", 15)
        row.alignment = HORIZONTAL_ALIGNMENT_CENTER
        row.pressed.connect(_say.bind(str(picking.key), str(entry.id)))
    while options.get_child_count() % 3 != 0:
        var gap := Control.new()
        options.add_child(gap)
    back_button = _button(options, "‹ Back", "group:back", "pill", 15)
    back_button.pressed.connect(func() -> void: page = "home"; picking = {}; _render())
    var info := Label.new()
    info.text = "Who? %d of %d" % [pick_page + 1, pages] if pages > 1 else "Who do you mean?"
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _styles.style_label(info, 14, _styles.CHIP_TEXT)
    options.add_child(info)
    if pages > 1:
        var more := _button(options, "More names ›", "more_names", "pill", 14)
        more.pressed.connect(func() -> void: pick_page += 1; _render())
    else:
        options.add_child(Control.new())

var back_button: Button

func _say(key: String, subject: String) -> void:
    reveal_all()
    _result(source.group_say(key, address, subject))

func _listen() -> void:
    if source == null or not source.has_method("group_listen"):
        return
    # Listening is not a reply: pending reactions keep their pacing.
    _result(source.group_listen())

func leave() -> Dictionary:
    if source == null or not source.has_method("group_leave"):
        return {"ok": false, "reason": "no_group"}
    var result: Dictionary = source.group_leave()
    _result(result)
    return result

func _result(result: Variant) -> void:
    var ok: bool = result is Dictionary and bool(result.get("ok", false))
    status.visible = not ok
    status.text = "" if ok else _failure_text(result)
    if ok:
        page = "home"
        picking = {}
        option_page = 0
    options.columns = 2
    refresh()
    acted.emit()

func _failure_text(result: Variant) -> String:
    var reason := str(result.get("reason", "")) if result is Dictionary else ""
    return {"declined": "They'd rather not right now.", "busy": "They're busy, or the group is full.", "not_present": "They aren't close enough."}.get(reason, "That isn't available right now. Try another thought.")

## Listeners the player can perceive, for the island context line.
func privacy_text() -> String:
    return privacy_pill()

func summary() -> String:
    return ", ".join(npc_participants().map(func(person: Dictionary) -> String: return str(person.get("name", ""))))
