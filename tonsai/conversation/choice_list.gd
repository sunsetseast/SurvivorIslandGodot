class_name ConversationChoiceList
extends PanelContainer
## C3 choice column. Renders only view.choices (UI_CONTRACT 2.2): contextual
## suggestions first, with a compact "More topics" row into expandable
## categories (OD12). At most four rows are visible; longer lists scroll inside
## the column. Entries are never hidden or reordered within a category. Rows are
## pooled Buttons that act on release.

signal chosen(intent: String, ref: String)
signal request_chosen(answer: String)
signal pace_chosen(mode: String)
signal depth_changed(depth: int)

const CATEGORY_LABELS := {
    "connect": "Connect", "camp_work": "Camp & Work", "read": "Read the Camp",
    "about": "Talk About Someone", "relationships": "Relationships", "game": "Game Talk", "idols": "Idols",
}
const PACE_LABELS := {"relaxed": "Relaxed", "live": "Live", "held": "Held"}
const PACE_CAPTIONS := {"relaxed": "slower time", "live": "normal time", "held": "time moves when you answer"}
const MAX_SUGGESTIONS := 3

var mode := "opening"
var category := ""
var entry: Dictionary = {}
var clock_mode := ConversationTuning.DEFAULT_CLOCK_MODE
## Modes the session accepts (shared worlds refuse Held; remote sessions allow only Live).
var offered_modes: Array = ConversationTuning.CLOCK_ORDER.duplicate()
## Open practical request from the view (`category`, `answers`), or empty.
var request: Dictionary = {}
var armed_at_msec := 0
var committed := false
var rows: Array[Button] = []
var _actions: Array[Dictionary] = []
var _choices: Array = []
var _scroll := ScrollContainer.new()
var _column := VBoxContainer.new()

func _init() -> void:
    add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    custom_minimum_size = Vector2(ConversationStyle.CHOICE_WIDTH, ConversationStyle.body_height())
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    _scroll.mouse_filter = MOUSE_FILTER_PASS
    add_child(_scroll)
    _column.size_flags_horizontal = SIZE_EXPAND_FILL
    _column.add_theme_constant_override("separation", ConversationStyle.GAP)
    _scroll.add_child(_column)

## Replaces the offered choices. `new_beat` returns to the opening list; a
## re-read of the same beat keeps the player's place (category, subject picker,
## pace list). Choices are never kept across beats.
func set_request(value: Variant) -> void:
    request = value as Dictionary if value is Dictionary else {}

## Short, neutral labels (UI-owned). No penalty language and no numbers.
func request_label(answer: String, category := "") -> String:
    match answer:
        "agree":
            return "I'll get water" if category == "water" else "I'll find some" if category == "materials" else "I'll help"
        "decline":
            return "Not this time"
        "defer":
            return "Maybe later"
        _:
            return ""

func render(choices: Array, new_beat := true) -> void:
    _choices = choices.duplicate(true)
    committed = false
    if new_beat:
        mode = "opening"
        category = ""
        entry = {}
    elif mode in ["category", "subjects"]:
        var still_offered := false
        for choice: Variant in _choices:
            if choice is Dictionary and str(choice.get("intent", "")) == str(entry.get("intent", "")) and mode == "subjects":
                entry = choice
                still_offered = not (choice.get("subjects", []) as Array).is_empty()
            elif choice is Dictionary and mode == "category" and str(choice.get("category", "")) == category:
                still_offered = true
        if not still_offered:
            mode = "opening"
    _rebuild()

## A rejected command (stale, unavailable) leaves the view as it is: unlock the rows.
func unlock() -> void:
    if committed:
        committed = false
        _rebuild()

func reset() -> void:
    mode = "opening"
    category = ""
    entry = {}
    committed = false
    _rebuild()

func depth() -> int:
    return {"opening": 0, "categories": 1, "category": 2, "subjects": 3, "pace": 1}.get(mode, 0)

func back() -> void:
    match mode:
        "subjects": mode = "category" if not category.is_empty() else "opening"
        "category": mode = "categories"
        _: mode = "opening"
    _rebuild()

func show_pace() -> void:
    mode = "pace"
    _rebuild()

func visible_labels() -> PackedStringArray:
    var labels := PackedStringArray()
    for i in _actions.size():
        labels.append(rows[i].text)
    return labels

## Simulates a release on visible row `index` (tests and keyboard).
func activate(index: int) -> void:
    if index >= 0 and index < _actions.size():
        _on_row(index)

func _categories() -> Array[String]:
    var found: Array[String] = []
    for id: String in ConversationCatalog.CATEGORIES:
        for choice: Variant in _choices:
            if choice is Dictionary and str(choice.get("category", "")) == id:
                found.append(id)
                break
    for choice: Variant in _choices:
        var id := str(choice.get("category", "")) if choice is Dictionary else ""
        if not id.is_empty() and id not in found:
            found.append(id)
    return found

