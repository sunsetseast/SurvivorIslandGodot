class_name ConversationPanel
extends PanelContainer
## M2 Play Mode conversation sheet (docs/phase5e/UI_UX.md §7). A light-wood
## sheet on the right of the screen, below the top HUD row and right of the
## move-stick claim split: header (who you are talking to, History, pace, ×),
## the conversation on parchment with the newest partner line large, then the
## replies (ConversationChoiceList). History expands into a wider reading mode.
## It renders ConversationSelectionAdapter.from_view(camp.conversation_view())
## and emits requests; it never submits commands, pauses the world or locks
## movement (OD8). Every close goes through finish().

signal act_requested(intent: String, ref: String)
signal request_chosen(exchange: String, answer: String)
signal end_requested
signal clock_mode_requested(mode: String)
signal dismissed(status: String)

const BANNERS := {
    "wrapped": "%s wrapped up", "left": "%s walked away",
    "interrupted": "Conversation ended", "ended": "Conversation ended",
}
const MODE_WORDS := {"open": "Open", "aside": "Aside"}
## Fraction of conversation reach at which the "Stay close" cue appears.
const STAY_CLOSE_AT := 0.8
const PACE_WORDS := {"relaxed": "Relaxed", "live": "Live", "held": "Held"}

## hidden, active, collapsed or closing.
var state := "hidden"
var partner := ""
var partner_name := ""
var close_status := ""
var reduced_motion := false
var invited := false
var agreed_category := ""
var armed_at_msec := 0
var name_resolver: Callable
## True while the history is open in the wider reading mode.
var expanded := false

var speaker_button := Button.new()
var speaker_label := Label.new()
var mode_chip := ConversationChip.new()
var context_chip := ConversationChip.new()
var history_button := Button.new()
var pace_button := Button.new()
var pace_glyph := ConversationGlyph.new("relaxed", 22)
var end_button := Button.new()
var body := VBoxContainer.new()
var inset := PanelContainer.new()
var transcript := ConversationTranscript.new()
var choices := ConversationChoiceList.new()
var closing_box := VBoxContainer.new()
var banner := ConversationChip.new()
var close_button := Button.new()
var collapsed_strip := HBoxContainer.new()
var strip_line := Label.new()
var reply_button := Button.new()
var distance := -1.0
var selection: Dictionary = {}
var _last_view: Dictionary = {}
var _step := -1
var _exchange := ""
var _signature := ""
var _closing_since := 0
var _safe := Rect2()
var _viewport := Vector2.ZERO
var _tween: Tween

