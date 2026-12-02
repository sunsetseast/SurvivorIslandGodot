class_name ConversationApproachCard
extends PanelContainer
## C5 NPC approach card, inline and non-modal, in the same dock as the panel.
## Built against the provisional M3 shape (UI_CONTRACT 5):
## conversation_view().invitation = {token, from, label}; answers are accept,
## later and decline. Not wired to the engine until engineering confirms the
## shape. The card emits `answered`; it never submits anything itself.

signal answered(token: String, answer: String)
signal dismissed

## Visible actions, in thumb order. The decline sits behind a divider with a
## quieter fill so it is never the nearest default. `overflow` actions appear
## only behind the "more" button; none are defined by the current contract.
var actions: Array[Dictionary] = [
    {"answer": "accept", "text": "Talk now"},
    {"answer": "later", "text": "Give me a minute"},
    {"answer": "decline", "text": "Not right now", "quiet": true},
]
var overflow: Array[Dictionary] = []
var token_value := ""
var from_id := ""
var state := "hidden"
var reduced_motion := false
var armed_at_msec := 0

var token := ConversationGlyph.new("token", 56)
var name_label := Label.new()
var opener := Label.new()
var action_row := HBoxContainer.new()
var overflow_button := Button.new()
var overflow_row := HBoxContainer.new()
var lapse := ConversationLapseBar.new()
var buttons: Array[Button] = []
var _note_since := 0
var _safe := Rect2()
var _viewport := Vector2.ZERO

func _init() -> void:
    add_theme_stylebox_override("panel", ConversationStyle.panel(ConversationStyle.CARD_FILL))
    mouse_filter = MOUSE_FILTER_STOP
    visible = false
    set_process(false)
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", ConversationStyle.GAP)
    root.mouse_filter = MOUSE_FILTER_IGNORE
    add_child(root)
    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 12)
    header.mouse_filter = MOUSE_FILTER_IGNORE
    root.add_child(header)
    header.add_child(token)
    name_label.add_theme_font_override("font", ConversationStyle.speaker_font())
    name_label.add_theme_font_size_override("font_size", 30)
    name_label.add_theme_color_override("font_color", Color.WHITE)
    name_label.add_theme_constant_override("outline_size", 2)
    name_label.add_theme_color_override("font_outline_color", Color.BLACK)
    name_label.size_flags_horizontal = SIZE_EXPAND_FILL
    name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    name_label.mouse_filter = MOUSE_FILTER_IGNORE
    header.add_child(name_label)
    ConversationStyle.style_button(overflow_button, "quiet", ConversationStyle.CHOICE)
    overflow_button.custom_minimum_size = Vector2(ConversationStyle.TOUCH_MIN, ConversationStyle.TOUCH_MIN)
    overflow_button.add_child(ConversationGlyph.new("more", 40))
    overflow_button.get_child(0).position = Vector2(24, 24)
    overflow_button.pressed.connect(_toggle_overflow)
    header.add_child(overflow_button)
    ConversationStyle.style_label(opener, ConversationStyle.OPENER, Color.WHITE, 2)
    opener.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    opener.max_lines_visible = 2
    opener.custom_minimum_size.y = 72
    opener.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    root.add_child(opener)
    action_row.add_theme_constant_override("separation", ConversationStyle.GAP)
    action_row.mouse_filter = MOUSE_FILTER_IGNORE
    root.add_child(action_row)
    overflow_row.add_theme_constant_override("separation", ConversationStyle.GAP)
    overflow_row.mouse_filter = MOUSE_FILTER_IGNORE
    overflow_row.hide()
    root.add_child(overflow_row)
    root.add_child(lapse)
    _build_actions()

func _draw() -> void:
    ConversationStyle.draw_frame(self, Rect2(Vector2.ZERO, size))

## Rebuilds the action buttons. Call after changing `actions` or `overflow`.
func _build_actions() -> void:
    for button in buttons:
        button.queue_free()
    buttons.clear()
    for child in action_row.get_children() + overflow_row.get_children():
        child.queue_free()
    for action in actions:
        if action.get("quiet", false):
            var divider := ColorRect.new()
            divider.color = ConversationStyle.BORDER
            divider.custom_minimum_size = Vector2(2, ConversationStyle.TOUCH_MIN)
            divider.mouse_filter = MOUSE_FILTER_IGNORE
            var gap := Control.new()
            gap.custom_minimum_size.x = 8
            gap.mouse_filter = MOUSE_FILTER_IGNORE
            action_row.add_child(gap)
            action_row.add_child(divider)
        action_row.add_child(_make_button(action))
    for action in overflow:
        overflow_row.add_child(_make_button(action))
    overflow_button.visible = not overflow.is_empty()

