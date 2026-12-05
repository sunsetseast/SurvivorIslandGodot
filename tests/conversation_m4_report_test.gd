extends SceneTree
## Non-forced three-day scheduler sample, all 18 synthetic contestants.
## Timings are observations, never utility inputs or numerical acceptance gates.
class MeasuredSlice extends ConversationSlice:
    var boundary_usec: Array=[]
    var exchange_usec: Array=[]
    var successful_usec: Array=[]
    var recipients: Dictionary={}
    var initiators: Dictionary={}
    var outcomes: Dictionary={}
    func _init(engine: SeasonSimulation,saved: Dictionary)->void:super(engine,saved)
    func objective_boundary(npc: String)->Dictionary:
        var before:=Time.get_ticks_usec()
        var result:=super.objective_boundary(npc)
        boundary_usec.append(Time.get_ticks_usec()-before)
        return result
    func npc_exchange(a: String,b: String,row: Dictionary)->Dictionary:
        var before:=Time.get_ticks_usec()
        var result:=super.npc_exchange(a,b,row)
        var elapsed:=Time.get_ticks_usec()-before
        exchange_usec.append(elapsed)
        if result.get("ok",false):
            successful_usec.append(elapsed)
            recipients[b]=int(recipients.get(b,0))+1
            initiators[a]=int(initiators.get(a,0))+1
        var key: String=str(row.type)+":"+str(result.get("ok",false))
        outcomes[key]=int(outcomes.get(key,0))+1
        return result
func digest(s: ConversationSliceSession)->String:
    return JSON.stringify(ConversationLab.canonical({"engine":s.lab.sim.snapshot(),"slice":s.slice.to_dict()}),"",true).sha256_text()
func stats(samples: Array)->Dictionary:
    if samples.is_empty():return {"samples":0}
    samples.sort()
    var total:=0
    for n: int in samples:total+=n
    return {"samples":samples.size(),"mean_usec":float(total)/samples.size(),"p95_usec":samples[ceili(samples.size()*.95)-1],"max_usec":samples.back()}
func _initialize()->void:_run.call_deferred()
func _run()->void:
    var seed_value:=int(OS.get_environment("M4_REPORT_SEED")) if not OS.get_environment("M4_REPORT_SEED").is_empty() else 42
    var s:=ConversationSliceSession.new();s.start("E",seed_value)
    var measured:=MeasuredSlice.new(s.lab.sim,s.slice.to_dict());s.slice=measured
    var started:=Time.get_ticks_usec()
    s.later(2880)
    var raw:=ConversationSliceSave.encode(s)
    var restored:=ConversationSliceSave.decode(raw)
    if not restored.ok:printerr("FAIL autonomous save: ",restored.reason);quit(1);return
    s.later(5760)
    var continuation: ConversationSliceSession=restored.session
    continuation.later(5760)
    var replay_equal:=digest(s)==digest(continuation)
    var batch_usec: Array=[]
    var engine_before:=JSON.stringify(ConversationLab.canonical(s.lab.sim.snapshot()),"",true)
    for sample in 10:
        var bench:=s.slice.to_dict()
        ConversationMemory.ensure(bench.memory)
        var before:=Time.get_ticks_usec()
        for owner: String in s.lab.sim.roster:ConversationObjectives.evaluate(bench,s.lab.sim,owner)
        batch_usec.append(Time.get_ticks_usec()-before)
    var engine_unchanged:=JSON.stringify(ConversationLab.canonical(s.lab.sim.snapshot()),"",true)==engine_before
    var recipients: Dictionary={}
    var senders: Dictionary={}
    var objectives: Dictionary={}
    var completed:=0
    var player_initiations:=0
    var scheduled_exchanges:=0
    var memories:=0
    var transferred:=0
    var decisions_from_told:=0
    var sightings:=0
    for owner: String in s.lab.sim.roster:
        for recent: Dictionary in s.lab.sim.social_exchange.recent.get(owner,[]):
            if recent.to==s.lab.player():player_initiations+=1
        for row: Dictionary in ConversationObjectives.current(s.slice.state,owner):
            objectives[row.type]=int(objectives.get(row.type,0))+1
            if row.status=="resolved":completed+=1
            if row.note in ["npc_exchange","heard_opinion"]:
                scheduled_exchanges+=1
                senders[owner]=int(senders.get(owner,0))+1
                recipients[row.recipient]=int(recipients.get(row.recipient,0))+1
            for id: int in row.evidence:
                var evidence: Dictionary=s.slice.state.memory._index.get(owner,{}).get("rows",{}).get(id,{})
                if evidence.get("channel","")=="told":decisions_from_told+=1;break
        for row: Dictionary in s.slice.state.memory.ledger.get(owner,[])+s.slice.state.memory.ring.get(owner,[]):
            memories+=1
            if row.channel=="told":transferred+=1
            if row.prop.has("engine_sighting"):sightings+=1
    var report: Dictionary={"seed":seed_value,"simulated_ticks":s.lab.sim.tick,"day":s.lab.sim.day(),"cast":18,"human_input":"none; invitations may lapse","sample_npc_transcript":measured.npc_log.slice(0,40),"fixture":"M2.E starting venue/profiles only; no forced intentions, readiness or memories during scheduling","boundary_including_exchange":stats(measured.boundary_usec),"npc_exchange_attempts":stats(measured.exchange_usec),"successful_exchange_cost":stats(measured.successful_usec),"successful_exchange_recipients":measured.recipients,"successful_exchange_initiators":measured.initiators,"objective_evaluation_18_owner_batch":stats(batch_usec),"measurement_engine_unchanged":engine_unchanged,"exchange_outcomes":measured.outcomes,"recipient_distribution":recipients,"player_initiations_in_bounded_recent_history":player_initiations,"completed_npc_exchanges":scheduled_exchanges,"initiator_distribution":senders,"objective_types":objectives,"objectives_resolved":completed,"slice_memories":memories,"told_memories":transferred,"owned_sightings_imported":sightings,"objectives_using_told_memory":decisions_from_told,"save_bytes":raw.length(),"save_reload_continuation_equal":replay_equal,"final_hash":digest(s),"wall_seconds":float(Time.get_ticks_usec()-started)/1000000.0}
    print("M4_AUTONOMY ",JSON.stringify(report))
    var out:=OS.get_environment("M4_REPORT_PATH")
    if not out.is_empty():
        var file:=FileAccess.open(out,FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
    if not engine_unchanged:printerr("FAIL: measurement altered engine state")
    if not replay_equal:printerr("FAIL: deterministic scheduled continuation differs after reload")
    s.close();continuation.close()
    quit(0 if replay_equal and engine_unchanged else 1)
