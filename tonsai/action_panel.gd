class_name IslandActionPanel
extends PanelContainer
## Shared compact presentation for contextual actions and temporary menus.
## Commands and item knowledge remain in the existing authorities.
signal dismissed
signal back_requested
var heading: Label
var close_button: Button
var back_button: Button
var scroll: SurvivorMenuScroll
var body: VBoxContainer
var footer: VBoxContainer
var _safe := Rect2()
var _width := 300.0
var _top := 64.0
var _bottom := 74.0
var _measure_pending := false

func _init(title := "") -> void:
    add_theme_stylebox_override("panel",IslandTheme.surface(Color("#291c12ed"),Color("#8d673b"),10))
    var column:=VBoxContainer.new();column.add_theme_constant_override("separation",4);add_child(column)
    var header:=HBoxContainer.new();column.add_child(header)
    back_button=button("Back",func() -> void:back_requested.emit())
    back_button.custom_minimum_size.x=56;back_button.hide();header.add_child(back_button)
    heading=Label.new();heading.text=title;heading.add_theme_font_size_override("font_size",17)
    heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    heading.mouse_filter=Control.MOUSE_FILTER_IGNORE;header.add_child(heading)
    close_button=button("Close",func() -> void:hide();dismissed.emit())
    close_button.custom_minimum_size.x=64;header.add_child(close_button)
    scroll=SurvivorMenuScroll.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_child(scroll)
    body=VBoxContainer.new();body.add_theme_constant_override("separation",4)
    body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(body)
    footer=VBoxContainer.new();footer.add_theme_constant_override("separation",4)
    column.add_child(footer);footer.hide()
    footer.minimum_size_changed.connect(_queue_measure)
    body.minimum_size_changed.connect(_queue_measure)
    scroll.minimum_size_changed.connect(_queue_measure)
    visibility_changed.connect(func() -> void:
        if not visible:scroll.cancel_touch())

static func button(label: String, action: Callable) -> Button:
    var result:=Button.new();result.text=label;result.theme_type_variation="CompactButton"
    result.focus_mode=Control.FOCUS_NONE;result.custom_minimum_size=Vector2(0,44)
    result.add_theme_font_size_override("font_size",16)
    result.add_theme_constant_override("outline_size",1)
    result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    result.pressed.connect(action)
    return result

func clear_body() -> void:
    scroll.cancel_touch()
    for child in body.get_children():body.remove_child(child);child.queue_free()
    clear_footer()

func clear_footer() -> void:
    for child in footer.get_children():footer.remove_child(child);child.queue_free()
    footer.hide()

func layout_in(safe: Rect2, width := 300.0, top := 64.0, bottom := 74.0) -> void:
    _safe=safe;_width=width;_top=top;_bottom=bottom
    _measure()
    _queue_measure()

func _queue_measure() -> void:
    if _measure_pending or not is_inside_tree() or not visible:return
    _measure_pending=true
    call_deferred("_settle_measure")

func _settle_measure() -> void:
    _measure_pending=false
    if visible:_measure()

func _measure() -> void:
    if _safe.size==Vector2.ZERO:return
    var fixed:=footer.get_combined_minimum_size().y+4 if footer.visible else 0.0
    var available:=maxf(24,_safe.size.y-_top-_bottom-64-fixed)
    # Fix width before measuring wrapped text. No mandatory scroll for short lists.
    scroll.custom_minimum_size.x=minf(_width,_safe.size.x)-20
    body.size.x=scroll.custom_minimum_size.x
    scroll.custom_minimum_size.y=minf(maxf(body.get_combined_minimum_size().y,1),available)
    size=Vector2(minf(_width,_safe.size.x),0)
    position=Vector2(_safe.end.x-size.x,_safe.position.y+_top)

static func surface(control: Control, safe: Rect2) -> Rect2:
    var css:=control.get_viewport_rect().size
    if OS.has_feature("web"):
        var window:=JavaScriptBridge.get_interface("window")
        css=Vector2(float(window.innerWidth),float(window.innerHeight))
    control.scale=control.get_viewport_rect().size/css;control.size=css
    return Rect2(safe.position/control.scale,safe.size/control.scale).intersection(Rect2(Vector2.ZERO,css)).grow(-12)