func _init() -> void:
    add_theme_stylebox_override("panel", ConversationStyle.sheet())
    mouse_filter = MOUSE_FILTER_STOP
    visible = false
    set_process(false)
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", ConversationStyle.GAP)
    root.mouse_filter = MOUSE_FILTER_IGNORE
    add_child(root)

    var header := HBoxContainer.new()
    header.custom_minimum_size.y = ConversationStyle.HEADER
    header.add_theme_constant_override("separation", ConversationStyle.GAP)
    header.mouse_filter = MOUSE_FILTER_IGNORE
    root.add_child(header)
    # Speaker plate: tap to tuck the sheet away (walk off and keep the thread).
    ConversationStyle.style_button(speaker_button, "chip", ConversationStyle.SPEAKER)
    for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
        speaker_button.add_theme_stylebox_override(s, StyleBoxEmpty.new())
    speaker_button.custom_minimum_size = Vector2(160, ConversationStyle.TOUCH_MIN)
    speaker_button.size_flags_horizontal = SIZE_EXPAND_FILL
    speaker_button.clip_contents = true
    speaker_button.pressed.connect(_toggle_collapse)
    header.add_child(speaker_button)
    var plate := VBoxContainer.new()
    plate.mouse_filter = MOUSE_FILTER_IGNORE
    plate.add_theme_constant_override("separation", 0)
    plate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    plate.alignment = BoxContainer.ALIGNMENT_CENTER
    speaker_button.add_child(plate)
    speaker_label.add_theme_font_override("font", ConversationStyle.speaker_font())
    speaker_label.add_theme_font_size_override("font_size", ConversationStyle.SPEAKER)
    speaker_label.add_theme_color_override("font_color", Color.WHITE)
    speaker_label.add_theme_constant_override("outline_size", 3)
    speaker_label.add_theme_color_override("font_outline_color", Color.BLACK)
    speaker_label.mouse_filter = MOUSE_FILTER_IGNORE
    speaker_label.clip_text = true
    speaker_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    # Row one: name and (only for an aside) the privacy chip; row two: one context cue.
    var name_row := HBoxContainer.new()
    name_row.mouse_filter = MOUSE_FILTER_IGNORE
    name_row.add_theme_constant_override("separation", 8)
    plate.add_child(name_row)
    speaker_label.size_flags_horizontal = SIZE_EXPAND_FILL
    name_row.add_child(speaker_label)
    var cues := HBoxContainer.new()
    cues.mouse_filter = MOUSE_FILTER_IGNORE
    cues.clip_contents = true
    plate.add_child(cues)
    for chip: ConversationChip in [mode_chip, context_chip]:
        chip.custom_minimum_size.y = 34
        chip.word.add_theme_font_size_override("font_size", 18)
        var tight := ConversationStyle.chip()
        tight.content_margin_left = 8
        tight.content_margin_right = 10
        tight.content_margin_top = 2
        tight.content_margin_bottom = 2
        chip.add_theme_stylebox_override("panel", tight)
    name_row.add_child(mode_chip)
    cues.add_child(context_chip)
    ConversationStyle.style_button(history_button, "quiet", ConversationStyle.CHIP)
    history_button.text = "History"
    history_button.custom_minimum_size = Vector2(100, ConversationStyle.TOUCH_MIN)
    history_button.pressed.connect(func() -> void: if _armed(): set_expanded(not expanded))
    header.add_child(history_button)
    ConversationStyle.style_button(pace_button, "quiet", ConversationStyle.CHIP)
    pace_button.custom_minimum_size = Vector2(124, ConversationStyle.TOUCH_MIN)
    pace_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    for state_name: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
        var pace_box := pace_button.get_theme_stylebox(state_name).duplicate() as StyleBoxFlat
        pace_box.content_margin_left = 42
        pace_box.content_margin_right = 10
        pace_button.add_theme_stylebox_override(state_name, pace_box)
    pace_button.pressed.connect(_on_pace)
    pace_glyph.position = Vector2(12, 33)
    pace_button.add_child(pace_glyph)
    header.add_child(pace_button)
    ConversationStyle.style_button(end_button, "wood", ConversationStyle.SPEAKER)
    for state_name: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
        var end_box := end_button.get_theme_stylebox(state_name) as StyleBoxFlat
        end_box.border_width_left = 1
        end_box.content_margin_left = 6
        end_box.content_margin_right = 6
    end_button.text = "×"
    end_button.tooltip_text = "End conversation"
    end_button.custom_minimum_size = Vector2(ConversationStyle.TOUCH_MIN, ConversationStyle.TOUCH_MIN)
    end_button.pressed.connect(_on_end)
    header.add_child(end_button)

    body.add_theme_constant_override("separation", ConversationStyle.GAP)
    body.mouse_filter = MOUSE_FILTER_IGNORE
    body.size_flags_vertical = SIZE_EXPAND_FILL
    root.add_child(body)
    inset.add_theme_stylebox_override("panel", ConversationStyle.inset())
    inset.custom_minimum_size.y = ConversationStyle.HISTORY_COMPACT
    inset.mouse_filter = MOUSE_FILTER_PASS
    inset.add_child(transcript)
    body.add_child(inset)
    choices.chosen.connect(_on_chosen)
    choices.request_chosen.connect(_on_request_chosen)
    choices.pace_chosen.connect(_on_pace_chosen)
    choices.depth_changed.connect(func(_d: int) -> void: _fit_history())
    body.add_child(choices)

    closing_box.size_flags_vertical = SIZE_EXPAND_FILL
    closing_box.add_theme_constant_override("separation", ConversationStyle.GAP)
    closing_box.alignment = BoxContainer.ALIGNMENT_END
    closing_box.mouse_filter = MOUSE_FILTER_IGNORE
    closing_box.hide()
    closing_box.add_child(banner)
    ConversationStyle.style_button(close_button, "wood", ConversationStyle.CHOICE)
    close_button.text = "Close"
    close_button.pressed.connect(_on_close)
    closing_box.add_child(close_button)
    body.add_child(closing_box)

    collapsed_strip.custom_minimum_size.y = ConversationStyle.TOUCH_MIN
    collapsed_strip.add_theme_constant_override("separation", ConversationStyle.GAP)
    collapsed_strip.mouse_filter = MOUSE_FILTER_IGNORE
    collapsed_strip.hide()
    ConversationStyle.style_label(strip_line, ConversationStyle.CHOICE, Color.WHITE, 2)
    strip_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    strip_line.size_flags_horizontal = SIZE_EXPAND_FILL
    strip_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    strip_line.clip_text = true
    collapsed_strip.add_child(strip_line)
    ConversationStyle.style_button(reply_button, "wood", ConversationStyle.CHOICE)
    reply_button.text = "Reply"
    reply_button.custom_minimum_size = Vector2(120, ConversationStyle.TOUCH_MIN)
    reply_button.pressed.connect(_toggle_collapse)
    collapsed_strip.add_child(reply_button)
    root.add_child(collapsed_strip)
    set_clock_mode(ConversationTuning.DEFAULT_CLOCK_MODE)

