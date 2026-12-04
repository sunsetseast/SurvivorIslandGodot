extends SceneTree
## Frame-driven layout and tick-yield parity. Desktop Web/device checks remain
## separate; headless geometry does not claim physical iPhone acceptance.
var failures := 0
var checks := 0
func _initialize() -> void: _run.call_deferred()
func check(ok: bool,label: String) -> void:
    checks += 1
    if not ok: failures += 1; printerr("FAIL: ",label)
func _run() -> void:
    var previous_emulation := Input.emulate_mouse_from_touch
    var script: Script = load("res://application/lab/conversation_lab_view.gd")
    if script==null or not script.can_instantiate():
        printerr("FAIL: laboratory view did not compile")
        quit(1)
        return
    var ui: CanvasLayer = script.new()
    root.add_child(ui)
    check(Input.emulate_mouse_from_touch,"lab enables touch selection for native popup menus")
    for dimensions: Vector2i in [Vector2i(956,440),Vector2i(812,375),Vector2i(667,320)]:
        root.size = dimensions
        ui._picker.select(11)
        ui.reset()
        await process_frame
        await process_frame
        ui._layout()
        check(ui._column.get_combined_minimum_size().y<=ui._column.size.y,"long text fits vertical layout at "+str(dimensions))
        check(ui._column.get_combined_minimum_size().x<=ui._column.size.x,"controls fit horizontal layout at "+str(dimensions))
        ui._analysis.button_pressed = true
        await process_frame
        check(ui._inspector.visible and not ui._action_scroll.visible,"analysis is an optional separate view")
        ui._analysis.button_pressed = false
        ui._open_picker(ui._picker)
        await process_frame
        await process_frame
        var menu: Dictionary = ui._picker.menu_info()
        check(menu.items.size()==16 and menu.bounds[1]+menu.bounds[3]<=dimensions.y-8 and ui._picker._rows.all(func(b: Button) -> bool: return b.size.y>=48),"all scenario choices have full-size targets in a bounded scroll list at "+str(dimensions))
        ui._picker.close_choices()
    ui._open_picker(ui._picker)
    await process_frame
    await process_frame
    ui._picker._scroll.scroll_vertical = 0
    var touch := InputEventScreenTouch.new()
    touch.pressed = true
    touch.position = ui._picker._scroll.get_global_rect().get_center()
    ui._picker._input(touch)
    var menu_drag := InputEventScreenDrag.new()
    menu_drag.relative = Vector2(0,-60)
    ui._picker._input(menu_drag)
    check(ui._picker._scroll.scroll_vertical==60,"selector explicitly scrolls real touch events even without native touchscreen detection")
    ui._picker._rows[15].pressed.emit()
    check(ui.lab.scenario.id=="L12" and not ui._picker.menu_info().is_empty(),"swipe release cannot select a different scenario")
    touch.pressed = false
    ui._picker._input(touch)
    touch.pressed = true
    ui._picker._input(touch)
    ui._picker._rows[15].pressed.emit()
    check(ui.lab.scenario.id=="L16" and ui._picker.menu_info().is_empty(),"scenario choice resets the real laboratory and closes its menu")
    ui._picker.select(11)
    ui.reset()
    ui._do({"op":"begin","with":"partner"})
    await process_frame
    await process_frame
    var bar: VScrollBar = ui._transcript.get_v_scroll_bar()
    bar.value = (bar.max_value-bar.page)*.3
    var previous := bar.value
    ui._do({"op":"act","intent":"check_in"})
    await process_frame
    await process_frame
    await process_frame
    check(previous>0 and absf(bar.value-previous)<1,"refresh preserves position while reviewing long transcript")
    var drag := InputEventScreenDrag.new()
    drag.relative = Vector2(0,-25)
    var before_drag := bar.value
    ui._transcript_input(drag)
    check(absf(bar.value-before_drag-25)<1,"touch drag scrolls the transcript")
    var action_touch := InputEventScreenTouch.new()
    action_touch.pressed = true
    action_touch.position = ui._action_scroll.get_global_rect().get_center()
    ui._input(action_touch)
    var action_drag := InputEventScreenDrag.new()
    action_drag.relative = Vector2(0,-40)
    var action_before: float = ui._action_scroll.get_v_scroll_bar().value
    var trace_before: int = ui.lab.trace.size()
    ui._input(action_drag)
    ui._actions.get_child(0).pressed.emit()
    check(ui._action_scroll.get_v_scroll_bar().value>action_before and ui.lab.trace.size()==trace_before,"response list touch drag scrolls without submitting an accidental command")
    action_touch.pressed = false
    ui._input(action_touch)
    action_touch.pressed = true
    ui._input(action_touch)
    ui._playing = true
    ui.refresh()
    check(ui._manual_buttons.all(func(b: Button) -> bool: return b.disabled),"manual conversation controls cannot contaminate automated replay")
    ui._picker.select(1)
    ui.reset()
    for step: Dictionary in ui.lab.scenario.steps:
        if step.op=="answer_request": break
        ui._do(step)
    check(ui._actions.get_child(0).text=="Request: agree" and ui._actions.get_child(1).text=="Request: decline" and ui._actions.get_child(2).text=="Request: defer","actual pending request answers precede optional topic changes")
    ui.lab.close()
    ui.queue_free()
    await process_frame
    check(Input.emulate_mouse_from_touch==previous_emulation,"lab restores normal gameplay touch policy when closed")
    for step: Dictionary in [{"op":"advance","ticks":80},{"op":"wait_invitation","max_ticks":32},{"op":"advance","ticks":80,"proxy":true}]:
        var definition := ConversationLabScenarios.find("L3")
        if step.get("proxy",false): definition.setup.append_array([{"op":"scheduling","mode":"abstract"},{"op":"player_proxy","enabled":true,"seed":9042}])
        var sync := ConversationLab.new()
        sync.start(definition)
        sync.apply(step)
        var yielding := ConversationLab.new()
        yielding.start(definition)
        await yielding.apply_timed(step,self)
        check(sync.report().hash==yielding.report().hash,"frame yields preserve exact report for "+step.op)
        sync.close()
        yielding.close()
    print("conversation_lab_layout_test: %d checks, %d failures" % [checks,failures])
    quit(1 if failures else 0)
