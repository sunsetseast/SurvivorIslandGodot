extends SceneTree
## Phase 5E M3 NPC social initiative: motives from the NPC's own facts (NI1,
## NEG-4), pool (NI6), spacing and suppression (NI10), rejection memory (NI11),
## activity profiles (NI14), approach card answers and lapse (CP1, CC7, AS6),
## Held (TM3), NPC-NPC exchanges with bystanders (NI8, CM5, BY6), familiarity,
## and save/load mid-invitation and mid-conversation (NI2, CP4, TM4).
var checks := 0
var failures := 0
var finished := false
## Watchdog: a script error aborts _initialize without quitting; fail loudly.
func _process(_delta: float) -> bool:
    if not finished:
        printerr("FAIL: initiative test aborted before finishing (see SCRIPT ERROR above)")
        quit(1)
    return finished
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func make(profile := "quiet") -> SeasonSimulation:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,2)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,ConversationTuning.RULESET_VERSION)
    sim.initiative_profile=profile
    observe(sim)
    return sim
func observe(sim: SeasonSimulation) -> void:
    sim.social_physical_locations=[sim.roster[me(sim)].location]
    sim.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String) -> bool: return true
func me(sim: SeasonSimulation) -> String: return sim.contestant_for(sim.player_id)
func mates(sim: SeasonSimulation) -> Array:
    var result := []
    for id: String in sim.roster:
        if id!=me(sim) and sim.roster[id].tribe==sim.roster[me(sim)].tribe and sim.roster[id].controller=="ai": result.append(id)
    return result
func send(sim: SeasonSimulation, request: Dictionary, id := "") -> Dictionary:
    request["actor"]=me(sim)
    request["id"]=GameStateData.new_id() if id.is_empty() else id
    return sim.command(sim.player_id,request,{"target":request.get("target"),"location":sim.roster[me(sim)].location,"distance":1.0,"accessible":true})
func intend(sim: SeasonSimulation, npc: String, target: String, motive := "get_acquainted", evidence := "") -> void:
    sim.social_exchange.intentions[npc]={"m":motive,"to":target,"st":"seek","ev":"d"+str(sim.day()) if evidence.is_empty() else evidence,"s":"","at":sim.tick,"n":0,"r":-1,"day":sim.day()}
func invite(sim: SeasonSimulation, npc: String, motive := "get_acquainted") -> Dictionary:
    intend(sim,npc,me(sim),motive)
    sim._intention_try(npc)
    return sim.conversation_view(sim.player_id).get("invitation",{})
func answer(sim: SeasonSimulation, npc: String, choice: String, id := "") -> Dictionary:
    var view := sim.conversation_view(sim.player_id)
    return send(sim,{"kind":"talk.answer","target":npc,"token":view.get("invitation",{}).get("token",""),"answer":choice},id)
func motive_ids(sim: SeasonSimulation, npc: String, target: String, near := true) -> Array:
    return SocialInitiative.motives(sim,npc,target,near).map(func(m: Dictionary) -> String: return m.m)
func edge(sim: SeasonSimulation, owner: String, subject: String) -> Array:
    return sim.social_state.owners[owner].edges[subject].scores.duplicate()
func advance(sim: SeasonSimulation, ticks: int) -> void:
    for i in ticks: sim.advance(sim.roster[me(sim)].location)
func state(sim: SeasonSimulation) -> String: return JSON.stringify(sim.snapshot())
## Opens an accepted NPC practical request to the player; returns [asker, category] or [].
func open_request(sim: SeasonSimulation) -> Array:
    for id: String in mates(sim):
        var shortfall := SocialInitiative.practical_need(sim,id,me(sim))
        if shortfall.is_empty(): continue
        intend(sim,id,me(sim),"practical")
        sim.social_exchange.intentions[id].s=str(shortfall.category)
        sim._intention_try(id)
        answer(sim,id,"accept")
        return [id,str(shortfall.category)] if sim.conversation_view(sim.player_id).get("active",false) else []
    return []
func reply_to(sim: SeasonSimulation, npc: String, choice: String, id := "") -> Dictionary:
    return send(sim,{"kind":"talk.request","target":npc,"exchange":sim.conversation_view(sim.player_id).get("exchange",""),"answer":choice},id)
func reload(sim: SeasonSimulation) -> SeasonSimulation:
    var decoded := SaveCodec.decode(SaveCodec.encode(sim.snapshot(),1,100))
    check(decoded.status=="valid","the save decodes as valid")
    var copy := SeasonSimulation.restore(decoded.state,true,ConversationTuning.RULESET_VERSION)
    copy.initiative_profile=sim.initiative_profile
    observe(copy)
    return copy

