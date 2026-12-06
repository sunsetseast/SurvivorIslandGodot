class_name PhysicalObjectObservations
extends RefCounted
## Narrow M5 save extension: last observed ordinary equipment/facility locations.
## Not strategic beliefs, secret knowledge, inventory or live carrier tracking.
const FACILITIES := ["stockpile","spring","shelter","fire"]
const AVAILABILITY := ["Observed available","Observed in use","Carried by player"]
const MAX_RECORDS := 2048
static func supported(state: Dictionary, owner: String, id: String) -> bool:
    if not state.roster.has(owner) or state.roster[owner].location!="tonsai": return false
    if id in FACILITIES: return true
    var gathering: Dictionary=state.get("gathering_state",{})
    var row: Dictionary=gathering.get("baskets",{}).get(id,gathering.get("harvesting",{}).get("tools",{}).get(id,{}))
    return not row.is_empty() and row.tribe==state.roster[owner].tribe

static func valid(value: Variant, state: Dictionary) -> bool:
    if value is not Dictionary or value.size()!=2 or value.get("version")!=1 or value.get("owners") is not Dictionary:return false
    var count:=0
    for owner: String in value.owners:
        if not state.roster.has(owner) or value.owners[owner] is not Dictionary:return false
        for id: String in value.owners[owner]:
            count+=1
            if count>MAX_RECORDS or not supported(state,owner,id):return false
            var row: Variant=value.owners[owner][id]
            if row is not Dictionary or row.size()!=4 or not CampGathering.point(row.get("position")) or not GameStateData.integer(row.get("tick"),0,int(state.tick)) or row.get("availability") not in AVAILABILITY or row.get("carrier") is not String:return false
            if not row.carrier.is_empty() and (not state.roster.has(row.carrier) or state.roster[row.carrier].tribe!=state.roster[owner].tribe):return false
            if row.availability=="Carried by player" and row.carrier!=owner:return false
    return true
