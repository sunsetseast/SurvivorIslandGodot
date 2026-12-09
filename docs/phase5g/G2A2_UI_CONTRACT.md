# Phase 5G G2a-2 group conversation: UI contract (engine side)

Status: stable for UI work. Additive only: 1:1 conversations and their existing
contract (UI_CONTRACT §2-5, `selection`) are unchanged. Every field below is
plain data; the UI never reads simulation internals, memory, objectives,
utilities or host truth.

## 1. Where the UI gets it
- `session.group_view() -> Dictionary`: on `ConversationSliceSession` (Lab/M2
  venue) and `ConversationIslandSession` (island play). Empty `{}` when there
  is no group conversation.
- Island play also mirrors it as `conversation_view()["group"]`, present only
  while a group is active (absent otherwise, so 1:1 views are byte-identical).
- Signals on `ConversationSlice` (reach it as `session.slice`):
  - `group_changed(view: Dictionary)`: any change (event, join, leave,
    request, privacy). `view` is the same dictionary `group_view()` returns.
  - `group_event(event: Dictionary)`: one new event (§3) the player perceived,
    in order. Redraw from `group_changed`; use `group_event` for animation.
- Commands return `{ok: bool, reason: String}` like 1:1 commands. Island play
  routes them through the engine command `talk.group` (receipt-guarded,
  replay-safe), so the UI only calls the session methods in §4.

## 2. `group_view()` shape
```
{
  "active": true,
  "id": 7,                       # group id (stable for this conversation)
  "participants": [              # in join order; the player first
    {"id":"1", "name":"Sam",  "role":"self"},
    {"id":"4", "name":"Dana", "role":"participant"},
    {"id":"9", "name":"Rae",  "role":"participant"}
  ],
  "nearby": [                    # as the PLAYER perceives them, never hidden state
    {"id":"6", "name":"Lee", "role":"overhearer"},   # within earshot
    {"id":"2", "name":"Kai", "role":"observer"}      # can see the group, not hear it
  ],
  "privacy": "private" | "overheard" | "observed",  # recomputed on every arrival/leave
  "speaker": "9",                # id of the latest speaker ("" before anyone speaks)
  "address": "" | "<id>",        # initial default only (the last address used); see §4
  "events": [ ... ],             # §3, ordered, only what the player perceived
  "join_requests": [ {"id":"6", "name":"Lee"} ],
  "actions": [ ... ]             # §4
}
```
Roles: `self`, `participant`, `observer`, `overhearer`. An NPC's role is
what the player can see (position, earshot), not what the NPC intends.

## 3. Event and response stream
Each event:
```
{"seq": 12, "kind": "agree", "speaker": "4", "name": "Dana",
 "to": "" | "<id>", "text": "Yeah, I'd go along with that.",
 "about": "" | "<id>", "reply_to": 11,
 "update": 5, "beat": 2, "delay_ms": 900}
```
- Pacing (deterministic, same on replay): `update` numbers the command that
  produced the event (one `group_say`, `group_invite`, ... = one update);
  `beat` is the 1-based order of the event inside that update; `delay_ms` is a
  suggested pause before revealing it (0 for the player's own line, ~300 for
  a silence cue, ~400 for join/leave, otherwise grows with line length, capped
  at 2200). Reveal one update's events in `beat` order; the UI may shorten or
  skip delays (e.g. tap to advance).
- `seq`: strictly increasing within the group; `reply_to` is the `seq` this
  responds to (0 when none).
- `to`: "" = addressed to the whole group, else one participant's id.
- `about`: the tribemate the line is about, if any (for name highlighting).
- `kind`:
  - `statement` (a player or NPC line that opens a beat), `question`
  - `agree`, `disagree`, `interjection` (an unaddressed listener cuts in),
    `follow_up` (a listener presses the previous speaker), `uncertain`
  - `silence` (a listener says nothing; `text` is a short stage cue such as
    "Rae stays quiet." so the UI can show or hide it)
  - `join_request`, `join`, `leave`, `declined` (a join request answered no)
- No event ever carries a reason, motive, utility, memory id, credibility
  score or "lie" marker. Whether a line was sincere is not in the stream.
