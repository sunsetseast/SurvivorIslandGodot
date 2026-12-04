class_name ConversationChoiceList
extends VBoxContainer
## M2 option structure (M2_CONTRACT §3). Renders only the normalised selection
## (ConversationSelectionAdapter): direct responses and 3-5 primary suggestions
## first, then the non-empty categories as chips. A category opens its moves; a
## move that still needs a person opens a paged grid of name chips. Back, paging
## and category steps are UI-local: they send nothing. Labels are shown exactly
## as given; intent ids and refs never reach the screen.

signal chosen(intent: String, ref: String)
signal request_chosen(answer: String)
signal pace_chosen(mode: String)
signal depth_changed(depth: int)

const PACE_LABELS := {"relaxed": "Relaxed", "live": "Live", "held": "Held"}
const PACE_CAPTIONS := {"relaxed": "slower time", "live": "normal time", "held": "time moves when you answer"}
## Name chips per picker page (three columns, two rows).
const PAGE_SIZE := 6
const PICKER_COLUMNS := 3
const CATEGORY_COLUMNS := 2

## opening, category, subjects or pace.
var mode := "opening"
var category := ""
var entry: Dictionary = {}
var page := 0
var clock_mode := ConversationTuning.DEFAULT_CLOCK_MODE
var offered_modes: Array = ConversationTuning.CLOCK_ORDER.duplicate()
## Open practical request from the view (`category`, `answers`), or empty.
var request: Dictionary = {}
var selection: Dictionary = {}
var armed_at_msec := 0
var committed := false
var rows: Array[Button] = []
var chips: Array[Button] = []
var nav_row := HBoxContainer.new()
var back_button := Button.new()
var title := Label.new()
var prev_button := Button.new()
var next_button := Button.new()
var section := Label.new()
var scroll := ScrollContainer.new()
var _actions: Array[Dictionary] = []
var _column := VBoxContainer.new()
var _list := VBoxContainer.new()
var _grid := GridContainer.new()
var _from_opening := false

func _init() -> void:
    size_flags_vertical = SIZE_EXPAND_FILL
    size_flags_horizontal = SIZE_EXPAND_FILL
    add_theme_constant_override("separation", ConversationStyle.GAP)
    mouse_filter = MOUSE_FILTER_IGNORE
    nav_row.add_theme_constant_override("separation", ConversationStyle.GAP)
    nav_row.mouse_filter = MOUSE_FILTER_IGNORE
    add_child(nav_row)
    ConversationStyle.style_button(back_button, "wood", ConversationStyle.CHOICE)
    back_button.text = "‹ Back"
    back_button.custom_minimum_size = Vector2(132, ConversationStyle.TOUCH_MIN)
    back_button.pressed.connect(func() -> void: if _armed(): back())
    nav_row.add_child(back_button)
    ConversationStyle.style_label(title, ConversationStyle.CHIP, Color.WHITE, 2)
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.max_lines_visible = 2
    title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.size_flags_horizontal = SIZE_EXPAND_FILL
    title.size_flags_vertical = SIZE_FILL
    nav_row.add_child(title)
    for pair: Array in [[prev_button, "‹", -1], [next_button, "›", 1]]:
        var button: Button = pair[0]
        ConversationStyle.style_button(button, "quiet", ConversationStyle.SPEAKER)
        button.text = pair[1]
        button.custom_minimum_size = Vector2(ConversationStyle.TOUCH_MIN, ConversationStyle.TOUCH_MIN)
        button.pressed.connect(turn_page.bind(int(pair[2])))
        nav_row.add_child(button)
    scroll.size_flags_vertical = SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    scroll.mouse_filter = MOUSE_FILTER_PASS
    ConversationStyle.style_scrollbar(scroll.get_v_scroll_bar())
    add_child(scroll)
    _column.size_flags_horizontal = SIZE_EXPAND_FILL
    _column.add_theme_constant_override("separation", ConversationStyle.GAP)
    scroll.add_child(_column)
    _list.add_theme_constant_override("separation", ConversationStyle.GAP)
    _list.size_flags_horizontal = SIZE_EXPAND_FILL
    _column.add_child(_list)
    ConversationStyle.style_label(section, ConversationStyle.NAME, ConversationStyle.CHIP_TEXT)
    section.text = "More to talk about"
    section.uppercase = true
    _column.add_child(section)
    _grid.add_theme_constant_override("h_separation", ConversationStyle.GAP)
    _grid.add_theme_constant_override("v_separation", ConversationStyle.GAP)
    _grid.size_flags_horizontal = SIZE_EXPAND_FILL
    _column.add_child(_grid)