func set_actions(primary: Array[Dictionary], extra: Array[Dictionary] = []) -> void:
    actions = primary
    overflow = extra
    _build_actions()

func _make_button(action: Dictionary) -> Button:
    var button := Button.new()
    var quiet: bool = action.get("quiet", false) or action.get("curt", false)
    ConversationStyle.style_button(button, "quiet" if quiet else "wood", ConversationStyle.OPENER)
    button.text = str(action.text)
    button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    button.size_flags_horizontal = SIZE_EXPAND_FILL
    button.size_flags_stretch_ratio = .8 if quiet else 1.0
    button.custom_minimum_size = Vector2(150 if quiet else 200, ConversationStyle.TOUCH_MIN)
    button.set_meta("answer", str(action.answer))
    button.pressed.connect(_on_answer.bind(button))
    buttons.append(button)
    return button

## Shows an invitation of the reserved shape {token, from, label}. `display_name`
## comes from the public roster; `label` is the engine's opener line.
func show_invitation(invitation: Dictionary, display_name: String) -> void:
    if invitation.is_empty():
        hide_card()
        return
    var new_token := str(invitation.get("token", ""))
    if state == "waiting" and new_token == token_value:
        return
    token_value = new_token
    from_id = str(invitation.get("from", ""))
    name_label.text = display_name
    token.monogram = display_name.left(1).to_upper()
    token.queue_redraw()
    opener.text = str(invitation.get("label", ""))
    action_row.show()
    overflow_row.hide()
    lapse.show()
    lapse.set_ratio(1.0)
    for button in buttons:
        button.disabled = false
    state = "waiting"
    visible = true
    armed_at_msec = Time.get_ticks_msec() + ConversationStyle.ARMING_MS
    _relayout()
    if not reduced_motion and is_inside_tree():
        modulate.a = 0.0
        create_tween().tween_property(self, "modulate:a", 1.0, .18)

## Lapse progress (1 = fresh, 0 = lapsed). The contract has no lapse field yet;
## the host supplies it once engineering publishes one. Held shows a static bar.
func set_lapse(ratio: float, held := false) -> void:
    lapse.set_ratio(ratio, held)

## "Name moved on" note for four seconds, then the card dismisses.
func show_lapsed() -> void:
    if state != "waiting":
        return
    state = "note"
    opener.text = (name_label.text + " moved on") if not name_label.text.is_empty() else "They moved on"
    action_row.hide()
    overflow_row.hide()
    lapse.hide()
    _note_since = Time.get_ticks_msec()
    set_process(true)
    _relayout()

func hide_card() -> void:
    if state == "hidden":
        return
    state = "hidden"
    token_value = ""
    set_process(false)
    visible = false
    dismissed.emit()

func layout_in(safe: Rect2, viewport_size: Vector2) -> void:
    _safe = safe
    _viewport = viewport_size
    _relayout()

func _relayout() -> void:
    if _viewport == Vector2.ZERO:
        return
    var right := _safe.end.x - ConversationStyle.DOCK_MARGIN
    var left_limit := maxf(_viewport.x * ConversationStyle.CLAIM_SPLIT, _safe.position.x) + ConversationStyle.DOCK_MARGIN
    var width := minf(ConversationStyle.DOCK_WIDTH, right - left_limit)
    size = Vector2(width, 0)
    var height := get_combined_minimum_size().y
    size = Vector2(width, height)
    position = Vector2(right - width, _safe.end.y - ConversationStyle.DOCK_MARGIN - height)

func _toggle_overflow() -> void:
    if state == "waiting" and Time.get_ticks_msec() >= armed_at_msec:
        overflow_row.visible = not overflow_row.visible
        _relayout()

func _on_answer(button: Button) -> void:
    if state != "waiting" or Time.get_ticks_msec() < armed_at_msec:
        return
    state = "answered"
    for other in buttons:
        other.disabled = true
    answered.emit(token_value, str(button.get_meta("answer")))

func press(answer: String) -> bool:
    for button in buttons:
        if button.get_meta("answer") == answer and button.is_visible_in_tree():
            _on_answer(button)
            return state == "answered"
    return false

func _process(_delta: float) -> void:
    if state == "note" and Time.get_ticks_msec() - _note_since >= ConversationStyle.CLOSE_HOLD_MS:
        hide_card()