- Joining grants no history: an NPC who joins at `seq` N never receives
  events before N. The player's own stream starts when the player joined.

## 4. Player actions (`actions` list) and methods
Each action entry: `{"action": "...", ...}`. The UI shows what is listed and
calls the matching method. Unlisted actions return `{ok:false}`.
- `{"action":"say","key":"chat","label":"...", "subjects":[{"id":"4","name":"Dana"}, ...], "address":["", "<id>", ...]}`
  -> `session.group_say(key: String, to := "", subject := "")`
  - `subjects`: `{id, name}` pairs; `name` is the public display name only.
  - `to`: "" for the whole group or one participant id from `address`.
    **Address is UI-local**: the UI keeps its own selected target and passes
    it on every call; the `to` argument is authoritative. `view.address` is
    only the initial default (the last address used). There is no setter.
  - `subject`: required when `subjects` is non-empty (one of its ids).
- `{"action":"invite","id":"6","name":"Lee"}` (someone nearby and available)
  -> `session.group_invite(id: String)`. Failure reasons are only what the
  player could observe: `declined` (they said no; a `declined` event is in
  the stream), `busy` (visibly occupied, or the group is full), or
  `not_present` (not here or out of reach). The NPC's private motive is never
  returned.
- `{"action":"answer_join","id":"6","name":"Lee"}`
  -> `session.group_answer_join(id: String, accept: bool)`
- `{"action":"leave"}` -> `session.group_leave()` (always listed while active)

A group starts from a live 1:1 conversation: the player invites someone
nearby, or a nearby NPC asks to join and the player accepts. When the player
leaves, or the last NPC leaves, the group ends and `group_view()` returns `{}`
(the closed group stays readable in the transcript archive).

## 5. Stability and extension
- Fields may be added; existing fields and kinds will not be renamed or
  removed during G2a. The UI must ignore unknown keys and kinds.
- Reserved for later milestones (not produced in G2a): NPC-only groups the
  player observes, alliance or commitment kinds. They will reuse this event
  shape.
- Performance: the event list is bounded per group (oldest trimmed past 80);
  the UI should not keep its own unbounded copy.

## 6. Additions (G2a closeout, backward compatible)
Everything above keeps its meaning. A UI that ignores the additions still works:
new kinds render as ordinary spoken lines (§5 "ignore unknown kinds" still applies).
- **NPC→NPC addressee.** An event's `to` may now be another NPC participant's
  id (an NPC answering, questioning or challenging another NPC). `to` = "" is
  still the whole group; `to` = the player's id is still "to you".
- **New event kinds** (all spoken lines unless noted):
  `challenge` (pushes back on a specific person's line), `defend` (backs
  someone who was criticised, or defends oneself), `clarify` (answers a
  question or challenge put to them), `reference` (points back to an earlier
  line in this discussion), `change_subject`, `private_request` (asks someone
  for a word in private; see privacy note), `callback` (recalls something
  they remember from an earlier conversation), `inconsistency` (raises a
  contradiction with an earlier discussion, addressed to the person who said
  it). `question` (already defined) may now also be NPC→NPC. `reply_to` points
  at the line being answered.
- **Privacy note.** Optional event field `privacy_note`: one of
  `holding_back` (they keep their view to themselves; usually a `silence` or
  `uncertain` line), `wants_private_word` (on `private_request`),
  `changes_subject` (on `change_subject`). Purely descriptive of what the
  player can see; never a reason or motive.
- **Listen.** New repeatable action `{"action":"listen","label":"Listen"}` ->
  `session.group_listen()`. The player stays quiet and the discussion develops
  by one bounded round (at most 3 lines). It is listed only while the
  discussion still has life in it.
- **Lull.** New view field `"lull": bool`. `true` when the discussion has run
  its course (topic exhausted or interest gone); `listen` is then not listed.
  The player can still say something new, which revives it, or leave.
- Pacing (`update`, `beat`, `delay_ms`) applies to these events unchanged. The
  per-update limit is per player action: one say or one listen yields at most
  the reactions to that line plus 3 follow-on lines.
