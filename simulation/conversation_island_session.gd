class_name ConversationIslandSession
extends ConversationSliceSession
## UI adapter only: no simulation, fixture setup, teleportation or scheduling.
var host: LocalGameSession
var camp: Object

func _init(value: LocalGameSession, venue: Object) -> void:
    host=value
    camp=venue
    slice=host.island_slice
    demo="island"

func simulation() -> SeasonSimulation:
    return host._simulation

func role_ids() -> Dictionary:
    return {}

func begin(_quiet_request := false) -> Dictionary:
    return {"ok":camp.begin_talk()}

func choose(key: String,subject := "") -> Dictionary:
    if not slice.active():return {"ok":false,"reason":"no_conversation"}
    var target: String=slice.state.live.npc
    var npc: Node3D=camp._social_avatar(target)
    if npc==null:return {"ok":false,"reason":"unavailable"}
    host.observe_talk(target,camp.player.global_position.distance_to(npc.global_position),simulation()._direct_presence(slice.player(),target))
    return host.submit({"id":GameStateData.new_id(),"actor":slice.player(),"kind":"talk.choose","target":target,"key":key,"subject":subject,"exchange":slice.state.live.id,"step":slice.state.live.beats})

func answer_invitation(answer: String) -> Dictionary:
    var card: Dictionary=host.conversation_view().get("invitation",{})
    if card.is_empty():return {"ok":false,"reason":"no_invitation"}
    return camp.answer_invitation(card.token,{"decline":"brush_off","defer":"later"}.get(answer,answer))

## G2a-2: group commands go through the host (engine command talk.group).
func group_send(request: Dictionary) -> Dictionary:
    request["kind"]="talk.group"
    if not request.has("target"):request["target"]=_group_target()
    if str(request.target).is_empty():return {"ok":false,"reason":"no_conversation"}
    request["id"]=GameStateData.new_id()
    request["actor"]=slice.player()
    host.observe_talk(str(request.target),1.0,true)
    var result: Dictionary=host.submit(request)
    var reason:=str(result.get("reason",""))
    return {"ok":bool(result.get("ok",false)),"reason":"not_present" if reason=="invalid_target" else reason}

func approach(_role: String) -> void:
    pass

func close() -> void:
    # The scene does not own the season or its live exchange.
    camp=null
