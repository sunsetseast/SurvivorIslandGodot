extends SceneTree
## Phase 5E M3 evidence (NI4, NI7, NI9, NI12, NI13, CM10, SP4): six-seed paired
## v8/v9 runs (seeds 42/91/177 x 2 and 3 tribes, 9000 ticks each), all camps
## abstract. The human slot is driven by a test proxy that picks camp
## activities like an NPC (separate RNG, identical in both runs) and answers
## approach cards by a keyed policy, so the human is a comparable candidate.
## Reports approaches per day against the 3-4 target; nothing is asserted about
## the count itself (a target, not a quota).
var checks := 0
var failures := 0
var finished := false
func _process(_delta: float) -> bool:
    if not finished:
        printerr("FAIL: initiative report aborted before finishing (see SCRIPT ERROR above)")
        quit(1)
    return finished
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func make(catalog: SurvivorContestantCatalog, count_value: int, seed_value: int, version: int) -> SeasonSimulation:
    var division := SurvivorSeasonConfiguration.new()
    division.seed_value=seed_value
    division.count=count_value
    division.assign(catalog)
    var setup := SurvivorNewSeasonSetup.new()
    setup.selected_id=1
    var config := division.configuration(catalog,setup)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),seed_value)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,version)
    return sim
func me(sim: SeasonSimulation) -> String: return sim.contestant_for(sim.player_id)
## The human proxy: same activity chooser as an NPC, its own RNG stream.
func proxy(sim: SeasonSimulation, proxy_rng: RandomNumberGenerator) -> void:
    var human := me(sim)
    var camp: CampSimulation=sim.camps[sim.roster[human].location]
    if int(sim.conditions[human].hydration)<=75*LivingCampRules.SCALE and not camp.conversations.has(human): sim.drink_canteen(human)
    if camp.people[human].stage!="occupied" and not camp.conversations.has(human):
        # Water runs need the player's own well commands; the proxy only sits,
        # tends, works and rests like any camp member.
        var profile: Dictionary=sim._profiles[human].duplicate()
        profile["water_available"]=false
        camp.schedule(human,sim.tick,false,proxy_rng,sim.conditions[human],profile)
func deliveries(sim: SeasonSimulation) -> int:
    var total := 0
    for row: Dictionary in sim.gathering_state.statistics.values():
        for amount: Variant in row.delivered.values(): total+=int(amount)
    return total
func answer_policy(token: String) -> Array:
    var h := token.sha256_text().left(6).hex_to_int()
    var answer: String="accept" if h%10<7 else "later" if h%10<9 else "brush_off"
    # Reading delay 0-39 ticks (up to 10 s Live); one card in ten is left
    # unanswered so the lapse path runs naturally.
    return [answer,(h/10)%40 if (h/400)%10!=0 else 1000]
## The proxy as a talking player: on an accepted card it answers an open practical
## request (keyed agree/decline/defer), then takes 1-3 keyed beats from the offered
## choices and ends. NPC-NPC exchanges run 2-4 beats, so a proxy that ended every
## talk at once could never build the trust a listener needs (share_news, NEWS_TRUST).
func converse(sim: SeasonSimulation, human: String, npc: String, token: String, requests: Dictionary) -> void:
    var h := token.sha256_text().right(8).hex_to_int()
    var view := sim.conversation_view(sim.player_id,false)
    if view.has("request"):
        var choice: String=["agree","decline","defer"][h%3]
        var answered := sim.command(sim.player_id,{"actor":human,"id":GameStateData.new_id(),"kind":"talk.request","target":npc,"exchange":view.exchange,"answer":choice},{})
        if answered.ok: requests[answered.event.outcome]=int(requests.get(answered.event.outcome,0))+1
    for k in 1+(h/3)%3:
        view=sim.conversation_view(sim.player_id,false)
        if not view.get("active",false) or view.choices.is_empty(): break
        var pick: Dictionary=view.choices[(h/9+k)%view.choices.size()]
        var ref: String="" if pick.subjects.is_empty() else str(pick.subjects[0].ref)
        sim.command(sim.player_id,{"actor":human,"id":GameStateData.new_id(),"kind":"talk.act","target":npc,"exchange":view.exchange,"step":view.step,"intent":pick.intent,"subject":ref},{})
    if sim.conversation_view(sim.player_id,false).get("active",false):
        sim.command(sim.player_id,{"actor":human,"id":GameStateData.new_id(),"kind":"talk.end","target":npc},{})
