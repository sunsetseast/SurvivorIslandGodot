class_name ConversationLabSimulation
extends SeasonSimulation
## Observer only: every override delegates once and preserves the returned value.
var lab_events: Array = []
var lab_context := "scheduled"
func _resolve_beat(actor: String, target: String, intent: String, subject: String, live: Dictionary, precomputed := {}) -> Dictionary:
    var ratings := {}
    for key: String in ["aggression","paratend","likeability","connections","honesty"]: ratings[key] = LivingCampRules.rating(roster[target].attributes,key)
    var band := SocialExchange.band({"edge":social_state.owners[target].edges[actor].scores,"knows":not tribal_dynamics.pairs[target].get(actor,{}).get("first",{}).is_empty(),"negative_today":int(social_state.owners[target].edges[actor].day)==day() and social_state.owners[target].edges[actor].negative.any(func(v: int) -> bool: return v>0)})
    var before := social_exchange.duplicate(true)
    var result := super._resolve_beat(actor,target,intent,subject,live,precomputed)
    lab_events.append({"kind":"resolved_move","context":lab_context,"tick":tick,"day":day(),"speaker":actor,"listener":target,"intent":intent,"subject":subject,"style":SocialExchange.style(ratings),"band":band,"exchange":int(live.id),"accepted":not result.is_empty(),"result":result.duplicate(true),"evictions":_removed(before,social_exchange)})
    return result
func _intention_try(npc: String) -> bool:
    var intention: Dictionary = social_exchange.intentions.get(npc,{}).duplicate(true)
    var result := super._intention_try(npc)
    if result:
        lab_events.append({"kind":"initiative","context":lab_context,"tick":tick,"day":day(),"speaker":npc,"intention":intention})
    return result
static func _removed(before: Dictionary, after: Dictionary) -> Array:
    var removed: Array = []
    for list: String in SocialExchange.OWNED:
        for owner: String in before.get(list,{}):
            var current: Array = after.get(list,{}).get(owner,[])
            for row: Dictionary in before[list][owner]:
                if not current.any(func(r: Dictionary) -> bool: return r.get("id",r.get("x"))==row.get("id",row.get("x")) and r.get("intent","")==row.get("intent","") and r.get("speaker","")==row.get("speaker","")):
                    removed.append({"owner":owner,"list":list,"row":row.duplicate(true)})
    return removed

func _open_invited(human: String, npc: String, row: Dictionary) -> Dictionary:
    var result := super._open_invited(human,npc,row)
    lab_events.append({"kind":"npc_opener","context":"forced_fixture" if str(row.ev).begins_with("lab:") else lab_context,"tick":tick,"day":day(),"speaker":npc,"listener":human,"exchange":int(_live[human].id),"motive":row.m,"intent":ConversationTuning.MOTIVES[row.m].intent,"event":result.duplicate(true)})
    return result
