class_name ConversationController
extends Node
## Binds the panel and approach card to the UI contract surface only
## (UI_CONTRACT 2-4): camp.conversation_view(), camp.begin_talk(),
## camp.conversation_act(intent, ref), camp.end_talk() and
## session.set_clock_mode(mode). Calls are looked up by name so this file builds
## before engineering lands the M2 methods; until then the panel stays hidden.
## The clock mode is a player preference for the HUD to store, never the save.

signal clock_preference_changed(mode: String)

var camp: Object
var session: Object
var panel: ConversationPanel
var card: ConversationApproachCard

func setup(camp_value: Object, session_value: Object, panel_value: ConversationPanel, card_value: ConversationApproachCard = null) -> void:
    camp = camp_value
    session = session_value
    panel = panel_value
    card = card_value
    panel.act_requested.connect(act)
    panel.end_requested.connect(end)
    panel.clock_mode_requested.connect(request_clock_mode)

func available() -> bool:
    return camp != null and camp.has_method("conversation_view") and camp.has_method("conversation_act")

func view() -> Dictionary:
    if camp == null or not camp.has_method("conversation_view"):
        return {}
    var result: Variant = camp.call("conversation_view")
    return result if result is Dictionary else {}

## Polled on every HUD refresh while a panel is open, and after every command.
func refresh() -> void:
    var current := view()
    if current.is_empty() and not panel.is_open():
        return
    panel.render(current)

func begin() -> bool:
    if camp == null or not camp.has_method("begin_talk"):
        return false
    var opened := bool(camp.call("begin_talk"))
    refresh()
    return opened

func act(intent: String, ref: String) -> void:
    if not available():
        return
    var result: Variant = camp.call("conversation_act", intent, ref)
    handle_result(result if result is Dictionary else {})

func end() -> void:
    if camp != null and camp.has_method("end_talk"):
        camp.call("end_talk")
    refresh()
    panel.finish("ended")

## Reacts to a command result per UI_CONTRACT 4.
func handle_result(result: Dictionary) -> void:
    match str(result.get("reason", "")):
        "left", "invalid_conversation_action":
            # Close quietly: no banner, one dismissal.
            if panel.is_open():
                panel.close_status = "left" if result.reason == "left" else "interrupted"
                panel.dismiss()
            return
    refresh()
    var event: Dictionary = result.get("event", {}) if result.get("event", {}) is Dictionary else {}
    if str(event.get("type", "")) == "conversation_closed" and panel.state in ["active", "collapsed"]:
        panel.finish(str(event.get("status", "ended")))

func request_clock_mode(mode: String) -> bool:
    if mode not in ConversationTuning.CLOCK_ORDER or session == null or not session.has_method("set_clock_mode"):
        return false
    if not bool(session.call("set_clock_mode", mode)):
        return false
    panel.set_clock_mode(mode)
    clock_preference_changed.emit(mode)
    return true

## Applies a stored preference at startup; unknown values fall back to the default.
func apply_clock_preference(mode: String) -> void:
    if mode not in ConversationTuning.CLOCK_ORDER:
        mode = ConversationTuning.DEFAULT_CLOCK_MODE
    if not request_clock_mode(mode):
        panel.set_clock_mode(mode)
