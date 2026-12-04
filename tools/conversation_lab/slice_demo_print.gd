extends SceneTree
## Prints every M2 demo transcript (Markdown) for review: --script res://slice_demo_print.gd
func _initialize() -> void:
    var only := OS.get_cmdline_user_args()
    var reports: Array=[]
    for demo: Dictionary in ConversationSliceDemos.all():
        if not only.is_empty() and not only.has("--out") and not only.has(demo.id): continue
        var report := ConversationSliceDemos.run(demo)
        reports.append(report)
        print("### %s — %s" % [demo.id, demo.title])
        if not str(report.error).is_empty(): print("ERROR: ", report.error)
        for entry: Dictionary in report.trace:
            if not entry.ok: print("  (step %d %s refused: %s)" % [entry.index, entry.op, entry.reason])
        for line: Dictionary in report.transcript:
            print("- **%s** (tick %d): %s" % [line.name,int(line.tick),line.text])
        for x: Dictionary in report.slice_state.get("archive", []): print("  _close: %s (%s), %d player moves_" % [x.reason, x.detail, x.beats])
        print("  gaps: ", report.slice_gaps, "  hash ", str(report.hash).left(12), "\n")
    if only.has("--out"): FileAccess.open(only[only.find("--out")+1],FileAccess.WRITE).store_string(JSON.stringify(reports,"  ",true))
    quit(1 if reports.any(func(r: Dictionary)->bool:return not str(r.error).is_empty() or not r.slice_gaps.is_empty()) else 0)
