class_name ConversationController
extends Node
## Binds the panel and approach card to the UI contract surface only
## (UI_CONTRACT 2-5): camp.conversation_view(), camp.conversation_act(intent, ref),
## camp.end_talk(), camp.begin_talk(), session.set_clock_mode(mode) and, when
## the host offers them, camp.conversation_distance() and
## camp.answer_invitation(token, answer) (UI_CONTRACT 5, M3). Optional calls are
## looked up by name. camp.gd installs this node, calls
## refresh() after open / beat / close results, and the HUD calls refresh() on its
## 0.35 s poll. The clock mode is a player preference that the host stores
## (clock_preference_changed); it is never part of the season save.

signal clock_preference_changed(mode: String)

var camp: Object
var session: Object
var panel: ConversationPanel
var card: ConversationApproachCard
var clock_mode := ConversationTuning.DEFAULT_CLOCK_MODE
## Clock modes the session accepts. The contract has no capability query, so this
## is found by probing set_clock_mode once at install (see probe_clock_modes).
var offered_modes: Array = ConversationTuning.CLOCK_ORDER.duplicate()

func setup(camp_value: Object, session_value: Object, panel_value: ConversationPanel, card_value: ConversationApproachCard = null) -> void:
    camp = camp_value
    session = session_value
    panel = panel_value
    card = card_value
    panel.act_requested.connect(act)
    panel.request_chosen.connect(answer_request)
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
        # Refused (Held in a shared world, anything but Live on a remote session):
        # stop offering it for the rest of this session.
        _withdraw_mode(mode)
        return false
    clock_mode = mode
    panel.set_clock_mode(mode)
    clock_preference_changed.emit(mode)
    return true

func _withdraw_mode(mode: String) -> void:
    offered_modes.erase(mode)
    panel.set_offered_modes(offered_modes)

## UI_CONTRACT 5 (TM3): Held is refused in a shared world and a remote session
## accepts only Live, but the contract exposes that only through set_clock_mode's
## return value. Probe each mode once, then put the session back exactly as it
## was. No world step runs in between, so nothing observable changes.
func probe_clock_modes() -> void:
    if session == null or not session.has_method("set_clock_mode"):
        return
    var before: String = str(session.call("clock_mode")) if session.has_method("clock_mode") else ConversationTuning.DEFAULT_CLOCK_MODE
    offered_modes = []
    for mode: String in ConversationTuning.CLOCK_ORDER:
        if bool(session.call("set_clock_mode", mode)):
            offered_modes.append(mode)
    if before in ConversationTuning.CLOCK_ORDER:
        session.call("set_clock_mode", before)
    panel.set_offered_modes(offered_modes)

## Applies a stored preference at startup. A mode the session refuses falls back
## to the default, then to the first accepted mode. Does not re-emit
## clock_preference_changed for the value already stored.
func apply_clock_preference(mode: String) -> void:
    probe_clock_modes()
    if mode not in ConversationTuning.CLOCK_ORDER:
        mode = ConversationTuning.DEFAULT_CLOCK_MODE
    if mode not in offered_modes:
        mode = ConversationTuning.DEFAULT_CLOCK_MODE if ConversationTuning.DEFAULT_CLOCK_MODE in offered_modes else (str(offered_modes[0]) if not offered_modes.is_empty() else mode)
    if session != null and session.has_method("set_clock_mode") and bool(session.call("set_clock_mode", mode)):
        clock_mode = mode
    panel.set_clock_mode(mode)

func _held() -> bool:
    if session != null and session.has_method("clock_mode"):
        return str(session.call("clock_mode")) == "held"
    return clock_mode == "held"

## M3 approach card (UI_CONTRACT 5). The card follows the view: shown while
## `invitation` is present; when it disappears, `invitation_closed` says how.
## Answers the player gave themselves (later, brush_off, accept) hide it from the
## card itself; a card that closed on its own (lapsed, separation) shows a soft "moved on" note.
func _refresh_card(current: Dictionary) -> void:
    var invitation: Variant = current.get("invitation", null)
    if invitation is Dictionary and not (invitation as Dictionary).is_empty():
        var from := str((invitation as Dictionary).get("from", ""))
        var display_name: String = str(panel.name_resolver.call(from)) if panel.name_resolver.is_valid() else ""
        card.show_invitation(invitation, display_name, _held(), str(current.get("familiarity", "")))
        if camp != null and camp.has_method("conversation_distance"):
            card.set_distance(float(camp.call("conversation_distance")))
        return
    match card.state:
        "waiting":
            var closed: Variant = current.get("invitation_closed", {})
            if closed is Dictionary and not (closed as Dictionary).is_empty() and str(closed.get("status", "")) in ["lapsed", "later", "brush_off"]:
                card.show_lapsed()
            else:
                card.hide_card()

func answer_invitation(token: String, answer: String) -> void:
    if camp != null and camp.has_method("answer_invitation"):
        var result: Variant = camp.call("answer_invitation", token, answer)
        if result is Dictionary:
            var outcome := result as Dictionary
            var event: Dictionary = outcome.get("event", {}) if outcome.get("event", {}) is Dictionary else {}
            if not bool(outcome.get("ok", true)):
                # stale (the card already closed) or unreachable invalid_answer: re-read quietly.
                card.hide_card()
            elif str(event.get("type", "")) == "conversation_opened":
                panel.invited = bool(event.get("invited", false))
    refresh()

## UI_CONTRACT §5.3: answer an open practical request. A stale or missing hookup
## is re-read quietly; the conversation stays open and step is not advanced here.
func answer_request(exchange: String, answer: String) -> void:
    var agreed := ""
    if camp != null and camp.has_method("answer_request"):
        var result: Variant = camp.call("answer_request", exchange, answer)
        if result is Dictionary:
            var outcome := result as Dictionary
            var event: Dictionary = outcome.get("event", {}) if outcome.get("event", {}) is Dictionary else {}
            if not bool(outcome.get("ok", true)):
                panel.choices.unlock()
                refresh()
                return
            if str(event.get("type", "")) == "request_answered" and str(event.get("outcome", "")) == "agreed":
                agreed = str(event.get("category", ""))
    refresh()
    if not agreed.is_empty():
        panel.set_agreed(agreed)

