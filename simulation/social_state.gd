class_name SocialState
extends RefCounted
## Owned impressions, never global truth. No RNG, clocks, scene references or UI mutation.
const LIMIT := 4_000_000_000
const MEMORY_LIMIT := 96
const CAPS := [25,15,45,40]
const BASE := [[2,0,12,2],[3,0,16,2],[4,3,18,3],[4,3,12,3],[10,8,14,4],[5,0,0,12]]
const MODES := ["participant","physical","abstract"]

static func initial(roster: Dictionary, tick: int, cursors: Dictionary) -> Dictionary:
    var s := {"version":1,"initialized_tick":tick,"sequence":0,"cursors":cursors.duplicate(),"owners":{}}
    for owner: String in roster:
        var bucket := {"edges":{},"memories":[]}
        for subject: String in roster:
            if owner == subject: continue
            bucket.edges[subject] = {"scores":[500,500,500,0],"day":0,"positive":[0,0,0,0],"negative":[0,0,0,0],"cooldowns":[-120,-120,-120],"episodes":{},"topics":{}}
        s.owners[owner] = bucket
    return s

static func vector(value: Variant, maximum: int) -> bool:
    if value is not Array or value.size()!=4: return false
    for v: Variant in value:
        if not GameStateData.integer(v,0,maximum): return false
    return true

static func weighted(kind: int, attributes: Dictionary) -> Array:
    var delta: Array = BASE[kind].duplicate()
    var work := roundi(clampf(float(LivingCampRules.profile(attributes).work)-.1,0,1)*40)+80
    var social := roundi(clampf(float(LivingCampRules.profile(attributes).social),0,1)*40)+80
    delta[0] = (int(delta[0])*social+50)/100
    if kind < 5: delta[2] = (int(delta[2])*work+50)/100
    return delta

## Pure signed rule interface; positive and negative budgets are independent.
static func apply(edge: Dictionary, delta: Array, day: int) -> Array:
    if edge.day != day:
        edge.day=day
        edge.positive=[0,0,0,0]
        edge.negative=[0,0,0,0]
        edge.episodes.clear()
        edge.topics.clear()
    var applied := [0,0,0,0]
    for i in 4:
        var negative: bool = int(delta[i])<0
        var budget: Array = edge.negative if negative else edge.positive
        var amount := mini(absi(clampi(int(delta[i]),-1000,1000)),int(CAPS[i])-int(budget[i]))
        var before := int(edge.scores[i])
        edge.scores[i]=clampi(before+(-amount if negative else amount),0,1000)
        applied[i]=int(edge.scores[i])-before
        budget[i]+=absi(int(applied[i]))
    return applied

## Called only for a newly consumed authoritative source event and legitimate owner.
## Source cursors prevent replay even after memory/episode eviction.
static func remember(s: Dictionary, roster: Dictionary, owner: String, subject: String, kind: int, key: String, tick: int, day: int, location: String, mode: String, amount := 0, episode := "", generation := 0, topic := "") -> void:
    if not s.owners.has(owner) or not roster.has(subject) or kind<0 or kind>=BASE.size() or mode not in MODES or key.length()>96: return
    var bucket: Dictionary = s.owners[owner]
    for m: Dictionary in bucket.memories:
        if m.key==key: return
    if owner!=subject:
        var edge: Dictionary = bucket.edges[subject]
        if edge.day!=day: apply(edge,[0,0,0,0],day)
        var delta := weighted(kind,roster[owner].get("attributes",{}))
        var family := 0 if kind<=1 else 1 if kind==2 else 2
        if kind<=1:
            var previous: Dictionary = edge.episodes.get(episode,{"generation":generation,"reward":[0,0,0,0]})
            var upgrade: bool = edge.episodes.has(episode) and previous.generation==generation
            if previous.generation!=generation: previous={"generation":generation,"reward":[0,0,0,0]}
            for i in 4:
                var target := maxi(int(previous.reward[i]),int(delta[i]))
                delta[i]=target-int(previous.reward[i])
                previous.reward[i]=target
            if not upgrade and tick-int(edge.cooldowns[family])<120: delta=[0,0,0,0]
            else: edge.episodes[episode]=previous
        elif kind==5:
            if edge.topics.has(topic): delta=[0,0,0,0]
            edge.topics[topic]=true
        elif tick-int(edge.cooldowns[family])<120: delta=[0,0,0,0]
        if delta.any(func(v: int) -> bool: return v!=0):
            apply(edge,delta,day)
            if kind!=5: edge.cooldowns[family]=tick
    if int(s.sequence)>=LIMIT: return
    s.sequence+=1
    bucket.memories.append({"id":s.sequence,"subject":subject,"kind":kind,"key":key,"tick":tick,"day":day,"location":location,"mode":mode,"confidence":1000,"salience":BASE[kind][3],"amount":amount})
    if bucket.memories.size()>MEMORY_LIMIT: bucket.memories.pop_front()

