extends SceneTree
## M4 owner corrections: real engine paths; controlled fixtures are labelled.
const LEGACY_HASHES := {"8":["3fc84c972881a872bc8589e8b9d751daaca1d10cddf76401fb37ed9a9fc0f42c","69792010960cd2dae8600b9a724aefde589496cef6d5fb9587168a9d2cac3230","0e8073539eaf5c2f11221df8ae121d53c2651361473bb359b1e1203720fc7e9f","9da6b6c2b23b1ef9503275e9d0fd23100fa5133ad6f29497c686f8f230de4406","610c76b87c4c1203a62fed13d41ca7e24fc8a72962ed592ff1175f05a2034475","bc751116ad14a13ee55b8925cfc8f99139c1ea14b362fdda7202d8e5d8774941","0f04a028cba80901002fc755d0b65a351660666f4bbc3a28fe64234e4ae4ccf6","2c14a8d9a7c91287ee27dcc5f037512c1b1e456407a040f66b1fd83f818c5408","adee4818813b0553e8acc6011650fccbb77968e44a0a3447c0dbef43bcb5f24b","df865def7d8f49580d60625e8fb6a8dc7f8832b54cf6b15ee53e81875dfa18c1","88c1d6fd0984758507bd6321ba9956532fd23348616e4b177ec9858d10749a97","f3916f0f3ba121f08e5cf74aadf15b3e979589066823c6c593b787b88c684968","ca0718088cd0c3b507c7f86f011ecbe6195ea2c73ce8d941a44a78a8344604fd","e1af3cc8f63459916f1b98cb01ac5fd8e1341e0c359374eb62e1ac129e2645c1","7d219e35fb690939de75ad9ad7788480881681d365436815c1edee2a0bd6f486","75dc23dab1ba4cff7c67148d4aa823679b89912ad2db1f029208884d66f804aa","1af07718d9e8ceeeaa62b271b88b6f2309413cb594d2de4e9413f8caef124129","69dba594882c80af4b8052dd4ba6c72f7aceca4a67c96b44cace3b2890d570af","a039b6eaf8551063c5bfe6b9703eebeb1a76ab75e8784e73fc39c079cfd242ac","46c65fa8a4ae78dfb0668b5f871c11acd268e3d52e05c638801249644789037e","d61a3feca8cd7708d8205c5e0e350848b7551d1c3e5247d019b256d704d48149","188c1ee3b707baf83270ec0ab39ad945090615c0be0c8bce4e42a4a968abd2c0","39d2a7780b72c920c564e0938fcbf43bfa0849fa128b421e0e6a5ebbaf12a4e7","80e5b98e96bf1c963b8aae2ac99fc1febc2b1d41a64e50fabe6a091732459c33","4352a4e6a76c6f87f9cbcec8933f1f59b0061149f3a859df6c025468fa88fca1","4fb123c21eed45e0ec1719ef60d10bee2c0d2ad472a5e1f09787a3ecc64ae5a7","4217ebb91f372512830c22876abd59980673038d22bcdc71152182a2cb4b2b2d","ad8b147a60c75d7004a419e58d48ecd268521f82bba5037e1e36154cc1fc9dec","287c6554c222dfa1fa57f4f17a2ffa89f9973d431d4bf4d5035f0cb76cb30f24","f74589d53550119f2d467c150ad3cd69caaa39aaac886cc0584fc978573c7551"],"9":["bb8673258d8e3e41717d123adcc912425c0427457e486a2e896cbc586c2731fa","95840ccf1f24456ce12473ff28648ddd385b782f03406ab548055e6011da25cf","5aa701c6d4e3999c269f4060dccdc4491de388f15b3811ce05676c2a628621d5","ffb44c10dbbd6c065276d54fc266475e77ea4667123ccd3c83678b17e90c6385","1fef46d21304b8e19f55a90daef1942b81c8125d747b43bb9482d7f806261c8d","7e099e1f99ae1821e8c471a3326bb73f18c2987634d9f05589e0585c21d02fe1","72b1aa12337c973a42d0e033b09588f1612aeb2bfa98aa5cf961a4735170ac12","e1daefa865ef2977786a4eed76c13d1749f7d9a0dad40eaa8b32254b6066f953","399fe69f48f2365b9b676ca2b3809c747d107b217ce9533d84fc93f96807984d","d53af83df22d520af36254cf2525332b1de9365ba692466655f06002461cf7da","276e75e23ca2c248ee357bb9e0751aea90d10a7dfe7e85b497e8a55c08cd99eb","73e54b7cb4c8509152b265c7010ee075abff91e526c63634c8be45b358118fca","8cd35e1ed304456a49fd392ceb67d85cac6bed2e90ea6f140247b147982dcd5c","9e75efe3a24d0d51df5688d2c2c889dfa42d909d5a1034d1ff0cb69dd210f9bd","1237de1d6d5965513d52748acd6ce4573d67ad0aad9b21a02238ae16ad994194","430c71477dda99cd0e7f9b1fd73d813ec2520527185bedf537b9c9ea05a762a7","1e653a7789d5ad3a071395b8d38be764753c9ca504a04a75bfa15e1a08238b83","50e73ecc9819eb395a0a0f683148719dd8a604fd81d9e925b175e92a6c5a18c9","75d74f3b8d18c0bbd3320a4ff09133b13b77314913e9893a1d45076df04ea435","0f16a1605b16612b3bf8c9262f3723c095b9ef74a8851645a1ede22b0719c704","69c2247c84cc5ef7b06f37672cefdc540357257ab7b232eecc550563850993f3","1c3e763fc2093cba55022377e74956dd7444a804ef0d3667efee7cd061b2790f","d63c525107ad3cf38ade2cff6106acbea9a5498fe2336e6510dde90254b75677","295da12948ccfcf6d702c209c9b32c21d0b35f7474bf35c2ca878390ff8d854a","fb0b939d95a51ac12819f561d98930a7c6557fa4df7895237a7c00974e883bb5","d9359227074ab09b4425159705d08a45b88699bea0f66f4bac0d66ffbe112834","d91a212ce1a472c7e2dc735ed29fbaf04ba3f8d0d3991517863e8f314531cb21","07f610b1be8298701e1185f2168333a13995a6a9db72b5497fad6f48171aa1ff","745f00e52169f192450d5bec7009a724e4751fbf3b26ef14eaafe8ef2d89d0c0","87408af4a5246ea9003b6560958af10ea886e5ef8e24c79ad4c7f22a1020976a"]}
var checks:=0
var failures:=0
func _initialize()->void:_run.call_deferred()
func check(ok: bool,label: String)->void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func claim(s: ConversationSliceSession,owner: String,source: String,subject: String,pred: String,day: int,confidence:=600,chain: Array=[])->int:
    return ConversationMemory.remember(s.slice.state.memory,owner,{"kind":"opinion","channel":"told","source":source,"counterparty":source,"subject":subject,"day":day,"tick":s.lab.sim.tick,"sig":3,"confidence":confidence,"chain":chain,"prop":{"pred":pred,"args":[source,subject]}})
