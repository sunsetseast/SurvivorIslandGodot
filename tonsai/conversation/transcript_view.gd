class_name ConversationTranscript
extends Control
## M2 dialogue history. Shows the full `selection.history` (not capped): each
## entry is a small speaker name over the line. The newest partner line is the
## prominent current line (larger). It follows the newest line until the player
## scrolls up; then it stops following and shows a "Latest" pill. A refresh
## never resets the scroll position. Rows are pooled and only grow.

signal following_changed(following: bool)

const FOLLOW_SLACK := 12.0

var scroll := ScrollContainer.new()
var latest_button := Button.new()
var rows: Array[Label] = []
var names: Array[Label] = []
var following := true
var _column := VBoxContainer.new()
var _count := 0
var _programmatic := false
var _signature := ""

func _init() -> void:
    size_flags_vertical = SIZE_EXPAND_FILL
    size_flags_horizontal = SIZE_EXPAND_FILL
    mouse_filter = MOUSE_FILTER_PASS
    clip_contents = true
    scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    scroll.mouse_filter = MOUSE_FILTER_PASS
    ConversationStyle.style_scrollbar(scroll.get_v_scroll_bar())
    add_child(scroll)
    _column.size_flags_horizontal = SIZE_EXPAND_FILL
    _column.add_theme_constant_override("separation", 2)
    scroll.add_child(_column)
    scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
    ConversationStyle.style_button(latest_button, "pill", ConversationStyle.CHIP)
    latest_button.text = "Latest ↓"
    latest_button.custom_minimum_size = Vector2(150, ConversationStyle.TOUCH_MIN)
    latest_button.pressed.connect(jump_to_latest)
    latest_button.hide()
    add_child(latest_button)
    resized.connect(_on_resized)

## `partner` is the view's `with` id (equality only); `resolve` maps an id to a
## public display name. Entries whose speaker is not the partner are "You".
func render(history: Array, partner: String, resolve: Callable = Callable()) -> void:
    var spoken: Array = []
    for row: Variant in history:
        if row is Dictionary and not str(row.get("text", "")).is_empty():
            spoken.append(row)
    var signature := JSON.stringify(spoken)
    if signature == _signature:
        return
    var grew := spoken.size() > _count
    _signature = signature
    while rows.size() < spoken.size():
        var name_label := Label.new()
        ConversationStyle.style_label(name_label, ConversationStyle.NAME, ConversationStyle.NAME_INK)
        name_label.uppercase = true
        _column.add_child(name_label)
        names.append(name_label)
        var label := Label.new()
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.size_flags_horizontal = SIZE_EXPAND_FILL
        ConversationStyle.style_label(label, ConversationStyle.DIALOGUE, IslandTheme.INK)
        _column.add_child(label)
        rows.append(label)
    var last_partner := -1
    for i in spoken.size():
        if str(spoken[i].get("speaker", "")) == partner:
            last_partner = i
    for i in rows.size():
        var label := rows[i]
        var name_label := names[i]
        if i >= spoken.size():
            label.hide()
            name_label.hide()
            label.text = ""
            continue
        var speaker := str(spoken[i].get("speaker", ""))
        var mine := speaker != partner
        var display := "You" if mine else (str(resolve.call(speaker)) if resolve.is_valid() else "")
        name_label.text = display
        # Repeat the name only when the speaker changes.
        name_label.visible = not display.is_empty() and (i == 0 or str(spoken[i - 1].get("speaker", "")) != speaker)
        label.text = str(spoken[i].text)
        var current := i == last_partner and i >= spoken.size() - 2
        label.add_theme_font_size_override("font_size", ConversationStyle.CURRENT if current else ConversationStyle.DIALOGUE)
        label.add_theme_color_override("font_color", ConversationStyle.MINE_INK if mine else IslandTheme.INK)
        label.modulate.a = 1.0 if current or i >= spoken.size() - 1 else .78
        label.show()
    _count = spoken.size()
    if following:
        _scroll_to_end.call_deferred()
    elif grew:
        latest_button.show()
        _place_pill()

func jump_to_latest() -> void:
    _set_following(true)
    _scroll_to_end()

func _scroll_to_end() -> void:
    if not is_inside_tree():
        return
    _programmatic = true
    var bar := scroll.get_v_scroll_bar()
    scroll.scroll_vertical = int(bar.max_value)
    _programmatic = false
    # Wrapped labels can grow a frame later; settle once more.
    if is_inside_tree() and following:
        await get_tree().process_frame
        if is_inside_tree() and following:
            _programmatic = true
            scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
            _programmatic = false

func _on_scrolled(value: float) -> void:
    if _programmatic:
        return
    var bar := scroll.get_v_scroll_bar()
    _set_following(value + bar.page >= bar.max_value - FOLLOW_SLACK)

func _set_following(value: bool) -> void:
    latest_button.visible = not value
    _place_pill()
    if value == following:
        return
    following = value
    following_changed.emit(value)

## The card shrinks when a category or the picker opens: keep the newest line in view.
func _on_resized() -> void:
    _place_pill()
    if following:
        _scroll_to_end.call_deferred()

func _place_pill() -> void:
    var pill := latest_button.get_combined_minimum_size()
    latest_button.size = pill
    latest_button.position = Vector2((size.x - pill.x) * .5, size.y - pill.y - 4)

func last_line() -> String:
    for i in range(rows.size() - 1, -1, -1):
        if rows[i].visible:
            return rows[i].text
    return ""

func visible_texts() -> PackedStringArray:
    var texts := PackedStringArray()
    for label in rows:
        if label.visible:
            texts.append(label.text)
    return texts

func reset() -> void:
    _signature = ""
    _count = 0
    following = true
    latest_button.hide()
