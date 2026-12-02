class_name ConversationController
extends Node
## Binds the panel and approach card to the UI contract surface only
## (UI_CONTRACT 2-5): camp.conversation_view(), camp.conversation_act(intent, ref),
## camp.end_talk(), camp.begin_talk(), session.set_clock_mode(mode) and, when
## the host offers them, camp.conversation_distance() and
## camp.answer_invitation(token, answer). Optional calls are looked up by name so
## nothing here depends on M3 existing. camp.gd installs this node, calls
## refresh() after open / beat / close results, and the HUD calls refresh() on its
## 0.35 s poll. The clock mode is a player preference that the host stores
## (clock_preference_changed); it is never part of the season save.

signal clock_preference_changed(mode: String)

var camp: Object
var session: Object
var panel: ConversationPanel
var card: ConversationApproachCard
var clock_mode := ConversationTuning.DEFAULT_CLOCK_MODE

func setup(camp_value: Object, session_value: Object, panel_value: ConversationPanel, card_value: ConversationApproachCard = null) -> void:
    camp = camp_value
    session = session_value
    panel = panel_value
    card = card_value
    panel.act_requested.connect(act)
    panel.end_requested.connect(end)
    panel.clock_mode_requested.connect(request_clock_mode)
    if card != null:
        card.answered.connect(answer_invitation)

func available() -> bool:
    return camp != null and camp.has_method("conversation_view") and camp.has_method("conversation_act")

func view() -> Dictionary:
    if camp == null or not camp.has_method("conversation_view"):
        return {}
    var result: Variant = camp.call("conversation_view")
    return result if result is Dictionary else {}

## Polled on every HUD refresh and once after every command. Cheap when idle:
## an empty view with nothing open returns at once.
func refresh() -> void:
    var current := view()
    if card != null:
        _refresh_card(current)
    if current.is_empty() and not panel.is_open():
        return
    panel.render(current)
    if panel.state in ["active", "collapsed"] and camp != null and camp.has_method("conversation_distance"):
        panel.set_distance(float(camp.call("conversation_distance")))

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
    # End is always honoured, even when the engine had already closed the exchange.
    panel.finish("ended")

## Reacts to a command result per UI_CONTRACT 4.
func handle_result(result: Dictionary) -> void:
    var reason := str(result.get("reason", ""))
    match reason:
        "left", "invalid_conversation_action":
            # Close quietly: no banner, one dismissal.
            if panel.is_open():
                panel.close_status = "left" if reason == "left" else "interrupted"
                panel.dismiss()
            return
        "stale", "unavailable":
            # Re-read the view; no message. The rows unlock for the fresh beat.
            panel.choices.unlock()
            refresh()
            return
    if not bool(result.get("ok", true)):
        panel.choices.unlock()
    refresh()
    var event: Dictionary = result.get("event", {}) if result.get("event", {}) is Dictionary else {}
    if str(event.get("type", "")) == "conversation_closed" and panel.state in ["active", "collapsed"]:
        panel.finish(str(event.get("status", "ended")))

func request_clock_mode(mode: String) -> bool:
    if mode not in ConversationTuning.CLOCK_ORDER or session == null or not session.has_method("set_clock_mode"):
        return false
    if not bool(session.call("set_clock_mode", mode)):
        return false
    clock_mode = mode
    panel.set_clock_mode(mode)
    clock_preference_changed.emit(mode)
    return true

## Applies a stored preference at startup; unknown values fall back to the default.
## Does not re-emit clock_preference_changed for the value already stored.
func apply_clock_preference(mode: String) -> void:
    if mode not in ConversationTuning.CLOCK_ORDER:
        mode = ConversationTuning.DEFAULT_CLOCK_MODE
    if session != null and session.has_method("set_clock_mode") and bool(session.call("set_clock_mode", mode)):
        clock_mode = mode
    panel.set_clock_mode(mode)

## M3 approach card: shown only when the view carries an invitation.
func _refresh_card(current: Dictionary) -> void:
    var invitation: Variant = current.get("invitation", null)
    if invitation is Dictionary and not (invitation as Dictionary).is_empty():
        var from := str((invitation as Dictionary).get("from", ""))
        var display_name: String = str(panel.name_resolver.call(from)) if panel.name_resolver.is_valid() else ""
        card.show_invitation(invitation, display_name, clock_mode == "held")
    elif card.state == "waiting":
        card.show_lapsed()

func answer_invitation(token: String, answer: String) -> void:
    if camp != null and camp.has_method("answer_invitation"):
        var result: Variant = camp.call("answer_invitation", token, answer)
        if result is Dictionary and not bool((result as Dictionary).get("ok", true)):
            card.hide_card()
    refresh()
