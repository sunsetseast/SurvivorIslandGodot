extends SceneTree
## Prints every M2 demo transcript (Markdown) for review: --script res://slice_demo_print.gd
func _initialize() -> void:
    var only := OS.get_cmdline_user_args()
    for demo: Dictionary in ConversationSliceDemos.all():
        if not only.is_empty() and not only.has(demo.id): continue
        var report := ConversationSliceDemos.run(demo)
        print("### %s — %s" % [demo.id, demo.title])
        if not str(report.error).is_empty(): print("ERROR: ", report.error)
        for entry: Dictionary in report.trace:
            if not entry.ok: print("  (step %d %s refused: %s)" % [entry.index, entry.op, entry.reason])
        for line: Dictionary in report.transcript:
            if str(line.response) == "slice": print("- **%s**: %s" % [line.name, line.text])
        for x: Dictionary in report.slice_state.get("archive", []): print("  _close: %s (%s), %d player moves_" % [x.reason, x.detail, x.beats])
        print("  gaps: ", report.slice_gaps, "  hash ", str(report.hash).left(12), "\n")
    quit()