func _run()->void:
    _styles()
    _claims()
    _freedom()
    _sources_and_corrections()
    _saves()
    _isolation()
    for demo: Dictionary in ConversationSliceDemos.all():
        var report:=ConversationSliceDemos.run(demo)
        check(report.error.is_empty() and report.slice_gaps.is_empty(),"complete demonstration resolves all offered inputs: "+str(demo.id))
    print("conversation_m4_test: %d checks, %d failures"%[checks,failures])
    quit(1 if failures else 0)
func _styles()->void:
    var s:=ConversationSliceSession.new();s.start("E")
    var sim:=s.lab.sim
    var owner: String=s.lab.roles.partner
    var me:=s.lab.player()
    var third: String=s.lab.roles.third
    # Comparable contexts: only gameplay style varies, all attributes neutral.
    for key: String in sim.roster[owner].attributes:sim.roster[owner].attributes[key]=5
    for other: String in sim.social_state.owners[owner].edges:
        sim.social_state.owners[owner].edges[other].scores=[600,600,500,100]
    ConversationMemory.remember(s.slice.state.memory,owner,{"kind":"observation","channel":"firsthand","counterparty":me,"subject":third,"day":1,"tick":0,"sig":3,"prop":{"pred":"seen_together","args":[me,third]}})
    var ranks: Dictionary={}
    var before:=sim.rng.state
    for style: String in ConversationObjectives.OBJECTIVE_BIAS:
        sim.gameplay_styles[owner]=style
        var rows:=ConversationObjectives.candidates(s.slice.state,sim,owner)
        ranks[style]=rows.slice(0,3).map(func(r: Dictionary)->String:return r.type+">"+r.recipient+":"+str(r.score))
    print("M4_STYLE_COMPARISON ",JSON.stringify(ranks))
    check(str(ranks["Social Genius"][0]).begins_with("form_relationship"),"social style prioritizes relationship over investigation")
    check(str(ranks["Shadow Strategist"][0]).begins_with("investigate"),"shadow style investigates legitimate evidence")
    check(str(ranks["Power Player"][0]).begins_with("share_information"),"power style prioritizes influence through information")
    check(ranks.values().any(func(r: Array)->bool:return r!=ranks["Shadow Strategist"]),"styles do not all rank investigation first")
    check(sim.rng.state==before,"objective scoring consumes no season RNG")
    sim.gameplay_styles[owner]="Social Genius"
    var old:=ConversationObjectives.evaluate(s.slice.state,sim,owner)
    sim.social_state.owners[owner].edges[old.recipient].scores[0]=100
    ConversationObjectives.evaluate(s.slice.state,sim,owner)
    check(ConversationObjectives.current(s.slice.state,owner).any(func(r: Dictionary)->bool:return r.id==old.id and r.status=="reconsidered"),"changed relationship reconsiders an open objective")
    s.close()