func _draw() -> void:
    ConversationStyle.draw_frame(self, Rect2(Vector2.ZERO, size))

## Renders one conversation_view() result through the selection adapter.
func render(view: Dictionary) -> void:
    if bool(view.get("active", false)):
        var with_id := str(view.get("with", ""))
        if state in ["hidden", "closing"] or with_id != partner:
            _open(with_id)
        _update(view)
    elif view.get("closed", {}) is Dictionary and not (view.get("closed", {}) as Dictionary).is_empty():
        finish(str(view.closed.get("status", "ended")))
    elif state in ["active", "collapsed"]:
        finish("interrupted")

func is_open() -> bool:
    return state != "hidden"

func set_offered_modes(modes: Array) -> void:
    choices.offered_modes = modes.duplicate()

func set_clock_mode(mode: String) -> void:
    choices.clock_mode = mode
    pace_glyph.set_kind(mode)
    pace_button.text = str(PACE_WORDS.get(mode, mode.capitalize()))

## Wider reading mode: the history fills the sheet and the replies step aside.
func set_expanded(value: bool) -> void:
    expanded = value and state == "active"
    history_button.text = "Replies" if expanded else "History"
    choices.visible = not expanded and state == "active"
    _fit_history()
    _relayout()

func finish(status: String) -> void:
    if state in ["hidden", "closing"]:
        return
    close_status = status
    if status == "ended":
        dismiss()
        return
    _set_collapsed(false)
    set_expanded(false)
    state = "closing"
    _closing_since = Time.get_ticks_msec()
    var template := str(BANNERS.get(status, BANNERS.interrupted))
    banner.set_cue("open", template % partner_name if "%s" in template and not partner_name.is_empty() else str(BANNERS.interrupted), true)
    choices.hide()
    closing_box.show()
    history_button.hide()
    pace_button.hide()
    set_process(true)

func dismiss() -> void:
    if state == "hidden":
        return
    state = "hidden"
    expanded = false
    set_process(false)
    var status := close_status if not close_status.is_empty() else "ended"
    if _tween != null:
        _tween.kill()
    if reduced_motion or not is_inside_tree():
        visible = false
    else:
        _tween = create_tween()
        _tween.tween_property(self, "modulate:a", 0.0, .12)
        _tween.tween_callback(hide)
    partner = ""
    invited = false
    agreed_category = ""
    dismissed.emit(status)

## Right-side sheet in `safe` (already inset by the host): below the top HUD row,
## left edge never across the stick claim split.
func layout_in(safe: Rect2, viewport_size: Vector2) -> void:
    _safe = safe
    _viewport = viewport_size
    _relayout()

func _relayout() -> void:
    if _viewport == Vector2.ZERO:
        return
    var right := _safe.end.x
    var left_limit := maxf(_viewport.x * ConversationStyle.CLAIM_SPLIT, _safe.position.x)
    var room := right - left_limit
    var width := minf(clampf(_viewport.x * ConversationStyle.SHEET_SHARE, ConversationStyle.SHEET_MIN, ConversationStyle.DOCK_WIDTH), room)
    if expanded:
        width = minf(ConversationStyle.READING_MAX, room - ConversationStyle.GAP)
    var top := _safe.position.y + ConversationStyle.SHEET_TOP
    var height := _safe.end.y - top
    if state == "collapsed":
        height = get_combined_minimum_size().y
    size = Vector2(width, height)
    position = Vector2(right - width, _safe.end.y - height)
    queue_redraw()

func arm(now := Time.get_ticks_msec()) -> void:
    armed_at_msec = now + ConversationStyle.ARMING_MS
    choices.armed_at_msec = armed_at_msec

func _armed() -> bool:
    return Time.get_ticks_msec() >= armed_at_msec

