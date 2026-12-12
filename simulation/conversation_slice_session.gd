class_name ConversationSliceSession
extends RefCounted
## Synthetic M2 venue and explicit player input. No identity, normal save store,
## cloud provider or autoplay of player decisions is created.
var lab: ConversationLab
var slice: ConversationSlice
var selected := "partner"
var demo := "A"
var sequence := 0
var last: Dictionary = {}
var transcript: Array = []
var catalog: SurvivorContestantCatalog

func simulation() -> SeasonSimulation:
    return lab.sim

func role_ids() -> Dictionary:
    return lab.roles

func start(which := "A", seed_value := -1) -> void:
    close()
    demo = which
    var definition := ConversationSliceDemos.find("M2."+which)
    if definition.is_empty(): definition = ConversationSliceDemos.find("M2.B1")
    if seed_value>=0:definition.seed=seed_value
    definition["steps"] = []
    definition.setup = definition.setup.filter(func(step: Dictionary) -> bool: return step.op!="memory")
    lab = ConversationLab.new()
    lab.start(definition)
    var entries := ConversationLabFixture.entries()
    for row: Dictionary in entries:
        var actor: Dictionary = lab.sim.roster[str(int(row.id))]
        if which=="E":
            var styles: Array=ConversationObjectives.OBJECTIVE_BIAS.keys()
            row.style=styles[(int(row.id)-1)%styles.size()]
        lab.sim.gameplay_styles[str(row.id)]=row.style
        row.name = actor.name
        row.attributes = actor.attributes.duplicate(true)
        for group: String in row.totals:
            row.totals[group] = 0
            for key: String in SurvivorContestantCatalog.GROUPS[group]: row.totals[group] += int(row.attributes[key])
    catalog = fixture_catalog(entries)
    lab.sim.configuration.catalog = SurvivorSeasonConfiguration.fingerprint(catalog)
    slice = ConversationSlice.new(lab.sim)
    selected = "sixth" if which=="A" else "partner"
    sequence = 0
    transcript.clear()
    var index := 0
    for role: String in lab.roles:
        var id: String = lab.roles[role]
        lab.sim.gathering_state.positions[id] = [float(index*15),0.0,0.0]
        index += 1
    attach_presence()
    _water_fixture()
    approach(selected)
    if which.begins_with("B"): invite(selected,"bond")

func attach_presence() -> void:
    var sim := lab.sim
    sim.slice_positions_known=true
    sim.social_physical_locations.assign([sim.roster[lab.player()].location])
    sim.dynamics_observer = func(a: String,b: String,_location: String,mode: String) -> bool:
        var aa: Array = sim.gathering_state.positions.get(a,[])
        var bb: Array = sim.gathering_state.positions.get(b,[])
        # G2a-2: "group_sight" (seeing a group without hearing it) is the only
        # mode with a wider range; every existing mode keeps REACH.
        return aa.size()==3 and bb.size()==3 and CampGathering.distance(aa,bb)<=(ConversationTuning.SIGHT_METERS if mode=="group_sight" else SeasonSimulation.REACH)
    sim.social_observer = func(owner: String,_actor: String,_location: String,_tick: int,anchor: Array) -> bool:
        var point: Array=sim.gathering_state.positions.get(owner,[])
        return point.size()==3 and CampGathering.distance(point,anchor)<=SeasonSimulation.REACH

## The owner chooses whom to visit. Only the player's position changes; an
## NPC's work, condition, decisions and audience are never reset on return.
func approach(role: String) -> void:
    if slice.active(): return
    selected = role
    var id: String = lab.roles.get(role,role)
    var p: Array = lab.sim.gathering_state.positions[id]
    lab.sim.gathering_state.positions[lab.player()] = [float(p[0])+1.0,float(p[1]),float(p[2])]
    attach_presence()

func send(request: Dictionary) -> Dictionary:
    sequence += 1
    var sim := lab.sim
    request["actor"] = lab.player()
    request["id"] = ("m2:%s:%d" % [demo,sequence]).md5_text()
    var npc: String = str(request.get("target",lab.roles[selected]))
    request["target"] = npc
    last = sim.command(sim.player_id,request,{"target":npc,"location":sim.roster[lab.player()].location,"distance":1.0,"accessible":sim._direct_presence(lab.player(),npc)})
    return last

