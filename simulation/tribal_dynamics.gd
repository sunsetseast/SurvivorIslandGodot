class_name TribalDynamics
extends RefCounted
## Durable owner-specific evidence; canonical mutable opinions remain SocialState.
const LIMIT := 1_000_000
const CATEGORIES := ["materials","water"]
const CONFIDENCE := {"unavailable":0,"encounter":250,"work":450,"help":550,"dialogue":400}
const CUES := ["unavailable","encounter","work","help","dialogue"]

static func initial(social: Dictionary, roster: Dictionary, tick: int) -> Dictionary:
    var state := {"version":1,"initialized_tick":tick,"issued":0,"pairs":{},"agreements":{},"attempts":{},"accepted":{},"samples":{}}
    for owner: String in roster:
        state.pairs[owner]={}
        for subject: String in social.owners[owner].edges:
            if roster[owner].tribe!=roster[subject].tribe: continue
            var memories: Array=social.owners[owner].memories.filter(func(m: Dictionary) -> bool: return m.subject==subject)
            if memories.is_empty() and social.owners[owner].edges[subject].scores[3]==0: continue
            var row := pair(state,owner,subject)
            # Retained history proves familiarity, never an invented first meeting.
            row.first={"cue":"unavailable","tick":-1,"day":0,"mode":"historical"}
            if not memories.is_empty():
                var known: Dictionary=memories[0]
                var kind: int=known.kind
                row.first={"cue":"work" if kind<=1 else "help" if kind<=4 else "dialogue","tick":known.tick,"day":known.day,"mode":"retained_"+str(known.mode)}
    return state

static func pair(state: Dictionary, owner: String, subject: String) -> Dictionary:
    if not state.pairs[owner].has(subject):
        state.pairs[owner][subject]={"first":{},"counts":[0,0,0,0,0,0],"last":[0,0,0,0,0,0],"day":0,"daily":[0,0,0,0,0,0],"episodes":{},"resources":[0,0,0,0]}
    return state.pairs[owner][subject]

static func first(state: Dictionary, social: Dictionary, owner: String, subject: String, cue: String, tick: int, day: int, mode: String) -> void:
    var row := pair(state,owner,subject)
    if not row.first.is_empty(): return
    row.first={"cue":cue,"tick":tick,"day":day,"mode":mode}
    SocialState.apply(social.owners[owner].edges[subject],[0,0,0,20],day)

static func count(row: Dictionary, category: int, day: int) -> void:
    if row.day!=day:
        row.day=day
        row.daily=[0,0,0,0,0,0]
        row.episodes.clear()
    if row.daily[category]>=8: return
    row.daily[category]+=1
    row.counts[category]=mini(LIMIT,int(row.counts[category])+1)
    row.last[category]=day

## Call only after SocialState accepted the original owned memory. Work and
## production share a source/generation/day episode; production upgrades it.
static func observed(state: Dictionary, social: Dictionary, owner: String, subject: String, kind: int, tick: int, day: int, mode: String, episode: String, generation: int, resources: int) -> void:
    if owner==subject: return
    first(state,social,owner,subject,"work" if kind<=1 else "help" if kind<=4 else "dialogue",tick,day,mode)
    var row := pair(state,owner,subject)
    if row.day!=day:
        row.day=day
        row.daily=[0,0,0,0,0,0]
        row.episodes.clear()
    if kind<=1:
        var key := episode+":"+str(generation)
        var prior := int(row.episodes.get(key,-1))
        if prior==-1: count(row,0,day)
        if kind==1 and prior<1: count(row,1,day)
        row.episodes[key]=maxi(prior,kind)
    elif kind==2:
        var before := int(row.counts[2])
        count(row,2,day)
        if row.counts[2]==before: return
        for bit in 4:
            if resources & (1<<bit): row.resources[bit]=mini(LIMIT,int(row.resources[bit])+1)
    elif kind in [3,4]: count(row,3,day)

