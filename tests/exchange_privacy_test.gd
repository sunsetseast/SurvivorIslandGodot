extends SceneTree
## Phase 5E M1: knowledge/privacy enforcement (KP, CM9, NEG-1/2/4/5/7/16).
## Differential tests: changing facts the human or the listener does not own
## must not change options, views, resolver input or outcomes.
var checks := 0
var failures := 0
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
    var me := sim.contestant_for(sim.player_id)
    sim.social_physical_locations=[sim.roster[me].location]
    sim.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String) -> bool: return true
    for owner: String in sim.roster:
        for subject: String in sim.roster:
            if owner!=subject and sim.roster[owner].tribe==sim.roster[subject].tribe:
                TribalDynamics.first(sim.tribal_dynamics,sim.social_state,owner,subject,"encounter",0,1,"physical")
    return sim
func me(sim: SeasonSimulation) -> String: return sim.contestant_for(sim.player_id)
func mates(sim: SeasonSimulation) -> Array:
    var result := []
    for id: String in sim.roster:
        if id!=me(sim) and sim.roster[id].tribe==sim.roster[me(sim)].tribe: result.append(id)
    return result
func send(sim: SeasonSimulation, request: Dictionary) -> Dictionary:
    request["actor"]=me(sim)
    request["id"]=str(sim.tick).sha256_text().substr(0,24)+str(sim.social_exchange.issued).sha256_text().substr(0,8)
    var observation := {"target":request.get("target"),"location":sim.roster[me(sim)].location,"distance":1.0,"accessible":true}
    return sim.command(sim.player_id,request,observation)
func act(sim: SeasonSimulation, target: String, intent: String, subject := "") -> Dictionary:
    var view := sim.conversation_view(sim.player_id)
    return send(sim,{"kind":"talk.act","target":target,"exchange":view.exchange,"step":view.step,"intent":intent,"subject":subject})
func witness(sim: SeasonSimulation, owner: String, subject: String, kind: int, key: String) -> String:
    sim._remember(owner,subject,kind,key,sim.tick,sim.day(),sim.roster[owner].location,"physical",1,"",0,"",0)
    return str(sim.social_state.owners[owner].memories.back().id)
## Hidden from both the human and the listener: another NPC's memories, claims,
## sightings, expectations and edges, plus objective production statistics.
func hide(sim: SeasonSimulation, outsider: String, subject: String) -> void:
    for k in 5: witness(sim,outsider,subject,2,"delivery:"+str(k+10))
    sim._claim(outsider,subject,me(sim),"assessment","hidden",1,"",900)
    SocialExchange.keep(sim.social_exchange,"sightings",outsider,{"id":SocialExchange.issue(sim.social_exchange),"a":subject,"b":me(sim),"privacy":"aside","count":4,"tick":0,"day":1,"sig":2})
    SocialExchange.keep(sim.social_exchange,"expectations",outsider,{"id":SocialExchange.issue(sim.social_exchange),"x":1,"speaker":subject,"tick":0,"day":1,"sig":5})
    sim.social_state.owners[outsider].edges[subject].scores=[990,990,990,990]
    sim.social_state.owners[subject].edges[outsider].scores=[10,10,10,10]
    sim.gathering_state.statistics["hidden_probe"]=12345
## Ids are global sequences; compare views with ids normalised away.
func shape(value: Variant) -> Variant:
    if value is Dictionary:
        var out := {}
        for key: Variant in value:
            out[key]=0 if str(key) in ["id","exchange"] else shape(value[key])
        return out
    if value is Array:
        var list := []
        for item: Variant in value: list.append(shape(item))
        return list
    if value is String and value.length()==16 and value.is_valid_hex_number(): return "ref"
    return value
func run(hidden: bool) -> Dictionary:
    var sim := make()
    var player := me(sim)
    var m := mates(sim)
    var listener: String=m[0]
    witness(sim,player,listener,2,"delivery:1")
    witness(sim,player,m[1],1,"gathering:1")
    witness(sim,listener,m[1],2,"delivery:2")
    if hidden:
        hide(sim,m[2],m[1])
        hide(sim,m[3],listener)
    send(sim,{"kind":"talk.begin","target":listener})
    var trace := {"options":[],"views":[],"events":[],"knowledge":[]}
    var live: Dictionary=sim._live[player]
    for intent: String in ["read_person:helping","read_person:trust","read_person:close_with","camp_mood"]:
        trace.knowledge.append(sim.knowledge_view(listener,player,intent,m[1],live))
    for step: Array in [["check_in",""],["read_person:helping",m[1]],["read_person:trust",m[1]],["read_person:close_with",m[1]],["camp_mood",""],["share_observation","*"]]:
        var view := sim.conversation_view(sim.player_id)
        trace.options.append(shape(view.options))
        trace.views.append(shape(view))
        var subject: String=step[1]
        if subject=="*": subject=view.options.get("share_observation",[""])[0]
        trace.events.append(shape(act(sim,listener,step[0],subject).get("event",{})))
    trace["final"]=shape(sim.conversation_view(sim.player_id))
    for t: Dictionary in sim.conversation_view(sim.player_id).transcript:
        if t.response!="leave": check(not str(t.text).is_empty(),"every resolved beat has a line: "+t.intent+"."+t.response)
    trace["listener_edge"]=sim.social_state.owners[listener].edges[player].scores.duplicate()
    return trace