func set_request(value: Variant) -> void:
    request = value as Dictionary if value is Dictionary else {}

## Short, neutral labels (UI-owned). No penalty language and no numbers.
func request_label(answer: String, request_category := "") -> String:
    match answer:
        "agree":
            return "I'll get water" if request_category == "water" else "I'll find some" if request_category == "materials" else "I'll help"
        "decline":
            return "Not this time"
        "defer":
            return "Maybe later"
        _:
            return ""

## Replaces the selection. `new_beat` returns to the opening list; a re-read of
## the same beat keeps the player's place when it is still offered.
func render(value: Dictionary, new_beat := true) -> void:
    selection = value.duplicate(true)
    committed = false
    if new_beat:
        _go("opening")
        return
    if mode == "category" and _category_options(category).is_empty():
        mode = "opening"
    elif mode == "subjects":
        var still := _find_option(str(entry.get("key", "")))
        if still.is_empty() or (still.refs as Array).is_empty():
            mode = "opening"
        else:
            entry = still
    _rebuild(false)

func unlock() -> void:
    if committed:
        committed = false
        _rebuild(false)

func reset() -> void:
    committed = false
    _go("opening")

func depth() -> int:
    match mode:
        "category", "pace": return 1
        "subjects": return 1 if _from_opening else 2
    return 0

## Pops UI navigation only: picker -> move list, category -> home. Sends nothing.
func back() -> void:
    match mode:
        "subjects": _go("opening" if _from_opening or category.is_empty() else "category")
        _: _go("opening")

func show_pace() -> void:
    _go("pace")

func turn_page(delta: int) -> void:
    if mode != "subjects" or not _armed():
        return
    var pages := page_count()
    page = clampi(page + delta, 0, pages - 1)
    _rebuild(true)

func page_count() -> int:
    return maxi(1, ceili(float((entry.get("refs", []) as Array).size()) / PAGE_SIZE))

func visible_labels() -> PackedStringArray:
    var labels := PackedStringArray()
    for action in _actions:
        labels.append(str(action.text))
    return labels

func activate(index: int) -> void:
    if index >= 0 and index < _actions.size():
        _on_action(index)

func _armed() -> bool:
    return Time.get_ticks_msec() >= armed_at_msec

func _go(next: String) -> void:
    mode = next
    if next == "opening":
        category = ""
        entry = {}
        _from_opening = false
    if next != "subjects":
        page = 0
    _rebuild(true)

func _category_options(id: String) -> Array:
    for row: Variant in selection.get("categories", []):
        if row is Dictionary and str(row.get("id", "")) == id:
            return row.get("options", [])
    return []

func _category_label(id: String) -> String:
    for row: Variant in selection.get("categories", []):
        if row is Dictionary and str(row.get("id", "")) == id:
            return str(row.get("label", ""))
    return ""

func _find_option(key: String) -> Dictionary:
    var pools: Array = [selection.get("primary", [])]
    for row: Variant in selection.get("categories", []):
        pools.append((row as Dictionary).get("options", []))
    for pool: Variant in pools:
        for o: Variant in pool:
            if o is Dictionary and str(o.get("key", "")) == key:
                return o
    return {}

func _rebuild(to_top: bool) -> void:
    _actions.clear()
    var list_actions: Array[Dictionary] = []
    var grid_actions: Array[Dictionary] = []
    match mode:
        "opening":
            for answer: Variant in request.get("answers", ["agree", "decline", "defer"]) if not request.is_empty() else []:
                var label := request_label(str(answer), str(request.get("category", "")))
                if not label.is_empty():
                    list_actions.append({"kind": "request", "answer": str(answer), "text": label})
            for o: Variant in selection.get("primary", []):
                list_actions.append({"kind": "entry", "choice": o, "text": str(o.label)})
            for row: Variant in selection.get("categories", []):
                grid_actions.append({"kind": "category", "id": str(row.id), "text": str(row.label)})
        "category":
            for o: Variant in _category_options(category):
                list_actions.append({"kind": "entry", "choice": o, "text": str(o.label)})
        "subjects":
            var refs: Array = entry.get("refs", [])
            for i in range(page * PAGE_SIZE, mini(refs.size(), (page + 1) * PAGE_SIZE)):
                var ref: Variant = refs[i]
                if ref is Dictionary:
                    grid_actions.append({"kind": "subject", "ref": str(ref.get("ref", "")), "text": str(ref.get("label", ""))})
        "pace":
            for id: String in ConversationTuning.CLOCK_ORDER:
                if id in offered_modes:
                    list_actions.append({"kind": "pace", "id": id, "text": str(PACE_LABELS.get(id, id.capitalize())) + " · " + str(PACE_CAPTIONS.get(id, ""))})
    _actions.append_array(list_actions)
    _actions.append_array(grid_actions)
    # Navigation row: only below the first level.
    nav_row.visible = mode != "opening"
    back_button.visible = mode != "opening"
    title.text = {"category": _category_label(category), "subjects": str(entry.get("label", "")), "pace": "Conversation pace"}.get(mode, "")
    var paged := mode == "subjects" and page_count() > 1
    prev_button.visible = paged
    next_button.visible = paged
    prev_button.disabled = page <= 0
    next_button.disabled = page >= page_count() - 1
    section.visible = mode == "opening" and not grid_actions.is_empty()
    _grid.columns = PICKER_COLUMNS if mode == "subjects" else CATEGORY_COLUMNS
    while rows.size() < list_actions.size():
        rows.append(_make_button(_list, "parchment", ConversationStyle.CHOICE))
    while chips.size() < grid_actions.size():
        chips.append(_make_button(_grid, "wood", ConversationStyle.CHOICE))
    for i in rows.size():
        _bind(rows[i], list_actions[i] if i < list_actions.size() else {}, i)
    for i in chips.size():
        _bind(chips[i], grid_actions[i] if i < grid_actions.size() else {}, list_actions.size() + i)
    if to_top:
        scroll.scroll_vertical = 0
    depth_changed.emit(depth())

