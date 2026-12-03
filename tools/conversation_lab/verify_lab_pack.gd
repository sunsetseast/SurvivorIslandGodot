extends SceneTree
## Run from an empty directory with --main-pack <actual-export.pck>.
## This is validation, never a substitute for exported browser interaction.
func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var expected := args[args.find("--sha")+1] if args.has("--sha") else ""
    var scenarios = load("res://simulation/conversation_lab_scenarios.gd")
    var baseline = load("res://simulation/conversation_lab_baseline.gd")
    var laboratory = load("res://simulation/conversation_lab.gd")
    var catalog = load("res://application/selection/catalog.gd").new()
    var report: Dictionary = scenarios.run(scenarios.find("L3"))
    var reference: Dictionary = baseline.load_report("L3")
    var result := {"source":ProjectSettings.get_setting("marooning_build/implementation_sha",""),
        "lab_flag":ProjectSettings.get_setting("survivor_phase5e_lab/conversation_lab",false),
        "normal_v9_flag":ProjectSettings.get_setting("survivor_phase5e/v9_test_pathway",false),
        "scenario_count":scenarios.ids().size(),"baseline_packaged":not reference.is_empty(),
        "baseline_replay_equal":report.hash==reference.get("hash",""),"private_catalog_absent":not catalog.available,
        "accepted_real_beats":report.metrics.player_beats,"gate_requires_query":not laboratory.enabled(true,true,"")}
    result["passed"] = result.source==expected and result.lab_flag and not result.normal_v9_flag and result.scenario_count==16 and result.baseline_packaged and result.baseline_replay_equal and result.private_catalog_absent and result.accepted_real_beats>0 and result.gate_requires_query
    if args.has("--report"): FileAccess.open(args[args.find("--report")+1],FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
    print("LAB_PACK_VALIDATION ",JSON.stringify(result))
    quit(0 if result.passed else 1)
