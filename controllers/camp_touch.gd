class_name CampTouch
extends Control

const TouchTrace := preload("res://controllers/touch_trace.gd")

signal world_tapped(position: Vector2)
var _tap_finger := -1
var _tap_time := 0
var _tap_travel := 0.0
var _move_time := 0
var _move_travel := 0.0
var _look_start := Vector2.ZERO
var _look_time := 0
var _look_travel := 0.0

var motor: CampThirdPerson
var move_finger := -1
var look_finger := -1
var stick_center := Vector2.ZERO
var stick_offset := Vector2.ZERO
var radius := 57.0
var safe := Rect2()
var trace := TouchTrace.new()
var _positions: Dictionary[int, Vector2] = {}

func _ready() -> void:
    mouse_filter = MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    get_viewport().size_changed.connect(_resize)
    _resize()

func _resize() -> void:
    cancel()
    var viewport_size := get_viewport_rect().size
    var window_size := Vector2(DisplayServer.window_get_size()).max(Vector2.ONE)
    var area := Rect2(DisplayServer.get_display_safe_area())
    # Some Web backends return an empty area until the page is visible.
    if area.size.x <= 0 or area.size.y <= 0:
        area = Rect2(Vector2.ZERO, window_size)
    var scale := viewport_size / window_size
    safe = Rect2(area.position * scale, area.size * scale).intersection(Rect2(Vector2.ZERO, viewport_size))
    if safe.size.x < viewport_size.x * .6 or safe.size.y < viewport_size.y * .6:
        safe = Rect2(Vector2.ZERO, viewport_size)
    radius = clampf(viewport_size.y * .094, 38.0, 64.0)
    stick_center = home()
    queue_redraw()

func home() -> Vector2:
    return Vector2(safe.position.x + radius + radius * .55, safe.end.y - radius - radius * .49)

func _notification(what: int) -> void:
    if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
        cancel()

func _input(event: InputEvent) -> void:
    if not is_instance_valid(motor):
        return
    if event is InputEventScreenTouch:
        # Preserve the complete 32-bit identifier domain. -1 is reserved for no owner.
        var id: int = event.index & 0xffffffff
        if event.pressed and not event.canceled:
            if _positions.has(id):
                trace.touch("duplicate_press", id, event.position, _owner(id))
                get_viewport().set_input_as_handled()
                return
            _positions[id] = event.position
            trace.touch("press", id, event.position, "")
            return
        trace.touch("cancel" if event.canceled else "release", id, event.position, _owner(id))
        _positions.erase(id)
        if id == _tap_finger:
            _tap_finger = -1
            if not event.canceled and _tap_travel < 8 and Time.get_ticks_msec()-_tap_time < 350 and move_finger < 0 and look_finger < 0:
                world_tapped.emit(event.position)
            get_viewport().set_input_as_handled()
        if id == move_finger:
            move_finger = -1
            stick_offset = Vector2.ZERO
            stick_center = home()
            motor.touch_direction = Vector2.ZERO
            if not event.canceled and _move_travel<8 and Time.get_ticks_msec()-_move_time<350 and look_finger<0:
                world_tapped.emit(event.position)
            queue_redraw()
            get_viewport().set_input_as_handled()
        elif id == look_finger:
            if not event.canceled and _look_travel < 8 and Time.get_ticks_msec()-_look_time < 350 and move_finger < 0:
                world_tapped.emit(event.position)
            look_finger = -1
            if event.canceled:
                motor.cancel_look()
            get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        var id: int = event.index & 0xffffffff
        if not _positions.has(id):
            trace.drag(event, id, "", Vector2.ZERO, false)
            return
        # Godot Web can compute relative deltas using another changed touch's
        # array slot. Both owners use positions in this viewport's coordinates.
        var displacement: Vector2 = event.position - _positions[id]
        _positions[id] = event.position
        trace.drag(event, id, _owner(id), displacement, true)
        if id == _tap_finger: _tap_travel += displacement.length()
        if motor.locked:
            return
        if id == move_finger:
            _move_travel += displacement.length()
            stick_offset = (event.position - stick_center).limit_length(radius)
            var power := clampf((stick_offset.length() / radius - .13) / .87, 0.0, 1.0)
            motor.touch_direction = stick_offset.normalized() * power
            queue_redraw()
            get_viewport().set_input_as_handled()
        elif id == look_finger:
            _look_travel += displacement.length()
            motor.orbit(displacement, true)
            get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
    if not is_instance_valid(motor) or motor.locked:
        return
    # The GUI gets first refusal on new fingers. Ownership then survives
    # crossing the split or moving over a button until that finger releases.
    if event is InputEventScreenTouch and event.pressed and not event.canceled:
        var id: int = event.index & 0xffffffff
        if event.position.x < size.x * .47 and event.position.y > size.y * .39 and move_finger < 0:
            move_finger = id
            _move_time=Time.get_ticks_msec();_move_travel=0
            stick_center = event.position
            trace.touch("claim", id, event.position, "move")
            queue_redraw()
            get_viewport().set_input_as_handled()
        elif event.position.x >= size.x * .47 and look_finger < 0:
            look_finger = id
            _look_start = event.position
            _look_time = Time.get_ticks_msec()
            _look_travel = 0
            trace.touch("claim", id, event.position, "look")
            get_viewport().set_input_as_handled()
        elif event.position.x < size.x * .47 and event.position.y <= size.y * .39 and _tap_finger < 0:
            _tap_finger=id
            _tap_time=Time.get_ticks_msec()
            _tap_travel=0
            get_viewport().set_input_as_handled()

func cancel() -> void:
    trace.touch("clear", -1, Vector2.ZERO, "")
    _positions.clear()
    _tap_finger = -1
    move_finger = -1
    look_finger = -1
    stick_offset = Vector2.ZERO
    stick_center = home()
    if is_instance_valid(motor):
        motor.clear_controls()
    queue_redraw()

func _owner(id: int) -> String:
    if id == move_finger:
        return "move"
    if id == look_finger:
        return "look"
    return ""

func _draw() -> void:
    if is_instance_valid(motor) and motor.locked:
        return
    draw_circle(stick_center, radius, Color("#0b202466"))
    draw_arc(stick_center, radius, 0.0, TAU, 48, Color("#e7f2da92"), 1.3, true)
    draw_circle(stick_center + stick_offset, radius * .36, Color("#edf5dcac"))