func _make_button(parent: Control, kind: String, font_size: int) -> Button:
    var button := Button.new()
    ConversationStyle.style_button(button, kind, font_size)
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT if parent == _list else HORIZONTAL_ALIGNMENT_CENTER
    button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    button.size_flags_horizontal = SIZE_EXPAND_FILL
    button.custom_minimum_size = Vector2(ConversationStyle.TOUCH_MIN, ConversationStyle.TOUCH_MIN)
    button.pressed.connect(func() -> void: _on_action(int(button.get_meta("action", -1))))
    var chevron := Label.new()
    chevron.name = "Chevron"
    ConversationStyle.style_label(chevron, ConversationStyle.SPEAKER, ConversationStyle.WOOD)
    chevron.text = "›"
    chevron.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
    chevron.offset_left = -44
    chevron.offset_right = -14
    chevron.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    chevron.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    chevron.hide()
    button.add_child(chevron)
    parent.add_child(button)
    return button

func _bind(button: Button, action: Dictionary, index: int) -> void:
    button.visible = not action.is_empty()
    if action.is_empty():
        return
    button.set_meta("action", index)
    action["button"] = button
    _actions[index] = action
    var selected: bool = action.kind == "pace" and action.id == clock_mode
    button.text = ("• " if selected else "") + str(action.text)
    var drills: bool = action.kind == "entry" and bool((action.choice as Dictionary).get("needs_subject", false)) and str(action.choice.get("subject", "")).is_empty()
    button.get_node("Chevron").visible = drills
    if button.get_parent() == _list:
        for state_name: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
            var box := button.get_theme_stylebox(state_name) as StyleBoxFlat
            if box != null:
                box.content_margin_right = 56 if drills else 18
    button.disabled = committed
    button.modulate.a = 1.0

func _on_action(index: int) -> void:
    if committed or not _armed() or index < 0 or index >= _actions.size():
        return
    var action := _actions[index]
    match action.kind:
        "category":
            category = str(action.id)
            _go("category")
        "entry":
            var choice: Dictionary = action.choice
            var bound := str(choice.get("subject", ""))
            if bound.is_empty() and bool(choice.get("needs_subject", false)) and not (choice.get("refs", []) as Array).is_empty():
                entry = choice
                _from_opening = mode == "opening"
                page = 0
                _go("subjects")
            else:
                _commit(index, str(choice.get("intent", "")), bound)
        "subject":
            _commit(index, str(entry.get("intent", "")), str(action.ref))
        "request":
            _commit(index, "", "", str(action.answer))
        "pace":
            clock_mode = str(action.id)
            _go("opening")
            pace_chosen.emit(str(action.id))

func _commit(index: int, intent: String, ref: String, answer := "") -> void:
    committed = true
    for i in _actions.size():
        var button: Button = _actions[i].button
        button.disabled = true
        button.modulate.a = 1.0 if i == index else .55
    var picked: Button = _actions[index].button
    picked.text = "• " + picked.text
    back_button.disabled = false
    if answer.is_empty():
        chosen.emit(intent, ref)
    else:
        # Re-arm: answer_request refreshes in this same stack and render() clears
        # committed, so a second tap would otherwise land on a talking-on choice.
        armed_at_msec = Time.get_ticks_msec() + ConversationStyle.ARMING_MS
        request_chosen.emit(answer)
