extends SceneTree
## Actual mounted export, with no loose source/assets to conceal dependencies.
func _initialize()->void:
    var args:=OS.get_cmdline_user_args()
    var expected:=args[args.find("--sha")+1]
    var session=load("res://simulation/conversation_slice_session.gd").new()
    session.start("A")
    var opened: Dictionary=session.begin()
    var saved=load("res://simulation/conversation_slice_save.gd")
    var decoded: Dictionary=saved.decode(saved.encode(session))
    var catalog=load("res://application/selection/catalog.gd").new()
    var report: Dictionary={"source":ProjectSettings.get_setting("marooning_build/implementation_sha",""),"m2_flag":ProjectSettings.get_setting("survivor_phase5e_lab/conversation_slice",false),"normal_v9_flag":ProjectSettings.get_setting("survivor_phase5e/v9_test_pathway",false),"private_catalog_absent":not catalog.available,"real_engine_opens":opened.ok,"real_save_codec":decoded.ok,"synthetic_cast":session.catalog.all().size(),"slice_ruleset":session.slice.state.ruleset,"underlying_snapshot_ruleset":session.lab.sim.ruleset_version}
    report["passed"]=report.source==expected and report.m2_flag and not report.normal_v9_flag and report.private_catalog_absent and report.real_engine_opens and report.real_save_codec and report.synthetic_cast==18 and report.slice_ruleset==10 and report.underlying_snapshot_ruleset==9
    if decoded.ok:decoded.session.close()
    session.close()
    if args.has("--out"):FileAccess.open(args[args.find("--out")+1],FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("M2_PACK_VALIDATION ",JSON.stringify(report))
    quit(0 if report.passed else 1)