func _claims()->void:
    var s:=ConversationSliceSession.new();s.start("E")
    var me:=s.lab.player();var npc: String=s.lab.roles.partner;var third: String=s.lab.roles.third
    var memory: Dictionary=s.slice.state.memory
    var old:=claim(s,npc,me,third,"says_trusts",1,900,[me])
    var newer:=claim(s,npc,me,third,"says_distrusts",8,700,[me])
    var suspicion:=ConversationObjectives.interpret(memory,npc,newer,8)
    var b: Array=ConversationMemory.beliefs_about(memory,npc,me)
    check(suspicion>0 and b.back().prop.favored_record==newer and b.back().prop.interpretation=="possible_changed_opinion","recent credible claim can outweigh an older claim")
    check(memory._index[npc].rows.has(old) and memory._index[npc].rows.has(newer),"both conflicting records remain intact")
    var weak:=claim(s,npc,me,third,"says_distrusts",8,100,[me,third,npc])
    ConversationObjectives.interpret(memory,npc,weak,8)
    b=ConversationMemory.beliefs_about(memory,npc,me)
    check(b.back().prop.favored_record==old,"weak recent rumor does not automatically erase credible older statement")
    var source: String=s.lab.roles.fourth
    claim(s,npc,source,third,"says_distrusts",1)
    var report:=claim(s,npc,source,third,"says_trusts",2)
    ConversationObjectives.assess_source(memory,npc,report,2)
    check(ConversationObjectives.source_interest(memory,npc,report),"own earlier knowledge supports a possible source-interest interpretation")
    check(ConversationObjectives.effective_weight(memory,npc,memory._index[npc].rows[report],2)<ConversationObjectives.claim_weight(memory._index[npc].rows[report],2),"source interest affects credibility without changing original record")
    var no_history:=claim(s,me,source,third,"says_trusts",2)
    ConversationObjectives.assess_source(memory,me,no_history,2)
    check(not ConversationObjectives.source_interest(memory,me,no_history),"another owner's private knowledge cannot expose source motivation")
    s.close()
func _freedom()->void:
    for move: String in ["answer_trust","answer_distrust","like_not_trust","trust_changing","bluff_trust","unsure","decline","ask_why","trust_listener"]:
        var s:=ConversationSliceSession.new();s.start("B1");s.answer_invitation("accept")
        var subject: String=s.lab.roles.third if move in ["answer_trust","answer_distrust","like_not_trust","trust_changing","bluff_trust"] else ""
        var result:=s.choose(move,subject)
        check(result.ok,"distinct intention remains accessible: "+move)
        check(s.slice.gaps.is_empty(),"intention has a supported response: "+move)
        s.close()
    var ordinary:=ConversationSliceSession.new();ordinary.start("E");ordinary.begin()
    for intention: String in ["answer_trust","answer_distrust","like_not_trust","trust_changing","bluff_trust"]:
        check(not ordinary.slice._find(ordinary.slice.selection(),intention).is_empty(),"player may initiate their own assessment without waiting to be asked: "+intention)
    check(ordinary.choose("bluff_trust",ordinary.lab.roles.third).ok,"standalone bluff resolves through ordinary selection")
    check(ordinary.slice.state.live.history.any(func(h: Dictionary)->bool:return not h.npc and str(h.text).begins_with("I feel I can trust ") and not str(h.text).contains("Bluff")),"standalone assessment speaks a complete in-world statement")
    ordinary.close()
    var e:=ConversationSliceDemos.run(ConversationSliceDemos.find("M2.E"))
    check(e.error.is_empty(),"Demo E is an actual multi-turn sequence")
    print("M4_DEMO_E ",JSON.stringify(e.transcript))
    check(e.slice_state.host.any(func(h: Dictionary)->bool:return h.get("intention","")=="stir_conflict"),"deliberate conflict attempt stays host-side")
    var s:=ConversationSliceSession.new();s.start("B1");s.answer_invitation("accept")
    check(s.choose("request_confidentiality").ok,"private confidentiality request is interactive")
    s.choose("stir_conflict",s.lab.roles.third)
    check((s.slice.state.memory.ledger.get(s.lab.roles.partner,[])+s.slice.state.memory.ring.get(s.lab.roles.partner,[])).any(func(r: Dictionary)->bool:return r.prop.get("basis","")=="speaker_suggestion" and r.confidential and r.prov=="claim"),"protected stirring is a confidential claim, never an objective fact")
    s.close()
    var redirect:=ConversationSliceSession.new();redirect.start("B1");redirect.answer_invitation("accept")
    redirect.choose("change_subject")
    check(redirect.slice.open_expectation().get("kind","")=="choose_topic","topic invitation is a meaningful question")
    check(redirect.choose("ask_camp").ok,"topic invitation can be answered with an actual supported camp question")
    check(redirect.slice.state.live.expectations.any(func(r: Dictionary)->bool:return r.kind=="choose_topic" and r.status=="answered"),"topic selection resolves the invitation as answered")
    redirect.close()
