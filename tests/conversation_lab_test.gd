extends SceneTree
## Phase 5E.1 M1 Conversation Laboratory: real engine, synthetic fixtures,
## deterministic replay, owner-only gate, isolation from saves and normal play.
var checks := 0
var failures := 0
var finished := false
func _process(_delta: float) -> bool:
    if not finished:
        printerr("FAIL: conversation lab test aborted before finishing (see SCRIPT ERROR above)")
        quit(1)
    return finished
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL: ", label)

func _initialize() -> void:
    # ---- Gate: build flag AND web AND ?convlab=1; the repository flag is off.
    check(ConversationLab.enabled(true, true, "1") and not ConversationLab.enabled(false, true, "1") \
            and not ConversationLab.enabled(true, false, "1") and not ConversationLab.enabled(true, true, "") \
            and not ConversationLab.enabled(true, true, "0"), "the Lab needs the preview build flag, a web build and ?convlab=1")
    var project := FileAccess.get_file_as_string("res://project.godot")
    check(not project.contains("conversation_lab=true"), "the staged project carries no Lab flag")
    check(SeasonSimulation.pathway_ruleset(false) == 8, "normal play still opens at v8")

    # ---- Synthetic fixtures only.
    var rows := ConversationLabFixture.entries()
    check(rows.size() == 18 and rows.all(func(r: Dictionary) -> bool: return r.portrait_path == ConversationLabFixture.PORTRAIT and not ResourceLoader.exists(r.portrait_path) and str(r.model_path).is_empty() and str(r.name).begins_with("Castaway ")), "18 role-named synthetic contestants with no likeness assets")
    check(ConversationLabFixture.CATALOG_PATH.begins_with("user://conversation-lab/") and ConversationLabFixture.CATALOG_PATH != SurvivorContestantCatalog.PRIVATE_PATH, "fixture catalog lives in the Lab folder, never the private cast path")

    # ---- Every scenario runs on the real v9 engine and replays identically.
    for scenario: Dictionary in ConversationLabScenarios.all():
        var report := ConversationLabScenarios.run(scenario)
        check(str(report.error).is_empty(), scenario.id + ": setup ok (" + str(report.error) + ")")
        check(int(report.ruleset) == ConversationTuning.RULESET_VERSION, scenario.id + ": runs the current conversation ruleset")
        check(report.placeholder, scenario.id + ": placeholder scenarios are labelled")
        check(ConversationLabScenarios.run(scenario).hash == report.hash, scenario.id + ": deterministic replay")
        check(report.metrics.keys() == ConversationLabMetrics.METRICS.keys(), scenario.id + ": every baseline metric reported")
        var captured: Array = report.transcript.map(func(l: Dictionary) -> String: return l.text)
        check(report.trace.all(func(e: Dictionary) -> bool: return str(e.event.get("reply", "")).is_empty() or captured.has(str(e.event.reply))), scenario.id + ": every engine reply is captured (12-row transcript cap safe)")
        check(int(report.metrics.slot_leaks) == 0, scenario.id + ": no unfilled template slots")
        check(report.trace.all(func(e: Dictionary) -> bool: return e.state.has("relationship_deltas") and e.state.has("new_memories") and e.state.has("new_claims") and e.state.has("intentions")), scenario.id + ": each step carries the state inspector")
    var small := ConversationLabScenarios.run(ConversationLabScenarios.find("placeholder.small_talk"))
    check(small.transcript.size() >= 3 and small.transcript.any(func(l: Dictionary) -> bool: return l.role == "player") == false, "transcript holds the partner's real engine lines")
    check(int(small.metrics.player_beats) >= 2 and int(small.metrics.relationship_moves) > 0, "accepted beats move real relationship edges")
    var walk := ConversationLabScenarios.run(ConversationLabScenarios.find("placeholder.walk_away"))
    check(walk.trace.size() > 3 and walk.trace[3].reason == "left", "separation closes the talk through the engine's presence check")
    # A different seed changes the run (keyed rolls are seed-dependent), the same seed never does.
    var alt := ConversationLabScenarios.find("placeholder.small_talk")
    alt.seed = 7
    check(ConversationLabScenarios.run(alt).hash != small.hash, "the seed is part of the replay key")
    var imported := ConversationLabScenarios.from_json(JSON.stringify({"scenarios":[ConversationLabScenarios.find("placeholder.third_party")]}))
    check(imported.size() == 1 and ConversationLabScenarios.run(imported[0]).hash == ConversationLabScenarios.run(ConversationLabScenarios.find("placeholder.third_party")).hash, "JSON scenarios replay like built-in rows")
    check(ConversationLabScenarios.from_json("{bad").is_empty(), "malformed scenario JSON is ignored")
    # ---- The owner debug view drives the same Lab (interactive choices, script, reset).
    var view_node: CanvasLayer = load("res://application/lab/conversation_lab_view.gd").new()
    view_node._ready() # headless: built outside the tree, same code path
    view_node.play_script()
    check(not view_node.lab.transcript.is_empty() and view_node.lab.error.is_empty(), "debug view plays the selected scenario")
    view_node._do({"op":"begin", "with":"partner"})
    var picks: Array = view_node.lab.choices()
    if not picks.is_empty(): view_node._do({"op":"act", "intent":picks[0].intent})
    check(view_node.lab.trace.back().op == "act" and view_node.lab.trace.back().ok, "debug view takes an engine choice interactively")
    view_node.reset()
    check(view_node.lab.trace.is_empty() and view_node.lab.transcript.is_empty(), "reset starts a fresh season")
    view_node.lab.close()
    view_node.free()
    print("conversation_lab_test: %d checks, %d failures" % [checks, failures])
    finished = true
    quit(1 if failures > 0 else 0)
