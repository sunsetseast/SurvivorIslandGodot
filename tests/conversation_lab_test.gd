extends SceneTree
## Current-engine measurements are not future-engine success assertions.
var checks := 0
var failures := 0
var finished := false
func _process(_delta: float) -> bool:
    if not finished:
        printerr("FAIL: laboratory test aborted (see SCRIPT ERROR)")
        quit(1)
    return finished
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL: ",label)
func equal(a: Variant,b: Variant) -> bool: return JSON.stringify(a,"",true)==JSON.stringify(b,"",true)

func _initialize() -> void:
    check(ConversationLab.enabled(true,true,"1") and not ConversationLab.enabled(false,true,"1") and not ConversationLab.enabled(true,false,"1") and not ConversationLab.enabled(true,true,"") and not ConversationLab.enabled(true,true,"0"),"both lab gates required")
    check(not FileAccess.get_file_as_string("res://project.godot").contains("conversation_lab=true"),"repository flag remains off")
    check(SeasonSimulation.pathway_ruleset(false)==8,"normal ruleset remains v8")
    var rows := ConversationLabFixture.entries()
    check(rows.size()==18 and rows.all(func(r: Dictionary) -> bool: return r.portrait_path==ConversationLabFixture.PORTRAIT and not ResourceLoader.exists(r.portrait_path) and str(r.model_path).is_empty() and str(r.name).begins_with("Castaway ")),"18 synthetic fixtures without likeness assets")
    check(ConversationLabFixture.CATALOG_PATH.begins_with("user://conversation-lab/") and ConversationLabFixture.CATALOG_PATH != SurvivorContestantCatalog.PRIVATE_PATH,"catalog is isolated from private catalog and saves")
    check(ConversationLabScenarios.ids().size()==16,"all sixteen scenario identifiers")
    var reports := {}
    for scenario: Dictionary in ConversationLabScenarios.all():
        var report := ConversationLabScenarios.run(scenario)
        reports[scenario.id] = report
        var args := OS.get_cmdline_user_args()
        if args.has("--out-dir"):
            var directory: String = args[args.find("--out-dir")+1]
            DirAccess.make_dir_recursive_absolute(directory)
            FileAccess.open(directory.path_join(str(scenario.id)+".json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  ",true))
        var baseline := ConversationLabBaseline.load_report(scenario.id)
        if not baseline.is_empty(): check(report.hash==baseline.hash,scenario.id+": pinned baseline replay")
        check(report.error.is_empty() and report.ruleset==9 and not report.placeholder,scenario.id+": real v9 completed without setup errors")
        check(ConversationLabScenarios.run(scenario).hash==report.hash,scenario.id+": full trace deterministic")
        check(report.metrics.keys()==ConversationLabMetrics.METRICS.keys(),scenario.id+": legacy measurements retained")
        check(report.assessment.has("S1") and report.assessment.has("U2") and report.assessment.size()==35,scenario.id+": all specification metric IDs with explicit status")
        check(report.trace.all(func(e: Dictionary) -> bool: return e.has("opportunities") and e.has("expected_subjects") and e.has("before") and e.state.has("relationship_deltas") and e.state.has("new_memories") and e.state.has("new_claims") and e.state.has("intentions")),scenario.id+": owner opportunities, offered options and state deltas captured")
        var captured: Array = report.transcript.map(func(l: Dictionary) -> String: return l.text)
        check(report.trace.all(func(e: Dictionary) -> bool: return str(e.event.get("reply","")).is_empty() or captured.has(str(e.event.reply))),scenario.id+": all actual engine replies retained beyond rolling cap")
        check(report.metrics.slot_leaks==0,scenario.id+": no unresolved slots")
        check(report.assessment.S7.status=="not_implemented" and report.assessment.S7.value==null and report.assessment.S8.status=="not_implemented",scenario.id+": absent detectors receive no vacuous pass")
        print("verified ",scenario.id," ",report.hash.left(12))
    check(reports.L1.assessment.N1.value.scheduled_player_approaches>0,"normal scheduler approaches the active human proxy separately from the forced fixture")
    var l3: Dictionary = reports.L3
    var first: Dictionary = l3.trace.filter(func(e: Dictionary) -> bool: return e.op=="inspect" and e.step.label=="eligibility")[0]
    check(first.expected_subjects.size()==7 and first.before.option_subjects["read_person:trust"].size()==5,"known identities and first impressions measured separately")
    check(reports.L7.assessment.M1.samples>0,"significant seed is an actual accepted secrecy promise")
    var pressure: Array = reports.L7.assessment.M1.value.same_owner_pressure
    check(pressure.size()==10 and pressure.all(func(p: Dictionary) -> bool: return p.owner==reports.L7.roles.partner.id and p.expectations<=ConversationTuning.EXPECTATIONS and p.history<=ConversationTuning.HISTORY),"memory pressure belongs to original owner and exercises actual ring bounds")
    check(reports.L7.observations.filter(func(p: Dictionary) -> bool: return p.label=="restore").all(func(p: Dictionary) -> bool: return p.codec_status=="valid" and p.social_equal),"same-owner capacity fixtures remain valid through real SaveCodec")
    check(reports.L8.assessment.S5.samples==2 and reports.L8.assessment.S5.value.negative_edge_changes==0,"ambiguous practical-request separation remains cost free")
    var movement: Array = reports.L8.trace.filter(func(e: Dictionary) -> bool: return e.op=="act" and e.view.get("closed",{}).get("by","")=="player")
    check(movement.size()==1 and movement[0].state.relationship_deltas["partner>player"]==[-2,0,0,0],"observed movement retains actual small pending-request cost")
    check(reports.L2.assessment.evidence.explicit_practical_answer_options>=3,"practical question exposes agree, decline and defer")
    check(reports.L15.observations.all(func(p: Dictionary) -> bool: return p.snapshot_equal and p.social_equal),"synthetic catalog JSON reload preserves canonical persisted state")
    check(reports.L15.observations.all(func(p: Dictionary) -> bool: return p.continuation.control_snapshot_equal_before),"continuation control reconstructs the actual original savepoint")
    check(reports.L15.observations[0].continuation.events_equal and reports.L15.observations[0].continuation.state_equal_after_16_ticks,"invitation save continues identically through real commands and clock advancement")
    check(not reports.L15.observations[1].continuation.events_equal and reports.L15.observations[1].continuation.reloaded_reply.reason=="invalid_conversation_action","lost live-dialogue continuation is reported as an existing limitation")
    check(reports.L15.observations.any(func(p: Dictionary) -> bool: return p.live_before==1 and p.live_after==0),"transient conversation release is measured explicitly")
    check(reports.L13.engine_events.filter(func(e: Dictionary) -> bool: return e.kind=="npc_opener").all(func(e: Dictionary) -> bool: return e.context=="forced_fixture"),"forced NPC openers retain fixture provenance after invitation acceptance")
    check(reports.L16.engine_events.any(func(e: Dictionary) -> bool: return e.kind=="resolved_move" and e.speaker!=reports.L16.roles.player.id and e.listener!=reports.L16.roles.player.id and e.accepted),"normal scheduling generates actual NPC-to-NPC resolver beats")
    check(not reports.L16.trace.any(func(e: Dictionary) -> bool: return e.op=="forced_approach"),"autonomous scenario uses no forced intentions")
    var alternative := ConversationLabScenarios.find("L3")
    alternative.seed = 7
    check(ConversationLabScenarios.run(alternative).hash!=l3.hash,"seed is included in replay evidence")
    var imported := ConversationLabScenarios.from_json(JSON.stringify({"scenarios":[ConversationLabScenarios.find("L3")]}))
    check(imported.size()==1 and ConversationLabScenarios.run(imported[0]).hash==l3.hash,"JSON scenario replay matches built-in definition")
    check(ConversationLabScenarios.from_json("{bad").is_empty(),"malformed JSON rejected")
    check(ConversationLabAssessment.compare(l3.assessment,l3.assessment).identical,"baseline self comparison has no changes")
    check(ConversationLabAssessment.compare(l3.assessment,JSON.parse_string(JSON.stringify(l3.assessment))).identical,"baseline comparison normalizes JSON integer/float representation")
    var changed: Dictionary = l3.assessment.duplicate(true)
    changed.S1.value.invalid += 1
    check(not ConversationLabAssessment.compare(changed,l3.assessment).identical,"comparison detects a changed measurement")
    _parity()
    var ui: CanvasLayer = load("res://application/lab/conversation_lab_view.gd").new()
    ui._ready()
    ui._do({"op":"begin","with":"partner"})
    var picks: Array = ui.lab.choices()
    check(not picks.is_empty(),"Play exposes actual engine choices")
    ui._do({"op":"act","intent":picks[0].intent})
    check(ui.lab.trace.back().ok and not ui.lab.transcript.is_empty(),"interactive choice produces actual dialogue")
    ui.reset()
    check(ui.lab.trace.is_empty() and ui.lab.transcript.is_empty(),"reset replaces measured season")
    ui._player.select(17)
    ui.reset()
    check(ui.lab.sim.roster[ui.lab.player()].catalog==18,"player selector uses selected synthetic contestant")
    check(ConversationLabScenarios.presentation_samples().size()>20,"longest real template families available for UI stress")
    ui.lab.close()
    ui.free()
    print("conversation_lab_test: %d checks, %d failures" % [checks,failures])
    finished = true
    quit(1 if failures else 0)

