extends SceneTree
## Headless Conversation Laboratory runner (Phase 5E.1 M1).
##   godot --headless --path <stage> --script res://conversation_lab_run.gd -- \
##       [--scenario <id>|all] [--json <file with scenario(s)>] [--out <report.json>] [--verify]
## --verify runs each scenario twice and fails unless both report hashes match.
## Exit 1 on a setup error or a replay mismatch.

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var wanted := "all"
    var out := ""
    var verify := false
    var compare_path := ""
    var directory := ""
    var quiet := false
    var scenarios: Array = []
    var i := 0
    while i < args.size():
        match args[i]:
            "--scenario": i += 1; wanted = args[i]
            "--out": i += 1; out = args[i]
            "--json": i += 1; scenarios.append_array(ConversationLabScenarios.from_json(FileAccess.get_file_as_string(args[i])))
            "--verify": verify = true
            "--quiet": quiet = true
            "--out-dir": i += 1; directory = args[i]
            "--compare": i += 1; compare_path = args[i]
        i += 1
    if scenarios.is_empty():
        scenarios = ConversationLabScenarios.all() if wanted == "all" else [ConversationLabScenarios.find(wanted)]
    var reports: Array = []
    var failed := false
    for scenario: Dictionary in scenarios:
        if scenario.is_empty():
            printerr("FAIL: unknown scenario ", wanted)
            failed = true
            continue
        var report := ConversationLabScenarios.run(scenario)
        if not str(report.error).is_empty():
            printerr("FAIL: ", scenario.id, " setup error: ", report.error)
            failed = true
        if verify and ConversationLabScenarios.run(scenario).hash != report.hash:
            printerr("FAIL: ", scenario.id, " replay differs")
            failed = true
        print("%s%s  hash=%s" % [scenario.id, " [placeholder]" if report.placeholder else "", str(report.hash).left(12)])
        print("  metrics ", JSON.stringify(report.metrics, "", true))
        if not directory.is_empty():
            DirAccess.make_dir_recursive_absolute(directory)
            var checkpoint := FileAccess.open(directory.path_join(str(scenario.id)+".json"),FileAccess.WRITE)
            checkpoint.store_string(JSON.stringify(report,"  ",true))
        for line: Dictionary in ([] if quiet else report.transcript):
            print("  [%d] %s (%s/%s): %s" % [line.step, line.role, line.intent, line.response, line.text])
        reports.append(report)
    if not out.is_empty():
        var file := FileAccess.open(out, FileAccess.WRITE)
        file.store_string(JSON.stringify({"format":ConversationLab.FORMAT, "reports":reports}, "  ", true))
        file.close()
    if not compare_path.is_empty():
        var baseline = JSON.parse_string(FileAccess.get_file_as_string(compare_path))
        if not baseline is Dictionary or not baseline.has("reports"):
            printerr("FAIL: invalid baseline")
            failed = true
        else:
            for report: Dictionary in reports:
                var found := false
                for original: Dictionary in baseline.reports:
                    if original.scenario != report.scenario: continue
                    found = true
                    var comparison := ConversationLabAssessment.compare(report.assessment,original.assessment)
                    print(report.scenario," comparison ",JSON.stringify(comparison))
                    if not comparison.identical: failed = true
                if not found: failed = true
    quit(1 if failed else 0)
