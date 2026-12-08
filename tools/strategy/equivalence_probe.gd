extends SceneTree
## Behavior-equivalence probe (G1 closeout item 4): plays seed EQ_SEED (default
## 42) with the real session and prints a hash of the conversation-slice state
## (objectives, memory, archive), the engine snapshot and the reason trace at
## days 4, 9 and 14. Run on two source trees; identical lines mean identical
## behavior. Synthetic fixtures only.
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
    var seed_value := int(OS.get_environment("EQ_SEED")) if OS.get_environment("EQ_SEED") != "" else 42
    var s := ConversationSliceSession.new(); s.start("E", seed_value)
    var trace: Array = []
    s.slice.set_meta("probe", true)
    var last := 1
    for day: int in [4, 9, 14]:
        s.later(2880 * (day - last)); last = day
        var owners: Array = s.lab.sim.roster.keys(); owners.sort()
        var decisions: Array = []
        for o: String in owners:
            if s.lab.sim.roster[o].status != "active" or o == s.lab.sim.contestant_for(s.lab.sim.player_id): continue
            var tr: Array = []
            var st: Dictionary = s.slice.state.duplicate(true)
            ConversationObjectives.evaluate(st, s.lab.sim, o, tr)
            decisions.append(JSON.stringify(tr.map(func(e: Dictionary) -> Array: return [e.owner, e.type, e.recipient, e.score, e.why])))
        print("EQ day=%d slice=%d engine=%d decisions=%d objectives_rows=%d" % [day, hash(JSON.stringify(s.slice.state)), hash(JSON.stringify(s.lab.sim.snapshot())), hash("|".join(decisions)), ConversationObjectives.ensure(s.slice.state).rows.values().reduce(func(a: int, r: Array) -> int: return a + r.size(), 0)])
    s.close()
    quit(0)