static func roles(state: Dictionary, owner: String, subject: String, day: int) -> Array:
    var row: Dictionary=state.pairs.get(owner,{}).get(subject,{})
    if row.is_empty(): return []
    var result := []
    if row.counts[0]>=2 and day-int(row.last[0])<=3: result.append("active_worker")
    if row.counts[1]+row.counts[2]>=2 and row.counts[2]>=1 and day-int(row.last[2])<=3: result.append("material_provider")
    if row.counts[3]>=2 and day-int(row.last[3])<=3: result.append("water_helper")
    if row.counts[4]>=2 and row.counts[5]>=1 and day-int(row.last[5])<=3: result.append("practical_organizer")
    return result

static func influence(state: Dictionary, social: Dictionary, owner: String, subject: String, category: String) -> int:
    var row: Dictionary=state.pairs.get(owner,{}).get(subject,{})
    if row.is_empty() or (int(row.counts[3]) if category=="water" else int(row.counts[1])+int(row.counts[2]))+int(row.counts[4])==0: return 500
    var scores: Array=social.owners[owner].edges[subject].scores
    var experience := mini(1000,250*int(row.counts[5])+100*int(row.counts[4]))
    return (30*int(scores[1])+25*int(scores[2])+20*int(scores[0])+10*int(scores[3])+15*experience)/100

static func valid(state: Variant, roster: Dictionary, tick: int, day: int, sources: Dictionary) -> bool:
    if state is not Dictionary or state.size()!=8 or state.get("version")!=1 or not GameStateData.integer(state.get("initialized_tick"),0,tick) or not GameStateData.integer(state.get("issued"),0,SocialState.LIMIT): return false
    if state.get("pairs") is not Dictionary or state.pairs.size()!=roster.size() or state.get("agreements") is not Dictionary or state.agreements.size()>roster.size() or state.get("attempts") is not Dictionary or state.attempts.size()>roster.size()*18: return false
    for owner: String in roster:
        var pairs: Variant=state.pairs.get(owner)
        if pairs is not Dictionary or pairs.size()>8: return false
        for subject: String in pairs:
            if owner==subject or not roster.has(subject) or roster[owner].tribe!=roster[subject].tribe: return false
            var row: Variant=pairs[subject]
            if row is not Dictionary or row.size()!=7 or row.get("first") is not Dictionary or not _vector(row.get("counts"),6,LIMIT) or not _vector(row.get("last"),6,day) or not _vector(row.get("daily"),6,8) or not _vector(row.get("resources"),4,LIMIT) or not GameStateData.integer(row.get("day"),0,day) or row.get("episodes") is not Dictionary or row.episodes.size()>sources.size(): return false
            var f: Dictionary=row.first
            if f.size()!=4 or f.get("cue") not in CUES: return false
            if f.cue=="unavailable":
                if f.get("tick")!=-1 or f.get("day")!=0 or f.get("mode")!="historical": return false
            elif f.get("mode") in ["retained_participant","retained_physical","retained_abstract"]:
                if f.cue=="encounter" or not GameStateData.integer(f.get("tick"),0,int(state.initialized_tick)) or not GameStateData.integer(f.get("day"),1,day): return false
            elif not GameStateData.integer(f.get("tick"),int(state.initialized_tick),tick) or not GameStateData.integer(f.get("day"),1,day) or f.get("mode") not in SocialState.MODES: return false
            for key: String in row.episodes:
                var parts := key.rsplit(":",true,1)
                if parts.size()!=2 or not sources.has(parts[0]) or sources[parts[0]].tribe!=roster[owner].tribe or not parts[1].is_valid_int() or not GameStateData.integer(int(parts[1]),1,int(sources[parts[0]].generation)) or not GameStateData.integer(row.episodes[key],0,1): return false
            for resource_count: int in row.resources:
                if resource_count>row.counts[2]: return false
            for i in 6:
                if row.daily[i]>row.counts[i] or row.last[i]>row.day or (row.counts[i]==0)!=(row.last[i]==0): return false
    if state.get("samples") is not Dictionary or state.samples.size()>144: return false
    for key: String in state.samples:
        var parts := key.split(":")
        if parts.size()!=2 or parts[0]==parts[1] or not roster.has(parts[0]) or not roster.has(parts[1]) or roster[parts[0]].tribe!=roster[parts[1]].tribe or not state.pairs[parts[0]].get(parts[1],{}).get("first",{}).is_empty() or not GameStateData.integer(state.samples[key],maxi(int(state.initialized_tick),tick-8),tick) or int(state.samples[key])%8!=0: return false
    return agreements_valid(state,roster,tick,day)