func run(catalog: SurvivorContestantCatalog, count_value: int, seed_value: int, idle_human := false) -> Dictionary:
    var v8 := make(catalog,count_value,seed_value,8)
    var sim := make(catalog,count_value,seed_value,9)
    var rng8 := RandomNumberGenerator.new()
    var rng9 := RandomNumberGenerator.new()
    rng8.seed=seed_value*31+7
    rng9.seed=seed_value*31+7
    var human := me(sim)
    var empty: Array[String]=[]
    var cost8 := 0
    var cost9 := 0
    var spikes8 := 0
    var spikes9 := 0
    var worst8 := 0
    var worst9 := 0
    var max_pending := 0
    var seen_token := ""
    var offered_at := 0
    var last_id := {}
    var per_day := {}
    var targets := {} # initiations received per contestant (NI7)
    var motives := {}
    var outcomes := {}
    var human_free := 0
    var requests := {}
    for i in 9000:
        if not idle_human:
            proxy(v8,rng8)
            proxy(sim,rng9)
        var started := Time.get_ticks_usec()
        v8.advance_locations(empty)
        var spent := Time.get_ticks_usec()-started
        cost8+=spent
        worst8=maxi(worst8,spent)
        if spent>5000: spikes8+=1
        started=Time.get_ticks_usec()
        sim.advance_locations(empty)
        spent=Time.get_ticks_usec()-started
        cost9+=spent
        worst9=maxi(worst9,spent)
        if spent>5000: spikes9+=1
        var day := sim.day()
        if not per_day.has(day): per_day[day]={"to_human":0,"npc_npc":0,"answers":{},"ticks":0,"night_ticks":0}
        per_day[day].ticks+=1
        if SocialInitiative.period(sim)=="night": per_day[day].night_ticks+=1
        max_pending=maxi(max_pending,sim.social_exchange.invitations.size())
        if SocialInitiative.available(sim,human): human_free+=1
        var invitation: Dictionary=sim.social_exchange.invitations.get(human,{})
        var view := sim.conversation_view(sim.player_id,false)
        if not invitation.is_empty():
            var token: String=view.invitation.token
            if token!=seen_token:
                seen_token=token
                offered_at=sim.tick
                per_day[day].to_human+=1
                motives[invitation.m]=int(motives.get(invitation.m,0))+1
            var policy := answer_policy(token)
            if sim.tick-offered_at>=int(policy[1]):
                var result := sim.command(sim.player_id,{"actor":human,"id":GameStateData.new_id(),"kind":"talk.answer","target":invitation.from,"token":token,"answer":policy[0]},{})
                if result.ok and policy[0]=="accept": converse(sim,human,invitation.from,token,requests)
        for owner: String in sim.social_exchange.recent:
            for row: Dictionary in sim.social_exchange.recent[owner]:
                if int(row.id)<=int(last_id.get(owner,0)): continue
                last_id[owner]=int(row.id)
                outcomes[row.a]=int(outcomes.get(row.a,0))+1
                targets[row.to]=int(targets.get(row.to,0))+1
                if row.a=="exchange":
                    per_day[day].npc_npc+=1
                    motives["npc:"+str(row.m)]=int(motives.get("npc:"+str(row.m),0))+1
                elif row.to==human:
                    per_day[day].answers[row.a]=int(per_day[day].answers.get(row.a,0))+1
    # NI7 parity: the human's received initiations vs the mean NPC tribemate's.
    var mates := []
    for id: String in sim.roster:
        if id!=human and sim.roster[id].tribe==sim.roster[human].tribe: mates.append(int(targets.get(id,0)))
    var mean_npc := 0.0
    for v: int in mates: mean_npc+=v
    mean_npc/=maxf(1,mates.size())
    # CM10 repetition: same pair, same intent, identical consecutive line ref.
    var repeats := 0
    var pairs := 0
    for owner: String in sim.social_exchange.history:
        var last := {}
        for row: Dictionary in sim.social_exchange.history[owner]:
            if row.speaker==owner or str(row.line).is_empty(): continue
            var key: String=str(row.with)+":"+str(row.intent)
            if last.has(key):
                pairs+=1
                if last[key]==row.line: repeats+=1
            last[key]=row.line
    var edges := 0
    for owner: String in sim.social_state.owners:
        for subject: String in sim.social_state.owners[owner].edges:
            if sim.social_state.owners[owner].edges[subject].scores!=v8.social_state.owners[owner].edges[subject].scores: edges+=1
    var started_save := Time.get_ticks_usec()
    var encoded := SaveCodec.encode(sim.snapshot(),1,100)
    var save_usec := Time.get_ticks_usec()-started_save
    var decoded := SaveCodec.decode(encoded)
    check(decoded.status=="valid","v9 save valid after 9000 ticks (tribes=%d seed=%d)" % [count_value,seed_value])
    check(max_pending<=ConversationTuning.MAX_ACTIVE_PLAYER_INVITATIONS,"never more than one pending invitation for the human (NI4)")
    var restored := SeasonSimulation.restore(decoded.state,false)
    check(JSON.stringify(restored.snapshot().social_exchange)==JSON.stringify(sim.snapshot().social_exchange),"initiative state round-trips")
    var objective8 := v8.snapshot()
    var objective9 := sim.snapshot()
    var drift := false
    for key: String in ["gathering_state","water_state","conditions","world"]:
        if JSON.stringify(objective8[key])!=JSON.stringify(objective9[key]): drift=true
    return {"per_day":per_day,"to_human_mean":0.0,"human_targets":int(targets.get(human,0)),"npc_targets_mean":mean_npc,"motives":motives,"outcomes":outcomes,
        "v8_us":cost8/9000.0,"v9_us":cost9/9000.0,"spikes":[spikes8,spikes9],"worst_us":worst9,"bytes":[SaveCodec.encode(v8.snapshot(),1,100).length(),encoded.length()],
        "save_usec":save_usec,"edges_changed":edges,"repeats":[repeats,pairs],"objective_drift":drift,"worst8":worst8,"deliveries":[deliveries(v8),deliveries(sim)],"human_free":human_free,"requests":requests,"rng_equal":objective8.rng_state==objective9.rng_state}
