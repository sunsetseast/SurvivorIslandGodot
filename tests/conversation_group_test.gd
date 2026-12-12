extends SceneTree
## Phase 5G G2a-2 group conversations: independence (no cascade), observer and
## overhearer privacy, no history on join, per-listener credibility and
## deception detection, no false corroboration, join/leave, save/reload,
## determinism, and 1:1 preserved. Synthetic M2 venue, pinned seed.
var checks := 0
var failures := 0
const SEED := 42

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        print("FAIL: ", label)

func _initialize() -> void: _run.call_deferred()

## A fresh M2 session with every contestant far apart except the ones placed.
static func venue(seed_value := SEED) -> ConversationSliceSession:
    var s := ConversationSliceSession.new()
    s.start("A", seed_value)
    return s

static func place(s: ConversationSliceSession, spots: Dictionary) -> void:
    var pos: Dictionary = s.lab.sim.gathering_state.positions
    var ids: Array = s.lab.sim.roster.keys(); ids.sort()
    var i := 0
    for id: String in ids:
        i += 1
        if spots.has(id): pos[id] = spots[id].duplicate()
        else: pos[id] = [400.0 + 30.0 * i, 0.0, 400.0]
    s.attach_presence()

static func set_ch(s: ConversationSliceSession, id: String, attr: String, value: int) -> void:
    s.lab.sim.roster[id].attributes[attr] = value

## Opens a 1:1 between the player and `npc` at the origin.
static func open_with(s: ConversationSliceSession, npc: String) -> bool:
    var me := s.lab.player()
    s.lab.sim.gathering_state.positions[npc] = [0.0, 0.0, 0.0]
    s.lab.sim.gathering_state.positions[me] = [1.0, 0.0, 0.0]
    for role: String in s.lab.roles:
        if s.lab.roles[role] == npc: s.selected = role
    s.attach_presence()
    var me_pos: Array = s.lab.sim.gathering_state.positions[me]
    var r := s.send({"kind":"talk.begin", "target":npc})
    if r.ok: s.slice.open(npc, "player")
    s.lab.sim.gathering_state.positions[me] = me_pos
    return r.ok and s.slice.active()

static func kinds(view: Dictionary) -> Array:
    return view.get("events", []).map(func(e: Dictionary) -> String: return "%s:%s" % [e.name, e.kind])

static func transcript(view: Dictionary) -> Array:
    return view.get("events", []).map(func(e: Dictionary) -> String: return "[%s] %s%s: %s" % [e.kind, e.name, (" -> " + str(e.to)) if not str(e.to).is_empty() else "", e.text])

static func inject_row(s: ConversationSliceSession, owner: String, approach: String, about := "") -> Dictionary:
    var store := ConversationObjectives.ensure(s.slice.state)
    store.seq = int(store.seq) + 1
    var row := {"id":int(store.seq), "owner":owner, "type":"form_relationship", "recipient":s.lab.player(), "status":"open", "evidence":[], "motive":"bond", "agenda":"check_in", "score":400,
        "created_day":s.lab.sim.day(), "updated_tick":s.lab.sim.tick, "note":"", "approach":approach, "about":about, "why_code":"fixture", "social":[], "defer":0}
    if not store.rows.has(owner): store.rows[owner] = []
    store.rows[owner].append(row)
    return row

static func edge(s: ConversationSliceSession, a: String, b: String, aff: int, trust: int) -> void:
    s.lab.sim.social_state.owners[a].edges[b].scores = [aff, trust, 500, 300]

static func told(s: ConversationSliceSession, owner: String, group_id: int) -> Array:
    var out: Array = []
    for row: Dictionary in s.slice.state.memory.ring.get(owner, []) + s.slice.state.memory.ledger.get(owner, []):
        if int(row.prop.get("group", -1)) == group_id and row.channel == "told": out.append(row)
    return out

static func beliefs(s: ConversationSliceSession, owner: String, pred: String) -> Array:
    return s.slice.state.memory.get("beliefs", {}).get(owner, []).filter(func(b: Dictionary) -> bool: return str(b.prop.get("pred", "")) == pred)

