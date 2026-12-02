extends SceneTree
## Phase 5E M1 save evidence (OD3, SP6, ACT1): v9 bounds versus the dedicated
## cap, stepwise migration, two-generation recovery, quota and interrupted
## writes, downgrade/monotonic refusal and v8 equivalence without acts.
class EvidenceStore extends LocalDataStore:
    var fail := false
    var truncate := false
    var quota := -1
    var sizes := {}
    func write(key: String, value: String) -> bool:
        if fail: return false
        var used := 0
        for k: String in sizes:
            if k!=key: used+=int(sizes[k])
        if quota>=0 and used+value.length()>quota: return false
        if truncate:
            # Interrupted write: half the record lands, the caller is told it worked.
            super.write(key,value.left(value.length()/2))
            sizes[key]=value.length()/2
            return true
        sizes[key]=value.length()
        return super.write(key,value)
var checks := 0
var failures := 0
var evidence := []
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func note(text: String) -> void:
    evidence.append(text)
    print("EVIDENCE ",text)
func make(version: int) -> SeasonSimulation:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,version)
    return sim
func me(sim: SeasonSimulation) -> String: return sim.contestant_for(sim.player_id)
func mates(sim: SeasonSimulation) -> Array:
    var result := []
    for id: String in sim.roster:
        if id!=me(sim) and sim.roster[id].tribe==sim.roster[me(sim)].tribe: result.append(id)
    return result
func converse(sim: SeasonSimulation) -> void:
    var player := me(sim)
    sim.social_physical_locations=[sim.roster[player].location]
    sim.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String) -> bool: return true
    for target: String in mates(sim).slice(0,3):
        var observation := {"target":target,"location":sim.roster[player].location,"distance":1.0,"accessible":true}
        sim.command(sim.player_id,{"actor":player,"id":GameStateData.new_id(),"kind":"talk.begin","target":target},observation)
        for intent: String in ["check_in","get_to_know","camp_mood","what_needs_doing"]:
            var view := sim.conversation_view(sim.player_id)
            if not view.get("active",false): break
            sim.command(sim.player_id,{"actor":player,"id":GameStateData.new_id(),"kind":"talk.act","target":target,"exchange":view.exchange,"step":view.step,"intent":intent},observation)
        sim.command(sim.player_id,{"actor":player,"id":GameStateData.new_id(),"kind":"talk.end","target":target},{})
## Longest legal value for each enumerated field.
func longest(values: Array) -> String:
    var best := ""
    for v: Variant in values:
        if str(v).length()>best.length(): best=str(v)
    return best