static func _vector(value: Variant, size: int, maximum: int) -> bool:
    if value is not Array or value.size()!=size: return false
    for element: Variant in value:
        if not GameStateData.integer(element,0,maximum): return false
    return true

static func monotonic(old: Dictionary, next: Dictionary) -> bool:
    if next.get("initialized_tick")!=old.initialized_tick or int(next.get("issued",-1))<int(old.issued): return false
    for owner: String in old.pairs:
        for subject: String in old.pairs[owner]:
            var a: Dictionary=old.pairs[owner][subject]
            var b: Dictionary=next.get("pairs",{}).get(owner,{}).get(subject,{})
            if b.get("first")!=a.first or int(b.get("day",-1))<int(a.day): return false
            for field: String in ["counts","last","resources"]:
                if b.get(field) is not Array or b[field].size()!=a[field].size(): return false
                for i in a[field].size():
                    if b[field][i]<a[field][i]: return false
            if a.day==b.day:
                for i in 6:
                    if b.daily[i]<a.daily[i]: return false
                for key: String in a.episodes:
                    if int(b.episodes.get(key,-1))<int(a.episodes[key]): return false
    for actor: String in old.accepted:
        var a: Array=old.accepted[actor]
        var b: Variant=next.get("accepted",{}).get(actor)
        if b is not Array or b.size()!=2 or b[0]<a[0] or b[0]==a[0] and b[1]<a[1]: return false
    for helper: String in old.agreements:
        var a: Dictionary=old.agreements[helper]
        var b: Dictionary=next.get("agreements",{}).get(helper,{})
        if b.is_empty() or int(b.get("id",-1))<int(a.id): return false
        if b.id==a.id:
            for field: String in ["id","requester","helper","category","tick","day","deadline"]:
                if b.get(field)!=a[field]: return false
            if a.status!="accepted" and b!=a: return false
        elif a.status=="accepted" and int(b.tick)<=int(a.deadline):
            # A helper may finish and accept again between two checkpoints.
            # Own completed-action evidence is durable even without requester sight.
            var prior: Dictionary=old.pairs[helper].get(a.requester,{})
            var current: Dictionary=next.get("pairs",{}).get(helper,{}).get(a.requester,{})
            if prior.is_empty() or current.is_empty() or current.counts[5]<=prior.counts[5]: return false
    for key: String in old.attempts:
        var a: Dictionary=old.attempts[key]
        var b: Dictionary=next.get("attempts",{}).get(key,{})
        if int(b.get("tick",-1))<int(a.tick) or int(b.get("day",-1))<int(a.day) or b.get("tick")==a.tick and b!=a: return false
    return true

## One durable latest record per actor. Old IDs are rejected by the simulation's
## exact revision fence; issued generations are host-owned and never reused.
static func busy(state: Dictionary, actor: String, tick: int) -> bool:
    for record: Dictionary in state.agreements.values():
        if record.status=="accepted" and tick<=int(record.deadline) and actor in [record.requester,record.helper]: return true
    return false

static func expire(state: Dictionary, tick: int) -> void:
    for record: Dictionary in state.agreements.values():
        if record.status=="accepted" and tick>int(record.deadline): record.status="expired"

static func accept(state: Dictionary, social: Dictionary, requester: String, helper: String, category: String, tick: int, day: int) -> Dictionary:
    state.issued+=1
    for actor: String in [requester,helper]:
        var prior: Array=state.accepted.get(actor,[day,0])
        state.accepted[actor]=[day,(int(prior[1]) if prior[0]==day else 0)+1]
    var record := {"id":state.issued,"requester":requester,"helper":helper,"category":category,"tick":tick,"day":day,"deadline":tick+240,"status":"accepted","outcome":"","observed":false,"outcome_tick":0}
    state.agreements[helper]=record
    count(pair(state,helper,requester),4,day)
    for owner: String in [requester,helper]:
        var subject: String=helper if owner==requester else requester
        first(state,social,owner,subject,"dialogue",tick,day,"participant")
        SocialState.apply(social.owners[owner].edges[subject],[2,0,0,5],day)
    return record

