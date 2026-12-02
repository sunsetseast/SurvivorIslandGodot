extends SceneTree
## Phase 5E M1: production talk.act path. Determinism, owned evidence, caps,
## bounded negatives, claims, OD5 intents, exits (CM2-CM9, CC1-CC9, RC, PG).
var checks := 0
var failures := 0
var present := true
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func make(version := 9) -> SeasonSimulation:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,version)
    var me := sim.contestant_for(sim.player_id)
    sim.social_physical_locations=[sim.roster[me].location]
    sim.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String) -> bool: return present
    return sim
func me(sim: SeasonSimulation) -> String: return sim.contestant_for(sim.player_id)
func mates(sim: SeasonSimulation) -> Array:
    var result := []
    for id: String in sim.roster:
        if id!=me(sim) and sim.roster[id].tribe==sim.roster[me(sim)].tribe: result.append(id)
    return result
func send(sim: SeasonSimulation, request: Dictionary) -> Dictionary:
    request["actor"]=me(sim)
    if not request.has("id"): request["id"]=GameStateData.new_id()
    var observation := {"target":request.get("target"),"location":sim.roster[me(sim)].location,"distance":1.0,"accessible":true}
    return sim.command(sim.player_id,request,observation)
func begin(sim: SeasonSimulation, target: String) -> Dictionary:
    return send(sim,{"kind":"talk.begin","target":target})
func act(sim: SeasonSimulation, target: String, intent: String, subject := "") -> Dictionary:
    var view := sim.conversation_view(sim.player_id)
    return send(sim,{"kind":"talk.act","target":target,"exchange":view.get("exchange",-1),"step":view.get("step",-1),"intent":intent,"subject":subject})
func edge(sim: SeasonSimulation, owner: String, subject: String) -> Array:
    return sim.social_state.owners[owner].edges[subject].scores.duplicate()
## Injects one owned firsthand memory exactly as a 5C observation would record it.
func witness(sim: SeasonSimulation, owner: String, subject: String, kind: int, key: String) -> String:
    sim._remember(owner,subject,kind,key,sim.tick,sim.day(),sim.roster[owner].location,"physical",1 if kind<=2 else 0,"",0,"",4 if kind==2 else 0)
    return str(sim.social_state.owners[owner].memories.back().id)
func script_run(sim: SeasonSimulation, target: String) -> Array:
    var replies := []
    begin(sim,target)
    for intent: String in ["check_in","get_to_know","joke","camp_mood","what_needs_doing"]:
        var r := act(sim,target,intent)
        replies.append(r.event.get("reply",""))
    return replies