func begin(quiet_request := false) -> Dictionary:
    if quiet_request:
        var npc: String=lab.roles[selected]
        var sim:=lab.sim
        if not sim._practical_safe(npc):return {"ok":false,"reason":"busy"}
        var wary:=LivingCampRules.rating(sim.roster[npc].attributes,"paratend")
        var trust:=int(sim.social_state.owners[npc].edges[lab.player()].scores[1])
        if wary>=.7 and trust<600:return {"ok":false,"reason":"declined_privacy"}
        # A consented move in the synthetic venue, using an actual navigation
        # anchor and real participant positions, never an asserted aside flag.
        var best: Array=[]
        var best_clearance: float=-1
        for point: Array in GatheringPaths.ANCHORS:
            var nearest: float=10000
            for id: String in sim.roster:
                if id in [npc,lab.player()]:continue
                nearest=minf(nearest,CampGathering.distance(point,sim.gathering_state.positions[id]))
            if nearest>best_clearance:best_clearance=nearest;best=point
        sim.gathering_state.positions[npc]=best.duplicate()
    approach(selected)
    var result := send({"kind":"talk.begin"})
    if result.ok: slice.open(str(result.event.with),"player")
    return result

func invite(role: String, motive: String) -> Dictionary:
    var sim := lab.sim
    var npc: String = lab.roles[role]
    sim.social_exchange.intentions[npc] = {"m":motive,"to":lab.player(),"st":"seek","ev":"lab:m2:invitation","s":"water" if motive=="practical" else "","at":sim.tick,"n":0,"r":-1,"day":sim.day()}
    var offered := sim._intention_try(npc)
    return {"ok":offered}

func answer_invitation(answer: String) -> Dictionary:
    var card: Dictionary = lab.sim.conversation_view(lab.sim.player_id).get("invitation",{})
    if card.is_empty(): return {"ok":false,"reason":"no_invitation"}
    var motive: String = lab.sim.social_exchange.invitations[lab.player()].m
    var engine_answer: String={"decline":"brush_off","defer":"later"}.get(answer,answer)
    var result := send({"kind":"talk.answer","target":card.from,"token":card.token,"answer":engine_answer})
    if result.ok and answer=="accept":
        for role: String in lab.roles:
            if lab.roles[role]==card.from:selected=role;break
        slice.open(card.from,"npc",motive)
    return result

func choose(key: String,subject := "") -> Dictionary:
    if not slice.active(): return {"ok":false,"reason":"no_conversation"}
    var result := send({"kind":"talk.choose","target":slice.state.live.npc,"key":key,"subject":subject,"exchange":slice.state.live.id,"step":slice.state.live.beats})
    return result

func later(ticks := 64) -> void:
    if slice.active(): return
    for i in ticks:
        # The real abstract camp scheduler completes travel/work without a 3D
        # scene. Actual positions then determine the venue's listening audience.
        lab.sim.advance_locations([])
        for id: String in lab.sim.roster:
            if lab.sim.roster[id].controller!="ai":continue
            var anchor:=lab.sim._social_occupied_anchor(id)
            if not anchor.is_empty():lab.sim.gathering_state.positions[id]=anchor.duplicate()
    attach_presence()

## Phase 5G G2a-2 group conversation (docs/phase5g/G2A2_UI_CONTRACT.md).
func group_view() -> Dictionary:
    return ConversationGroup.view(slice) if slice != null else {}

## Available first-group invitations use the same authoritative eligibility
## as later expansion. This is a projection, never a UI-created membership.
func group_invitations() -> Array:
    return ConversationGroup.actions(slice).filter(func(a: Dictionary) -> bool: return a.action=="invite") if slice!=null else []

func group_invite(id: String) -> Dictionary:
    return group_send({"op":"invite","who":id,"target":id})

