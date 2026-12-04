extends SceneTree
## Reproducible test policies only. Play Mode never runs these player choices.
var failures:=0
var checks:=0
func check(ok: bool,label: String)->void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize()->void:_run.call_deferred()
func _run()->void:
    var lengths: Array=[]
    var closes: Dictionary={}
    var transcripts: Array=[]
    var gap_count:=0
    for sample in 90:
        var s:=ConversationSliceSession.new()
        s.start(["B1","B3","B4"][sample%3])
        var accepted:=s.answer_invitation("accept")
        check(accepted.ok,"T9 sample opens "+str(sample))
        var commands: Array=[]
        for beat in 80:
            if not s.slice.active():break
            var view:=s.slice.selection()
            var pool: Array=view.primary
            var option: Dictionary={}
            for row: Dictionary in pool:
                if row.key=="accept_close":option=row;break
            if option.is_empty():option=pool[(sample/3+beat)%pool.size()]
            var subject:=str(option.subject)
            if option.has("picker") and subject.is_empty():subject=str(option.picker.refs[(sample+beat)%option.picker.refs.size()].ref)
            commands.append({"key":option.key,"subject":subject})
            var result:=s.choose(str(option.key),subject)
            check(result.ok,"T9/T11 offered move resolves "+str(option.key))
            if not result.ok:break
        check(not s.slice.active(),"T9 natural close within bounded test observation "+str(sample))
        check(s.lab.sim._closed.get(s.lab.player(),{}).get("by","")=="partner","T9 voluntary NPC ending is attributed to NPC")
        gap_count+=s.slice.gaps.size()
        if not s.slice.state.archive.is_empty():
            var end: Dictionary=s.slice.state.archive.back()
            lengths.append(end.beats)
            closes[end.reason]=int(closes.get(end.reason,0))+1
        check(s.history().any(func(h:Dictionary)->bool:return h.npc and h.move in ["ack_trust_unknown","ack_trust_seen","reciprocate","personal_story","private_story_later","guarded_view_question","preclose"]),"T14 NPC independently develops or closes its agenda")
        if sample<9:transcripts.append({"sample":sample,"inputs":commands,"lines":s.history().duplicate(true)})
        s.close()
    check(gap_count==0,"T9 zero engine gaps in 90 conversations")
    check(closes.get("natural_close",0)==90 and not closes.has("partner_wrap"),"T9 actual utility closes replace cap wraps")
    var distinct: Dictionary={}
    for length: int in lengths:distinct[length]=true
    check(distinct.size()>1,"T9 lengths vary with decisions and personality")
    # M1 L6-compatible controlled rested-pair windows. Fitness/readiness is an
    # explicit benchmark fixture, never a production NPC compliance mechanism.
    var bench:=ConversationSliceSession.new();bench.start("C")
    var planned:=0
    var accepted_count:=0
    var inputs: Array=[]
    for day in 10:
        if day>0:bench.later(SeasonSimulation.TICKS_PER_DAY)
        for repeat in 4:
            planned+=1
            bench.lab._setup({"op":"ready","roles":bench.lab.roles.keys()})
            bench.approach("partner")
            var opened:=bench.begin()
            if not opened.ok:inputs.append({"day":bench.lab.sim.day(),"opened":false,"reason":opened.reason});continue
            accepted_count+=1
            for turn in 3:
                if not bench.slice.active():break
                var view:=bench.slice.selection()
                var option: Dictionary=view.primary[turn%view.primary.size()]
                var subject:=str(option.subject)
                if option.has("picker") and subject.is_empty():subject=str(option.picker.refs[0].ref)
                bench.choose(str(option.key),subject)
            if bench.slice.active():bench.choose("leave")
            inputs.append({"day":bench.lab.sim.day(),"opened":true})
    var npc_lines: Array=[]
    var previous: Array=[]
    var repeats:=0
    for line: Dictionary in bench.history():
        if not line.npc:continue
        var normal:=str(line.text).to_lower().strip_edges()
        # Whitespace normalization is identical to the M1 report's R1 method.
        normal=" ".join(normal.split(" ",false))
        if normal in previous:repeats+=1
        previous.append(normal)
        if previous.size()>20:previous.pop_front()
        npc_lines.append(line)
    check(accepted_count>0 and npc_lines.size()>20,"T12 nonvacuous repeated-pair observation")
    var result: Dictionary={"method":"90 independent seeded conversations, 3 substantive personality fixtures, 30 keyed policies; no engine success manufactured. Repetition: 40 planned pair conversations across ten windows spaced 2400 actual ticks; calendar-day range is reported from the real state with the same declared ready fixture as M1 L6. Content remains adaptive; refusals retained.","natural_close_samples":90,"close_reasons":closes,"close_lengths":lengths,"engine_gaps":gap_count,"repetition":{"planned_conversations":planned,"accepted_conversations":accepted_count,"npc_lines":npc_lines.size(),"exact_repeats_last20":repeats,"rate":float(repeats)/maxi(1,npc_lines.size()),"inputs":inputs},"representative_transcripts":transcripts,"benchmark_transcript":bench.history()}
    bench.close()
    var args:=OS.get_cmdline_user_args()
    if args.has("--out"):FileAccess.open(args[args.find("--out")+1],FileAccess.WRITE).store_string(JSON.stringify(result,"  ",true))
    print("conversation_slice_flow_test: %d checks, %d failures; closes %s; gaps %d; R1 %d/%d"%[checks,failures,JSON.stringify(closes),gap_count,repeats,npc_lines.size()])
    quit(1 if failures else 0)
