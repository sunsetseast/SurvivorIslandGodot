extends SceneTree
## Phase 5G G2a-2: the group API on the production ConversationIslandSession
## (the session the island sheet uses), driven through the host command path
## (talk.group via LocalGameSession.submit). Proves a group forms, a reaction
## plays, someone leaves, the group closes, the view matches the Lab contract,
## and that a plain 1:1 island conversation has no group state or view key.
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL: ", label)
func _init() -> void: call_deferred("run")

func run() -> void:
    var cast := SurvivorContestantCatalog.new()
    var fixture := not cast.available
    if fixture: cast = OpeningFixture.catalog()
    var config := OpeningFixture.config(cast)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config, cast).result(), config, cast)
    var sim := SeasonSimulation.new("a".repeat(32), "e".repeat(32), 42)
    sim.configure(config, cast)
    check(sim.initialize_opening(packet, 9), "opening accepted")
    var host := LocalGameSession.new(sim, sim.player_id)
    host.enable_island_conversations()
    host.bind_physical_location("tonsai")
    sim.dynamics_observer = func(_a: String, _b: String, _l: String, _m: String) -> bool: return true
    var me := sim.contestant_for(sim.player_id)
    var mates: Array = sim.camps.tonsai.people.keys().filter(func(id: String) -> bool: return id != me and sim.roster[id].tribe == sim.roster[me].tribe and sim.roster[id].controller == "ai")
    mates.sort()
    check(mates.size() >= 4, "enough tribemates at camp")
    var peer: String = mates[0]
    var other: String = mates[1]
    var third: String = mates[2]
    for id: String in sim.roster: sim.camps.tonsai.interrupt(id, sim.tick) if id != me and sim.camps.tonsai.people.has(id) else null
    var session := ConversationIslandSession.new(host, null)
    # The contract §1 API exists on the island session.
    for method: String in ["group_view", "group_say", "group_invite", "group_answer_join", "group_leave"]:
        check(session.has_method(method), "island session exposes " + method)
    check(session.group_view().is_empty(), "no group before a conversation")
    host.observe_talk(peer, 1, true)
    var begin := host.submit({"id":"a".repeat(32), "kind":"talk.begin", "actor":me, "target":peer})
    check(begin.ok and host.island_slice.active(), "1:1 opens on the island: " + str(begin.get("reason", "")))
    if not host.island_slice.active(): quit(1); return
    check(session.group_view().is_empty() and not host.conversation_view().has("group"), "1:1 island view has no group key")
    var resolved_count := [0]
    host.resolved.connect(func(_r: Dictionary) -> void: resolved_count[0] += 1)
    var changed := [0]
    var events: Array = []
    host.island_slice.group_changed.connect(func(_v: Dictionary) -> void: changed[0] += 1)
    host.island_slice.group_event.connect(func(e: Dictionary) -> void: events.append(e))
    var invite := session.group_invite(other)
    check(invite.ok or invite.reason == "declined", "invite answered: " + str(invite))
    if not invite.ok:
        sim.social_state.owners[other].edges[me].scores = [900, 800, 500, 300]
        for id: String in [peer, third]: sim.social_state.owners[other].edges[id].scores = [900, 800, 500, 300]
        invite = session.group_invite(other)
    check(invite.ok, "invite accepted: " + str(invite))
    var view := session.group_view()
    check(view.get("active", false) and view.participants.size() == 3 and view.participants[0].role == "self", "group view lists three participants")
    check(host.conversation_view().get("group", {}).get("id", -1) == view.get("id", -2), "conversation_view mirrors the group")
    check(not host.island_slice.active(), "the 1:1 slice exchange closed into the group")
    # Live camp: the 1:1 partner is handed to the group and members are held
    # in place by the sim while time passes (no beat needed).
    var t0 := sim.tick
    for i in 40: sim.advance("tonsai")
    host.sync_island_conversation(true)
    check(sim.tick > t0 and ConversationGroup.members(host.island_slice).has(peer) and ConversationGroup.members(host.island_slice).has(other), "partner and joiner stay in the group as time passes")
    check(str(sim.camps.tonsai.people[peer].activity) == "" and str(sim.camps.tonsai.people[other].activity) == "", "the sim holds group members (no new activity)")
    # A nearby contestant asks to join in real time from proximity and interest.
    var free: Array = mates.filter(func(id: String) -> bool: return not id in [peer, other] and SocialInitiative.available(sim, id))
    check(not free.is_empty(), "someone nearby is free")
    var walker: String = free[0] if not free.is_empty() else third
    for id: String in [me, peer, other]: sim.social_state.owners[walker].edges[id].scores = [950, 850, 500, 300]
    for i in ConversationGroup.REQUEST_TICKS: sim.advance("tonsai")
    host.sync_island_conversation(true)
    var asked: Array = session.group_view().get("events", []).filter(func(e: Dictionary) -> bool: return e.kind == "join_request")
    check(not asked.is_empty(), "a nearby contestant asks to join without a player beat (%s)" % [session.group_view().get("events", []).map(func(e: Dictionary) -> String: return e.kind)])
    if not asked.is_empty(): check(session.group_answer_join(str(asked[0].speaker), false).ok, "join request answered")
    view = session.group_view()
    var before := (view.events as Array).size()
    var said := session.group_say("chat", "")
    check(said.ok, "group_say through the host: " + str(said))
    view = session.group_view()
    var reacted: Array = (view.events as Array).slice(before).filter(func(e: Dictionary) -> bool: return e.speaker != me and int(e.reply_to) > 0)
    check(not reacted.is_empty(), "a reaction plays (%d new events)" % (view.events as Array).slice(before).size())
    check(changed[0] >= 2 and not events.is_empty(), "signals fire (changed %d, events %d)" % [changed[0], events.size()])
    for e: Dictionary in view.events:
        check(ConversationGroup.clean(str(e.text)) and e.has("beat") and e.has("delay_ms") and not e.has("credence"), "event is clean and carries pacing")
    var said_subject: Array = view.actions.filter(func(a: Dictionary) -> bool: return a.get("key", "") == "praise")
    check(not said_subject.is_empty() and said_subject[0].subjects[0] is Dictionary and said_subject[0].subjects[0].has("name"), "say actions list {id,name} subjects")
    # A retry with the same engine request id would be a receipt; a fresh say works.
    var praise := session.group_say("praise", "", str(said_subject[0].subjects[0].id))
    check(praise.ok, "second statement: " + str(praise))
    # Candidate C2: the actual island codec/store, not the Lab envelope.
    host.island_object_observations={"version":1,"owners":{me:{"spring":{"position":[1,0,2],"tick":sim.tick,"carrier":"","availability":"Observed available"}}}}
    var provider:=ConversationIslandSave.new(LocalDataStore.new("consolidation-group-test"),cast)
    for slot in [1,2,3]:provider.erase(slot)
    provider.live_session=host
    var raw_group:=ConversationIslandSave.encode(sim,host.island_slice,{},host.island_object_observations)
    var stored:=provider.write(1,sim.snapshot(),0)
    check(stored.status=="valid","active group saves through island generation store: "+str(stored))
    if stored.status!="valid":quit(1);return
    var restored:=provider.restore(provider.inspect(1).raw)
    check(restored.ok,"active island group fully validates: "+str(restored.get("reason","")))
    if restored.ok:
        var other_host: LocalGameSession=restored.session
        other_host.bind_physical_location("tonsai")
        other_host._simulation.dynamics_observer=sim.dynamics_observer
        var other_session:=ConversationIslandSession.new(other_host,null)
        check(other_session.group_view()==session.group_view(),"active group view identical after island reload")
        check(other_host.island_object_observations==host.island_object_observations,"group reload preserves 5B.4 observations")
        var replay_id:=GameStateData.new_id()
        var request: Dictionary={"id":replay_id,"kind":"talk.group","actor":me,"target":peer,"op":"say","key":"chat","to":"","subject":""}
        other_host.set_clock_mode("held")
        other_host.observe_talk(peer,1,true)
        check(other_host.submit(request).ok,"restored group command accepted")
        var once:=ConversationIslandSave.encode(other_host._simulation,other_host.island_slice,{},other_host.island_object_observations)
        var again:=provider.restore(once)
        check(again.ok,"post-command group reload validates")
        if again.ok:
            again.session.set_clock_mode("held")
            again.session.bind_physical_location("tonsai")
            again.session._simulation.dynamics_observer=sim.dynamics_observer
            var before_replay: Dictionary=again.session.island_slice.to_dict()
            var tick_replay: int=again.session.current_tick()
            again.session.observe_talk(peer,1,true)
            check(again.session.submit(request).ok and again.session.island_slice.to_dict()==before_replay and again.session.current_tick()==tick_replay,"group receipt survives island reload without repeated effects or Held charge")
            again.session.close_island_conversations()
        other_host.close_island_conversations()
    var data: Dictionary=JSON.parse_string(JSON.parse_string(raw_group).payload)
    for defect: String in ["stamp","newer","anchor","member","duplicate","joined","event","topic","archive"]:
        var bad:=data.duplicate(true)
        match defect:
            "stamp":bad.erase("strategy")
            "newer":bad.strategy.build=ConversationCompatibility.BUILD+1
            "anchor":bad.strategy.anchor+=1
            "member":bad.slice.group.members.append("unknown")
            "duplicate":bad.slice.group.members.append(me)
            "joined":bad.slice.group.joined[me]=bad.slice.group.seq+1
            "event":bad.slice.group.events[0].reply_to=99999999
            "topic":bad.slice.group.topic={"interest":"bad"}
            "archive":bad.slice.group_archive=[{"members":"bad"}]
        check(not provider.decode(envelope_text(bad)).ok,"invalid island group rejected: "+defect)
    # Legacy import is explicit, isolated and preserves observations without
    # touching the original archive or any legacy root.
    var malformed:=data.duplicate(true)
    malformed.slice.group="bad"
    check(ConversationSeasonStore.census(envelope_text(malformed)).is_empty(),"malformed group rejected by backup census without a script error")
    malformed=data.duplicate(true)
    malformed.physical_observations={"owners":"bad"}
    check(ConversationSeasonStore.census(envelope_text(malformed)).is_empty(),"malformed observation backup rejected safely")
    var legacy:=data.duplicate(true)
    legacy.version=1
    legacy.erase("strategy")
    legacy.slice.erase("group")
    legacy.slice.erase("group_archive")
    var legacy_raw:=envelope_text(legacy)
    check(provider.restore(legacy_raw).get("reason","")=="legacy_import_required","legacy cannot silently continue in candidate storage")
    var legacy_backup:=ConversationSeasonStore.export_text(legacy_raw)
    check(provider.import_archive(legacy_backup,2,sim.player_id).ok,"explicit 5B.4 backup import succeeds")
    var migrated:=provider.decode(provider.inspect(2).raw)
    check(migrated.ok and migrated.data.version==2 and migrated.data.physical_observations==host.island_object_observations,"legacy import writes fenced candidate and retains observations")
    check(not provider.import_archive(legacy_backup,2,sim.player_id).ok,"import never overwrites an occupied slot")
    legacy.erase("physical_observations")
    check(provider.import_archive(ConversationSeasonStore.export_text(envelope_text(legacy)),3,sim.player_id).ok,"older M5 backup imports without physical observations")
    var m5:=provider.restore(provider.inspect(3).raw)
    check(m5.ok and m5.session.island_object_observations=={"version":1,"owners":{}},"older M5 starts with empty ordinary location knowledge")
    if m5.ok:m5.session.close_island_conversations()
    var manifest:=ConversationSeasonStore.manifest(provider.root_for(1))
    check(provider.write(1,sim.snapshot(),1).status=="valid","second active group generation saved")
    var current:=ConversationSeasonStore.manifest(provider.root_for(1))
    var damaged:=FileAccess.open(provider.root_for(1)+"/gen-"+str(int(current.active))+".json",FileAccess.WRITE)
    damaged.store_string("damaged");damaged.close()
    check(provider.inspect(1).status=="corrupt","active group corruption is explicit")
    var recovered:=provider.recover_slot(1,int(manifest.active))
    check(recovered.ok and recovered.session.island_slice.to_dict()==host.island_slice.to_dict(),"explicit previous group recovery preserves full state")
    if recovered.ok:recovered.session.close_island_conversations()
    for slot in [1,2,3]:provider.erase(slot)
    # Someone leaves: criticise a low-resilience, non-confrontational member.
    var victim: String = str(session.group_view().participants[1].id)
    sim.roster[victim].attributes["fortitude"] = 1
    sim.roster[victim].attributes["aggression"] = 1
    check(session.group_say("doubt", victim, victim).ok, "criticise a member")
    var left: Array = session.group_view().get("events", []).filter(func(e: Dictionary) -> bool: return e.kind == "leave" and e.speaker == victim)
    check(not left.is_empty() or not session.group_view().get("active", false), "that member leaves on its own")
    if session.group_view().get("active", false):
        check(not victim in ConversationGroup.members(host.island_slice), "left member is no longer a participant")
        # The player walks away from everyone: the group ends on the next sync.
        sim.dynamics_observer = func(a: String, b: String, _l: String, m: String) -> bool: return not (m == "direct" and (a == me or b == me))
        host.sync_island_conversation(true)
        sim.dynamics_observer = func(_a: String, _b: String, _l: String, _m: String) -> bool: return true
        check(not ConversationGroup.active(host.island_slice) and str(host.island_slice.state.group_archive.back().reason) == "walked_away", "walking away leaves the group")
    check(session.group_view().is_empty() and not host.conversation_view().has("group"), "group closed; view empty")
    check(host.island_slice.state.get("group_archive", []).size() == 1, "group archived once")
    check(resolved_count[0] >= 2, "host resolved signal fires for group commands")
    # Save/restore of the host with an active group is covered by the Lab test;
    # here only that a closed group leaves the slice state loadable.
    var raw := JSON.stringify(host.island_slice.to_dict())
    check(raw.length() > 0 and JSON.parse_string(raw) is Dictionary, "slice state serialises")
    host.island_slice.group_changed.get_connections().map(func(c: Dictionary) -> void: host.island_slice.group_changed.disconnect(c.callable))
    host.island_slice.group_event.get_connections().map(func(c: Dictionary) -> void: host.island_slice.group_event.disconnect(c.callable))
    host.close_island_conversations()
    sim.dynamics_observer = Callable()
    if fixture: DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("conversation_island_group_test: %d checks, %d failures" % [checks, failures])
    quit(1 if failures > 0 else 0)

func envelope_text(data: Dictionary) -> String:
    var payload:=JSON.stringify(data,"",true)
    return JSON.stringify({"payload":payload,"sha256":payload.sha256_text()})
