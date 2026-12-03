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
    var ui: CanvasLayer = load("res://application/lab/conversation_lab_view.gd").new()
    root.add_child(ui)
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
    ui.lab.close()
    ui.queue_free()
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