func _initialize() -> void:
    var sim := make()
    var player := me(sim)
    var m := mates(sim)
    var a: String=m[0]
    var b: String=m[1]
    var c: String=m[2]
    var location: String=sim.roster[player].location

    # ---- NI1 / NEG-4: motives come only from the initiator's own facts.
    check("get_acquainted" in motive_ids(sim,a,player),"an unfamiliar nearby tribemate is someone to get to know")
    check("get_acquainted" not in motive_ids(sim,a,player,false),"an unseen stranger with no first impression is not sought")
    sim._remember(b,player,3,"water:1",sim.tick,sim.day(),location,"physical",0,"",0,"",0)
    check("gratitude" in motive_ids(sim,b,player),"an NPC who saw the player help wants to thank them")
    check("gratitude" not in motive_ids(sim,a,player),"NEG-4: another NPC's memory never motivates this NPC")
    sim._remember(a,c,2,"delivery:1",sim.tick,sim.day(),location,"physical",1,"",0,"",4)
    var scores: Array=sim.social_state.owners[a].edges[player].scores
    scores[1]=ConversationTuning.NEWS_TRUST-1
    check("share_news" not in motive_ids(sim,a,player),"news is shared only with someone trusted")
    scores[1]=ConversationTuning.NEWS_TRUST
    check("share_news" in motive_ids(sim,a,player),"fresh news about a third tribemate goes to a trusted listener")
    scores[0]=ConversationTuning.BOND_AFFINITY
    check("bond" in motive_ids(sim,a,player),"a friend wants to check in")
    var share: Dictionary=SocialInitiative.motives(sim,a,player,true).filter(func(x: Dictionary) -> bool: return x.m=="share_news")[0]
    var own_ids: Array=sim.social_state.owners[a].memories.map(func(x: Dictionary) -> String: return str(x.id))
    check(str(share.s) in own_ids,"the news subject is the NPC's own memory id")
    scores[0]=500
    scores[1]=500
    sim._profiles[a].social=ConversationTuning.SOCIAL_NEED_DRIVE
    scores[3]=ConversationTuning.ACQUAINTED_FAMILIARITY
    check("bond" in motive_ids(sim,a,player),"a sociable NPC checks in on someone it knows and likes")
    var need_score: int=SocialInitiative.motives(sim,a,player,true).filter(func(x: Dictionary) -> bool: return x.m=="bond")[0].score
    check(need_score>=ConversationTuning.INITIATIVE_THRESHOLD,"the social-need bond path can clear the initiative bar (no dead gate)")
    scores[0]=ConversationTuning.NEED_AFFINITY_FLOOR-1
    check("bond" not in motive_ids(sim,a,player),"no social-need approach toward someone it dislikes")
    scores[0]=500
    scores[1]=ConversationTuning.NEED_TRUST_FLOOR-1
    check("bond" not in motive_ids(sim,a,player),"no social-need approach while guarded")
    # Synthetic memories above are not legal save content: continue on a clean world.
    sim=make()

    # ---- NI6: pool of at most six, nearby unfamiliar slots, deterministic.
    var pool := SocialInitiative.pool(sim,a)
    check(pool.size()<=ConversationTuning.INITIATIVE_CANDIDATES and pool.size()>0,"candidate pool is bounded")
    check(JSON.stringify(pool)==JSON.stringify(SocialInitiative.pool(sim,a)),"candidate pool is deterministic")
    check(pool.all(func(r: Dictionary) -> bool: return sim.roster[r.id].tribe==sim.roster[a].tribe and r.id!=a),"pool is tribemates only")

    # ---- NI10 / NI14: individual spacing scaled by the activity profile.
    sim.initiative_profile="camp_life"
    var base := SocialInitiative.spacing(sim,a)
    sim.initiative_profile="scramble_test"
    check(SocialInitiative.spacing(sim,a)<base,"a livelier phase shortens spacing")
    sim.initiative_profile="quiet"
    check(SocialInitiative.spacing(sim,a)==ConversationTuning.MAX_TICK_SPACING and SocialInitiative.evaluate(sim,a).is_empty(),"a quiet phase initiates nothing")
    sim.initiative_profile="camp_life"
    var before_rng: int=sim.rng.state
    var before := state(sim)
    var chosen := SocialInitiative.evaluate(sim,a)
    check(state(sim)==before and sim.rng.state==before_rng,"evaluation is read-only and draws no season RNG")
    check(JSON.stringify(chosen)==JSON.stringify(SocialInitiative.evaluate(sim,a)),"evaluation is deterministic")
    if not chosen.is_empty(): check(SocialInitiative.valid_intention(chosen,a,sim.roster,sim.tick,sim.day()),"a chosen intention is a legal saved row")
    sim.initiative_profile="quiet"

    # ---- NEG-10: the scorer never branches on who controls the target.
    var source := FileAccess.get_file_as_string("res://simulation/social_initiative.gd")
    var scorer := source.substr(source.find("static func motives"),source.find("static func preference")-source.find("static func motives"))
    check(not scorer.is_empty() and not scorer.contains("controller"),"NEG-10: motives, pool and evaluation never read the controller")

    # ---- CP1: one invitation at a time; view fields; familiarity.
    check(sim.conversation_view(sim.player_id).get("familiarity","")=="","no familiarity without a partner")
    var card := invite(sim,a)
    check(not card.is_empty() and card.from==a and str(card.token).length()>0,"an approach reaches the player as an invitation card")
    check(not str(card.label).is_empty() and not str(card.label).contains("{"),"the opener line is rendered")
    check(is_equal_approx(float(card.progress),0.0) and int(card.remaining_ticks)==ConversationTuning.INVITATION_LAPSE_TICKS,"a fresh card has the full lapse window")
    check(sim.conversation_view(sim.player_id).familiarity in ["new","met"],"familiarity is shown with a pending approach")
    check(not card.has("m") and not card.has("motive") and not card.has("ev"),"the card never reveals the motive or evidence")
    intend(sim,b,player)
    check(not sim._intention_try(b) and sim.social_exchange.invitations[player].from==a,"CP1: a second NPC cannot stack another invitation")
    sim.social_exchange.intentions.erase(b)
    check(not SocialInitiative.available(sim,a),"an inviting NPC is not available to others")

    # ---- Commands: stale token, invalid answer, wrong target.
    check(send(sim,{"kind":"talk.answer","target":a,"token":"bogus","answer":"accept"}).reason=="stale","a stale token is refused")
    check(send(sim,{"kind":"talk.answer","target":b,"token":card.token,"answer":"accept"}).reason=="stale","an answer to the wrong NPC is refused")
    check(send(sim,{"kind":"talk.answer","target":a,"token":card.token,"answer":"maybe"}).reason=="invalid_answer","only accept, later or brush_off")

    # ---- Save/load mid-invitation (NI2): the card survives and lapses the same way.
    var reloaded := reload(sim)
    check(JSON.stringify(reloaded.conversation_view(reloaded.player_id).invitation)==JSON.stringify(sim.conversation_view(sim.player_id).invitation),"NI2: a pending invitation survives save and load")
    var twin := reload(sim)
    advance(reloaded,40)
    advance(twin,40)
    check(state(reloaded)==state(twin),"TM4: two reloads of the same mid-invitation save replay identically")

    # ---- Accept opens a consented conversation with the opener in the transcript.
    var fixed := GameStateData.new_id()
    var reply := answer(sim,a,"accept",fixed)
    var view := sim.conversation_view(sim.player_id)
    check(reply.ok and reply.event.get("invited",false) and view.active and view.with==a,"Accept opens the conversation")
    check(view.transcript.size()==1 and view.transcript[0].speaker==a and view.transcript[0].intent==ConversationTuning.MOTIVES.get_acquainted.intent and not str(view.transcript[0].text).is_empty(),"the NPC's opener is the first transcript row")
    check(not view.has("invitation") and sim.social_exchange.invitations.is_empty(),"the card is gone after an answer")
    check(sim.social_exchange.recent[a].back().a=="accept","the NPC remembers the approach was accepted")
    var revision_after := sim.revision
    check(answer(sim,a,"accept",fixed).revision==revision_after and sim.revision==revision_after,"replaying the same answer id changes nothing")
    check(sim.conversation_view(sim.player_id).familiarity=="met","after a real exchange the partner is met")

    # ---- CP4 / TM4: save mid-conversation, reload ends it cleanly; replay is identical.
    var history_rows: int=sim.social_exchange.history[player].size()
    var mid := reload(sim)
    var mid_twin := reload(sim)
    var mid_view := mid.conversation_view(mid.player_id)
    check(not mid_view.active and mid.camps[location].conversations.is_empty(),"CP4: reload mid-conversation releases the lock")
    check(mid.social_exchange.history[player].size()==history_rows,"CP4: resolved beats persist and are not re-resolved")
    advance(mid,120)
    advance(mid_twin,120)
    check(state(mid)==state(mid_twin),"TM4: reload mid-conversation replays identically")
    send(sim,{"kind":"talk.end","target":a})

    # ---- Later then Later again: free once, then a small cost and done for the day.
    var fresh := make()
    var p2 := me(fresh)
    var n2: Array=mates(fresh)
    var x: String=n2[0]
    invite(fresh,x)
    var aff_before: Array=edge(fresh,x,p2)
    check(answer(fresh,x,"later").event.status=="later","Later closes the card")
    check(fresh.social_exchange.intentions[x].st=="later" and int(fresh.social_exchange.intentions[x].r)==fresh.tick+ConversationTuning.LATER_RETRY_TICKS,"Later schedules one retry")
    check(edge(fresh,x,p2)==aff_before,"the first Later is free")
    check(fresh.conversation_view(fresh.player_id).invitation_closed.status=="later","the view reports how the card closed")
    fresh.social_exchange.intentions.erase(x)
    invite(fresh,x)
    answer(fresh,x,"later")
    check(fresh.social_exchange.recent[x].back().a=="retry_later" and not fresh.social_exchange.intentions.has(x),"a second Later the same day ends the motive")
    check(int(edge(fresh,x,p2)[0])<=int(aff_before[0]),"a repeated Later costs a little affinity, never more than Brush off")
    check(SocialInitiative.suppressed(fresh,x,p2,"get_acquainted","other"),"the motive is suppressed for the rest of the day")

    # ---- Brush off: costs more, suppressed today, dampening recovers over days.
    var y: String=n2[1]
    invite(fresh,y)
    var y_before: Array=edge(fresh,y,p2)
    check(answer(fresh,y,"brush_off").event.status=="brush_off","Brush off closes the card")
    var y_after: Array=edge(fresh,y,p2)
    check(int(y_after[0])<int(y_before[0]),"Brush off lowers the NPC's affinity toward the player")
    check(SocialInitiative.suppressed(fresh,y,p2,"get_acquainted","d"+str(fresh.day())),"Brush off suppresses that motive today")
    var today := SocialInitiative.dampening(fresh,y,p2,"get_acquainted","d"+str(fresh.day()))
    check(today==2*ConversationTuning.REJECTION_WILLINGNESS_PENALTY,"Brush off weighs double in rejection memory")
    check(SocialInitiative.dampening(fresh,y,p2,"get_acquainted","new")==today/2,"new evidence halves the old rejection")
    check(SocialInitiative.dampening(fresh,y,p2,"bond","d"+str(fresh.day()))==0,"rejection memory is per motive")

    # ---- Lapse: 80 world ticks of silence lapse the card (counts as Later).
    var z: String=n2[2]
    invite(fresh,z)
    var lapse_view := {}
    for i in ConversationTuning.INVITATION_LAPSE_TICKS+2:
        fresh.advance(location)
        if fresh.social_exchange.invitations.is_empty(): break
    lapse_view=fresh.conversation_view(fresh.player_id)
    check(not lapse_view.has("invitation") and lapse_view.get("invitation_closed",{}).get("status","")=="lapsed","an unanswered card lapses")
    check(fresh.social_exchange.recent[z].back().a in ["lapse","retry_later"],"a lapse is remembered like Later")

    # ---- TM3: Held holds the card (no lapse); shared and remote play refuse Held.
    var held := make()
    var w: String=mates(held)[0]
    invite(held,w)
    var observer: Callable=held.dynamics_observer
    var session := LocalGameSession.new(held,held.player_id)
    session.bind_physical_location(held.roster[me(held)].location)
    session.bind_dynamics_observer(observer)
    check(session.invitation_pending(),"the session knows a card is pending")
    check(session.set_clock_mode("held"),"Held is available in single-player")
    var tick0 := held.tick
    for i in 80: session.step(.25)
    check(held.tick==tick0 and int(held.social_exchange.invitations[me(held)].left)==ConversationTuning.INVITATION_LAPSE_TICKS,"TM3: in Held nothing lapses while the card waits")
    session.set_clock_mode("live")
    for i in 8: session.step(.25)
    check(held.tick>tick0 and int(held.social_exchange.invitations.get(me(held),{"left":0}).left)<ConversationTuning.INVITATION_LAPSE_TICKS,"in Live the card lapses in world ticks")
    session.shared_world=true
    check(not session.set_clock_mode("held") and session.clock_mode()=="live","TM3: Held is refused in a shared world")
    # ---- SPEC 5.3 anti-intrusion: a swimming player is never approached.
    var sw := make()
    var sw_npc: String=mates(sw)[0]
    var sw_session := LocalGameSession.new(sw,sw.player_id)
    var sw_observer: Callable=sw.dynamics_observer
    sw_session.bind_physical_location(sw.roster[me(sw)].location)
    sw_session.bind_dynamics_observer(sw_observer)
    sw_session.observe_player_unavailable("swimming")
    check(not SocialInitiative.available(sw,me(sw)),"a swimming player is unavailable")
    intend(sw,sw_npc,me(sw))
    check(not sw._intention_try(sw_npc) and sw.social_exchange.invitations.is_empty(),"no card reaches a swimming player")
    sw_session.observe_player_unavailable("")
    check(sw._intention_try(sw_npc),"the NPC can approach once the player is back on land")
    sw_session.observe_player_unavailable("swimming")
    sw.advance(sw.roster[me(sw)].location)
    check(sw.social_exchange.invitations.is_empty() and sw.conversation_view(sw.player_id).invitation_closed.status=="lapsed","entering the water lapses a pending card")
    check(not JSON.stringify(sw.snapshot()).contains("swimming"),"the scene signal is never saved")
    var seam := make()
    check(seam.offer_invitation_for_test(mates(seam)[0]) and not seam.offer_invitation_for_test(mates(seam)[1]),"test seam offers one card through the normal rules")
    var seam_session := LocalGameSession.new(seam,seam.player_id)
    check(seam_session.clock_modes()==ConversationTuning.CLOCK_ORDER,"single-player offers every clock mode")
    seam_session.shared_world=true
    check("held" not in seam_session.clock_modes(),"a shared world does not offer Held")
    check(sw.conversation_view(sw.player_id).invitation_closed.reason=="busy","a lapse says why it closed")
    var remote := RemoteGameSession.new("",Callable())
    check(not remote.set_clock_mode("held") and remote.clock_mode()=="live" and remote.set_clock_mode("live") and remote.clock_modes()==["live"],"TM3: the remote session is always Live")

    # ---- NI8 / CM5 / BY6: NPC-NPC exchange, 2-4 beats, player sees only that it happened.
    var npcs := make()
    var q: Array=mates(npcs)
    var player_history: int=npcs.social_exchange.history[me(npcs)].size()
    var sightings: int=npcs.social_exchange.sightings[me(npcs)].size()
    intend(npcs,q[0],q[1])
    check(npcs._intention_try(q[0]),"an NPC who reaches a tribemate talks at once")
    var rows: Array=npcs.social_exchange.history[q[0]].filter(func(r: Dictionary) -> bool: return r.with==q[1])
    check(rows.size()>=1 and rows.size()<=ConversationTuning.NPC_BEATS[1],"NPC-NPC exchanges resolve 1-4 recorded beats")
    check(npcs.social_exchange.history[q[1]].any(func(r: Dictionary) -> bool: return r.with==q[0]),"both participants remember the exchange")
    check(npcs.social_exchange.exchanges.is_empty() and npcs._live.is_empty(),"nothing stays open across ticks")
    check(npcs.social_exchange.recent[q[0]].back().a=="exchange" and not npcs.social_exchange.intentions.has(q[0]),"the intention is spent")
    check(npcs.social_exchange.history[me(npcs)].size()==player_history,"BY6: the player gets no content from an NPC exchange")
    check(npcs.social_exchange.sightings[me(npcs)].size()>=sightings,"BY6: a human bystander may note that it happened")
    check(SocialExchange.valid(npcs.social_exchange,npcs.roster,npcs.tick,npcs.day()),"the exchange block stays valid")

    # ---- AS15: a later approach calls back to what the player asked yesterday.
    var cont := make()
    var cp := me(cont)
    var cn: Array=mates(cont)
    var friend: String=cn[0]
    send(cont,{"kind":"talk.begin","target":friend})
    var cv := cont.conversation_view(cont.player_id)
    send(cont,{"kind":"talk.act","target":friend,"exchange":cv.exchange,"step":cv.step,"intent":"get_to_know","subject":""})
    send(cont,{"kind":"talk.end","target":friend})
    check(SocialInitiative.callback(cont,friend,cp)==0,"AS15: nothing is recalled the same day")
    while cont.day()<2: cont.advance(cont.roster[cp].location)
    for id: String in [cp,friend]:
        cont.conditions[id].hydration=90*LivingCampRules.SCALE
        cont.conditions[id].energy=90*LivingCampRules.SCALE
    check(SocialInitiative.callback(cont,friend,cp)>0,"AS15: the NPC remembers what the player asked yesterday")
    check(SocialInitiative.callback(cont,cn[1],cp)==0,"AS15: an NPC who was not there has nothing to recall (own memories only)")
    var back := invite(cont,friend,"bond")
    var topic: String=str(ConversationLines.OPTION_LABELS.get_to_know)
    check(not back.is_empty() and str(back.label).contains(topic),"AS15: the approach opener names the earlier topic")
    check(JSON.stringify(reload(cont).conversation_view(cont.player_id).invitation)==JSON.stringify(cont.conversation_view(cont.player_id).invitation),"AS15: the callback survives save and load")
    answer(cont,friend,"accept")
    var opened := cont.conversation_view(cont.player_id)
    check(opened.active and opened.transcript[0].intent=="get_to_know" and opened.transcript[0].text==back.label,"AS15: the accepted conversation opens on the earlier topic")
    check(opened.choices.any(func(ch: Dictionary) -> bool: return ch.follow_up),"AS15: natural follow-ups to the earlier topic are offered")

    # ---- Practical help request to the player (SPEC 5.1 practical, CC7 walk-away).
    var pr := make()
    var pp := me(pr)
    var asker := ""
    var need := {}
    for id: String in mates(pr):
        need=SocialInitiative.practical_need(pr,id,pp)
        if not need.is_empty():
            asker=id
            break
    check(not asker.is_empty(),"an NPC with a 5D shortfall has a practical reason to ask the player")
    if not asker.is_empty():
        check(SocialInitiative.motives(pr,asker,pp,true).any(func(x: Dictionary) -> bool: return x.m=="practical"),"practical is an ordinary motive (same scorer for every target)")
        intend(pr,asker,pp,"practical")
        pr.social_exchange.intentions[asker].s=str(need.category)
        pr._intention_try(asker)
        var req: Dictionary=pr.conversation_view(pr.player_id).get("invitation",{})
        check(not req.is_empty() and str(req.label).contains(str(need.category)),"the card asks for help with the named need")
        var before_edge := edge(pr,asker,pp)
        answer(pr,asker,"accept")
        var rv := pr.conversation_view(pr.player_id)
        check(rv.active and rv.transcript[0].intent=="practical_request","Accept opens on the NPC's request")
        send(pr,{"kind":"talk.end","target":asker})
        var after_edge := edge(pr,asker,pp)
        check(int(after_edge[0])<int(before_edge[0]) and int(before_edge[0])-int(after_edge[0])<=4 and after_edge[1]==before_edge[1],"CC7: walking out on an unanswered request costs a little affinity only")
        check(not pr.tribal_dynamics.attempts.has(asker+":"+pp+":"+str(need.category)),"CC7: the need stays unresolved, no phantom refusal")
        check(SocialExchange.valid(pr.social_exchange,pr.roster,pr.tick,pr.day()) and SaveCodec.decode(SaveCodec.encode(pr.snapshot(),1,100)).status=="valid","the save stays valid after a practical approach")


    # ---- Practical request answers and follow-up (UI_CONTRACT §5.3, 5D reuse).
    var ra := make()
    var rp := me(ra)
    var ro := open_request(ra)
    check(ro.size()==2,"a practical request conversation opens")
    if ro.size()==2:
        var rn: String=ro[0]
        var rv2: Dictionary=ra.conversation_view(ra.player_id)
        check(rv2.get("request",{}).get("category","")==ro[1] and rv2.request.answers==["agree","decline","defer"],"the view carries the open request with exactly three answers")
        check(rv2.request.get("exchange","")==rv2.exchange and not rv2.has("agreement"),"the request carries the exchange token; no agreement before an answer")
        check(not ra.tribal_dynamics.agreements.has(rp) and not ra.tribal_dynamics.attempts.has(rn+":"+rp+":"+ro[1]),"no auto-commitment: nothing in 5D before the player answers")
        check(not reply_to(ra,rn,"maybe").ok,"an unknown answer is refused")
        var e_before := edge(ra,rn,rp)
        var p_before := edge(ra,rp,rn)
        var rid := GameStateData.new_id()
        var agreed := reply_to(ra,rn,"agree",rid)
        var record: Dictionary=ra.tribal_dynamics.agreements.get(rp,{})
        check(agreed.ok and agreed.event.type=="request_answered" and agreed.event.outcome=="agreed" and int(agreed.event.deadline_ticks)==240,"agree answers with the 5D deadline")
        check(record.get("requester")==rn and record.get("status")=="accepted" and record.get("category")==ro[1] and ra.tribal_dynamics.attempts[rn+":"+rp+":"+ro[1]].response=="accepted","agree is an ordinary 5D agreement with the player as helper")
        var e_after := edge(ra,rn,rp)
        var p_after := edge(ra,rp,rn)
        check(int(e_after[0])-int(e_before[0])==2 and int(p_after[0])-int(p_before[0])==2 and e_after[1]==e_before[1],"agree's only consequence is TribalDynamics.accept's (no second path)")
        check(reply_to(ra,rn,"agree",rid).event==agreed.event and not reply_to(ra,rn,"decline").ok,"replays are idempotent; a closed request refuses another answer")
        check(not ra.conversation_view(ra.player_id).has("request") and ra.conversation_view(ra.player_id).transcript.back().speaker==rn,"the request closes and the NPC replies")
        check(ra.conversation_view(ra.player_id).get("agreement",{})=={"with":rn,"category":ro[1],"status":"accepted"},"the view shows the agreed request's status mid-talk")
        check((ra.project(ra.player_id,ra.roster[rp].location).get("practical_memory",[]) as Array).any(func(r: Dictionary) -> bool: return r.with==rn and r.status=="accepted"),"the player sees the agreement in their own practical memory")
        send(ra,{"kind":"talk.end","target":rn})
        check(edge(ra,rn,rp)==e_after,"no walk-out cost once the request was answered")
        check(TribalDynamics.agreements_valid(ra.tribal_dynamics,ra.roster,ra.tick,ra.day()) and SaveCodec.decode(SaveCodec.encode(ra.snapshot(),1,100)).status=="valid","a human-helper agreement saves and validates")
        var npc_helper := ra.tribal_dynamics.duplicate(true)
        npc_helper.agreements[rp].requester=rp
        npc_helper.agreements[rn]=npc_helper.agreements[rp]
        npc_helper.agreements.erase(rp)
        npc_helper.agreements[rn].helper=rn
        check(TribalDynamics.agreements_valid(npc_helper,ra.roster,ra.tick,ra.day()),"AI helpers still validate")
        var bad := ra.tribal_dynamics.duplicate(true)
        bad.agreements[rp].requester=rp
        check(not TribalDynamics.agreements_valid(bad,ra.roster,ra.tick,ra.day()),"a human can never be requester and helper")
        # Follow-up: check back after the deadline when the NPC saw nothing.
        check(not motive_ids(ra,rn,rp).has("check_request") and not motive_ids(ra,rn,rp).has("thank_request"),"no follow-up while the agreement is still running")
        var deadline: int=int(record.deadline)
        while ra.tick<=deadline: ra.advance(ra.roster[rp].location)
        check(ra.tribal_dynamics.agreements[rp].status=="expired" and motive_ids(ra,rn,rp).has("check_request"),"after the deadline, an unseen outcome makes the NPC check back")
        intend(ra,rn,rp,"check_request","a"+str(record.id))
        ra.social_exchange.intentions[rn].s=str(record.id)
        var cb := {}
        if ra._intention_try(rn): cb=ra.conversation_view(ra.player_id).get("invitation",{})
        check(not cb.is_empty() and str(cb.label).contains(ro[1]),"the check-back card names the need")
        if not cb.is_empty():
            answer(ra,rn,"accept")
            check(ra.conversation_view(ra.player_id).transcript[0].intent=="check_in","check-back opens as an ordinary check_in")
            send(ra,{"kind":"talk.end","target":rn})
            check(not motive_ids(ra,rn,rp).has("check_request"),"check-back happens once per agreement")
        # Thanks: only when the NPC itself saw the help.
        var th := make()
        var tp := me(th)
        var to := open_request(th)
        if to.size()==2:
            var tn: String=to[0]
            reply_to(th,tn,"agree")
            send(th,{"kind":"talk.end","target":tn})
            var key: String="delivery:1" if to[1]=="materials" else "water:1"
            var rec: Dictionary=th.tribal_dynamics.agreements[tp]
            rec.status="fulfilled"
            rec.outcome=key
            rec.outcome_tick=th.tick
            check(motive_ids(th,tn,tp).has("check_request")==false and not motive_ids(th,tn,tp).has("thank_request"),"an unseen fulfilment is not thanked (the NPC doesn't know)")
            rec.observed=true
            th._remember(tn,tp,2 if to[1]=="materials" else 3,key,th.tick,th.day(),th.roster[tn].location,"physical")
            var ids := motive_ids(th,tn,tp)
            check(ids.has("thank_request") and not ids.has("gratitude"),"a witnessed fulfilment brings one thanks, not a second gratitude for the same help")
            intend(th,tn,tp,"thank_request","a"+str(rec.id))
            var mem: Array=th.social_state.owners[tn].memories.filter(func(m: Dictionary) -> bool: return str(m.key)==key and m.subject==tp)
            th.social_exchange.intentions[tn].s=str(mem[0].id) if not mem.is_empty() else ""
            var tc := {}
            if th._intention_try(tn): tc=th.conversation_view(th.player_id).get("invitation",{})
            check(not tc.is_empty() and str(tc.label).contains(to[1]),"the thanks card names the need")
            if not tc.is_empty():
                answer(th,tn,"accept")
                check(th.conversation_view(th.player_id).transcript[0].intent=="thank_for_help","thanks opens as an ordinary thank_for_help")
                send(th,{"kind":"talk.end","target":tn})
                var after_ids := motive_ids(th,tn,tp)
                check(not after_ids.has("thank_request") and not after_ids.has("gratitude"),"thanks happens once (gratitude receipt retires both)")
        else:
            check(false,"a second practical request opens for the thanks case")
    # Decline and defer: no cost, decline is the 5D declined attempt, defer records nothing.
    for choice: String in ["decline","defer"]:
        var dc := make()
        var dp := me(dc)
        var dco := open_request(dc)
        if dco.size()!=2:
            check(false,choice+": a request opens")
            continue
        var d_before := edge(dc,dco[0],dp)
        var pbefore := edge(dc,dp,dco[0])
        var res := reply_to(dc,dco[0],choice)
        send(dc,{"kind":"talk.end","target":dco[0]})
        var attempt: Dictionary=dc.tribal_dynamics.attempts.get(dco[0]+":"+dp+":"+dco[1],{})
        check(res.ok and res.event.outcome==("declined" if choice=="decline" else "deferred") and not dc.tribal_dynamics.agreements.has(dp),choice+": answered, no agreement")
        check(edge(dc,dco[0],dp)==d_before and edge(dc,dp,dco[0])==pbefore,choice+": no affinity or trust cost, no walk-out")
        check(attempt.get("response","")==("declined" if choice=="decline" else ""),choice+": 5D attempt record matches the answer")
    # Agree when 5D refuses (daily accepted cap): nothing is created, no cost.
    var capsim := make()
    var capme := me(capsim)
    var capopen := open_request(capsim)
    if capopen.size()==2:
        capsim.tribal_dynamics.accepted[capme]=[capsim.day(),2]
        var capres := reply_to(capsim,capopen[0],"agree")
        check(capres.ok and capres.event.outcome=="unable" and not capsim.tribal_dynamics.agreements.has(capme),"agree respects the 5D daily cap (unable, nothing created)")


    # ---- Who walked away (CC7 attribution): an NPC that leaves never costs the player.
    var wa := make()
    var wp := me(wa)
    var wo := open_request(wa)
    if wo.size()==2:
        var wn: String=wo[0]
        var wedge := edge(wa,wn,wp)
        wa.camps[wa.roster[wn].location].people[wn].activity="shelter"
        wa._advance_exchanges()
        var wclosed: Dictionary=wa.conversation_view(wa.player_id).get("closed",{})
        check(wclosed.get("status")=="left" and wclosed.get("by")=="partner","the record says the NPC walked away")
        check(edge(wa,wn,wp)==wedge,"an NPC walking away from its own unanswered request costs the player nothing")
    var wb := make()
    var wbp := me(wb)
    var wbo := open_request(wb)
    if wbo.size()==2:
        var wbn: String=wbo[0]
        var wbedge := edge(wb,wbn,wbp)
        wb.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String) -> bool: return false
        (wb.gathering_state.positions[wbp] as Array)[0]=float(wb.gathering_state.positions[wbp][0])+3.0
        wb._advance_exchanges()
        check(wb.conversation_view(wb.player_id).get("closed",{}).get("by")=="player" and int(edge(wb,wbn,wbp)[0])<int(wbedge[0]),"the player walking out of reach (only the player moved) is recorded and keeps the small CC7 cost")
    var wc := make()
    var wcp := me(wc)
    var wcn: String=mates(wc)[0]
    if not invite(wc,wcn).is_empty():
        answer(wc,wcn,"later")
        var wcedge := edge(wc,wcn,wcp)
        wc.social_exchange.intentions[wcn].r=wc.tick
        wc._intention_try(wcn)
        if wc.conversation_view(wc.player_id).has("invitation"):
            wc.camps[wc.roster[wcn].location].people[wcn].activity="shelter"
            wc._invitations_tick()
            var wcc: Dictionary=wc.conversation_view(wc.player_id).get("invitation_closed",{})
            check(wcc.get("by")=="partner" and wcc.get("reason")=="separated" and edge(wc,wcn,wcp)==wcedge,"an NPC leaving its own retry card is not a second put-off (no cost)")
        else:
            check(false,"the retry card is offered")
    var we := make()
    check(we.command(we.player_id,{"actor":me(we),"id":GameStateData.new_id(),"kind":"talk.end","target":mates(we)[0]},{}).ok==false,"talk.end outside a conversation is refused")


    # ---- Abstract camp: an accepted talk keeps its place (share_news root cause).
    var ab := make()
    ab.social_physical_locations=[]
    var abn := ""
    for id: String in mates(ab):
        if ab._direct_presence(id,me(ab)):
            abn=id
            break
    if abn.is_empty():
        for id: String in mates(ab):
            var spot: Dictionary=ab.camps[ab.roster[id].location].people[id]
            spot.activity="shore"
            spot.stage="occupied"
        var mine: Dictionary=ab.camps[ab.roster[me(ab)].location].people[me(ab)]
        mine.activity="shore"
        mine.stage="occupied"
        for id: String in mates(ab):
            if ab._direct_presence(id,me(ab)):
                abn=id
                break
    check(not abn.is_empty(),"abstract camp: an NPC within reach of the player")
    if not abn.is_empty() and not invite(ab,abn).is_empty():
        answer(ab,abn,"accept")
        ab._advance_exchanges()
        var abv := ab.conversation_view(ab.player_id)
        check(abv.get("active",false),"abstract camp: an accepted talk is not separated on the next tick (anchors held)")
        if abv.get("active",false):
            var pick: Dictionary=abv.choices[0]
            var ar := send(ab,{"kind":"talk.act","target":abn,"exchange":abv.exchange,"step":abv.step,"intent":pick.intent,"subject":"" if pick.subjects.is_empty() else str(pick.subjects[0].ref)})
            check(ar.ok,"abstract camp: the player can take a beat")
            send(ab,{"kind":"talk.end","target":abn})

    # ---- Review pass (Dec 2): request presence, z_stale feasibility, attribution, Held z_charge.
    # 1. talk.request revalidates direct presence like talk.act; a z_stale answer resolves nothing.
    for zcase: String in ["separated","obstructed","swimming","diving","npc_unavailable"]:
        var z_ps := make()
        var z_pp := me(z_ps)
        var z_po := open_request(z_ps)
        check(z_po.size()==2,"presence %s: a request opens" % zcase)
        if z_po.size()!=2: continue
        var z_pn: String=z_po[0]
        var z_dyn_before := JSON.stringify(z_ps.tribal_dynamics)
        var z_edge_before := edge(z_ps,z_pp,z_pn)
        match zcase:
            "separated":
                z_ps.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String) -> bool: return false
                (z_ps.gathering_state.positions[z_pp] as Array)[0]=float(z_ps.gathering_state.positions[z_pp][0])+3.0
            "obstructed": z_ps.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String) -> bool: return false
            "swimming": z_ps.unavailable[z_pp]="swimming"
            "diving": z_ps.unavailable[z_pp]="diving"
            "npc_unavailable": z_ps.camps[z_ps.roster[z_pn].location].people[z_pn].activity="shelter"
        var z_stale := reply_to(z_ps,z_pn,"agree")
        check(not z_stale.ok and z_stale.reason=="left" and z_stale.event.get("type")=="conversation_closed","presence %s: the answer is refused as left" % zcase)
        check(JSON.stringify(z_ps.tribal_dynamics)==z_dyn_before and not z_ps.tribal_dynamics.agreements.has(z_pp),"presence %s: no agreement, attempt or 5D change" % zcase)
        check(edge(z_ps,z_pp,z_pn)==z_edge_before and not z_ps.conversation_view(z_ps.player_id).get("active",false),"presence %s: no social side effect on the player's view of the NPC; the talk is closed" % zcase)
        if zcase=="npc_unavailable": check(z_stale.event.by=="partner","an NPC that became unavailable is the one that left")
        if zcase in ["swimming","diving"]: check(z_stale.event.by=="player","the player going into the water left")
    # 2. Accept revalidates 5D feasibility: z_an obsolete or infeasible ask resolves as unable.
    var z_fs := make()
    var z_fp := me(z_fs)
    var z_fo := open_request(z_fs)
    check(z_fo.size()==2,"feasibility: a request opens")
    if z_fo.size()==2:
        var z_fn: String=z_fo[0]
        var z_fdyn := JSON.stringify(z_fs.tribal_dynamics)
        z_fs._tick_memo_at=z_fs.tick
        z_fs._tick_memo["f:"+z_fp+":"+str(z_fo[1])]=false # this tick: the player has no useful work of that kind (need gone)
        var z_fr := reply_to(z_fs,z_fn,"agree")
        check(z_fr.ok and z_fr.event.outcome=="unable" and not z_fs.tribal_dynamics.agreements.has(z_fp) and JSON.stringify(z_fs.tribal_dynamics)==z_fdyn,"an infeasible accept resolves naturally as unable with no agreement")
        check(TribalDynamics.agreements_valid(z_fs.tribal_dynamics,z_fs.roster,z_fs.tick,z_fs.day()),"no invalid agreement is created")
    # 3. Walk-away attribution needs evidence; otherwise unknown and free for the player.
    for zcase: String in ["npc_moved","obstruction","both_moved"]:
        var z_at := make()
        var z_ap := me(z_at)
        var z_ao := open_request(z_at)
        if z_ao.size()!=2:
            check(false,"attribution %s: a request opens" % zcase)
            continue
        var z_an: String=z_ao[0]
        var z_aedge := edge(z_at,z_an,z_ap)
        z_at.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String) -> bool: return false
        if zcase in ["npc_moved","both_moved"]: (z_at.gathering_state.positions[z_an] as Array)[0]=float(z_at.gathering_state.positions[z_an][0])+3.0
        if zcase=="both_moved": (z_at.gathering_state.positions[z_ap] as Array)[0]=float(z_at.gathering_state.positions[z_ap][0])-3.0
        z_at._advance_exchanges()
        var z_aby: String=str(z_at.conversation_view(z_at.player_id).get("closed",{}).get("by",""))
        check(z_aby==("partner" if zcase=="npc_moved" else "unknown"),"attribution %s: recorded as %s (got %s)" % [zcase,"partner" if zcase=="npc_moved" else "unknown",z_aby])
        check(edge(z_at,z_an,z_ap)==z_aedge,"attribution %s: the player is not penalized" % zcase)
    # 4. Held: z_an accepted request answer is one beat; replays, invalid commands and views never z_charge.
    var z_hs := make()
    var z_hp := me(z_hs)
    var z_hobs: Callable=z_hs.dynamics_observer
    var z_hsession := LocalGameSession.new(z_hs,z_hs.player_id)
    z_hsession.bind_physical_location(z_hs.roster[z_hp].location)
    z_hsession.bind_dynamics_observer(z_hobs)
    var z_ho := open_request(z_hs)
    check(z_ho.size()==2,"held: a request opens")
    if z_ho.size()==2:
        var z_hn: String=z_ho[0]
        check(z_hsession.set_clock_mode("held"),"held: Held is on")
        var z_charge: int=int(ConversationTuning.CLOCK_MODES.held.charge)
        var z_t0 := z_hs.tick
        var z_bad := z_hsession.submit({"actor":z_hp,"id":GameStateData.new_id(),"kind":"talk.request","target":z_hn,"exchange":z_hs.conversation_view(z_hs.player_id).exchange,"answer":"maybe"})
        z_hsession.view(z_hs.roster[z_hp].location)
        z_hsession.conversation_view()
        check(not z_bad.ok and z_hs.tick==z_t0,"held: z_an invalid answer and UI refreshes z_charge nothing")
        var z_hid := GameStateData.new_id()
        var z_hreq := {"actor":z_hp,"id":z_hid,"kind":"talk.request","target":z_hn,"exchange":z_hs.conversation_view(z_hs.player_id).exchange,"answer":"defer"}
        var z_hres := z_hsession.submit(z_hreq.duplicate())
        check(z_hres.ok and z_hs.tick==z_t0+z_charge,"held: a meaningful request answer charges exactly one beat (%d ticks)" % z_charge)
        var z_t1 := z_hs.tick
        var z_hrep := z_hsession.submit(z_hreq.duplicate())
        check(z_hrep.ok and z_hrep.event==z_hres.event and z_hs.tick==z_t1,"held: a replayed answer returns the receipt and charges nothing")
        var z_hv := z_hs.conversation_view(z_hs.player_id)
        if z_hv.get("active",false):
            var z_pick: Dictionary=z_hv.choices[0]
            var z_areq := {"actor":z_hp,"id":GameStateData.new_id(),"kind":"talk.act","target":z_hn,"exchange":z_hv.exchange,"step":z_hv.step,"intent":z_pick.intent,"subject":"" if z_pick.subjects.is_empty() else str(z_pick.subjects[0].ref)}
            var z_ares := z_hsession.submit(z_areq.duplicate())
            var z_t2 := z_hs.tick
            z_hsession.submit(z_areq.duplicate())
            check(not z_ares.ok or z_hs.tick==z_t2,"held: a replayed talk.act never charges twice")

    # ---- Determinism with initiative running: continuous vs reloaded.
    var live := make("")
    advance(live,700)
    var copy := reload(live)
    advance(live,1500)
    advance(copy,1500)
    check(state(live)==state(copy),"TM4: initiative replays identically across save and load")
    check(SocialExchange.valid(live.social_exchange,live.roster,live.tick,live.day()),"initiative keeps the saved block valid")
    check(live.social_exchange.invitations.size()<=1,"at most one pending invitation")
    var initiated := 0
    for owner: String in live.social_exchange.recent: initiated+=live.social_exchange.recent[owner].size()
    check(initiated>0,"NPCs initiate in a lively phase")
    print("EVIDENCE initiative over 2200 ticks: recent rows=%d issued=%d" % [initiated,int(live.social_exchange.issued)])

    print("Exchange initiative checks: ",checks," failures: ",failures)
    finished=true
    quit(1 if failures else 0)