func _saves()->void:
    var s:=ConversationSliceSession.new();s.start("E");s.begin();s.choose("request_confidentiality")
    var raw:=ConversationSliceSave.encode(s)
    var loaded:=ConversationSliceSave.decode(raw)
    check(loaded.ok,"M4 style metadata survives genuine envelope validation")
    if loaded.ok:
        var t: ConversationSliceSession=loaded.session
        check(t.lab.sim.gameplay_styles==s.lab.sim.gameplay_styles,"catalog styles are rebuilt exactly on restore")
        check(JSON.stringify(ConversationLab.canonical(t.slice.to_dict()))==JSON.stringify(ConversationLab.canonical(s.slice.to_dict())),"mid-conversation state continues exactly")
        var first:=s.choose("stir_conflict",s.lab.roles.third)
        var second:=t.choose("stir_conflict",t.lab.roles.third)
        check(first==second and JSON.stringify(ConversationLab.canonical(t.slice.to_dict()))==JSON.stringify(ConversationLab.canonical(s.slice.to_dict())),"same next input after reload has identical state and response")
        t.close()
    check(ConversationSeasonStore.ROOT=="user://conversation-m4" and ConversationSliceSave.SLOT=="survivor-conversation-m2-slot-1","M4 writes an isolated season directory; previous slot is read-only compatibility")
    s.close()

func _sources_and_corrections()->void:
    var s:=ConversationSliceSession.new();s.start("B1");s.answer_invitation("accept")
    var npc: String=s.lab.roles.partner;var me:=s.lab.player();var third: String=s.lab.roles.third
    var id:=ConversationMemory.remember(s.slice.state.memory,npc,{"kind":"observation","channel":"told","source":third,"counterparty":me,"subject":third,"day":1,"tick":0,"sig":4,"confidential":true,"prop":{"pred":"seen_together","args":[me,third]}})
    s.slice.state.live.evidence=[id]
    check(s.choose("ask_source").ok,"source clarification is offered for real evidence")
    check(s.slice.line_log.any(func(l: Dictionary)->bool:return l.move=="source_protected") and not s.slice.line_log.any(func(l: Dictionary)->bool:return l.move=="source_named"),"confidential source cannot be disclosed by an explicit question")
    var old:=claim(s,npc,me,third,"says_trusts",1)
    var newer:=claim(s,npc,me,third,"says_distrusts",2)
    s.slice.state.live.evidence=[old,newer]
    check(ConversationFlow._cite_evidence(s.slice) and s.slice.open_expectation().kind=="clarify_claim","conflicting claims open an appropriate, answerable question")
    check(s.choose("correct_record").ok,"player can correct an earlier statement rather than being forced to agree")
    var all_rows: Array=s.slice.state.memory.ledger.get(npc,[])+s.slice.state.memory.ring.get(npc,[])
    check(all_rows.any(func(r: Dictionary)->bool:return r.prop.get("pred","")=="corrects_earlier_statement" and r.prop.support==[old,newer]),"correction cites both preserved earlier records")
    var watcher: String=s.lab.roles.fourth
    s.lab.sim.gathering_state.positions[watcher]=s.lab.sim.gathering_state.positions[me].duplicate()
    check(not s.slice.private_enough(),"actual audience overrides an asserted private setting")
    s.close()
func _isolation()->void:
    for version in [8,9]:
        var lab:=ConversationLab.new();lab.start(ConversationLabScenarios.find("L1"));lab.sim.ruleset_version=version
        var hashes: Array=[]
        for tick in 3000:
            lab.sim.advance_locations([])
            if tick%100==0:hashes.append(JSON.stringify(ConversationLab.canonical(lab.sim.snapshot()),"",true).sha256_text())
        check(hashes==LEGACY_HASHES[str(version)],"normal v%d matches M3 3581695 at all 30 state/RNG/tick checkpoints"%version)
        lab.close()