## Every owner list full, every field at its widest legal value.
func max_exchange(roster: Dictionary, tick: int, day: int) -> Dictionary:
    var s := SocialExchange.initial(roster,0)
    s.issued=SocialExchange.LIMIT
    var intent := longest(ConversationCatalog.INTENTS.keys())
    var response := longest(ConversationCatalog.RESPONSES)
    var kind := longest(SocialExchange.CLAIM_KINDS)
    var next := SocialExchange.LIMIT-200000
    for owner: String in roster:
        var tribe: Array=roster.keys().filter(func(id: String) -> bool: return id!=owner and roster[id].tribe==roster[owner].tribe)
        var other: String=tribe[0]
        var third: String=tribe[1]
        var fourth: String=tribe[2]
        for i in ConversationTuning.HISTORY:
            next+=1
            s.history[owner].append({"id":next,"x":SocialExchange.LIMIT,"with":other,"speaker":other,"intent":intent,"response":response,"about":third,"line":"9".repeat(24),"tick":tick,"day":day,"sig":6})
        for i in ConversationTuning.CLAIMS:
            next+=1
            s.claims[owner].append({"id":next,"speaker":other,"subject":third,"kind":kind,"origin":"o".repeat(96),"chain":[third,fourth,other],"hop":3,"confidence":1000,"detail":1023,"other":fourth,"tellers":[other,third,fourth],"tick":tick,"day":day,"sig":6})
        for i in ConversationTuning.SIGHTINGS:
            next+=1
            s.sightings[owner].append({"id":next,"a":third,"b":fourth,"privacy":"aside","count":1000,"tick":tick,"day":day,"sig":6})
        for i in ConversationTuning.EXPECTATIONS:
            next+=1
            s.expectations[owner].append({"id":next,"x":SocialExchange.LIMIT,"speaker":other,"tick":tick,"day":day,"sig":6})
        # M3 initiative records (OD6): one intention per NPC, a full recent ring
        # per owner, one invitation per human, every field at its widest value.
        var motive := longest(ConversationTuning.MOTIVES.keys())
        if roster[owner].controller=="ai":
            s.intentions[owner]={"m":motive,"to":other,"st":longest(SocialInitiative.STAGES),"ev":"e".repeat(24),"s":"s".repeat(24),"at":tick,"n":ConversationTuning.SEEK_ATTEMPTS+1,"r":SeasonSimulation.MAX_TICK+ConversationTuning.LATER_RETRY_TICKS,"day":day}
        else:
            var npc: String=tribe.filter(func(id: String) -> bool: return roster[id].controller=="ai")[0]
            next+=1
            s.invitations[owner]={"tok":next,"from":npc,"m":motive,"ev":"e".repeat(24),"s":"s".repeat(24),"at":tick,"left":ConversationTuning.INVITATION_LAPSE_TICKS,"line":"l".repeat(24),"day":day,"c":SocialExchange.LIMIT-1}
        s.recent[owner]=[]
        for i in ConversationTuning.RECENT:
            next+=1
            s.recent[owner].append({"id":next,"to":other,"m":motive,"a":longest(SocialInitiative.OUTCOMES),"ev":"e".repeat(24),"tick":tick,"day":day,"sig":6})
        for subject: String in tribe:
            var intents := {}
            for id: String in ConversationCatalog.INTENTS:
                if ConversationCatalog.INTENTS[id].subject=="none": intents[id]=true
            s.budgets[owner+":"+subject]={"day":day,"connect":1000,"reads":1000,"hearsay":ConversationTuning.HEARSAY_CAP.duplicate(),"intents":intents}
    return s
func escaped(value: Variant) -> int: return JSON.stringify(JSON.stringify(value)).length()
func strip(state: Dictionary) -> Dictionary:
    var copy := state.duplicate(true)
    copy.erase("ruleset_version")
    copy.erase("social_exchange")
    copy.erase("revision")
    return copy
func padded(state: Dictionary, size: int) -> String:
    # Valid checksum, valid JSON, only whitespace added: isolates the size gate.
    var payload := JSON.stringify({"schema":SaveCodec.SCHEMA,"game_version":SaveCodec.GAME_VERSION,"save_revision":1,"timestamp":100,"state":state},"",true,true)
    var wrapper_overhead := JSON.stringify({"payload":payload,"sha256":"0".repeat(64)}).length()
    payload=payload.left(payload.length()-1)+" ".repeat(maxi(0,size-wrapper_overhead))+"}"
    return JSON.stringify({"payload":payload,"sha256":payload.sha256_text()})