static func projection(s: Dictionary, owner: String) -> Array:
    return s.owners[owner].memories.duplicate(true) if s.owners.has(owner) else []

static func recency(memory: Dictionary, day: int) -> int:
    var value := int(memory.confidence)
    for age in mini(64,maxi(0,day-int(memory.day))): value=value*4/5
    return value

static func valid(s: Variant, roster: Dictionary, tick: int, day: int, cursors: Dictionary, sources: Dictionary) -> bool:
    if s is not Dictionary or s.size()!=5 or s.get("version")!=1 or not GameStateData.integer(s.get("initialized_tick"),0,tick) or not GameStateData.integer(s.get("sequence"),0,LIMIT) or s.get("cursors")!=cursors: return false
    if s.get("owners") is not Dictionary or s.owners.size()!=roster.size(): return false
    for owner: String in roster:
        var b: Variant=s.owners.get(owner)
        if b is not Dictionary or b.size()!=2 or b.get("edges") is not Dictionary or b.edges.size()!=roster.size()-1 or b.get("memories") is not Array or b.memories.size()>MEMORY_LIMIT: return false
        for subject: String in b.edges:
            if subject==owner or not roster.has(subject): return false
            var e: Variant=b.edges[subject]
            if e is not Dictionary or e.size()!=7 or not vector(e.get("scores"),1000) or not vector(e.get("positive"),45) or not vector(e.get("negative"),45) or not GameStateData.integer(e.get("day"),0,day): return false
            for i in 4:
                if e.positive[i]>CAPS[i] or e.negative[i]>CAPS[i]: return false
            if e.get("cooldowns") is not Array or e.cooldowns.size()!=3: return false
            for cooldown: Variant in e.cooldowns:
                if not GameStateData.integer(cooldown,-120,tick): return false
            if e.get("episodes") is not Dictionary or e.episodes.size()>sources.size() or e.get("topics") is not Dictionary or e.topics.size()>CampSimulation.TOPICS.size(): return false
            for source: String in e.episodes:
                var row: Variant=e.episodes[source]
                if not sources.has(source) or sources[source].tribe!=roster[owner].tribe or sources[source].tribe!=roster[subject].tribe or row is not Dictionary or row.size()!=2 or not GameStateData.integer(row.get("generation"),1,int(sources[source].generation)) or not vector(row.get("reward"),20): return false
            for topic: String in e.topics:
                if topic not in CampSimulation.TOPICS or e.topics[topic]!=true: return false
        var previous := 0
        var keys := {}
        for m: Variant in b.memories:
            if m is not Dictionary or m.size()!=11 or not GameStateData.integer(m.get("id"),previous+1,int(s.sequence)) or not roster.has(m.get("subject")) or not GameStateData.integer(m.get("kind"),0,5) or m.get("mode") not in MODES: return false
            if m.get("key") is not String or m.key.is_empty() or m.key.length()>96 or not GameStateData.integer(m.get("tick"),int(s.initialized_tick),tick) or not GameStateData.integer(m.get("day"),1,day) or m.get("location")!=roster[owner].location or not GameStateData.integer(m.get("amount"),0,128) or m.get("confidence")!=1000 or m.get("salience")!=BASE[m.kind][3]: return false
            if keys.has(m.key): return false
            keys[m.key]=true
            if int(m.kind)>=3 and m.amount!=0: return false
            if roster[m.subject].location!=m.location: return false
            if m.mode=="participant" and m.kind!=5 and m.subject!=owner: return false
            if m.kind==5:
                if m.mode!="participant" or m.key.length()!=69 or not m.key.begins_with("talk:") or not m.key.substr(5).is_valid_hex_number(false): return false
            else:
                var source_family: String="harvest" if int(m.kind)<=1 else "delivery" if int(m.kind)==2 else "water"
                var parts: PackedStringArray=m.key.split(":")
                if parts.size()!=2 or parts[0]!=source_family or not parts[1].is_valid_int() or not GameStateData.integer(int(parts[1]),1,int(cursors[source_family])): return false
            previous=int(m.id)
    return true