func _parity() -> void:
    var lab := ConversationLab.new()
    lab.start(ConversationLabScenarios.find("L3"))
    var plain := SeasonSimulation.restore(lab.sim.snapshot(),true,9,ConversationLabFixture.catalog())
    plain.social_physical_locations.assign(lab.sim.social_physical_locations)
    plain.dynamics_observer = lab.sim.dynamics_observer
    check(equal(plain.snapshot(),lab.sim.snapshot()),"plain engine and observer start identically")
    for step: Dictionary in [{"op":"begin","privacy":"aside"},{"op":"act","intent":"read_person:trust","subject":"third"},{"op":"end"}]:
        var entry := lab.apply(step)
        for command: Dictionary in entry.commands:
            var response := plain.command(plain.player_id,command,{"target":command.target,"location":plain.roster[lab.player()].location,"distance":1.0,"accessible":true})
            check(equal(response.get("event",{}),entry.event),"observer returns exactly the engine event")
        check(equal(plain.snapshot(),lab.sim.snapshot()),"observer adds no authoritative state or RNG changes")
    lab.sim.social_state.owners[lab.roles.partner].edges[lab.player()].negative[0] = 1
    lab.sim.social_state.owners[lab.roles.partner].edges[lab.player()].day = lab.sim.day()
    lab.apply({"op":"begin"})
    lab.apply({"op":"act","intent":"check_in"})
    check((lab.sim as ConversationLabSimulation).lab_events.back().band=="guarded","observer band includes actual negative-today input")
    # Reset parity copies after the deliberately injected metadata test condition.
    lab.close()
    lab = ConversationLab.new()
    lab.start(ConversationLabScenarios.find("L3"))
    plain = SeasonSimulation.restore(lab.sim.snapshot(),true,9,ConversationLabFixture.catalog())
    plain.dynamics_observer = lab.sim.dynamics_observer
    var physical: Array[String] = [lab.sim.roster[lab.player()].location]
    for i in 80:
        plain.advance_locations(physical)
        lab.sim.advance_locations(physical)
    check(equal(plain.snapshot(),lab.sim.snapshot()),"observer preserves normal scheduler state and RNG")
    plain.dynamics_observer = Callable()
    lab.close()
