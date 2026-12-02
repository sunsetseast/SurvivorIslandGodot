extends SceneTree
## Phase 5E M2 player conversation engine: choices and subject labels, clock
## modes (OD1, TM1-TM5), no pause or lock in v9, closes, bystanders and
## `nearby`, CM10 recall and follow-ups, CC8 spend_time span.
var checks := 0
var failures := 0
var seen_by := {} # owner -> visible (default true)
var finished := false
## Watchdog: a script error aborts _initialize without quitting, which used to
## leave the test hanging. Any frame reached before the end fails loudly instead.
func _process(_delta: float) -> bool:
    if not finished:
        printerr("FAIL: engine test aborted before finishing (see SCRIPT ERROR above)")
        quit(1)
    return finished
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func make() -> SeasonSimulation:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,ConversationTuning.RULESET_VERSION)
    sim.social_physical_locations=[sim.roster[me(sim)].location]
    sim.dynamics_observer=func(a: String,b: String,_l: String,_m: String) -> bool: return seen_by.get(a,true) and seen_by.get(b,true)
    return sim
func me(sim: SeasonSimulation) -> String: return sim.contestant_for(sim.player_id)
func mates(sim: SeasonSimulation) -> Array:
    var result := []
    for id: String in sim.roster:
        if id!=me(sim) and sim.roster[id].tribe==sim.roster[me(sim)].tribe: result.append(id)
    return result
func send(sim: SeasonSimulation, request: Dictionary) -> Dictionary:
    request["actor"]=me(sim)
    request["id"]=GameStateData.new_id()
    return sim.command(sim.player_id,request,{"target":request.get("target"),"location":sim.roster[me(sim)].location,"distance":1.0,"accessible":true})
func act(sim: SeasonSimulation, intent: String, subject := "") -> Dictionary:
    var view := sim.conversation_view(sim.player_id)
    return send(sim,{"kind":"talk.act","target":view.with,"exchange":view.exchange,"step":view.step,"intent":intent,"subject":subject})
func edge(sim: SeasonSimulation, owner: String, subject: String) -> Array:
    return sim.social_state.owners[owner].edges[subject].scores.duplicate()
func session_for(sim: SeasonSimulation) -> LocalGameSession:
    var observer: Callable=sim.dynamics_observer # bind_physical_location clears it
    var session := LocalGameSession.new(sim,sim.player_id)
    session.bind_physical_location(sim.roster[me(sim)].location)
    session.bind_dynamics_observer(observer)
    return session
func ticks_after(session: LocalGameSession, seconds: float) -> int:
    var start := session.current_tick()
    for i in roundi(seconds/.25): session.step(.25)
    return session.current_tick()-start
