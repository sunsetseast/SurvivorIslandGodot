extends SceneTree
## Phase 5E M1: registry completeness, v9 state validation, monotonic guard,
## significance retention and central tuning (CM1, CM8, MEM1, EXT1, TM5).
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func make(count_value := 2) -> SeasonSimulation:
    var catalog := OpeningFixture.catalog()
    var config := OpeningFixture.config(catalog,count_value)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config,catalog,false,"unclaimed").result(),config,catalog)
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,catalog)
    sim.initialize_opening(packet,ConversationTuning.RULESET_VERSION)
    return sim
func row(id: int, sig: int, with: String, tick := 0) -> Dictionary:
    return {"id":id,"x":1,"with":with,"speaker":with,"intent":"check_in","response":"engage","about":"","line":"default:0","tick":tick,"day":1,"sig":sig}
func _initialize() -> void:
    # Registry and templates: no dead ends, every live row complete (CM1, CM8).
    check(ConversationCatalog.errors().is_empty(),"catalog validator clean: "+str(ConversationCatalog.errors()))
    check(ConversationTemplates.errors().is_empty(),"template validator clean: "+str(ConversationTemplates.errors()))
    var live := ConversationCatalog.live_ids(9,"camp_life")
    for intent: String in ["read_person:trust","ask_source","spend_time","keep_between_us"]:
        check(intent in live,"OD5 intent live: "+intent)
    for intent: String in ["share_heard","play_style","if_we_lose","pitch","clear_the_air"]:
        check(intent not in live and ConversationCatalog.INTENTS.has(intent),"reserved row present but disabled: "+intent)
    check(ConversationCatalog.live_ids(8,"camp_life").is_empty(),"no v9 intent offered on v8")
    check(ConversationCatalog.live_ids(9,"post_immunity_losing").is_empty(),"no live intent in a phase that does not exist yet")
    var walked := 0
    for intent: String in live:
        var row: Dictionary=ConversationCatalog.INTENTS[intent]
        check(not row.follow_ups.is_empty() and ConversationCatalog.EXITS.has("end"),"follow-up and exit: "+intent)
        for response: String in row.responses:
            for style: String in ConversationTemplates.STYLES:
                for band: String in ConversationTemplates.BANDS:
                    var line := ConversationTemplates.pick(intent,response,style,band,walked*7919)
                    walked+=1
                    if line.is_empty() or ConversationTemplates.render(line,{"subject":"S","other":"O","need":"wood","mood":"steady","level":"Not sure yet.","role":"working"}).contains("{"):
                        check(false,"rendered line for "+intent+"."+response+" "+style+"/"+band)
            check(ConversationCatalog.retention(intent,response)>=0,"retention class "+intent+"."+response)
    check(walked>500,"catalog walk covered rows x responses x styles x bands")
    check(not ConversationTemplates.pick("_wrap","leave","steady","",0).is_empty(),"NPC wrap-up exit line exists")
    # TEMPLATE_CONTRACT rev 2: key precedence, slot caps, worst-case length.
    var fam := {"default":["d"],"warm":["s"],"close":["b"],"warm+close":["sb"]}
    check(ConversationTemplates.key_for(fam,"warm","close")=="warm+close","style+band key wins")
    check(ConversationTemplates.key_for(fam,"direct","close")=="close" and ConversationTemplates.key_for(fam,"warm","tense")=="warm" and ConversationTemplates.key_for(fam,"direct","tense")=="default","then band, then style, then default")
    check(ConversationTemplates.key_for({"default":[],"close":[],"warm":[]},"warm","close")=="close","band beats style when no combined key")
    check(ConversationTemplates.worst_case("Hi {subject} and {other}.")=="Hi  and .".length()+48,"worst case fills every slot at its cap")
    check(ConversationTemplates.clamp_slot("subject","X".repeat(60)).length()==int(ConversationTemplates.SLOT_MAX.subject),"slot values clamp to their cap")
    var long_name := "N".repeat(80)
    var worst_ok := true
    for intent: String in ConversationLines.LINES:
        for response: String in ConversationLines.LINES[intent]:
            for key: String in ConversationLines.LINES[intent][response]:
                for i in ConversationLines.LINES[intent][response][key].size():
                    var text := ConversationTemplates.render({"intent":intent,"response":response,"set":key,"variant":i},{"subject":long_name,"other":long_name,"source":long_name,"need":long_name,"role":long_name,"mood":long_name,"level":long_name,"topic":long_name,"condition":long_name})
                    if text.length()>ConversationTemplates.MAX_LINE or text.contains("{"): worst_ok=false
    check(worst_ok,"every filled line stays within 120 characters, even with oversized values")
    check(not ConversationTemplates.render(ConversationTemplates.pick("_wrap_need","leave","","",0),{}).contains("{"),"optional slot without a value uses its fallback")
    var names_ok := true
    var cast := make()
    for id: String in cast.roster:
        var name := str(cast.roster[id].name)
        if name.length()>ConversationTemplates.MAX_NAME: names_ok=false
        for intent: String in ConversationLines.LINES:
            if JSON.stringify(ConversationLines.LINES[intent]).contains(name) and name.length()>=3: names_ok=false
    check(names_ok,"fixture names fit the name cap and no line names a contestant")
    for fire_line: String in ConversationLines.LINES._wrap.leave.default: check(not fire_line.contains("fire") and not fire_line.contains("water"),"neutral _wrap assumes no activity: "+fire_line)
    for key: String in ConversationLines.LINES:
        check(not key.is_valid_int(),"templates are never keyed by contestant id")
    # Central tuning (TM5, OD1, OD6).
    check(ConversationTuning.DEFAULT_CLOCK_MODE=="relaxed" and is_equal_approx(float(ConversationTuning.CLOCK_MODES.relaxed.k),.25),"Relaxed quarter speed is the provisional default")
    check(ConversationTuning.CLOCK_ORDER==["relaxed","live","held"] and int(ConversationTuning.CLOCK_MODES.held.charge)==20,"three clock modes, Held charges per beat")
    check(ConversationTuning.APPROACH_TARGET_PER_DAY==[3,4] and not "MAX_APPROACHES_PER_DAY" in ConversationTuning.new().get_script().get_script_constant_map(),"approach target band, no daily maximum constant")
    check(ConversationTuning.NORMAL_RULESET_VERSION==8,"normal play stays on v8")

    var sim := make()
    check(sim.ruleset_version==9 and SocialExchange.valid(sim.social_exchange,sim.roster,sim.tick,sim.day()),"fresh v9 state valid")
    var ids: Array=sim.roster.keys()
    var owner: String=ids[0]
    var mate := ""
    var rival := ""
    for id: String in ids:
        if id==owner: continue
        if sim.roster[id].tribe==sim.roster[owner].tribe and mate.is_empty(): mate=id
        if sim.roster[id].tribe!=sim.roster[owner].tribe and rival.is_empty(): rival=id
    var base: Dictionary=sim.social_exchange
    var bad := base.duplicate(true)
    bad.version=2
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects unknown version")
    bad=base.duplicate(true)
    bad["extra"]=1
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects extra key")
    bad=base.duplicate(true)
    bad.history.erase(owner)
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects missing owner")
    bad=base.duplicate(true)
    bad.issued=1
    bad.history[owner]=[row(2,0,mate)]
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects id beyond issued")
    bad.issued=3
    bad.history[owner]=[row(2,0,mate),row(1,0,mate)]
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects non-increasing ids")
    bad.history[owner]=[row(1,0,rival)]
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects cross-tribe history")
    bad.history[owner]=[row(1,0,mate)]
    check(SocialExchange.valid(bad,sim.roster,0,1),"accepts a well-formed history row")
    bad.history[owner]=[row(1,9,mate)]
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects unknown retention class")
    var r := row(1,0,mate)
    r.intent="pitch_vote_now"
    bad.history[owner]=[r]
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects unknown intent")
    r=row(1,0,mate,5)
    bad.history[owner]=[r]
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects future tick")
    var rows := []
    for i in ConversationTuning.HISTORY+1: rows.append(row(i+1,0,mate))
    bad.issued=100
    bad.history[owner]=rows
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects ring over bound")
    bad=base.duplicate(true)
    bad.issued=1
    bad.claims[owner]=[{"id":1,"speaker":mate,"subject":rival,"kind":"work_seen","origin":"delivery:1","chain":[mate],"hop":1,"confidence":500,"detail":2,"other":"","tellers":[mate],"tick":0,"day":1,"sig":2}]
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects claim about a cross-tribe subject")
    var third := ""
    for id: String in ids:
        if id!=owner and id!=mate and sim.roster[id].tribe==sim.roster[owner].tribe: third=id
    bad.claims[owner][0].subject=third
    check(SocialExchange.valid(bad,sim.roster,0,1),"accepts a one-hop attributed claim")
    bad.claims[owner][0].kind="fabricated_rumor"
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects unknown claim kind")
    bad.claims[owner][0].kind="work_seen"
    bad.claims[owner][0].chain=[mate,third,mate,mate]
    bad.claims[owner][0].hop=4
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects chain beyond three hops")
    bad=base.duplicate(true)
    bad.intentions[mate]={"stage":"seeking"}
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects initiative records before M3 schema")
    bad=base.duplicate(true)
    bad.budgets[owner+":"+mate]={"day":1,"connect":1,"reads":0,"hearsay":[0,0,11,0],"intents":{}}
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects hearsay over cap")
    bad.budgets={owner+":"+rival:{"day":1,"connect":1,"reads":0,"hearsay":[0,0,0,0],"intents":{}}}
    check(not SocialExchange.valid(bad,sim.roster,0,1),"rejects cross-tribe budget")

    # Monotonic guard.
    var old := base.duplicate(true)
    old.issued=2
    old.history[owner]=[row(1,0,mate),row(2,0,mate)]
    var next := old.duplicate(true)
    check(SocialExchange.monotonic(old,next),"identical state is monotonic")
    next.issued=1
    check(not SocialExchange.monotonic(old,next),"issued regression is a conflict")
    next=old.duplicate(true)
    next.history[owner]=[row(1,0,mate)]
    check(not SocialExchange.monotonic(old,next),"ring rollback is a conflict")
    next=old.duplicate(true)
    next.initialized_tick=5
    check(not SocialExchange.monotonic(old,next),"re-initialization is a conflict")

    # Significance retention (MEM1): routine small talk is evicted first.
    var s := SocialExchange.initial(sim.roster,0)
    SocialExchange.keep(s,"history",owner,row(SocialExchange.issue(s),5,mate))
    SocialExchange.keep(s,"history",owner,row(SocialExchange.issue(s),3,mate))
    SocialExchange.keep(s,"history",owner,row(SocialExchange.issue(s),6,mate))
    for i in 60: SocialExchange.keep(s,"history",owner,row(SocialExchange.issue(s),0,mate))
    var kept: Array=s.history[owner]
    var classes := kept.map(func(h: Dictionary) -> int: return int(h.sig))
    check(kept.size()==ConversationTuning.HISTORY,"ring stays bounded")
    check(5 in classes and 3 in classes and 6 in classes,"secrecy, help and strong negative outlive 60 routine rows")
    check(int(kept.back().id)==int(s.issued),"newest routine row retained")
    var ordered := true
    for i in range(1,kept.size()): ordered=ordered and int(kept[i].id)>int(kept[i-1].id)
    check(ordered,"retained rows keep id order")
    for i in 30: SocialExchange.keep(s,"history",owner,row(SocialExchange.issue(s),6,mate))
    check(s.history[owner].size()==ConversationTuning.HISTORY and s.history[owner].all(func(h: Dictionary) -> bool: return int(h.sig)==6),"a full ring of significant rows evicts its oldest significant row")
    check(SocialExchange.valid(s,sim.roster,0,1),"retention output remains valid")

    # Style and band are attribute/relationship derived, never identity.
    check(SocialExchange.style({"aggression":.9})=="direct" and SocialExchange.style({"likeability":.8})=="warm" and SocialExchange.style({})=="steady","style from ratings")
    check(SocialExchange.band({"edge":[500,500,500,0],"knows":false,"negative_today":false})=="stranger","no first impression is a stranger")
    check(SocialExchange.band({"edge":[800,700,600,600],"knows":true,"negative_today":false})=="close","close band")
    check(SocialExchange.band({"edge":[800,700,600,600],"knows":true,"negative_today":true})=="guarded","recent negative is guarded")
    print("Exchange state checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
