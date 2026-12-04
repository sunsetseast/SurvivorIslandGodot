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
        check(ui.history.visible and not ui.body.visible and ui.history_button.text=="Back","expandable full history has a clear reachable Back control")
        ui._back();ui.session.choose("leave");ui.refresh()
    ui._start("B1");ui.session.answer_invitation("accept");ui.session.choose("answer_trust",ui.session.lab.roles.third);ui.refresh()
    check(ui._controls(ui.root).has("change_person"),"T8 bound subject can deliberately change through an offered question")
    check(ui.session.slice.state.live.history.slice(-1).all(func(h:Dictionary)->bool:return h.npc and ui.current.text.contains(h.text)) and ui.current.text.contains("?"),"M2 prominent dialogue shows the single NPC reaction with its follow-up question")
    ui.busy=true;ui.refresh()
    check(ui.scene_picker.disabled and ui.person_picker.disabled,"M2 scene/partner cannot reset while scheduler is advancing")
    ui.queue_free()
    await process_frame
    print("conversation_slice_layout_test: %d checks, %d failures"%[checks,failures])
    quit(1 if failures else 0)