func _entry_label(choice: Dictionary) -> String:
    var label := str(choice.get("label", ""))
    var subjects: Array = choice.get("subjects", [])
    if subjects.is_empty():
        return label
    return label.replace("{subject}", "…") + "  ›"

func _rebuild() -> void:
    _actions.clear()
    match mode:
        "opening":
            _append_request_actions()
            var room := ConversationStyle.VISIBLE_ROWS - _actions.size()
            if room <= 0:
                pass
            elif _choices.size() <= room:
                for choice: Variant in _choices:
                    _actions.append({"kind": "entry", "choice": choice, "text": _entry_label(choice)})
            else:
                var cap: int = maxi(room - 1, 0)
                var picks: Array = []
                if cap > 0:
                    for choice: Variant in _choices:
                        if choice.get("follow_up", false) and picks.size() < cap:
                            picks.append(choice)
                    if picks.is_empty():
                        picks = _choices.slice(0, cap)
                for choice: Variant in picks:
                    _actions.append({"kind": "entry", "choice": choice, "text": _entry_label(choice)})
                _actions.append({"kind": "more", "text": "More topics  ›"})
        "categories":
            for id in _categories():
                _actions.append({"kind": "category", "id": id, "text": str(CATEGORY_LABELS.get(id, id.capitalize())) + "  ›"})
        "category":
            for choice: Variant in _choices:
                if str(choice.get("category", "")) == category:
                    _actions.append({"kind": "entry", "choice": choice, "text": _entry_label(choice)})
        "subjects":
            var label := str(entry.get("label", ""))
            for subject: Variant in entry.get("subjects", []):
                _actions.append({"kind": "subject", "ref": str(subject.get("ref", "")), "text": label.replace("{subject}", str(subject.get("label", "")))})
        "pace":
            for id: String in ConversationTuning.CLOCK_ORDER:
                if id not in offered_modes:
                    continue
                var text := str(PACE_LABELS.get(id, id.capitalize())) + "\n" + str(PACE_CAPTIONS.get(id, ""))
                _actions.append({"kind": "pace", "id": id, "text": text})
    while rows.size() < _actions.size():
        var button := Button.new()
        ConversationStyle.style_button(button, "wood", ConversationStyle.CHOICE)
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        button.size_flags_horizontal = SIZE_EXPAND_FILL
        button.custom_minimum_size = Vector2(0, ConversationStyle.TOUCH_MIN)
        button.pressed.connect(_on_row.bind(rows.size()))
        _column.add_child(button)
        rows.append(button)
    for i in rows.size():
        var button := rows[i]
        button.visible = i < _actions.size()
        if button.visible:
            var action := _actions[i]
            button.text = action.text
            var selected: bool = action.kind == "pace" and action.id == clock_mode
            button.add_theme_font_size_override("font_size", ConversationStyle.CHIP if action.kind == "pace" else ConversationStyle.CHOICE)
            button.icon = null
            button.disabled = committed
            button.modulate.a = 1.0
            if selected:
                button.text = "• " + button.text
    _scroll.scroll_vertical = 0
    depth_changed.emit(depth())

func _on_row(index: int) -> void:
    if committed or Time.get_ticks_msec() < armed_at_msec or index >= _actions.size():
        return
    var action := _actions[index]
    match action.kind:
        "more":
            mode = "categories"
            _rebuild()
        "category":
            category = action.id
            mode = "category"
            _rebuild()
        "entry":
            var choice: Dictionary = action.choice
            if not (choice.get("subjects", []) as Array).is_empty():
                entry = choice
                if mode == "opening":
                    category = ""
                mode = "subjects"
                _rebuild()
            else:
                _commit(index, str(choice.get("intent", "")), "")
        "subject":
            _commit(index, str(entry.get("intent", "")), action.ref)
        "request":
            _commit_request(index, str(action.get("answer", "")))
        "pace":
            clock_mode = action.id
            mode = "opening"
            _rebuild()
            pace_chosen.emit(action.id)

func _commit(index: int, intent: String, ref: String) -> void:
    committed = true
    for i in rows.size():
        rows[i].disabled = true
        rows[i].modulate.a = 1.0 if i == index else .55
    rows[index].text = "• " + rows[index].text
    chosen.emit(intent, ref)

func _append_request_actions() -> void:
    if request.is_empty():
        return
    var category := str(request.get("category", ""))
    var answers: Array = request.get("answers", ["agree", "decline", "defer"])
    for answer: Variant in answers:
        var label := request_label(str(answer), category)
        if not label.is_empty():
            _actions.append({"kind": "request", "answer": str(answer), "text": label})

func _commit_request(index: int, answer: String) -> void:
    committed = true
    for i in rows.size():
        rows[i].disabled = true
        rows[i].modulate.a = 1.0 if i == index else .55
    rows[index].text = "• " + rows[index].text
    # Re-arm: answer_request refreshes in this same stack and render() clears
    # committed, so a second tap would otherwise land on a talking-on choice.
    armed_at_msec = Time.get_ticks_msec() + ConversationStyle.ARMING_MS
    request_chosen.emit(answer)
