extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,label: String)->void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize()->void:_run.call_deferred()
func _run()->void:
    var script: Script=load("res://application/conversation_m2/play.gd")
    if script==null or not script.can_instantiate():quit(1);return
    var ui: CanvasLayer=script.new()
    root.add_child(ui)
    for size: Vector2i in [Vector2i(956,440),Vector2i(812,375)]:
        root.size=size
        await process_frame
        await process_frame
        ui._layout()
        check(ui.column.get_combined_minimum_size().x<=ui.column.size.x,"header/controls fit "+str(size))
        check(ui.column.get_combined_minimum_size().y<=ui.column.size.y,"dialogue/controls fit "+str(size))
        ui.session.begin();ui.refresh()
        var before:=JSON.stringify(ConversationLab.canonical({"engine":ui.session.lab.sim.snapshot(),"slice":ui.session.slice.to_dict()}),"",true)
        ui._navigate({"kind":"categories"});ui._back()
        var after:=JSON.stringify(ConversationLab.canonical({"engine":ui.session.lab.sim.snapshot(),"slice":ui.session.slice.to_dict()}),"",true)
        check(before==after,"T7 Back changes no tick, RNG, memory or game state")
        ui._show_history()
        check(ui.history.visible and not ui.body.visible,"expandable full history is separate from current dialogue")
        ui._back();ui.session.choose("leave");ui.refresh()
    ui.queue_free()
    await process_frame
    print("conversation_slice_layout_test: %d checks, %d failures"%[checks,failures])
    quit(1 if failures else 0)
