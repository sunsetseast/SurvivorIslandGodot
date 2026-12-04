class_name ConversationLabPicker
extends Button
## Lab-only selector using ordinary controls: native PopupMenu treats a finger
## swipe as a selection in the pinned Web engine. No simulation state is owned.
signal item_selected(index: int)
var selected := -1
var item_count: int:
    get: return _items.size()
var _items: Array[Dictionary] = []
var _overlay: Control
var _scroll: ScrollContainer
var _rows: Array[Button] = []
var _column: VBoxContainer
var _touch_index := -1
var _touch_delta := Vector2.ZERO
var _dragged := false

func add_item(label: String, id := -1) -> void:
    _items.append({"label":label,"id":_items.size() if id<0 else id,"metadata":null})
    if selected<0: select(0)

func clear() -> void:
    _items.clear()
    selected = -1
    text = ""

func select(index: int) -> void:
    if index<0 or index>=_items.size(): return
    selected = index
    text = _items[index].label

func get_selected_id() -> int: return int(_items[selected].id) if selected>=0 else -1
func set_item_metadata(index: int, value: Variant) -> void: _items[index].metadata = value
func get_item_metadata(index: int) -> Variant: return _items[index].metadata

func show_choices(host: Control, area: Rect2, title: String) -> void:
    close_choices()
    _overlay = Control.new()
    host.add_child(_overlay)
    _overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    var shade := ColorRect.new()
    shade.color = Color("111d24")
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _overlay.add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var column := VBoxContainer.new()
    _column = column
    _overlay.add_child(column)
    column.position = area.position
    column.size = area.size
    column.add_theme_constant_override("separation",8)
    var header := HBoxContainer.new()
    column.add_child(header)
    var label := Label.new()
    label.text = title
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(label)
    var back := Button.new()
    back.text = "Back"
    back.custom_minimum_size = Vector2(72,44)
    back.pressed.connect(close_choices)
    header.add_child(back)
    _scroll = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    column.add_child(_scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation",6)
    _scroll.add_child(list)
    _rows.clear()
    for index in _items.size():
        var row := Button.new()
        row.text = _items[index].label
        row.custom_minimum_size.y = 48
        row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        row.alignment = HORIZONTAL_ALIGNMENT_LEFT
        row.toggle_mode = true
        row.button_pressed = index==selected
        row.pressed.connect(_choose.bind(index))
        list.add_child(row)
        _rows.append(row)
    _show_selected.call_deferred()

func resize_choices(area: Rect2) -> void:
    if not is_instance_valid(_overlay): return
    _column.position = area.position
    _column.size = area.size

func _show_selected() -> void:
    await get_tree().process_frame
    if is_instance_valid(_overlay) and selected>=0: _scroll.ensure_control_visible(_rows[selected])

func _choose(index: int) -> void:
    # Some Web devices expose touch events without advertising a touchscreen to
    # ScrollContainer. A swipe must never turn its release into a row selection.
    if _dragged:
        for i in _rows.size(): _rows[i].set_pressed_no_signal(i==selected)
        return
    select(index)
    close_choices()
    item_selected.emit(index)

func close_choices() -> void:
    if is_instance_valid(_overlay):
        _overlay.get_parent().remove_child(_overlay)
        _overlay.queue_free()
    _overlay = null
    _rows.clear()
    _touch_index = -1
    _dragged = false

func _input(event: InputEvent) -> void:
    if not is_instance_valid(_overlay): return
    if event is InputEventMouseButton and event.pressed and event.device>=0 or event is InputEventKey and event.pressed:
        _dragged = false
    if event is InputEventScreenTouch:
        if event.pressed:
            _touch_index = event.index if _scroll.get_global_rect().has_point(event.position) else -1
            _touch_delta = Vector2.ZERO
            _dragged = false
        elif event.index==_touch_index:
            _touch_index = -1
            # Keep the guard until the next press: emulated mouse release can
            # follow the touch release in the same input batch.
    elif event is InputEventScreenDrag and event.index==_touch_index:
        var scale := _overlay.get_global_transform().get_scale()
        var delta: Vector2 = event.relative/scale
        _touch_delta += delta
        if _touch_delta.length()>=8: _dragged = true
        if _dragged:
            _scroll.get_v_scroll_bar().value -= delta.y
            get_viewport().set_input_as_handled()

func menu_info() -> Dictionary:
    if not is_instance_valid(_overlay): return {}
    var rect := _scroll.get_global_rect()
    var scale := _overlay.get_global_transform().get_scale()
    return {"items":_items.map(func(row: Dictionary) -> String: return row.label),
        "bounds":[rect.position.x/scale.x,rect.position.y/scale.y,rect.size.x/scale.x,rect.size.y/scale.y],
        "scroll":_scroll.scroll_vertical}