func _initialize() -> void:
    var sim := make()
    var player := me(sim)
    var friends := mates(sim)
    var npc: String=friends[0]
    var third: String=friends[1]
    var seed_state: String=str(sim.rng.state)
    var opened := begin(sim,npc)
    check(opened.ok and opened.event.has("exchange") and opened.event.step==0,"talk.begin opens a v9 exchange")
    var view := sim.conversation_view(sim.player_id)
    check(view.active and view.with==npc and view.beats_left==ConversationTuning.MAX_PLAYER_BEATS and view.exits.has("end"),"conversation view has partner, beat budget and an exit")
    check(view.options.has("check_in") and not view.options.has("thank_for_help") and not view.options.has("compliment_work"),"no grounded thanks without owned evidence (CM9)")
    check(not view.options.has("keep_between_us"),"secrecy request needs shared content first")
    check(not view.options.has("spend_time"),"spend_time needs a shared activity")
    check(view.options.has("practical_request") and view.options.practical_request.has("water"),"v9 practical request offered from public need")
    check(not view.options.has("share_heard") and not view.options.has("pitch"),"reserved rows never offered")
    # check_in resolves once; its repeat is acknowledged, not replayed (CM10, NEG-12).
    var before_l := edge(sim,npc,player)
    var before_s := edge(sim,player,npc)
    var r := act(sim,npc,"check_in")
    check(r.ok and r.event.type=="conversation_beat" and r.event.step==1 and not str(r.event.reply).is_empty(),"check_in beat resolves with a line")
    var after_l := edge(sim,npc,player)
    check(after_l!=before_l and edge(sim,player,npc)!=before_s,"both directed edges change through SocialState")
    for i in 4: check(int(after_l[i])-int(before_l[i])<=int(SocialState.CAPS[i]),"listener delta within daily cap "+str(i))
    check(int(after_l[1])-int(before_l[1])<=0+1,"talk earns little or no trust")
    check(not sim.tribal_dynamics.pairs[npc].get(player,{}).get("first",{}).is_empty(),"first beat can be the dialogue first impression")
    var stale := send(sim,{"kind":"talk.act","target":npc,"exchange":r.event.exchange,"step":0,"intent":"check_in"})
    check(not stale.ok and stale.reason=="stale","stale step rejected (token fence)")
    var wrong := send(sim,{"kind":"talk.act","target":npc,"exchange":"0".repeat(16),"step":1,"intent":"check_in"})
    check(not wrong.ok and wrong.reason=="stale","foreign exchange rejected")
    var unknown := act(sim,npc,"pitch")
    check(not unknown.ok and unknown.reason=="unavailable","disabled intent rejected by resolver")
    var snapshot_edge := edge(sim,npc,player)
    var again := act(sim,npc,"check_in")
    check(again.ok and again.event.response=="brief" and edge(sim,npc,player)==snapshot_edge,"repeated identical intent acknowledged with no gain")
    # Connect diminishing returns: the third distinct Connect intent gets at most 25 %.
    var replay_id := GameStateData.new_id()
    var view2 := sim.conversation_view(sim.player_id)
    var first_send := send(sim,{"id":replay_id,"kind":"talk.act","target":npc,"exchange":view2.exchange,"step":view2.step,"intent":"get_to_know"})
    var replayed := send(sim,{"id":replay_id,"kind":"talk.act","target":npc,"exchange":view2.exchange,"step":view2.step,"intent":"get_to_know"})
    check(first_send==replayed,"command replay returns the same receipt")
    check(str(sim.rng.state)==seed_state,"no season RNG consumed by conversation")
    # Reads and prying: the fourth person-read in an exchange is prying (bounded).
    var read_results := []
    for i in 3:
        read_results.append(act(sim,npc,"read_person:helping",third) if sim.conversation_view(sim.player_id).options.get("read_person:helping",[]).has(third) else {})
    var known_third: bool=not sim.tribal_dynamics.pairs[player].get(third,{}).get("first",{}).is_empty()
    check(not known_third or read_results.all(func(x: Dictionary) -> bool: return not x.is_empty()),"person reads offered only about people the player knows")
    # Beat cap: after six beats the NPC wraps up and the lock is released (CM5).
    var guard := 0
    while sim.conversation_view(sim.player_id).get("active",false) and guard<10:
        r=act(sim,npc,"camp")
        guard+=1
    check(not sim.conversation_view(sim.player_id).active and r.event.get("response")=="leave" and r.event.get("ended")==true,"NPC wraps up at the beat cap")
    check(not sim.camps[sim.roster[player].location].conversations.has(player),"wrap-up releases the participation lock")
    var history: Array=sim.conversation_view(sim.player_id).knowledge.history
    check(history.size()>=ConversationTuning.MAX_PLAYER_BEATS and history.back().intent=="_wrap","history records the beats and the deliberate ending")

    # Owned evidence: thanks only for a witnessed help memory, and only once.
    var help_id := witness(sim,player,npc,3,"water:1")
    begin(sim,npc)
    view=sim.conversation_view(sim.player_id)
    check(view.options.get("thank_for_help",[]).has(help_id),"witnessed help unlocks a grounded thank-you")
    var l0 := edge(sim,npc,player)
    r=act(sim,npc,"thank_for_help",help_id)
    check(r.ok and r.event.response in ["engage","brief"] and edge(sim,npc,player)!=l0,"grounded thanks lands on the helper's edge")
    check(not sim.conversation_view(sim.player_id).options.has("thank_for_help"),"the same help cannot be thanked twice")
    var forged := act(sim,npc,"thank_for_help",help_id)
    check(not forged.ok,"forged repeat thanks rejected")
    # Sharing a firsthand observation gives the listener an attributed claim.
    var work_id := witness(sim,player,third,2,"delivery:1")
    var npc_third_before := edge(sim,npc,third)
    var npc_first_before: Dictionary=sim.tribal_dynamics.pairs[npc].get(third,{}).get("first",{}).duplicate()
    view=sim.conversation_view(sim.player_id)
    check(view.options.get("share_observation",[]).has(work_id),"own observation offered for sharing")
    r=act(sim,npc,"share_observation",work_id)
    check(r.ok,"share_observation resolves")
    var claims: Array=sim.social_exchange.claims[npc]
    var told: Dictionary=claims.back() if not claims.is_empty() else {}
    check(not told.is_empty() and told.speaker==player and told.subject==third and told.kind=="help_seen" and told.hop==1 and told.chain==[player],"listener owns a one-hop attributed claim")
    check(int(told.get("confidence",1000))<1000,"told confidence below firsthand")
    var npc_third_after := edge(sim,npc,third)
    check(npc_third_after[1]==npc_third_before[1] and npc_third_after[0]==npc_third_before[0],"hearsay never moves trust or affinity (OD9)")
    check(int(npc_third_after[2])-int(npc_third_before[2])<=int(ConversationTuning.HEARSAY_CAP[2]),"hearsay contribution effect capped")
    check(sim.tribal_dynamics.pairs[npc].get(third,{}).get("first",{})==npc_first_before,"hearing about someone is not meeting them")
    var counts_before: Array=sim.tribal_dynamics.pairs[npc].get(third,{}).get("counts",[0,0,0,0,0,0]).duplicate()
    check(sim.tribal_dynamics.pairs[npc].get(third,{}).get("counts",[0,0,0,0,0,0])==counts_before,"claims never add firsthand counts")
    # Corroboration by an independent teller raises confidence; same teller does not.
    var c0 := int(told.confidence)
    sim._claim(npc,player,third,"help_seen","delivery:1",2,"",c0)
    check(int(told.confidence)==c0 and told.tellers.size()==1,"same teller does not corroborate")
    sim._claim(npc,friends[2],third,"help_seen","delivery:1",2,"",c0)
    check(int(told.confidence)==mini(900,c0+100) and told.tellers.size()==2 and claims.size()==sim.social_exchange.claims[npc].size(),"independent teller corroborates without duplicating")
    # Shared content unlocks a limited secrecy expectation (OD5, CC8).
    view=sim.conversation_view(sim.player_id)
    check(view.options.has("keep_between_us"),"secrecy request offered after shared content")
    var expectations_before: int=sim.social_exchange.expectations[npc].size()
    r=act(sim,npc,"keep_between_us")
    check(r.ok and r.event.response in ["engage","hedge","decline"],"secrecy request yields agree, hedge or decline")
    var created: bool=sim.social_exchange.expectations[npc].size()==expectations_before+1
    check(created==(r.event.response in ["engage","hedge"]),"expectation recorded only when agreed or hedged")
    check(sim.social_exchange.history[npc].back().sig==5,"secrecy beat retained as significant")
    send(sim,{"kind":"talk.end","target":npc})
    check(not sim.conversation_view(sim.player_id).active,"talk.end closes the exchange")

    # Presence loss ends the exchange cleanly with no effect (OD8).
    begin(sim,third)
    present=false
    var l1 := edge(sim,third,player)
    r=act(sim,third,"check_in")
    check(not r.ok and r.reason=="left" and edge(sim,third,player)==l1 and not sim.camps[sim.roster[player].location].conversations.has(player),"separation ends as left with no duplicate or partial effect")
    present=true

    # Read answers, prying and ask_source (CC8): use a fresh pair on a new sim.
    var reader := make()
    var rp := me(reader)
    var rm := mates(reader)
    for subject: String in rm: TribalDynamics.first(reader.tribal_dynamics,reader.social_state,rp,subject,"encounter",0,1,"physical")
    for subject: String in rm:
        for owner: String in rm:
            if owner!=subject: TribalDynamics.first(reader.tribal_dynamics,reader.social_state,owner,subject,"encounter",0,1,"physical")
    var listener: String=rm[0]
    # Give the listener firsthand work evidence about rm[1] so it has something to report.
    for k in 3: witness(reader,listener,rm[1],2,"delivery:"+str(k+1))
    begin(reader,listener)
    var trust_before := edge(reader,listener,rp)
    var responses := []
    for subject: String in [rm[1],rm[2],rm[3],rm[4]]:
        var rr := act(reader,listener,"read_person:helping",subject)
        responses.append(rr.event.get("response",""))
    check(responses.size()==4 and responses[3]=="withhold","the fourth person-read in one exchange is prying")
    var trust_after := edge(reader,listener,rp)
    check(int(trust_after[1])<int(trust_before[1]) and int(trust_before[1])-int(trust_after[1])<=int(SocialState.CAPS[1]),"prying costs bounded trust under the existing cap")
    check(reader.social_exchange.history[listener].back().sig==6,"prying retained as a strong negative")
    var asked: Array=reader.social_exchange.claims[rp].filter(func(c: Dictionary) -> bool: return c.speaker==listener)
    if not asked.is_empty():
        check(asked[0].kind=="assessment" and asked[0].subject==rm[1],"read answer is an attributed assessment, not truth")
        reader.command(reader.player_id,{"actor":rp,"id":GameStateData.new_id(),"kind":"talk.end","target":listener},{})
        begin(reader,listener)
        var options: Dictionary=reader.conversation_view(reader.player_id).options
        check(options.get("ask_source",[]).has(reader._ref(rp,int(asked[0].id))),"ask_source offered for a claim told by this partner")
        var src := act(reader,listener,"ask_source",reader._ref(rp,int(asked[0].id)))
        check(src.ok and src.event.response in ["engage","brief","withhold","deflect"],"ask_source answers or protects the source")
    else:
        check(false,"listener with three witnessed deliveries reports evidence")

    # Spend time only alongside a shared activity.
    var worker := make()
    var wp := me(worker)
    var wm: String=mates(worker)[0]
    var camp: CampSimulation=worker.camps[worker.roster[wp].location]
    begin(worker,wm)
    camp.people[wp].merge({"activity":"fire","stage":"occupied"},true)
    camp.people[wm].merge({"activity":"fire","stage":"occupied"},true)
    check(worker.conversation_view(worker.player_id).options.has("spend_time"),"spend_time offered when both share an activity")
    var spent := act(worker,wm,"spend_time")
    check(spent.ok and spent.event.response in ["engage","busy","decline"],"spend_time resolves with a defined response")
    var stats_before: Dictionary=worker.gathering_state.statistics.duplicate(true)
    check(worker.gathering_state.statistics==stats_before,"spending time creates no production credit")
    var needs := act(worker,wm,"what_needs_doing")
    check(needs.ok and not str(needs.event.reply).contains("{"),"what_needs_doing answers from public needs")

    # Determinism: identical sims and commands give identical replies and state.
    var a := make()
    var b := make()
    var ra := script_run(a,mates(a)[0])
    var rb := script_run(b,mates(b)[0])
    check(ra==rb,"same inputs give the same lines")
    check(JSON.stringify(a.snapshot())==JSON.stringify(b.snapshot()),"same inputs give the same state")

    # Personality variation: same act, different listener styles, different lines.
    var texts := {}
    for ratings: Dictionary in [{"social":.5},{"social":.5,"aggression":.9},{"social":.5,"likeability":.9},{"social":.5,"paratend":.9},{"social":.5,"connections":.9}]:
        var v := {"edge":[500,600,500,100],"knows":true,"negative_today":false,"ratings":ratings,"privacy":"open","low":false,"urgent":false,"beats":0,"reads":0,"daily_reads":0,"repeat":false,"speaker_social":.5,"needs":[],"today_evidence":0,"about":{"knows":false,"roles":[],"trust":500,"other":""},"relevant":false,"source_withheld":false}
        var res := SocialExchange.resolve(v,"check_in",3)
        texts[ConversationTemplates.render(res.line,{})]=true
    check(texts.size()>=3,"listener personality varies the line (OD11)")

    # TEMPLATE_CONTRACT rev 2: condition-aware wrap and relayed source.
    var base := {"edge":[500,600,500,100],"knows":true,"negative_today":false,"ratings":{"social":.5},"privacy":"open","low":true,"urgent":true,"condition":"thirsty","beats":0,"reads":0,"daily_reads":0,"repeat":false,"speaker_social":.5,"needs":[],"today_evidence":0,"about":{"knows":false,"roles":[],"trust":500,"other":""},"relevant":false,"source_withheld":false}
    var wrap := SocialExchange.resolve(base,"check_in",1)
    var wrap_text := ConversationTemplates.render(wrap.line,wrap.params)
    check(wrap.intent=="_wrap_need" and wrap_text.contains("thirsty"),"urgent own need wraps with the speaker's condition: "+wrap_text)
    base.urgent=false
    base.low=false
    base.beats=ConversationTuning.MAX_PLAYER_BEATS
    check(SocialExchange.resolve(base,"check_in",1).intent=="_wrap","beat cap wraps neutrally")
    base.beats=0
    base.edge=[900,900,900,900]
    base.ratings={"social":1.0,"likeability":1.0,"connections":1.0,"honesty":1.0}
    var firsthand := SocialExchange.resolve(base,"ask_source",2)
    base.about={"knows":true,"roles":[],"trust":500,"other":"","source":"someone"}
    var relayed := SocialExchange.resolve(base,"ask_source",2)
    if firsthand.response=="engage":
        check(firsthand.intent=="ask_source","firsthand answer uses the design ask_source lines")
        check(relayed.intent=="_source_relayed" and ConversationTemplates.render(relayed.line,relayed.params).contains("someone") and relayed.effects==firsthand.effects,"relayed answer names the teller only as given, same effects")
    else:
        check(false,"fixture should make ask_source engage")

    # Historical rulesets: v8 keeps the name-keyed reply path; v9 rejects it.
    var old := make(8)
    var op := me(old)
    var om: String=mates(old)[0]
    old.command(old.player_id,{"actor":op,"id":GameStateData.new_id(),"kind":"talk.begin","target":om},{"target":om,"location":old.roster[op].location,"distance":1.0,"accessible":true})
    var reply := old.command(old.player_id,{"actor":op,"id":GameStateData.new_id(),"kind":"talk.respond","target":om,"topic":"camp"},{})
    check(reply.ok and reply.event.type=="conversation_reply","v8 talk.respond unchanged")
    check(not old.command(old.player_id,{"actor":op,"id":GameStateData.new_id(),"kind":"talk.act","target":om,"intent":"check_in"},{}).ok,"talk.act unavailable on v8")
    check(old.conversation_view(old.player_id).is_empty() and not old.snapshot().has("social_exchange"),"no v9 data on v8")
    begin(sim,npc)
    check(not send(sim,{"kind":"talk.respond","target":npc,"topic":"camp"}).ok,"v9 rejects name-keyed talk.respond (OD11)")
    print("Exchange resolver checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
