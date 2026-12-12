class_name ConversationCompatibility
extends RefCounted
## Shared strategic fence and group validation for Lab and private island codecs.
## No engine ruleset, normal save root or memory-retention policy changes.
const BUILD := 2

static func stamp(sim: SeasonSimulation) -> Dictionary:
    return {"build":BUILD,"anchor":StrategyProfile.anchor_hash(sim)}

static func validate_stamp(value: Variant, sim: SeasonSimulation) -> String:
    return validate_anchor(value,StrategyProfile.anchor_hash(sim))

static func validate_anchor(value: Variant, expected: int) -> String:
    if value is not Dictionary or not GameStateData.integer(value.get("build"),1,1000000): return "strategy_stamp"
    if int(value.build)>BUILD: return "newer_strategy_build"
    if not GameStateData.integer(value.get("anchor"),-4294967296,4294967296) or int(value.anchor)!=expected: return "strategy_anchor"
    return ""

static func _id(value: Variant, roster: Dictionary, empty := false) -> bool:
    return value is String and ((empty and value.is_empty()) or roster.has(value))

static func _ids(value: Variant, roster: Dictionary) -> bool:
    if value is not Array: return false
    var seen := {}
    for id: Variant in value:
        if not _id(id,roster) or seen.has(id): return false
        seen[id]=true
    return true

static func _events(value: Variant, roster: Dictionary, seq: int, tick: int) -> bool:
    if value is not Array or value.size()>ConversationGroup.EVENT_CAP: return false
    var previous:=0
    for e: Variant in value:
        if e is not Dictionary or not GameStateData.integer(e.get("seq"),previous+1,seq): return false
        previous=int(e.seq)
        for field: String in ["speaker","to","about"]:
            if not _id(e.get(field),roster,true): return false
        for field: String in ["kind","name","text"]:
            if e.get(field) is not String: return false
        if not GameStateData.integer(e.get("tick"),0,tick) or not GameStateData.integer(e.get("reply_to"),0,previous-1): return false
        for field: String in ["update","beat","delay_ms"]:
            if not GameStateData.integer(e.get(field),0,2147483647): return false
        if e.has("privacy_note") and e.privacy_note is not String: return false
    return true

static func validate_groups(state: Dictionary, snapshot: Dictionary) -> String:
    var roster: Dictionary=snapshot.roster
    var me: String=snapshot.controlled
    var tick:=int(snapshot.tick)
    var g: Variant=state.get("group",{})
    if g is not Dictionary: return "group_schema"
    if not g.is_empty():
        if not state.live.is_empty() or not GameStateData.integer(g.get("id"),1,int(state.get("seq",0))) or not GameStateData.integer(g.get("seq"),0,2147483647): return "group_schema"
        if not _ids(g.get("members"),roster) or g.members.size()<2 or g.members.size()>ConversationGroup.MAX_NPCS+1 or g.members[0]!=me: return "group_members"
        for id: String in g.members:
            if id!=me and (roster[id].controller!="ai" or roster[id].tribe!=roster[me].tribe or roster[id].location!=roster[me].location or roster[id].status!="active"): return "group_members"
        if not _events(g.get("events"),roster,int(g.seq),tick): return "group_events"
        for field: String in ["joined","idle","asked","nearby","seen_by","offer"]:
            if g.get(field) is not Dictionary: return "group_schema"
        if g.joined.size()!=g.members.size(): return "group_joined"
        for id: String in g.members:
            if not GameStateData.integer(g.joined.get(id),0,int(g.seq)): return "group_joined"
        for id: Variant in g.idle:
            if not id in g.members or id==me or not GameStateData.integer(g.idle[id],0,2147483647): return "group_idle"
        for field: String in ["asked","seen_by"]:
            for id: Variant in g[field]:
                if not _id(id,roster) or g[field][id] is not bool: return "group_schema"
        for id: Variant in g.nearby:
            if not _id(id,roster) or id in g.members or g.nearby[id] not in ["observer","overhearer"]: return "group_nearby"
        if not _ids(g.get("requests"),roster) or g.requests.size()>ConversationGroup.MAX_NPCS: return "group_requests"
        for id: String in g.requests:
            if id in g.members or roster[id].controller!="ai" or roster[id].tribe!=roster[me].tribe: return "group_requests"
        if not _id(g.get("address"),roster,true) or not _id(g.get("speaker"),roster,true) or g.get("privacy") not in ["private","observed","overheard"]: return "group_schema"
        for field: String in ["opened_tick","req_tick"]:
            if not GameStateData.integer(g.get(field,0),0,tick): return "group_time"
        for field: String in ["opened_day","beats","update","order"]:
            if not GameStateData.integer(g.get(field,0),0,2147483647): return "group_time"
        if not g.offer.is_empty() and (not g.offer.get("from") in g.members or g.offer.get("from")==me or not GameStateData.integer(g.offer.get("row"),1,2147483647)): return "group_offer"
        var topic: Variant=g.get("topic",{})
        if topic is not Dictionary: return "group_topic"
        if not topic.is_empty():
            if not _id(topic.get("subject"),roster,true) or not GameStateData.integer(topic.get("seq"),1,int(g.seq)) or not GameStateData.integer(topic.get("interest"),-1000000,100) or topic.get("kinds") is not Dictionary: return "group_topic"
            for kind: Variant in topic.kinds:
                if kind is not String or not GameStateData.integer(topic.kinds[kind],0,2147483647): return "group_topic"
        if g.has("lull") and g.lull is not bool: return "group_topic"
        for field: String in ["pol","done","last"]:
            var rows: Variant=g.get(field,{})
            if rows is not Dictionary: return "group_schema"
            for key: Variant in rows:
                if key is not String: return "group_schema"
                if field=="done":
                    if rows[key] is not bool: return "group_schema"
                elif not GameStateData.integer(rows[key],-1,2147483647): return "group_schema"
    var archive: Variant=state.get("group_archive",[])
    if archive is not Array or archive.size()>ConversationGroup.ARCHIVE_CAP: return "group_archive"
    for row: Variant in archive:
        if row is not Dictionary or not GameStateData.integer(row.get("id"),1,int(state.get("seq",0))) or row.get("reason") is not String or not GameStateData.integer(row.get("day"),1,1000000) or not _ids(row.get("members"),roster): return "group_archive"
        if not _events(row.get("events"),roster,2147483647,tick): return "group_archive"
    return ""
