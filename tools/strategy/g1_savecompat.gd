extends SceneTree
## G1 save compatibility probe. SAVE_MODE=write: play seed 42 to day 4 and write
## the conversation-slice save to SAVE_PATH. SAVE_MODE=read: load SAVE_PATH,
## report the result, advance one more day and save again (round trip).
## Run write on one tree and read on another to cross-check builds.
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
    var mode := OS.get_environment("SAVE_MODE")
    var path := OS.get_environment("SAVE_PATH")
    if mode == "write":
        var s := ConversationSliceSession.new(); s.start("E", 42)
        s.later(2880 * 3)
        var raw := ConversationSliceSave.encode(s)
        var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(raw); f.close()
        print("SAVECOMPAT write day=%d bytes=%d format=%s keys=%s" % [s.lab.sim.day(), raw.length(), str(s.slice.state.format), JSON.stringify(s.slice.state.keys())])
        s.close()
    else:
        var raw := FileAccess.get_file_as_string(path)
        var r := ConversationSliceSave.decode(raw)
        if not r.ok:
            print("SAVECOMPAT read ok=false reason=%s" % str(r.get("reason", "")))
        else:
            var s: ConversationSliceSession = r.session
            var objectives_before: int = ConversationObjectives.ensure(s.slice.state).rows.size()
            s.later(2880)
            var again := ConversationSliceSave.decode(ConversationSliceSave.encode(s))
            print("SAVECOMPAT read ok=true day_after=%d objective_owners=%d roundtrip_ok=%s trace_saved=%s" % [s.lab.sim.day(), objectives_before, str(again.ok), str(ConversationSliceSave.encode(s).contains("strategy_trace"))])
            if again.ok: again.session.close()
            s.close()
    quit(0)