static func fulfill(state: Dictionary, actor: String, category: String, outcome: String, tick: int, witnessed: Array, day: int) -> void:
    var record: Dictionary=state.agreements.get(actor,{})
    if record.is_empty() or record.status!="accepted" or record.category!=category or tick<int(record.tick) or tick>int(record.deadline): return
    record.status="fulfilled"
    record.outcome=outcome
    record.outcome_tick=tick
    record.observed=witnessed.has(record.requester)
    count(pair(state,actor,record.requester),5,day)
    if record.observed:
        # Requester recognizes helper's cooperation; helper recognizes organizer.
        count(pair(state,record.requester,actor),5,day)

static func agreements_valid(state: Dictionary, roster: Dictionary, tick: int, day: int) -> bool:
    if state.get("accepted") is not Dictionary or state.accepted.size()>roster.size(): return false
    for actor: String in state.accepted:
        var row: Variant=state.accepted[actor]
        if not roster.has(actor) or row is not Array or row.size()!=2 or not GameStateData.integer(row[0],1,day) or not GameStateData.integer(row[1],1,2): return false
    var ids := {}
    var active := {}
    for helper: String in state.agreements:
        var r: Variant=state.agreements[helper]
        if not roster.has(helper) or r is not Dictionary or r.size()!=11 or r.get("helper")!=helper or not roster.has(r.get("requester")) or r.requester==helper or roster[helper].tribe!=roster[r.requester].tribe or roster[helper].controller!="ai" and roster[r.requester].controller!="ai": return false
        if not GameStateData.integer(r.get("id"),1,int(state.issued)) or ids.has(r.id) or r.get("category") not in CATEGORIES or not GameStateData.integer(r.get("tick"),int(state.initialized_tick),tick) or not GameStateData.integer(r.get("day"),1,day) or r.get("deadline")!=r.tick+240 or r.get("status") not in ["accepted","expired","fulfilled"] or r.get("observed") is not bool or r.get("outcome") is not String: return false
        ids[r.id]=true
        if r.status=="fulfilled":
            if not GameStateData.integer(r.get("outcome_tick"),int(r.tick),mini(tick,int(r.deadline))): return false
            var parts: PackedStringArray=r.outcome.split(":")
            if parts.size()!=2 or parts[0]!=("delivery" if r.category=="materials" else "water") or not parts[1].is_valid_int() or int(parts[1])<1 or parts[1]!=str(int(parts[1])): return false
        elif r.outcome!="" or r.observed or r.get("outcome_tick")!=0: return false
        if r.status=="expired" and tick<=int(r.deadline) or r.status=="accepted" and tick>int(r.deadline): return false
        if r.status=="accepted":
            for actor: String in [helper,r.requester]:
                if active.has(actor): return false
                active[actor]=true
    for key: String in state.attempts:
        var parts := key.split(":")
        var a: Variant=state.attempts[key]
        if parts.size()!=3 or not roster.has(parts[0]) or not roster.has(parts[1]) or parts[0]==parts[1] or roster[parts[0]].tribe!=roster[parts[1]].tribe or parts[2] not in CATEGORIES or a is not Dictionary or a.size()!=3 or a.get("response") not in ["accepted","declined"] or not GameStateData.integer(a.get("tick"),int(state.initialized_tick),tick) or not GameStateData.integer(a.get("day"),1,day): return false
    return true

static func projection(state: Dictionary, owner: String, tick: int) -> Array:
    var result := []
    for record: Dictionary in state.agreements.values():
        if owner not in [record.helper,record.requester]: continue
        var status: String=record.status
        if owner==record.requester and not record.observed:
            status="accepted_unconfirmed" if tick<=int(record.deadline) else "expired_unconfirmed"
        result.append({"with":record.helper if owner==record.requester else record.requester,"category":record.category,"tick":record.tick,"status":status})
    return result

static func first_projection(state: Dictionary, owner: String) -> Array:
    var result := []
    for subject: String in state.pairs.get(owner,{}):
        var row: Dictionary=state.pairs[owner][subject]
        result.append({"subject":subject,"cue":row.first.cue,"tick":row.first.tick,"day":row.first.day,"mode":row.first.mode})
    return result