func group_say(key: String, to := "", subject := "") -> Dictionary:
    return group_send({"op":"say","key":key,"to":to,"subject":subject})

func group_answer_join(id: String, accept: bool) -> Dictionary:
    return group_send({"op":"answer_join","who":id,"accept":accept,"target":id})

func group_listen() -> Dictionary:
    return group_send({"op":"listen"})

func group_leave() -> Dictionary:
    return group_send({"op":"leave"})

func group_send(request: Dictionary) -> Dictionary:
    if slice == null: return {"ok":false,"reason":"no_conversation"}
    request["kind"] = "talk.group"
    if not request.has("target"): request["target"] = _group_target()
    if str(request.target).is_empty(): return {"ok":false,"reason":"no_conversation"}
    var result := send(request)
    # An id that is not a present tribemate is, to the player, not here.
    return {"ok":bool(result.ok),"reason":"not_present" if str(result.reason)=="invalid_target" else str(result.reason)}

func _group_target() -> String:
    var others := ConversationGroup.npcs(slice)
    if not others.is_empty(): return str(others[0])
    return str(slice.state.live.npc) if slice.active() else ""

func history() -> Array:
    var rows: Array = []
    var segments: Array=[]
    for exchange: Dictionary in slice.state.archive:segments.append({"id":int(exchange.id),"rows":exchange.history})
    if slice.active():segments.append({"id":int(slice.state.live.id),"rows":slice.state.live.history})
    var groups: Array=slice.state.get("group_archive",[]).duplicate()
    if ConversationGroup.active(slice):groups.append(slice.state.group)
    for g: Dictionary in groups:
        var events: Array=[]
        for e: Dictionary in g.events:
            if str(e.text).is_empty():continue
            var day:=int(LivingCampRules.calendar(maxi(0,simulation().calendar_seconds-(simulation().tick-int(e.tick))*LivingCampRules.STEP_SECONDS)).day)
            events.append({"speaker":str(e.speaker),"name":str(e.name),"text":str(e.text),"npc":str(e.speaker)!=slice.player(),"day":day,"group":int(g.id)})
        segments.append({"id":int(g.id),"rows":events})
    segments.sort_custom(func(a: Dictionary,b: Dictionary)->bool:return a.id<b.id)
    for segment: Dictionary in segments:rows.append_array(segment.rows)
    return rows

static func fixture_catalog(entries: Array) -> SurvivorContestantCatalog:
    var directory := "user://conversation-m4"
    DirAccess.make_dir_recursive_absolute(directory)
    var path := directory+"/fixture-catalog.json"
    var file := FileAccess.open(path,FileAccess.WRITE)
    file.store_string(JSON.stringify({"version":1,"entries":entries}))
    file.close()
    return SurvivorContestantCatalog.new(path)

func close() -> void:
    if slice!=null and slice.sim!=null:
        slice.sim.social_observer=Callable()
        slice.sim.slice_command=Callable()
        slice.sim.slice_view=Callable()
        slice.sim.slice_engaged=Callable()
        slice.sim.slice_group_view=Callable()
        slice.sim=null
    if lab!=null:lab.close()
    slice=null
    lab=null

## Declared initial evidence fixture, committed through the actual water and
## social-event APIs. It is not a made-up memory key or a conversational outcome.
func _water_fixture() -> void:
    var sim:=lab.sim
    var actor: String=lab.roles.third
    var owner:=lab.player()
    var old_actor: Array=sim.gathering_state.positions[actor].duplicate()
    var old_owner: Array=sim.gathering_state.positions[owner].duplicate()
    var spring: Array=GatheringPaths.activity_point("spring")
    sim.gathering_state.positions[actor]=spring.duplicate()
    sim.gathering_state.positions[owner]=[float(spring[0])+1.0,float(spring[1]),float(spring[2])]
    sim.water_state.canteens[owner]=500
    PersonalWater.complete(sim.water_state,sim.roster,actor,"tribal",sim.tick,sim.day())
    sim._social_commits(sim.tick)
    sim.gathering_state.positions[actor]=old_actor
    sim.gathering_state.positions[owner]=old_owner