## Varied personalities (keyed hash, group totals kept at 25): with every
## attribute at 5 all NPCs share one social drive and only default lines fire.
func varied_catalog() -> SurvivorContestantCatalog:
    OpeningFixture.catalog()
    var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SurvivorContestantCatalog.PRIVATE_PATH))
    for entry: Dictionary in data.entries:
        for group: Dictionary in SurvivorContestantCatalog.GROUPS.values():
            var keys: Array=group.keys()
            for i in range(0,keys.size()-1,2):
                var d: int=SocialExchange.roll("fixture",str(entry.id)+":"+str(keys[i]))%4
                entry.attributes[keys[i]]=5+d
                entry.attributes[keys[i+1]]=5-d
    var file := FileAccess.open(SurvivorContestantCatalog.PRIVATE_PATH,FileAccess.WRITE)
    file.store_string(JSON.stringify(data))
    file.close()
    return SurvivorContestantCatalog.new()
func _initialize() -> void:
    var catalog := varied_catalog()
    check(catalog.available,"varied fixture catalog is valid (group totals kept)")
    var daily := []
    var totals := {"repeats":0,"pairs":0}
    for count_value in [2,3]:
        for seed_value in [42,91,177]:
            var r := run(catalog,count_value,seed_value)
            var days := []
            for day: int in r.per_day:
                var row: Dictionary=r.per_day[day]
                days.append("d%d:%d->human,%d npc-npc,%s,%dt,%dnight" % [day,row.to_human,row.npc_npc,JSON.stringify(row.answers),row.ticks,row.night_ticks])
                # An ordinary camp day is a full day (not the partial last one).
                if row.ticks>=2000: daily.append(int(row.to_human))
            totals.repeats+=int(r.repeats[0])
            totals.pairs+=int(r.repeats[1])
            print("REPORT tribes=%d seed=%d v8_us=%.1f v9_us=%.1f spikes(>5ms)=%s worst_us(v8/v9)=%d/%d deliveries(v8/v9)=%s bytes=%s save_usec=%d edges_changed=%d human_targets=%d npc_target_mean=%.1f objective_drift=%s rng_equal=%s human_available_ticks=%d" % [count_value,seed_value,r.v8_us,r.v9_us,str(r.spikes),r.worst8,r.worst_us,str(r.deliveries),str(r.bytes),r.save_usec,r.edges_changed,r.human_targets,r.npc_targets_mean,str(r.objective_drift),str(r.rng_equal),r.human_free])
            print("REPORT   days ",", ".join(days))
            print("REPORT   motives ",JSON.stringify(r.motives)," outcomes ",JSON.stringify(r.outcomes)," cm10 repeats ",r.repeats[0],"/",r.repeats[1]," requests ",JSON.stringify(r.requests))
    var quiet := run(catalog,2,42,true)
    var npc_total := 0
    var quiet_total := 0
    for day: int in quiet.per_day: quiet_total+=int(quiet.per_day[day].npc_npc)
    var base := run(catalog,2,42)
    for day: int in base.per_day: npc_total+=int(base.per_day[day].npc_npc)
    print("REPORT NI13 seed=42 tribes=2 npc-npc exchanges with human active=%d, with human absent from camp life=%d" % [npc_total,quiet_total])
    check(quiet_total>0,"NPC-NPC exchanges occur with the human absent (NI13)")
    var sum := 0
    for v: int in daily: sum+=v
    print("REPORT approaches to the human per full camp day: ",daily," mean=%.2f target=%s" % [float(sum)/maxf(1,daily.size()),str(ConversationTuning.APPROACH_TARGET_PER_DAY)])
    print("REPORT CM10 identical consecutive line for same pair+intent: %d of %d" % [totals.repeats,totals.pairs])
    print("Initiative report checks: ",checks," failures: ",failures)
    finished=true
    quit(1 if failures else 0)