func _initialize() -> void:
    var sim := make()
    var player := me(sim)
    var m := mates(sim)
    var npc: String=m[0]

    # ---- Choices: engine-built, labelled from the player's own facts only.
    sim._remember(player,npc,3,"water:1",sim.tick,sim.day(),sim.roster[player].location,"physical",0,"",0,"",0)
    sim._remember(player,m[1],2,"delivery:1",sim.tick,sim.day(),sim.roster[player].location,"physical",1,"",0,"",4)
    for subject: String in m: TribalDynamics.first(sim.tribal_dynamics,sim.social_state,player,subject,"encounter",0,1,"physical")
    send(sim,{"kind":"talk.begin","target":npc})
    var view := sim.conversation_view(sim.player_id)
    check(view.transcript.size()==1 and view.transcript[0].intent=="_greet" and not str(view.transcript[0].text).is_empty(),"a conversation opens with the partner's line, never empty")
    var choices: Array=view.choices
    var intents := choices.map(func(c: Dictionary) -> String: return c.intent)
    check(intents.size()==view.options.size() and intents.all(func(i: String) -> bool: return view.options.has(i)),"choices cover exactly the offered options")
    var ok_labels := true
    for c: Dictionary in choices:
        ok_labels=ok_labels and c.label==ConversationLines.OPTION_LABELS[c.intent] and c.category==ConversationCatalog.INTENTS[c.intent].category
        for s: Dictionary in c.subjects: ok_labels=ok_labels and not s.label.is_empty() and not s.label.contains("{") and s.ref in view.options[c.intent]
    check(ok_labels,"labels from ConversationLines; every subject labelled and offered")
    var thank: Dictionary=choices.filter(func(c: Dictionary) -> bool: return c.intent=="thank_for_help")[0]
    check(thank.subjects[0].label=="the water run (day 1)","owned memory described from the player's own memory")
    var share: Dictionary=choices.filter(func(c: Dictionary) -> bool: return c.intent=="share_observation")[0]
    check(share.subjects[0].label==str(sim.roster[m[1]].name)+" and the materials (day 1)","observation about a third person names them publicly")
    var read: Dictionary=choices.filter(func(c: Dictionary) -> bool: return c.intent=="read_person:trust")[0]
    check(read.subjects.all(func(s: Dictionary) -> bool: return s.label==str(sim.roster[s.ref].name)),"person subjects use public names")
    var order := ConversationCatalog.CATEGORIES
    var sorted_ok := true
    for i in range(1,choices.size()):
        var a: Dictionary=choices[i-1]
        var b: Dictionary=choices[i]
        if a.follow_up==b.follow_up and order.find(a.category)>order.find(b.category): sorted_ok=false
        if not a.follow_up and b.follow_up: sorted_ok=false
    check(sorted_ok,"choices ordered: follow-ups, then category order")
    act(sim,"check_in")
    view=sim.conversation_view(sim.player_id)
    var expected: Array=ConversationCatalog.INTENTS.check_in.follow_ups.filter(func(i: String) -> bool: return view.options.has(i))
    var flagged: Array=view.choices.filter(func(c: Dictionary) -> bool: return c.follow_up).map(func(c: Dictionary) -> String: return c.intent)
    check(flagged==view.follow_ups and not flagged.is_empty() and flagged.all(func(i: String) -> bool: return i in expected),"CM10: follow-ups of the last beat lead the list")
    check(view.choices[0].follow_up,"first choice is a follow-up")

    # ---- Bystanders and nearby (open beats only, once per exchange).
    check(view.nearby,"nearby when tribemates can see the pair")
    var watchers := m.slice(1)
    var sighted := watchers.filter(func(w: String) -> bool: return sim.social_exchange.sightings[w].size()==1 and sim.social_exchange.sightings[w][0].a==player and sim.social_exchange.sightings[w][0].b==npc)
    check(sighted.size()==watchers.size(),"every tribemate who could see records one sighting")
    check(sim.social_exchange.sightings[player].is_empty() and sim.social_exchange.sightings[npc].is_empty(),"participants do not sight themselves")
    act(sim,"joke")
    check(watchers.all(func(w: String) -> bool: return sim.social_exchange.sightings[w].size()==1 and int(sim.social_exchange.sightings[w][0].count)==1),"one sighting per exchange, not per beat")
    var listener: String=m[2]
    var kv := sim.knowledge_view(listener,player,"read_person:close_with",npc,{"beats":0,"reads":0,"privacy":"open","source_withheld":false})
    check(kv.about.other==player,"a bystander can later say who the pair talks with")
    send(sim,{"kind":"talk.end","target":npc})
    view=sim.conversation_view(sim.player_id)
    check(not view.active and view.closed=={"with":npc,"status":"ended","by":"player"},"talk.end reports closed: ended")
    send(sim,{"kind":"talk.begin","target":npc})
    check(not sim.conversation_view(sim.player_id).has("closed"),"closed note clears on the next conversation")
    act(sim,"check_in")
    check(watchers.all(func(w: String) -> bool: return sim.social_exchange.sightings[w].size()==1 and int(sim.social_exchange.sightings[w][0].count)==2),"a new exchange increments the same sighting row")
    send(sim,{"kind":"talk.end","target":npc})
    var quiet := make()
    var qp := me(quiet)
    var qm := mates(quiet)
    for subject: String in qm: TribalDynamics.first(quiet.tribal_dynamics,quiet.social_state,qp,subject,"encounter",0,1,"physical")
    for w: String in qm.slice(1): seen_by[w]=false
    send(quiet,{"kind":"talk.begin","target":qm[0]})
    check(not quiet.conversation_view(quiet.player_id).nearby,"not nearby when nobody else can see")
    act(quiet,"check_in")
    check(qm.slice(1).all(func(w: String) -> bool: return quiet.social_exchange.sightings[w].is_empty()),"unseen conversations leave no sighting")
    seen_by.clear()
    send(quiet,{"kind":"talk.end","target":qm[0]})
    send(quiet,{"kind":"talk.begin","target":qm[0]})
    act(quiet,"read_person:close_with",qm[2])
    check(qm.slice(1).all(func(w: String) -> bool: return quiet.social_exchange.sightings[w].is_empty()),"aside beats are not overheard (OD2)")
    send(quiet,{"kind":"talk.end","target":qm[0]})

    # ---- Separation closes cleanly from the world tick (OD8).
    send(sim,{"kind":"talk.begin","target":npc})
    # OD8 covers movement only: camp and gathering actions stay refused while
    # talking, with no cost and no state change (UI_CONTRACT §3.2).
    var frozen := JSON.stringify(sim.snapshot())
    var drink := send(sim,{"kind":"camp.drink","expected_revision":sim.revision})
    var gather := send(sim,{"kind":"gather.start","expected_revision":sim.revision,"site":"materials"})
    var rest := send(sim,{"kind":"camp.start","expected_revision":sim.revision,"site":"shelter"})
    check(not drink.ok and not gather.ok and not rest.ok and drink.reason=="unavailable" and gather.reason=="unavailable" and rest.reason=="unavailable","drink, rest and gather are refused during a v9 talk")
    check(JSON.stringify(sim.snapshot())==frozen,"refused actions cost nothing and change nothing")
    seen_by[npc]=false
    var l0 := edge(sim,npc,player)
    sim.advance(sim.roster[player].location)
    seen_by.clear()
    view=sim.conversation_view(sim.player_id)
    check(not view.active and view.closed.status=="left" and edge(sim,npc,player)==l0,"walking away ends as left with no effect")
    check(not sim.camps[sim.roster[player].location].conversations.has(player),"separation releases the participation lock")
    check(send(sim,{"kind":"camp.stop","expected_revision":sim.revision}).ok,"after walking away, camp actions are accepted again")

    # ---- Clock modes (OD1, TM1-TM5): rates follow ConversationTuning.
    var csim := make()
    var cp := me(csim)
    var session := session_for(csim)
    check(session.clock_mode()==ConversationTuning.DEFAULT_CLOCK_MODE and ConversationTuning.DEFAULT_CLOCK_MODE=="relaxed","Relaxed is the provisional default")
    check(not session.set_clock_mode("turbo") and session.clock_mode()=="relaxed","unknown clock mode rejected")
    var free := ticks_after(session,8.0)
    var cmate: String=mates(csim)[0]
    session.observe_talk(cmate,1.0,true)
    check(session.submit({"id":GameStateData.new_id(),"actor":cp,"kind":"talk.begin","target":cmate}).ok,"session opens a v9 conversation")
    check(session.in_conversation() and not session.paused,"v9 conversation does not pause the world")
    var relaxed := ticks_after(session,8.0)
    session.set_clock_mode("live")
    var live := ticks_after(session,8.0)
    session.set_clock_mode("held")
    var held := ticks_after(session,8.0)
    print("Clock ticks per 8 s: outside=",free," relaxed=",relaxed," live=",live," held=",held)
    check(free==32 and live==32,"Live runs at full speed, like no conversation")
    check(relaxed==roundi(32*float(ConversationTuning.CLOCK_MODES.relaxed.k)),"Relaxed runs at k of full speed")
    check(held==0,"Held stops time-driven advance")
    var cv := session.conversation_view()
    var before := session.current_tick()
    session.submit({"id":GameStateData.new_id(),"actor":cp,"kind":"talk.act","target":cmate,"exchange":cv.exchange,"step":cv.step,"intent":"check_in","subject":""})
    check(session.current_tick()-before==int(ConversationTuning.CLOCK_MODES.held.charge),"Held advances a fixed charge per act")
    check(not session.conversation_view().has("knowledge") or session.conversation_view().knowledge.values().all(func(v: Array) -> bool: return v.is_empty()),"session view never carries knowledge (OD10)")
    session.set_clock_mode("relaxed")
    session.submit({"id":GameStateData.new_id(),"actor":cp,"kind":"talk.end","target":cmate})
    check(ticks_after(session,8.0)==free,"clock returns to normal after the conversation")
    var old := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    check(LocalGameSession.new(old,old.player_id).conversation_view().is_empty(),"no conversation view below v9")

    # ---- CM10 recall: next day, the partner refers back once.
    var rsim := make()
    var rp := me(rsim)
    var rn: String=mates(rsim)[0]
    send(rsim,{"kind":"talk.begin","target":rn})
    check(str(send(rsim,{"kind":"talk.end","target":rn}).get("event",{}).get("type",""))=="conversation_closed","fresh pair opens without recall")
    send(rsim,{"kind":"talk.begin","target":rn})
    act(rsim,"get_to_know")
    send(rsim,{"kind":"talk.end","target":rn})
    var start_day := rsim.day()
    var guard := 0
    while rsim.day()==start_day and guard<20000:
        rsim.advance(rsim.roster[rp].location)
        guard+=1
    check(guard<20000,"tick guard: a new day arrives within 20000 ticks")
    var opened := send(rsim,{"kind":"talk.begin","target":rn})
    check(opened.ok and bool(opened.event.recall) and str(opened.event.reply).contains(ConversationLines.OPTION_LABELS.get_to_know),"CM10: the partner recalls the last topic on a later day")
    check(rsim.conversation_view(rsim.player_id).transcript[0].intent=="_recall","recall shown as the partner's opener")
    send(rsim,{"kind":"talk.end","target":rn})
    var again := send(rsim,{"kind":"talk.begin","target":rn})
    check(not bool(again.event.recall) and rsim.conversation_view(rsim.player_id).transcript[0].intent=="_greet","recall happens at most once a day; otherwise the partner greets")
    send(rsim,{"kind":"talk.end","target":rn})

    # ---- CC8 spend_time: a bounded span; effect only if it completes.
    var outcomes := {}
    for attempt in ["complete","separated","held"]:
        var ssim := make()
        var sp := me(ssim)
        var camp: CampSimulation=ssim.camps[ssim.roster[sp].location]
        var partner := ""
        for candidate: String in mates(ssim):
            camp.people[sp].merge({"activity":"fire","stage":"occupied"},true)
            camp.people[candidate].merge({"activity":"fire","stage":"occupied"},true)
            send(ssim,{"kind":"talk.begin","target":candidate})
            check(ssim.conversation_view(ssim.player_id).options.has("spend_time"),"spend_time offered when working side by side")
            var engaged := false
            if attempt=="held":
                var hs := session_for(ssim)
                hs.set_clock_mode("held")
                var v := hs.conversation_view()
                var e0 := edge(ssim,candidate,sp)
                var r := hs.submit({"id":GameStateData.new_id(),"actor":sp,"kind":"talk.act","target":candidate,"exchange":v.exchange,"step":v.step,"intent":"spend_time","subject":""})
                engaged=r.event.response=="engage"
                if engaged:
                    outcomes[attempt]=edge(ssim,candidate,sp)!=e0 and hs.conversation_view().transcript.back().intent=="_span_end"
            else:
                var e1 := edge(ssim,candidate,sp)
                var r2 := act(ssim,"spend_time")
                engaged=r2.event.response=="engage"
                if engaged:
                    check(edge(ssim,candidate,sp)==e1,"no effect when the span starts")
                    for i in ConversationTuning.SPEND_TIME_SPAN_TICKS-1:
                        if attempt=="separated" and i==10: seen_by[candidate]=false
                        ssim.advance(ssim.roster[sp].location)
                    var mid := edge(ssim,candidate,sp)
                    ssim.advance(ssim.roster[sp].location)
                    seen_by.clear()
                    var after := edge(ssim,candidate,sp)
                    if attempt=="complete":
                        for i in 50: ssim.advance(ssim.roster[sp].location)
                        outcomes[attempt]=mid==e1 and after!=e1 and edge(ssim,candidate,sp)==after and ssim.conversation_view(ssim.player_id).transcript.back().intent=="_span_end"
                    else:
                        outcomes[attempt]=after==e1 and ssim.conversation_view(ssim.player_id).closed.status=="left"
            if engaged:
                partner=candidate
                break
            send(ssim,{"kind":"talk.end","target":candidate})
        check(not partner.is_empty(),"some tribemate accepts spend_time ("+attempt+")")
    check(outcomes.get("complete",false),"completed span lands its effect exactly once with a closing line")
    check(outcomes.get("separated",false),"separating mid-span ends the exchange with no span effect")
    check(outcomes.get("held",false),"Held completes the span by the act itself")
    print("Exchange engine checks: ",checks," failures: ",failures)
    finished=true
    quit(1 if failures else 0)
