extends SceneTree
## Owner-corrected T1–T18. Fixed seeds; no production score/wording tuning gates.
var checks := 0
var failures := 0
var finished := false
func _initialize() -> void: _run.call_deferred()
func check(value: bool,label: String) -> void:
    checks+=1
    if not value: failures+=1;printerr("FAIL: ",label)
func equal(a: Variant,b: Variant) -> bool: return JSON.stringify(ConversationLab.canonical(a),"",true)==JSON.stringify(ConversationLab.canonical(b),"",true)
func fresh(id := "B1") -> ConversationSliceSession:
    var s:=ConversationSliceSession.new()
    s.start(id)
    if id.begins_with("B"): check(s.answer_invitation("accept").ok,"real consented NPC approach opens "+id)
    else: check(s.begin().ok,"real player exchange opens "+id)
    return s
func options(s: ConversationSliceSession) -> Array:
    var view:=s.slice.selection()
    var rows: Array=view.primary.duplicate()
    for category: Dictionary in view.categories:
        for group: Dictionary in category.groups:rows.append_array(group.options)
    return rows
func close(s: ConversationSliceSession) -> void: s.close()
func _run() -> void:
    var a:=fresh("A")
    var first:=a.slice.selection()
    check(first.primary.slice(0,4).all(func(o: Dictionary)->bool:return o.category in ["connect","camp"]),"T1 first encounter prioritizes introductions/camp")
    check(ConversationMemory.met_state(a.slice.state.memory,a.lab.sim,a.lab.player(),a.lab.roles.sixth)=="unmet","T2 identity and first impression do not fabricate a prior conversation")
    var eligible:=ConversationSelect.eligible_subjects(a.slice,a.lab.player(),a.lab.roles.sixth)
    check(eligible.size()==7 and eligible.has(a.lab.roles.third),"T3 known eligible unmet tribemates remain discussable")
    check(not eligible.has(a.lab.player()) and not eligible.has(a.lab.roles.sixth),"T3 speaker/listener excluded")
    check(options(a).any(func(o: Dictionary)->bool:return o.key=="strategy_probe_early"),"T17 risky Day 1 strategy accessible without relationship unlock")
    check(a.choose("introduce_self").ok and a.choose("settling_good").ok,"T6 first encounter meaningful question has real answers")
    check(not options(a).any(func(o: Dictionary)->bool:return o.key=="introduce_self" or o.key=="ask_settling_in"),"T1/T4 settled introduction/question not offered again")
    a.choose("leave")
    a.later(64)
    var returned:=a.begin()
    for i in 80:
        if returned.ok:break
        a.later(8)
        returned=a.begin()
    check(returned.ok and a.lab.sim.tick>=64 and a.slice.state.live.history[0].move=="recall_prior_meeting","Demo A recognition after genuine elapsed time and autonomous availability")
    close(a)
    var b:=fresh()
    check(equal(b.slice.selection(),b.slice.selection()),"T4 rendering deterministic and side-effect free")
    var primary: Array=b.slice.selection().primary
    check(primary.size()>=3 and primary.size()<=5 and primary.all(func(o:Dictionary)->bool:return o.direct),"T4/T6 direct responses lead")
    check(primary.any(func(o:Dictionary)->bool:return o.key=="decline") and primary.any(func(o:Dictionary)->bool:return o.key=="unsure") and primary.any(func(o:Dictionary)->bool:return o.key=="ask_why"),"T6 uncertainty, refusal and counter-question")
    check(b.choose("answer_trust",b.lab.roles.third).ok,"B meaningful explicit subject selected")
    check(b.slice.state.live.topic.subject==b.lab.roles.third and b.slice.state.live.history.any(func(h:Dictionary)->bool:return not h.npc and h.text.contains("Dana")),"T8 selected subject survives wording/resolution")
    var reasons: Array=b.slice.selection().primary.filter(func(o:Dictionary)->bool:return o.move=="give_reason")
    check(not reasons.is_empty(),"owned completed water event offers a grounded reason")
    if reasons.is_empty(): close(b);quit(1);return
    var reason: Dictionary=reasons[0]
    check(reason.evidence>0 and reason.subject==b.lab.roles.third,"T8 reason grounded in owner evidence for bound subject")
    check(b.choose(str(reason.key),b.lab.roles.fourth).reason=="invalid_subject","T3 valid evidence key cannot be rebound to a different person")
    check(b.choose("give_reason:"+b.lab.roles.fourth).reason=="not_offered","T3 forged evidence/subject rejected")
    var raw:=ConversationSliceSave.encode(b)
    var decoded:=ConversationSliceSave.decode(raw)
    check(decoded.ok,"T13 actual SaveCodec accepts M2 engine/slice envelope")
    if decoded.ok:
        var loaded: ConversationSliceSession=decoded.session
        check(equal(b.slice.selection(),loaded.slice.selection()),"T13 current line, expectation, subjects, options and full history restore")
        var cmd: String=reason.key
        check(b.choose(cmd).ok and loaded.choose(cmd).ok,"T13 same next command accepted after reload")
        check(equal(b.slice.to_dict(),loaded.slice.to_dict()) and equal(b.lab.sim.snapshot(),loaded.lab.sim.snapshot()),"T13 continuation preserves exact state and real replies")
        close(loaded)
    check(not ConversationSliceSave.decode(raw+"x").ok,"T13 damaged envelope rejected")
    check(b.slice.gaps.is_empty(),"B no missing response or engine gap")
    check(b.slice.state.memory.ring.get(b.lab.roles.partner,[]).any(func(r:Dictionary)->bool:return r.prop.get("pred","")=="reports_observed_event" and r.channel=="told" and r.prop.event==reason.evidence_key),"T8/T16 reported evidence remains a sourced claim, not a broader invented work assessment")
    check(not b.slice.selection().has("ledger") and not JSON.stringify(b.slice.selection()).contains('"chain"'),"T16 no private provenance/ledger in player view")
    var owner: String=b.lab.roles.partner
    var seed:=ConversationMemory.remember(b.slice.state.memory,owner,{"kind":"commitment","channel":"told","counterparty":b.lab.player(),"day":1,"tick":0,"sig":4,"prop":{"pred":"promise"}})
    for i in 40:ConversationMemory.remember(b.slice.state.memory,owner,{"kind":"disclosure_personal","channel":"told","counterparty":b.lab.player(),"day":1,"tick":i,"sig":4,"prop":{"pred":"personal","args":[i]}})
    check(ConversationMemory.recall(b.slice.state.memory,owner,{"partner":b.lab.player()},2).any(func(r:Dictionary)->bool:return r.id==seed),"T10 significant same-owner record survives 40 competitors")
    close(b)
    var privacy:=fresh()
    var sim:=privacy.lab.sim
    sim.gathering_state.positions[privacy.lab.roles.fourth]=sim.gathering_state.positions[privacy.lab.player()].duplicate()
    privacy.slice.state.live.privacy="aside"
    check(not options(privacy).any(func(o:Dictionary)->bool:return o.key=="strategy_probe_early" or o.key=="trust_you"),"T16 aside label cannot override actual bystander")
    close(privacy)
    var c:=fresh("C")
    check(c.choose("share_why_here").ok,"C meaningful personal disclosure selected")
    c.choose("leave");c.later(128)
    var back:=c.begin(true)
    for i in 80:
        if back.ok:break
        c.later(8);back=c.begin(true)
    check(back.ok and c.lab.sim.tick>=128 and c.slice.state.live.history[0].move=="callback_disclosure","Demo C personal memory influences later actual interaction")
    check(c.slice.state.live.expectations.any(func(e:Dictionary)->bool:return e.kind=="personal_check"),"C callback question has relevant personal responses")
    check(c.choose("personal_hard").ok and c.history().back().npc,"C callback has an actual meaningful player answer and NPC reply")
    close(c)
    var responses: Array=[]
    for role: String in ["partner","third","fourth"]:
        var d:=ConversationSliceSession.new();d.start("D");d.approach(role);check(d.begin().ok,"D open "+role)
        check(d.choose("strategy_probe_early").ok,"T17 genuine early strategy "+role)
        if role=="partner":check(not d.history().any(func(h:Dictionary)->bool:return h.move=="private_story_later"),"D reserved NPC does not refuse an unasked personal question")
        responses.append(d.slice.state.live.history.filter(func(h:Dictionary)->bool:return h.npc).map(func(h:Dictionary)->String:return h.move))
        check(d.slice.gaps.is_empty(),"T14/D no unanswered NPC question "+role)
        if role=="partner":
            check(d.choose("get_to_know").ok and d.history().any(func(h:Dictionary)->bool:return h.move=="private_story_later"),"D reserved NPC can still decline an explicitly requested personal disclosure")
        close(d)
    check(not equal(responses[0],responses[1]) and not equal(responses[1],responses[2]),"T15 personalities differ in substantive response, not just wording")
    var other_inviter:=ConversationSliceSession.new();other_inviter.start("C");other_inviter.approach("third")
    check(other_inviter.invite("third","bond").ok and other_inviter.answer_invitation("accept").ok and other_inviter.selected=="third","T14 accepted different NPC becomes actual selected conversation partner")
    close(other_inviter)
    for answer: String in ["decline","defer"]:
        var invited:=ConversationSliceSession.new();invited.start("B1")
        check(invited.answer_invitation(answer).ok and invited.lab.sim.conversation_view(invited.lab.sim.player_id).get("invitation",{}).is_empty(),"T14 invitation "+answer+" reaches actual engine answer enum")
        check(invited.lab.sim._invite_closed[invited.lab.player()].status=={"decline":"brush_off","defer":"later"}[answer],"T14 real rejection/defer outcome retained")
        close(invited)
    var natural:=ConversationSliceSession.new();natural.start("C")
    natural.lab.sim.gathering_state.positions[natural.lab.player()]=CampGathering.STOCKPILE.duplicate()
    var arrived:=false
    for window in 180:
        natural.later(8)
        var invitation: Dictionary=natural.lab.sim.conversation_view(natural.lab.sim.player_id).get("invitation",{})
        if not invitation.is_empty():arrived=true;break
    check(arrived,"T14 normal scheduler independently approaches within observed half-day")
    check(arrived and natural.answer_invitation("accept").ok and natural.slice.active(),"T14 real autonomous invitation can be accepted interactively")
    close(natural)
    for answer: String in ["agree_request","decline_request","defer_request"]:
        var practical:=ConversationSliceSession.new();practical.start("C")
        practical.lab.sim.water_state.canteens[practical.lab.roles.partner]=500
        check(practical.invite("partner","practical").ok and practical.answer_invitation("accept").ok,"T14 actual practical request opens")
        check(options(practical).any(func(o:Dictionary)->bool:return o.key==answer),"T6 practical request exposes appropriate answer "+answer)
        var resolved:=practical.choose(answer)
        check(resolved.ok,"T14 practical answer reaches core agreement command "+answer)
        if resolved.ok:
            check(practical.slice.state.live.practical_outcome.outcome=={"agree_request":"agreed","decline_request":"declined","defer_request":"deferred"}[answer],"T14 actual core outcome retained "+answer)
        close(practical)
    var replay:=fresh()
    var request: Dictionary={"id":"m2-idempotent-command","exchange":replay.slice.state.live.id,"step":0,"key":"unsure","subject":""}
    check(replay.slice.command(request).ok,"T13 identified command resolves")
    var snapshot:=replay.slice.to_dict()
    check(replay.slice.command(request).ok and equal(snapshot,replay.slice.to_dict()),"T13 replayed command is idempotent")
    var restored:=ConversationSliceSave.decode(ConversationSliceSave.encode(replay))
    check(restored.ok,"T13 post-command save valid")
    if restored.ok:
        check(restored.session.slice.command(request).ok and equal(snapshot,restored.session.slice.to_dict()),"T13 receipt survives reload without repeating effects")
        close(restored.session)
    var repeated:=fresh()
    repeated.slice.command(request)
    check(equal(snapshot,repeated.slice.to_dict()),"T13 identical seed and explicit command replay identically")
    close(repeated)
    var alternative:=fresh()
    check(alternative.choose("decline").ok and not equal(snapshot,alternative.slice.to_dict()),"T13 different choice produces different state/hash")
    close(alternative)
    var cats: Array=replay.slice.selection().categories
    check(cats.all(func(cat:Dictionary)->bool:return not cat.groups.is_empty() and cat.groups.all(func(g:Dictionary)->bool:return not g.options.is_empty())),"T5 no empty categories or groups")
    check(not cats.any(func(cat:Dictionary)->bool:return cat.id=="idols"),"T5 unsupported categories absent")
    close(replay)
    check(ConversationSliceLines.errors().is_empty(),"T11 all authored text resolves supported slots")
    print("conversation_slice_test: %d checks, %d failures"%[checks,failures])
    finished=true
    quit(1 if failures else 0)