func _open(with_id: String) -> void:
    partner = with_id
    partner_name = str(name_resolver.call(with_id)) if name_resolver.is_valid() else ""
    close_status = ""
    agreed_category = ""
    _step = -1
    _exchange = ""
    _signature = ""
    distance = -1.0
    state = "active"
    expanded = false
    speaker_label.text = partner_name
    closing_box.hide()
    history_button.show()
    pace_button.show()
    transcript.reset()
    choices.show()
    choices.reset()
    _set_collapsed(false)
    set_expanded(false)
    if _tween != null:
        _tween.kill()
    visible = true
    arm()
    if reduced_motion or not is_inside_tree():
        modulate.a = 1.0
    else:
        modulate.a = 0.0
        _tween = create_tween()
        _tween.tween_property(self, "modulate:a", 1.0, ConversationStyle.FADE_SECONDS)

func set_distance(value: float) -> void:
    distance = value
    if state in ["active", "collapsed"]:
        _update_context(_last_view)

func _update(view: Dictionary) -> void:
    _last_view = view
    selection = ConversationSelectionAdapter.from_view(view)
    var exchange := str(view.get("exchange", ""))
    var step := int(view.get("step", 0))
    var new_beat := exchange != _exchange or step != _step
    # The HUD polls every 0.35 s: rebuild only when this beat's content changed,
    # so an open category, picker page or pace list is not reset.
    var signature := JSON.stringify([selection, view.get("privacy", "open"), view.get("request", {})])
    var before := transcript.last_line()
    if new_beat or signature != _signature:
        transcript.render(selection.get("history", []), partner, name_resolver)
        choices.set_request(view.get("request", {}))
        choices.render(selection, new_beat)
    _exchange = exchange
    _step = step
    _signature = signature
    # Only an aside is worth a chip; an open conversation is the default.
    var privacy := str(view.get("privacy", "open"))
    mode_chip.set_cue(privacy, str(MODE_WORDS.get(privacy, "")) if privacy != "open" else "")
    _update_context(view)
    strip_line.text = transcript.last_line()
    if state == "collapsed" and transcript.last_line() != before:
        _set_collapsed(false)

## One context cue: the most urgent wins. No numbers, no hidden state.
func _update_context(view: Dictionary) -> void:
    if distance >= STAY_CLOSE_AT:
        context_chip.set_cue("winding", "Stay close")
    elif not agreed_category.is_empty():
        context_chip.set_cue("check", "Agreed: " + agreed_category)
    elif int(view.get("beats_left", ConversationTuning.MAX_PLAYER_BEATS)) <= 1:
        context_chip.set_cue("winding", "Wrapping up")
    elif bool(view.get("nearby", false)):
        context_chip.set_cue("nearby", "In view")
    elif ConversationStyle.FAMILIARITY.has(str(view.get("familiarity", ""))):
        context_chip.set_cue("open", str(ConversationStyle.FAMILIARITY[str(view.familiarity)]))
    else:
        context_chip.set_cue("", "")

func _fit_history() -> void:
    if expanded or state == "closing":
        inset.size_flags_vertical = SIZE_EXPAND_FILL
        inset.custom_minimum_size.y = ConversationStyle.HISTORY_DEEP
    else:
        inset.size_flags_vertical = SIZE_FILL
        inset.custom_minimum_size.y = ConversationStyle.HISTORY_COMPACT if choices.depth() == 0 else ConversationStyle.HISTORY_DEEP

func _set_collapsed(value: bool) -> void:
    if value:
        state = "collapsed"
        expanded = false
    elif state == "collapsed":
        state = "active"
    body.visible = not value
    collapsed_strip.visible = value
    history_button.visible = not value and state != "closing"
    strip_line.text = transcript.last_line()
    _relayout()

func _toggle_collapse() -> void:
    if not _armed() or state not in ["active", "collapsed"]:
        return
    _set_collapsed(state == "active")
    if state == "active":
        set_expanded(false)

func _on_end() -> void:
    # End is never disabled. While closing it simply dismisses.
    if state == "closing":
        dismiss()
    elif state != "hidden" and _armed():
        end_requested.emit()

func _on_close() -> void:
    if state == "closing":
        dismiss()

func _on_pace() -> void:
    if _armed() and state == "active":
        set_expanded(false)
        choices.show_pace()

func _on_pace_chosen(mode: String) -> void:
    clock_mode_requested.emit(mode)

func _on_chosen(intent: String, ref: String) -> void:
    act_requested.emit(intent, ref)

func _on_request_chosen(answer: String) -> void:
    request_chosen.emit(_exchange, answer)

func set_agreed(category: String) -> void:
    agreed_category = category
    if state in ["active", "collapsed"]:
        _update_context(_last_view)

func _process(_delta: float) -> void:
    if state == "closing" and Time.get_ticks_msec() - _closing_since >= ConversationStyle.CLOSE_HOLD_MS:
        dismiss()