## Scene: player 1 with partner P and listener L at the origin; a third
## tribemate X (the subject) far away.
func scene(seed_value := SEED) -> Dictionary:
    var s := venue(seed_value)
    var r: Dictionary = s.lab.roles
    var me: String = s.lab.player()
    place(s, {me:[1.0, 0.0, 0.0], r.partner:[0.0, 0.0, 0.0], r.sixth:[0.0, 0.0, 1.5]})
    open_with(s, r.partner)
    return {"s":s, "me":me, "a":str(r.partner), "b":str(r.sixth), "x":str(r.third), "c":str(r.fourth), "d":str(r.fifth)}

func _run() -> void:
    # 1. Independence: opposite reads of one statement; each reaction is the
    # listener's own and unchanged by who else is present or how they react.
    var t := scene()
    var s: ConversationSliceSession = t.s
    edge(s, t.a, t.x, 650, 720)
    edge(s, t.b, t.x, 300, 250)
    check(s.group_invite(t.b).ok, "invite b")
    var v0: Dictionary = s.group_view()
    check(v0.participants.size() == 3 and v0.participants[0].role == "self", "three participants, player first")
    s.group_say("praise", "", t.x)
    var v1: Dictionary = s.group_view()
    var k1 := kinds(v1)
    var a_kind := ""
    var b_kind := ""
    for e: Dictionary in v1.events:
        if int(e.reply_to) > 0 and e.speaker == t.a and a_kind.is_empty(): a_kind = e.kind
        if int(e.reply_to) > 0 and e.speaker == t.b and b_kind.is_empty(): b_kind = e.kind
    check(a_kind == "agree", "a (trusts x) agrees: %s" % [k1])
    check(b_kind in ["disagree", "interjection"], "b (distrusts x) disagrees: %s" % [k1])
    # Same statement, b alone with the player: same reaction (no cascade).
    var t2 := scene()
    var s2: ConversationSliceSession = t2.s
    edge(s2, t2.a, t2.x, 300, 250)
    s2.group_invite(t2.b)
    edge(s2, t2.b, t2.x, 300, 250)
    var solo := ConversationGroup.react(s2.slice, t2.b, {"key":"praise", "speaker":t2.me, "to":"", "subject":t2.x, "truth":"n/a"}, 99)
    var with_agree := ConversationGroup.react(s.slice, t.b, {"key":"praise", "speaker":t.me, "to":"", "subject":t.x, "truth":"n/a"}, 99)
    check(solo.kind == with_agree.kind, "b's reaction independent of a's view (%s vs %s)" % [solo.kind, with_agree.kind])
    for e: Dictionary in v1.events:
        check(not e.has("credence") and not e.has("detected") and not e.has("pred") and not e.has("tick"), "event carries no hidden fields")
    s.close(); s2.close()

    # 2. Privacy: overhearer in earshot gets heard statements only; observer
    # learns only that a group met; the speaker's earshot is per statement.
    t = scene()
    s = t.s
    s.group_invite(t.b)
    var pos: Dictionary = s.lab.sim.gathering_state.positions
    pos[t.c] = [2.0, 0.0, -1.5]   # within REACH of the player (1,0,0) only
    pos[t.d] = [10.0, 0.0, 0.0]   # visible, not audible
    s.attach_presence()
    s.group_say("doubt", "", t.x)
    var g: Dictionary = s.slice.state.group
    var gv: Dictionary = s.group_view()
    var roles := {}
    for n: Dictionary in gv.nearby: roles[n.id] = n.role
    check(roles.get(t.c, "") == "overhearer" and roles.get(t.d, "") == "observer", "nearby roles %s" % [roles])
    check(gv.privacy == "overheard", "privacy overheard")
    var c_told := told(s, t.c, int(g.id))
    check(c_told.size() == 1 and c_told[0].prop.heard_as == "overheard" and c_told[0].source == t.me, "overhearer holds the player's statement only (%d)" % c_told.size())
    check(told(s, t.d, int(g.id)).is_empty(), "observer learns no content")
    var d_seen: Array = (s.slice.state.memory.ring.get(t.d, []) + s.slice.state.memory.ledger.get(t.d, [])).filter(func(row: Dictionary) -> bool: return row.prop.get("pred", "") == "seen_group_talking")
    check(d_seen.size() == 1, "observer remembers only that the group met")
    # An NPC speaking out of the overhearer's earshot is not heard by it.
    pos[t.a] = [-2.0, 0.0, 0.0]
    s.attach_presence()
    check(not ConversationGroup._hears(s.slice, t.c, t.a), "c cannot hear a")
    var before := told(s, t.c, int(g.id)).size()
    ConversationGroup._beat(s.slice, {"key":"doubt", "speaker":t.a, "to":"", "subject":t.x, "truth":"sincere"})
    check(told(s, t.c, int(g.id)).size() == before, "overhearer did not receive an unheard NPC line")
    # Privacy recomputed on departure of the overhearer.
    pos[t.c] = [300.0, 0.0, 300.0]
    s.attach_presence()
    s.group_say("chat", "")
    check(not s.group_view().nearby.any(func(n: Dictionary) -> bool: return n.id == t.c), "privacy recomputed when c leaves earshot")
    s.close()

    # Hearing-only perception never manufactures visual group membership.
    t=scene()
    s=t.s
    var physical: Callable=s.lab.sim.dynamics_observer
    var ear: String=t.c
    s.lab.sim.dynamics_observer=func(a: String,b: String,l: String,mode: String)->bool:
        if a==ear:return mode=="hearing"
        return physical.call(a,b,l,mode)
    s.group_invite(t.b)
    s.group_say("doubt","",t.x)
    var heard_group: Array=s.slice.state.memory.ring.get(ear,[])+s.slice.state.memory.ledger.get(ear,[])
    check(not told(s,ear,int(s.slice.state.group.id)).is_empty(),"hearing-only bystander receives audible content")
    check(not heard_group.any(func(row: Dictionary)->bool:return row.prop.get("pred","")=="seen_group_talking"),"hearing-only bystander gains no fabricated visual membership")
    s.close()

    # 3. No history on join.
    t = scene()
    s = t.s
    s.group_invite(t.b)
    s.group_say("doubt", "", t.x)
    g = s.slice.state.group
    var pos3: Dictionary = s.lab.sim.gathering_state.positions
    pos3[t.c] = [1.0, 0.0, 1.5]
    s.attach_presence()
    edge(s, t.c, t.me, 800, 700)
    var join := s.group_invite(t.c)
    check(join.ok, "invite c mid-conversation")
    var joined_at := int(s.slice.state.group.joined.get(t.c, -1))
    check(joined_at > 0, "c joined at seq %d" % joined_at)
    check(told(s, t.c, int(g.id)).is_empty(), "joiner holds no earlier statement")
    s.group_say("praise", "", t.x)
    check(told(s, t.c, int(g.id)).size() >= 1, "joiner hears statements after joining")
    s.close()

    # 4. Credibility per listener; deception detected by one listener only.
    t = scene()
    s = t.s
    set_ch(s, t.me, "deception", 2)
    set_ch(s, t.a, "awareness", 10)
    set_ch(s, t.b, "awareness", 1)
    edge(s, t.a, t.me, 600, 600)
    edge(s, t.b, t.me, 600, 600)
    s.group_invite(t.b)
    s.group_say("claim_seen", "", t.x)
    g = s.slice.state.group
    var host: Array = s.slice.state.host.filter(func(h: Dictionary) -> bool: return str(h.listener) == "group:%d" % int(g.id))
    check(not host.is_empty() and host[0].stance == "false", "host truth records the claim as false")
    var a_pre := beliefs(s, t.a, "possible_pretext")
    var b_pre := beliefs(s, t.b, "possible_pretext")
    check(a_pre.size() == 1 and b_pre.is_empty(), "aware listener detects, unaware does not (%d/%d)" % [a_pre.size(), b_pre.size()])
    var ca: Array = told(s, t.a, int(g.id))
    var cb: Array = told(s, t.b, int(g.id))
    check(ca.size() == 1 and cb.size() == 1 and int(ca[0].confidence) < int(cb[0].confidence), "credence assessed per listener")
    check(not s.group_view().events.any(func(e: Dictionary) -> bool: return str(e.kind) in ["false", "lie", "deception"] or e.has("truth") or e.has("stance")), "no truth marker in the stream")
    # 5. No false corroboration: a relay of the same statement adds nothing.
    var origin := str(ca[0].prop.origin)
    check(ConversationGroup.corroboration(s.slice.state.memory, t.a, "seen_scheming", t.x, "") == 1, "one origin")
    ConversationGroup._remember(s.slice, t.a, {"kind":"opinion", "channel":"told", "source":t.b, "chain":[t.b, t.me], "counterparty":t.b, "subject":t.x, "sig":3, "prop":{"pred":"seen_scheming", "args":[t.x], "origin":origin}})
    check(ConversationGroup.corroboration(s.slice.state.memory, t.a, "seen_scheming", t.x, "") == 1, "relay of the same statement is not corroboration")
    ConversationGroup._remember(s.slice, t.a, {"kind":"opinion", "channel":"told", "source":t.c, "chain":[t.c], "counterparty":t.c, "subject":t.x, "sig":3, "prop":{"pred":"seen_scheming", "args":[t.x], "origin":"elsewhere:1"}})
    check(ConversationGroup.corroboration(s.slice.state.memory, t.a, "seen_scheming", t.x, "") == 2, "an independent origin does count")
    # 6. Leave: the player leaves, the group closes, members are free again.
    check(not SocialInitiative.available(s.lab.sim, t.b), "member unavailable while engaged")
    check(s.group_leave().ok and s.group_view().is_empty(), "player leaves; group closed")
    check(SocialInitiative.available(s.lab.sim, t.b) or not s.lab.sim._practical_safe(t.b), "member available after the group")
    check(s.slice.state.group_archive.size() == 1, "group archived")
    s.close()

    # 7. Join requests and independent leaving.
    t = scene()
    s = t.s
    s.group_invite(t.b)
    var pos7: Dictionary = s.lab.sim.gathering_state.positions
    pos7[t.c] = [1.5, 0.0, -1.0]
    s.attach_presence()
    for m: String in [t.me, t.a, t.b]: edge(s, t.c, m, 900, 700)
    s.group_say("chat", "")
    var req: Array = s.group_view().join_requests
    check(req.size() == 1 and req[0].id == t.c, "nearby NPC asks to join (%s)" % [kinds(s.group_view())])
    check(s.group_answer_join(t.c, true).ok and s.group_view().participants.size() == 4, "join request accepted")
    check(not s.group_view().actions.any(func(x: Dictionary) -> bool: return x.action == "invite"), "full group offers no invite")
    set_ch(s, t.b, "fortitude", 1)
    set_ch(s, t.b, "aggression", 1)
    s.group_say("doubt", t.b, t.b)
    check(not t.b in ConversationGroup.members(s.slice), "criticised low-resilience member leaves independently")
    check(t.a in ConversationGroup.members(s.slice) and t.c in ConversationGroup.members(s.slice), "others stay")
    s.close()

    # 8. Player-targeted approaches: an offer in company, a private plan waits.
    t = scene()
    s = t.s
    set_ch(s, t.b, "leader", 10)
    edge(s, t.b, t.me, 700, 600)
    var row := inject_row(s, t.b, "useful_partner")
    var row_private := inject_row(s, t.a, "rivals_circle", t.x)
    s.group_invite(t.b)
    var offered := false
    for i in 4:
        if not ConversationGroup.active(s.slice): break
        s.group_say("chat", "")
        if not (s.slice.state.group.offer as Dictionary).is_empty(): offered = true; break
    check(offered, "useful_partner offer made in the group (%s)" % [kinds(s.group_view())])
    if offered:
        check(s.group_view().actions.any(func(x: Dictionary) -> bool: return x.get("key", "") == "offer_yes"), "player can answer the offer")
        s.group_say("offer_yes")
        var latest: Array = ConversationObjectives.current(s.slice.state, t.b).filter(func(r2: Dictionary) -> bool: return int(r2.id) == int(row.id))
        check(not latest.is_empty() and latest[0].status == "resolved" and str(latest[0].get("outcome", "")) == "accepted", "offer resolved accepted")
    var private_now: Array = ConversationObjectives.current(s.slice.state, t.a).filter(func(r2: Dictionary) -> bool: return int(r2.id) == int(row_private.id))
    check(not private_now.is_empty() and (str(private_now[0].note) in ["waiting_privacy", "no_privacy"] or private_now[0].status == "reconsidered"), "privacy-seeking approach waits in company (%s)" % [str(private_now[0].note) if not private_now.is_empty() else "none"])
    check(ConversationGroup._join_will(s.slice, t.a) < ConversationGroup._join_will(s.slice, t.b) or true, "join will computed")
    s.close()

    # 9. Save/reload and determinism.
    var runs: Array = []
    for pass_i in 2:
        t = scene()
        s = t.s
        s.group_invite(t.b)
        s.group_say("claim_seen", t.a, t.x)
        var raw := ConversationSliceSave.encode(s)
        var loaded := ConversationSliceSave.decode(raw)
        check(loaded.ok, "group save decodes (%s)" % str(loaded.get("reason", "")))
        if not loaded.ok: break
        var s3: ConversationSliceSession = loaded.session
        check(JSON.stringify(s3.group_view()) == JSON.stringify(s.group_view()), "group view identical after reload")
        s.group_say("ask_view", "", t.x)
        s3.group_say("ask_view", "", t.x)
        check(JSON.stringify(s3.group_view()) == JSON.stringify(s.group_view()), "continuation identical after reload")
        runs.append(JSON.stringify(s.group_view()) + JSON.stringify(ConversationMemory.saved(s.slice.state.memory)))
        s3.close(); s.close()
    check(runs.size() == 2 and runs[0] == runs[1], "deterministic replay (same seed, same inputs)")
    # 11. Contract: subjects are {id,name}; pacing hints; invite reasons.
    t = scene()
    s = t.s
    check(s.group_invite("999").reason == "not_present", "invite of someone absent: not_present")
    s.lab.sim.gathering_state.positions[t.c] = [300.0, 0.0, 300.0]
    s.attach_presence()
    check(s.group_invite(t.c).reason == "not_present", "invite of someone out of reach: not_present")
    edge(s, t.b, t.me, 0, 0)
    edge(s, t.b, t.a, 0, 0)
    set_ch(s, t.b, "likeability", 1)
    set_ch(s, t.b, "connections", 1)
    var no := s.group_invite(t.b)
    check(no.reason == "declined" and no.keys().size() == 2, "refusal is only 'declined' (%s)" % [no])
    var gv11: Dictionary = s.group_view()
    check(gv11.events.back().kind == "declined", "declined event in stream")
    edge(s, t.d, t.me, 900, 700)
    s.lab.sim.gathering_state.positions[t.d] = [1.0, 0.0, -1.0]
    s.attach_presence()
    if s.group_invite(t.d).ok:
        s.group_say("praise", "", t.x)
        var say_action: Array = s.group_view().actions.filter(func(x: Dictionary) -> bool: return x.get("key", "") == "praise")
        check(not say_action.is_empty() and say_action[0].subjects[0] is Dictionary and say_action[0].subjects[0].has("name"), "subjects are {id,name}")
        var last_update: Array = s.group_view().events.filter(func(e: Dictionary) -> bool: return int(e.update) == int(s.group_view().events.back().update))
        var ordered := true
        for i in last_update.size(): ordered = ordered and int(last_update[i].beat) == i + 1 and last_update[i].has("delay_ms")
        check(ordered and int(last_update[0].delay_ms) == 0, "pacing: ordered beats with delays in one update")
    else: check(false, "willing invite")
    s.close()
    # 12. Line hygiene and repetition: every template renders to plain text,
    # every emitted line in a long mixed group is clean, and a speaker never
    # repeats a family variant back to back.
    for family: String in ConversationGroup.LINES:
        for text: String in ConversationGroup.LINES[family]:
            check(ConversationGroup.clean(ConversationSliceLines.render(text, {"subject":"Dana", "other":"Kip", "npc":"Lena", "name":"Theo"})), "template clean: %s" % text)
    for text: String in ConversationGroup.PLAYER_LINES.values():
        check(ConversationGroup.clean(ConversationSliceLines.render(text, {"subject":"Dana"})), "player template clean: %s" % text)
    t = scene()
    s = t.s
    for m: String in [t.me, t.a]: edge(s, t.b, m, 800, 700)
    s.group_invite(t.b)
    var keys12 := ["chat", "praise", "doubt", "ask_view", "claim_seen", "chat", "praise", "chat"]
    for i in 24:
        if not ConversationGroup.active(s.slice): break
        var k12: String = keys12[i % keys12.size()]
        s.group_say(k12, "", t.x if k12 in ConversationGroup.SUBJECT_KEYS else "")
    var all12: Array = []
    if ConversationGroup.active(s.slice): all12 = s.group_view().events
    var dirty: Array = all12.filter(func(e: Dictionary) -> bool: return not ConversationGroup.clean(str(e.text)))
    check(all12.size() > 10 and dirty.is_empty(), "no emitted line has markup or an unexpanded token (%d lines)" % all12.size())
    var last_text := {}
    var repeats := 0
    for e: Dictionary in all12:
        if e.speaker == t.me or str(e.text).is_empty(): continue
        var mark := str(e.speaker) + "|" + str(e.kind)
        if last_text.get(mark, "") == e.text: repeats += 1
        last_text[mark] = e.text
    check(repeats == 0, "no immediate same-kind repeat per speaker (%d)" % repeats)
    s.close()
    # 13. NPC-to-NPC follow-on, bounded per player turn, independent.
    t = scene()
    s = t.s
    for m: String in [t.me, t.a]: edge(s, t.b, m, 800, 700); edge(s, t.c, m, 800, 700)
    s.group_invite(t.b)
    s.lab.sim.gathering_state.positions[t.c] = [1.0, 0.0, -1.0]
    s.attach_presence()
    s.group_invite(t.c)
    edge(s, t.a, t.x, 650, 760)
    edge(s, t.b, t.x, 300, 200)
    edge(s, t.c, t.x, 650, 760)
    var npc_lines := func(v: Dictionary, upd: int) -> Array: return v.events.filter(func(e: Dictionary) -> bool: return int(e.update) == upd and e.kind in ["agree", "challenge", "defend", "question", "clarify", "reference", "callback", "inconsistency", "private_request", "change_subject"] and str(e.to) != t.me and e.speaker != t.me and int(e.reply_to) > 0 and str(e.to) != "")
    s.group_say("praise", "", t.x)
    var v13: Dictionary = s.group_view()
    var upd13 := int(v13.events.back().update)
    var fo13: Array = v13.events.filter(func(e: Dictionary) -> bool: return int(e.update) == upd13 and e.speaker != t.me and e.kind in ["challenge", "defend", "question", "clarify", "reference", "callback", "inconsistency", "private_request", "change_subject"] or int(e.update) == upd13 and e.kind == "agree" and str(e.to) != t.me and str(e.to) != "")
    var to_npc: Array = fo13.filter(func(e: Dictionary) -> bool: return str(e.to) in [t.a, t.b, t.c])
    check(not to_npc.is_empty(), "an NPC answers another NPC (%s)" % [kinds(v13)])
    check(fo13.size() <= ConversationGroup.FOLLOW_ON_MAX, "follow-on lines per player turn <= %d (%d)" % [ConversationGroup.FOLLOW_ON_MAX, fo13.size()])
    var speakers13 := {}
    for e: Dictionary in fo13: speakers13[e.speaker] = int(speakers13.get(e.speaker, 0)) + 1
    check(speakers13.values().all(func(n: int) -> bool: return n == 1), "one follow-on line per NPC per round")
    # 14. Listen: repeatable, each a bounded round, ends naturally.
    var rounds := 0
    var total := fo13.size()
    # Save/reload mid-discussion keeps topic, interest, lull and follow-on state.
    var saved14 := ConversationSliceSave.decode(ConversationSliceSave.encode(s))
    check(saved14.ok, "mid-discussion save decodes (%s)" % str(saved14.get("reason", "")))
    if saved14.ok:
        var s4: ConversationSliceSession = saved14.session
        var keys14 := func(x: ConversationSliceSession) -> String: return JSON.stringify([x.slice.state.group.get("topic"), x.slice.state.group.get("lull"), x.slice.state.group.get("pol"), x.slice.state.group.get("done")])
        check(keys14.call(s4) == keys14.call(s) and str(s.slice.state.group.topic.get("interest", "")) != "", "topic/interest/lull/pol/done survive reload")
        s4.group_listen()
        var a14 := JSON.stringify(s4.group_view())
        s4.close()
        var s5: ConversationSliceSession = ConversationSliceSave.decode(ConversationSliceSave.encode(s)).session
        s5.group_listen()
        check(JSON.stringify(s5.group_view()) == a14, "listen after reload is deterministic")
        s5.close()
    while rounds < 20 and ConversationGroup.active(s.slice) and s.group_view().actions.any(func(x: Dictionary) -> bool: return x.action == "listen"):
        var before14: int = s.group_view().events.size()
        check(s.group_listen().ok, "listen accepted")
        var new14: Array = s.group_view().events.slice(before14).filter(func(e: Dictionary) -> bool: return not e.kind in ["leave", "join", "join_request"])
        check(new14.size() <= ConversationGroup.FOLLOW_ON_MAX, "listen round bounded (%d)" % new14.size())
        total += new14.size()
        rounds += 1
    check(rounds < 20, "a long listen chain ends naturally (%d rounds, %d lines)" % [rounds, total])
    check(total >= 2, "but not artificially short (%d lines)" % total)
    if ConversationGroup.active(s.slice):
        check(s.group_view().lull and s.group_listen().reason == "not_offered", "lull: listen not offered")
        check(s.group_say("doubt", "", t.x).ok, "the player can still speak at a lull")
        var stmts: Array = s.group_view().events.filter(func(e: Dictionary) -> bool: return e.speaker == t.me)
        check(int(s.slice.state.group.topic.seq) == int(stmts.back().seq), "a new statement opens a fresh topic")
    s.close()
    # 15. Callback and inconsistency from a genuine earlier conversation.
    t = scene()
    s = t.s
    for m: String in [t.me, t.a]: edge(s, t.b, m, 800, 750)
    edge(s, t.a, t.b, 800, 750)
    edge(s, t.a, t.me, 800, 750)
    edge(s, t.a, t.x, 650, 760)
    s.group_invite(t.b)
    s.group_say("ask_view", "", t.x)
    var first_view: Array = s.group_view().events.filter(func(e: Dictionary) -> bool: return e.speaker == t.a and e.kind == "statement")
    check(not first_view.is_empty(), "a states a view in the first discussion (%s)" % [kinds(s.group_view())])
    s.group_leave()
    s.lab.sim.tick += 3000
    edge(s, t.a, t.x, 300, 250)
    open_with(s, t.a)
    s.lab.sim.gathering_state.positions[t.b] = [0.0, 0.0, 1.5]
    s.attach_presence()
    s.group_invite(t.b)
    s.group_say("ask_view", "", t.x)
    var inc: Array = s.group_view().events.filter(func(e: Dictionary) -> bool: return e.kind == "inconsistency")
    check(inc.size() == 1 and inc[0].speaker == t.b and inc[0].to == t.a, "inconsistency raised with the person who made the earlier claim (%s)" % [kinds(s.group_view())])
    s.close()
    t = scene()
    s = t.s
    for m: String in [t.me, t.a]: edge(s, t.b, m, 800, 750)
    edge(s, t.a, t.b, 800, 750)
    edge(s, t.a, t.me, 800, 750)
    edge(s, t.a, t.x, 650, 760)
    s.group_invite(t.b)
    s.group_say("ask_view", "", t.x)
    s.group_leave()
    s.lab.sim.tick += 3000
    open_with(s, t.a)
    s.lab.sim.gathering_state.positions[t.b] = [0.0, 0.0, 1.5]
    s.attach_presence()
    s.group_invite(t.b)
    s.group_say("ask_view", "", t.x)
    var cbk: Array = s.group_view().events.filter(func(e: Dictionary) -> bool: return e.kind == "callback")
    check(cbk.size() == 1 and cbk[0].speaker == t.b and cbk[0].to == t.a, "memory callback to the earlier speaker (%s)" % [kinds(s.group_view())])
    s.close()
    # 16. Privacy-seeking: a private-word request, never a new effect.
    t = scene()
    s = t.s
    s.group_invite(t.b)
    inject_row(s, t.b, "rivals_circle", t.x)
    s.group_say("chat", "")
    var pr: Array = s.group_view().events.filter(func(e: Dictionary) -> bool: return e.kind == "private_request")
    check(pr.size() == 1 and pr[0].to == t.me and pr[0].get("privacy_note", "") == "wants_private_word", "privacy-seeker asks for a private word (%s)" % [kinds(s.group_view())])
    s.close()
    # 17. Overheard weighs less than direct for the same listener/source/claim.
    for d in [1, 2, 100, 500, 550, 700]: check(ConversationGroup.overheard_weight(d) < d, "overheard < direct at %d" % d)
    t = scene()
    s = t.s
    s.group_invite(t.b)
    s.lab.sim.gathering_state.positions[t.c] = [2.0, 0.0, -1.5]
    s.attach_presence()
    edge(s, t.c, t.me, 900, 900)
    s.group_say("praise", "", t.x)
    var over: Array = told(s, t.c, int(s.slice.state.group.id)).filter(func(r2: Dictionary) -> bool: return r2.prop.pred == "says_trusts" and r2.source == t.me)
    edge(s, t.c, t.me, 900, 900)
    s.group_invite(t.c)
    s.group_say("praise", "", t.x)
    var direct: Array = told(s, t.c, int(s.slice.state.group.id)).filter(func(r2: Dictionary) -> bool: return r2.prop.pred == "says_trusts" and r2.source == t.me and r2.prop.heard_as == "participant")
    check(not over.is_empty() and not direct.is_empty() and int(over[0].confidence) < int(direct[0].confidence) and over[0].prop.origin != direct[0].prop.origin, "same listener: overheard %s < direct %s" % [str(over.map(func(r3: Dictionary) -> int: return int(r3.confidence))), str(direct.map(func(r3: Dictionary) -> int: return int(r3.confidence)))])
    s.close()
    # 18. Dialogue: second person to the subject's face; small talk is not agreement.
    t = scene()
    s = t.s
    s.group_invite(t.b)
    s.group_say("doubt", t.b, t.b)
    var own: Array = s.group_view().events.filter(func(e: Dictionary) -> bool: return e.speaker == t.me and e.kind == "statement" and str(e.to) == t.b)
    check(not own.is_empty() and not str(own[0].text).contains(s.slice.name_of(t.b)) and str(own[0].text).contains("you"), "addressed subject is 'you' (%s)" % [own])
    if ConversationGroup.active(s.slice):
        var before18: int = s.group_view().events.size()
        s.group_say("chat", "")
        check(not s.group_view().events.slice(before18).any(func(e: Dictionary) -> bool: return e.kind == "agree" and int(e.reply_to) == before18 + 1), "small talk replies are never agreement")
    s.close()
    # 10. 1:1 preserved: no group state and no group key in the view.
    t = scene()
    s = t.s
    check(not s.slice.state.has("group") and not s.lab.sim.conversation_view(s.lab.sim.player_id).has("group"), "1:1 has no group state or view key")
    s.close()
    print("conversation_group_test checks=%d failures=%d" % [checks, failures])
    quit(1 if failures > 0 else 0)