func _initialize() -> void:
    var plain := run(false)
    var hidden := run(true)
    check(plain.options==hidden.options,"options ignore facts neither party owns (differential)")
    check(plain.views==hidden.views,"conversation views ignore unowned facts (differential)")
    check(plain.events==hidden.events,"resolved replies ignore unowned facts (differential)")
    check(plain.final==hidden.final,"final human projection identical")
    check(plain.listener_edge==hidden.listener_edge,"listener judgement identical")
    for i in plain.knowledge.size():
        var a: Dictionary=plain.knowledge[i]
        var b: Dictionary=hidden.knowledge[i]
        check(a.about==b.about and a.edge==b.edge and a.today_evidence==b.today_evidence,"resolver input ignores another owner's knowledge "+str(i))

    var sim := make()
    var player := me(sim)
    var m := mates(sim)
    var listener: String=m[0]
    # The listener's own evidence does change the answer (positive control).
    var before := sim.knowledge_view(listener,player,"read_person:helping",m[1],{"beats":0,"reads":0,"privacy":"open","source_withheld":false})
    for k in 3: witness(sim,listener,m[1],2,"delivery:"+str(k+1))
    var after := sim.knowledge_view(listener,player,"read_person:helping",m[1],{"beats":0,"reads":0,"privacy":"open","source_withheld":false})
    check(before.about.roles!=after.about.roles,"listener's own firsthand evidence reaches its resolver (control)")
    # Projection allowlist and owner scope.
    send(sim,{"kind":"talk.begin","target":listener})
    act(sim,listener,"check_in")
    act(sim,listener,"read_person:helping",m[1])
    var view := sim.conversation_view(sim.player_id)
    check(str(view.exchange).length()==16 and not str(view.exchange).is_valid_int(),"exchange token is opaque, not a global sequence")
    for list: Array in view.knowledge.values():
        for row: Dictionary in list: check(row.id is String and str(row.id).length()==16,"knowledge ids are opaque owner tokens")
    var allowed := ["active","phase","exchange","with","step","privacy","beats_left","options","follow_ups","transcript","exits","knowledge","choices","nearby","closed","familiarity","invitation","invitation_closed"]
    check(view.keys().all(func(k: String) -> bool: return k in allowed),"conversation view keys allowlisted")
    var text := JSON.stringify(view)
    for forbidden: String in ["confidence","origin","chain","\"sig\"","\"key\"","receipts","scores","rng","seed","willingness","ratings","attributes","line\""]:
        check(not text.contains(forbidden),"projection omits "+forbidden)
    for row: Dictionary in view.knowledge.history:
        check(row.keys().all(func(k: String) -> bool: return k in ["id","with","speaker","intent","response","about","tick","day"]),"history row allowlisted")
    for row: Dictionary in view.knowledge.claims:
        check(row.keys().all(func(k: String) -> bool: return k in ["id","source","subject","kind","detail","other","day","tellers"]),"claim row allowlisted")
    for t: Dictionary in view.transcript:
        check(t.keys().all(func(k: String) -> bool: return k in ["speaker","intent","response","text"]),"transcript row allowlisted")
    var listener_view := SocialExchange.projection(sim.social_exchange,listener)
    check(JSON.stringify(view.knowledge)!=JSON.stringify(listener_view) or view.knowledge.claims.is_empty(),"human sees only their own knowledge")
    check(sim.conversation_view(sim.player_id,false).knowledge.values().all(func(v: Array) -> bool: return v.is_empty()),"include_knowledge=false returns nothing")
    check(sim.conversation_view("f".repeat(32)).is_empty(),"unknown principal gets nothing")
    # Mutation safety: editing a returned view cannot touch state.
    var snapshot := JSON.stringify(sim.snapshot())
    view.transcript.clear()
    view.options.clear()
    for row: Dictionary in view.knowledge.history: row.intent="forged"
    for row: Dictionary in view.knowledge.claims: row.subject="forged"
    check(JSON.stringify(sim.snapshot())==snapshot,"projection is a defensive copy")
    check(not sim.conversation_view(sim.player_id).transcript.is_empty(),"live transcript intact after mutation")
    # Option leak: only the human's own memory ids and roster ids are offered.
    var own_ids := {}
    for memory: Dictionary in sim.social_state.owners[player].memories: own_ids[str(memory.id)]=true
    var own_claims := {}
    for claim: Dictionary in sim.social_exchange.claims[player]: own_claims[sim._ref(player,int(claim.id))]=true
    var options: Dictionary=sim.conversation_view(sim.player_id).options
    for intent: String in options:
        var row: Dictionary=ConversationCatalog.INTENTS[intent]
        for subject: Variant in options[intent]:
            var ok: bool=true
            match row.subject:
                "owned_memory": ok=own_ids.has(str(subject))
                "owned_claim": ok=own_claims.has(str(subject))
                "person": ok=sim.roster.has(subject) and subject!=player and subject!=listener
                "need": ok=subject in sim._public_requests(player,listener)
            check(ok,"offered subject owned by the human: "+intent+" "+str(subject))
    # CM9: grounded options appear with owned evidence and disappear when it is evicted.
    var help_id := witness(sim,player,listener,2,"delivery:7")
    check(sim.conversation_view(sim.player_id).options.get("thank_for_help",[]).has(help_id),"owned help unlocks thanks")
    var memories: Array=sim.social_state.owners[player].memories
    for i in range(memories.size()-1,-1,-1):
        if str(memories[i].id)==help_id: memories.remove_at(i)
    check(not sim.conversation_view(sim.player_id).options.get("thank_for_help",[]).has(help_id),"evicted evidence withdraws the option")
    var forged := act(sim,listener,"thank_for_help",help_id)
    check(not forged.ok,"forged subject rejected after eviction")
    witness(sim,m[2],listener,2,"delivery:8")
    check(not sim.conversation_view(sim.player_id).options.has("thank_for_help"),"another owner's witnessed help is not the human's to thank for")
    print("Exchange privacy checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