func _initialize() -> void:
    var v9 := make(9)
    var roster: Dictionary=v9.roster

    # ---- SP6 / OD3: GDScript-constructed maximum shape against the v9 cap.
    var bound := max_exchange(roster,SeasonSimulation.MAX_TICK,1000000)
    check(SocialExchange.valid(bound,roster,SeasonSimulation.MAX_TICK,1000000),"maximum shape is itself a legal v9 block")
    var exchange_bytes := escaped(bound)
    var v8_topics := {}
    for topic: String in CampSimulation.TOPICS: v8_topics[topic]=true
    var v9_topics := {}
    for topic: String in SocialExchange.topics(): v9_topics[topic]=true
    # Additional kind-5 topic keys per directed tribemate edge per day (codec-enforced).
    var tribemate_edges := 0
    for owner: String in roster:
        for subject: String in roster:
            if owner!=subject and roster[owner].tribe==roster[subject].tribe: tribemate_edges+=1
    var topic_bytes := (escaped(v9_topics)-escaped(v8_topics))*tribemate_edges
    # v8 conservative total as measured by tribal_storage_test (1.5 MB + v7 974,176 + v8 extension).
    var v8_bound := SaveCodec.MAX_BYTES+974176+208846
    var v9_bound := v8_bound+exchange_bytes+topic_bytes
    note("v9 social_exchange max escaped bytes=%d, extra topic bytes=%d, v8 bound=%d, v9 bound=%d, cap=%d, headroom=%d" % [exchange_bytes,topic_bytes,v8_bound,v9_bound,SaveCodec.V9_MAX_BYTES,SaveCodec.V9_MAX_BYTES-v9_bound])
    check(v9_bound<SaveCodec.V9_MAX_BYTES,"conservative v9 maximum fits the dedicated v9 cap")
    check(SaveCodec.V8_MAX_BYTES<SaveCodec.V9_MAX_BYTES and SaveCodec.V9_MAX_BYTES<=3_500_000,"v9 cap above v8 and below the browser budget")

    # ---- Measured sizes: fresh v9, after conversations, after a simulated day.
    var fresh := SaveCodec.encode(v9.snapshot(),1,100).length()
    converse(v9)
    var talked := SaveCodec.encode(v9.snapshot(),1,100).length()
    var v8 := make(8)
    var v8_fresh := SaveCodec.encode(v8.snapshot(),1,100).length()
    note("measured bytes: v8 fresh=%d, v9 fresh=%d (+%d), v9 after 3 conversations=%d" % [v8_fresh,fresh,fresh-v8_fresh,talked])
    check(SaveCodec.decode(SaveCodec.encode(v9.snapshot(),1,100)).status=="valid","v9 save after conversations decodes")

    # ---- Retention survives save/load exactly; transient live exchanges never persist.
    var player := me(v9)
    var target: String=mates(v9)[3]
    v9.command(v9.player_id,{"actor":player,"id":GameStateData.new_id(),"kind":"talk.begin","target":target},{"target":target,"location":v9.roster[player].location,"distance":1.0,"accessible":true})
    var decoded := SaveCodec.decode(SaveCodec.encode(v9.snapshot(),1,100))
    var reloaded := SeasonSimulation.restore(decoded.state,true,9)
    check(JSON.stringify(reloaded.snapshot().social_exchange)==JSON.stringify(v9.snapshot().social_exchange),"history, claims and budgets survive save/load")
    check(not JSON.stringify(v9.snapshot()).contains("transcript") and reloaded._live.is_empty() and not reloaded.conversation_view(reloaded.player_id).active,"open human exchange is transient (no double-apply on reload)")

    # ---- Stepwise migration: v8 -> v9 and v7 -> v8 -> v9 preserve earlier blocks.
    var base := make(8)
    for i in 600: base.advance(base.roster[me(base)].location)
    var old_state: Dictionary=SaveCodec.decode(SaveCodec.encode(base.snapshot(),1,100)).state
    var upgraded := SeasonSimulation.restore(old_state.duplicate(true),true,9)
    var up_state := upgraded.snapshot()
    check(up_state.ruleset_version==9 and strip(up_state)==strip(old_state),"v8 -> v9 changes only the version and adds the block")
    var fabricated := 0
    for key: String in SocialExchange.OWNED:
        for owner: String in up_state.social_exchange[key]: fabricated+=up_state.social_exchange[key][owner].size()
    check(fabricated==0 and up_state.social_exchange.issued==0 and up_state.social_exchange.initialized_tick==old_state.tick,"migration fabricates no history, claims or sightings")
    check(SaveCodec.decode(SaveCodec.encode(up_state,1,100)).status=="valid","migrated save validates")
    var v7 := make(7)
    for i in 300: v7.advance(v7.roster[me(v7)].location)
    var seven: Dictionary=SaveCodec.decode(SaveCodec.encode(v7.snapshot(),1,100)).state
    var stepped := SeasonSimulation.restore(seven.duplicate(true),true,9).snapshot()
    var via8 := SeasonSimulation.restore(SeasonSimulation.restore(seven.duplicate(true),true,8).snapshot(),true,9).snapshot()
    check(stepped.ruleset_version==9 and JSON.stringify(stepped)==JSON.stringify(via8),"v7 migrates stepwise through v8 to v9")

    # ---- ACT1: the normal pathway stays v8; v9 only with an explicit request.
    check(make(8).ruleset_version==8 and not make(8).snapshot().has("social_exchange"),"initialize_opening(packet, 8) stays v8")
    check(SeasonSimulation.restore(old_state.duplicate(true),true,8).ruleset_version==8,"restore(..., true, 8) never upgrades to v9")
    check(SeasonSimulation.restore(old_state.duplicate(true)).ruleset_version==8,"default restore never upgrades to v9")
    check(ConversationTuning.NORMAL_RULESET_VERSION==8,"normal ruleset constant remains 8")

    # ---- Codec gates: foreign block, unsupported ruleset, per-version size caps.
    var foreign := old_state.duplicate(true)
    foreign["social_exchange"]=SocialExchange.initial(roster,0)
    check(SaveCodec.decode(SaveCodec.encode(foreign,1,100)).status!="valid","v8 save carrying a v9 block is rejected")
    var future := up_state.duplicate(true)
    future.ruleset_version=10
    check(SaveCodec.decode(SaveCodec.encode(future,1,100)).status=="unsupported","ruleset 10 reported unsupported, not corrupt")
    var cross := up_state.duplicate(true)
    var someone: String=me(base)
    for other: String in cross.social_state.owners[someone].edges:
        if roster[other].tribe!=roster[someone].tribe:
            cross.social_state.owners[someone].edges[other].topics["check_in"]=true
            break
    check(SaveCodec.decode(SaveCodec.encode(cross,1,100)).status!="valid","v9 conversation topic on a cross-tribe edge rejected")
    check(SaveCodec.decode(padded(up_state,SaveCodec.V8_MAX_BYTES+50000)).status=="valid","v9 between the v8 and v9 caps accepted")
    check(SaveCodec.decode(padded(up_state,SaveCodec.V9_MAX_BYTES+10)).status=="corrupt","v9 above its cap rejected")
    check(SaveCodec.decode(padded(old_state,SaveCodec.V8_MAX_BYTES+50000)).status=="corrupt","non-v9 above the v8 cap rejected")
    check(SaveCodec.decode(padded(old_state,SaveCodec.V8_MAX_BYTES-500000)).status=="valid","v8 below its cap still accepted")

    # ---- Provider: 3 slots x 2 generations at maximum v9 shape.
    var heavy := SeasonSimulation.restore(up_state.duplicate(true),true,9)
    heavy.social_exchange=max_exchange(roster,int(up_state.tick),int(up_state.day))
    var heavy_state := heavy.snapshot()
    var heavy_bytes := SaveCodec.encode(heavy_state,1,100).length()
    check(SaveCodec.decode(SaveCodec.encode(heavy_state,1,100)).status=="valid","maximum v9 exchange block validates in a real save")
    var store := EvidenceStore.new("exchange-storage-"+GameStateData.new_id())
    var provider := LocalSaveProvider.new(store)
    var started := Time.get_ticks_usec()
    for slot in range(1,4):
        check(provider.write(slot,heavy_state,0).status=="valid","slot %d first generation" % slot)
        check(provider.write(slot,heavy_state,1).status=="valid","slot %d second generation" % slot)
        check(provider.inspect(slot).state==heavy_state,"slot %d exact readback" % slot)
    var total := 0
    for k: String in store.sizes: total+=int(store.sizes[k])
    note("max-shape v9 save bytes=%d; 3 slots x 2 generations total=%d; six writes+reads usec=%d" % [heavy_bytes,total,Time.get_ticks_usec()-started])
    for revision in range(2,5):
        check(provider.write(1,heavy_state,revision).status=="valid","consecutive generation %d at maximum shape" % (revision+1))
    check(provider.inspect(1).save_revision==5,"three further consecutive generations recorded")

    # ---- Failure modes: failed write, quota exhaustion, interrupted write.
    store.fail=true
    check(provider.write(1,heavy_state,5).status=="write_failed","storage failure reported")
    check(provider.inspect(1).save_revision==5 and provider.inspect(1).state==heavy_state,"prior generation survives a failed write")
    store.fail=false
    store.quota=total-1
    check(provider.write(2,heavy_state,2).status=="write_failed","quota exhaustion reported")
    check(provider.inspect(2).save_revision==2 and provider.inspect(2).state==heavy_state and not provider.inspect(2).recovered,"quota failure leaves the slot intact")
    store.quota=-1
    store.truncate=true
    check(provider.write(3,heavy_state,2).status=="write_failed","interrupted write detected by read-back")
    store.truncate=false
    var after_cut := provider.inspect(3)
    check(after_cut.status=="valid" and after_cut.save_revision==2 and after_cut.recovered and after_cut.state==heavy_state,"truncated newest generation recovers the previous one")
    check(provider.write(3,heavy_state,2).status=="valid" and provider.inspect(3).save_revision==3,"slot writable again after recovery")

    # ---- Newest v9 corrupt, previous v8: recover the v8 and upgrade it.
    var mixed := EvidenceStore.new("exchange-mixed-"+GameStateData.new_id())
    var mp := LocalSaveProvider.new(mixed)
    check(mp.write(1,old_state,0).status=="valid","v8 generation written")
    var newest_key := "slot-1-%d" % (1-int(mp.inspect(1).generation))
    mixed.write(newest_key,SaveCodec.encode(up_state,2,100).left(4000))
    var recovered := mp.inspect(1)
    check(recovered.status=="valid" and recovered.recovered and recovered.state.ruleset_version==8,"corrupt v9 newest falls back to the v8 previous generation")
    var again := SeasonSimulation.restore(recovered.state,true,9).snapshot()
    check(again.ruleset_version==9 and strip(again)==strip(old_state),"recovered v8 upgrades to v9 deterministically")
    check(mp.write(1,again,1).status=="valid" and mp.inspect(1).state.ruleset_version==9,"upgraded save writes over the corrupt generation")
    # ---- Downgrade and monotonic refusal.
    check(mp.write(1,old_state,2).status=="conflict","v9 -> v8 downgrade refused")
    var talked_state := SeasonSimulation.restore(again.duplicate(true),true,9)
    converse(talked_state)
    var progressed := talked_state.snapshot()
    check(mp.write(1,progressed,2).status=="valid","forward v9 progress accepted")
    var rolled := progressed.duplicate(true)
    rolled.social_exchange.issued=0
    check(mp.write(1,rolled,3).status in ["conflict","invalid_save"],"issued fence regression refused")
    var cut := progressed.duplicate(true)
    for owner: String in cut.social_exchange.history:
        if not cut.social_exchange.history[owner].is_empty(): cut.social_exchange.history[owner].pop_back()
    check(mp.write(1,cut,3).status=="conflict","history rollback refused")
    check(mp.inspect(1).state==progressed,"refused writes leave the newest save untouched")

    # ---- No-act v9 continuation equals v8 objective state (one simulated day).
    # M3: NPC initiative is part of v9 play, so the strict equivalence is taken
    # with the "quiet" activity profile (initiative off, no other change).
    var plain := make(8)
    var nine := make(9)
    var lively := make(9)
    nine.initiative_profile="quiet"
    var observer := func(_a: String,_b: String,_l: String,_m: String) -> bool: return true
    plain.dynamics_observer=observer
    nine.dynamics_observer=observer
    lively.dynamics_observer=observer
    for i in 2880:
        plain.advance(plain.roster[me(plain)].location)
        nine.advance(nine.roster[me(nine)].location)
        lively.advance(lively.roster[me(lively)].location)
    var a := plain.snapshot()
    var b := nine.snapshot()
    var c := lively.snapshot()
    check(a.rng_state==b.rng_state and a.tick==b.tick,"same rng_state and tick after 2880 ticks")
    check(JSON.stringify(strip(a))==JSON.stringify(strip(b)),"v9 without conversations or initiative is objectively identical to v8")
    check(b.social_exchange.budgets.is_empty() and b.social_exchange.issued==0 and b.social_exchange.recent.is_empty() and b.social_exchange.intentions.is_empty(),"no conversation state appears without conversations or initiative")
    note("v8/v9 no-act equivalence over 2880 ticks (quiet profile): identical=%s" % str(JSON.stringify(strip(a))==JSON.stringify(strip(b))))
    check(SocialExchange.valid(c.social_exchange,c.roster,int(c.tick),int(c.day)),"v9 with NPC initiative keeps a valid exchange block")
    check(SaveCodec.encode(c,1,100).length()<=SaveCodec.V9_MAX_BYTES,"v9 with NPC initiative stays within the save cap")
    note("v9 default initiative over 2880 ticks: rng_state equal to v8=%s, issued=%d, recent owners=%d, save bytes=%d" % [str(a.rng_state==c.rng_state),int(c.social_exchange.issued),c.social_exchange.recent.size(),SaveCodec.encode(c,1,100).length()])
    # ---- Ruleset isolation (OD4): no v9 save enters normal play; history unchanged.
    var v9_save := SaveCodec.decode(SaveCodec.encode(make(9).snapshot(),1,100))
    var v8_save := SaveCodec.decode(SaveCodec.encode(make(8).snapshot(),1,100))
    check(v9_save.status=="valid" and not SeasonSimulation.normal_play_admits(v9_save.state),"a real v9 save is refused by normal play (slot load and server restore share this gate)")
    check(v8_save.status=="valid" and SeasonSimulation.normal_play_admits(v8_save.state),"a real v8 save still enters normal play")
    var history_ok := true
    for version in range(1,9): history_ok=history_ok and SeasonSimulation.normal_play_admits({"ruleset_version":version}) and SeasonSimulation.normal_play_admits({"ruleset_version":float(version)})
    check(history_ok and SeasonSimulation.normal_play_admits({}),"every historic ruleset (v1..v8, JSON floats, no field = v1) is admitted as before")
    check(not SeasonSimulation.normal_play_admits({"ruleset_version":10}) and not SeasonSimulation.normal_play_admits({"ruleset_version":"8"}) and not SeasonSimulation.normal_play_admits(null),"newer or malformed versions are refused")
    check(SeasonSimulation.normal_play_admits(v9_save.state,true),"only the explicit test pathway admits v9")
    check(SeasonSimulation.SLOT_RESTORE_TARGET==8 and SeasonSimulation.SERVER_RESTORE_TARGET==7 and SeasonSimulation.NORMAL_PLAY_MAX_RULESET==8,"restore targets keep their historic values, now explicit")
    # ---- Owner v9 test pathway (5E f): build flag AND ?v9test=1 on the web; own namespace.
    check(SeasonSimulation.test_pathway_enabled(true,true,"1") and not SeasonSimulation.test_pathway_enabled(false,true,"1") \
            and not SeasonSimulation.test_pathway_enabled(true,false,"1") and not SeasonSimulation.test_pathway_enabled(true,true,"") \
            and not SeasonSimulation.test_pathway_enabled(true,true,"0"),"the pathway needs the preview build flag, a web build and ?v9test=1")
    check(not ProjectSettings.get_setting(SeasonSimulation.TEST_PATHWAY_SETTING,false),"the repository project never carries the pathway flag")
    check(SeasonSimulation.pathway_ruleset(false)==8 and SeasonSimulation.pathway_ruleset(true)==9,"normal play opens and restores at v8; only the pathway at v9")
    check(SeasonSimulation.test_pathway_prefix("survivor-3a",false)=="survivor-3a" and SeasonSimulation.test_pathway_prefix("survivor-3a",true)=="survivor-3a-v9test" \
            and SeasonSimulation.test_pathway_prefix("survivor-3a-v9test",true)=="survivor-3a-v9test","the pathway namespace is separate and stable; normal namespaces are unchanged")
    var normal_ns := LocalSaveProvider.new(LocalDataStore.new("exstore-ns"))
    var test_ns := LocalSaveProvider.new(LocalDataStore.new(SeasonSimulation.test_pathway_prefix("exstore-ns",true)))
    check(test_ns.write(1,v9_save.state,0).status=="valid" and normal_ns.inspect(1).status=="empty","a pathway v9 save never appears in the normal slots")
    test_ns.erase(1)
    for slot in range(1,4):
        provider.erase(slot)
        mp.erase(slot)
    print("Exchange storage checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
