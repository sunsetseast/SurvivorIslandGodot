# Phase 5G G2a: group conversation UI

Built only against `G2A2_UI_CONTRACT.md` (§2 view, §3 events, §4 actions).
The group view replaces the 1:1 body inside the existing island conversation
sheet; the header (clock, Minimize, History, End), safe-area layout and the
uncovered movement/camera strips are unchanged.

## Components
- `tonsai/conversation/group_panel.gd` (`ConversationGroupPanel`): reads
  `source.group_view()` and calls only `group_say`, `group_invite`,
  `group_answer_join` and `group_leave`. `source` is the live session, or any
  contract-shaped object (tests use a fixture), so the engine drops in unchanged.
- `tonsai/conversation/island_panel.gd`: shows the group panel while a group is
  active, routes End to `group_leave`, adds the group to the poll signature, and
  writes perceived listeners into the existing context line.

## Presentation
- **Strip** ("To  Everyone · Dana · Rae · Jo"): one 48 px chip per NPC
  participant in join order, each with its own accent underline. The latest
  speaker is marked `▸`. The selected chip is the address target; the default
  is `view.address` ("" = Everyone). Choosing a chip is UI-only and sends nothing.
  If the addressed person leaves, the address falls back to Everyone.
- **Transcript**: the ordered `events` stream. A speaker label (in that
  person's accent; "You" for the player; "→ Name" when addressed to one person)
  appears once per run of consecutive lines with the same speaker and target.
  `join`, `leave`, `join_request`, `declined` and `silence` render as short
  centred italic lines. Unknown kinds and keys are ignored. Text is verbatim
  (BBCode-escaped). It auto-follows the newest line.
- **Choices**: `say` actions whose `address` list contains the current target,
  labels verbatim. A `say` with `subjects` opens a name picker (Back is UI-only).
  `invite` actions appear as "Ask <name> to join".
- **Join request**: a non-blocking prompt above the choices ("<name> would like
  to join." with Join us / Not now) while an `answer_join` action is listed.
- **Context line**: "Lee can hear you · Kai can see you" from `nearby` roles
  only. No motive, score, strategy or intent id is displayed.

## Contract gaps (for engine follow-up)
1. `say.subjects` are ids only; tribemates who are not participants, nearby or
   in the stream have no display name. A `{id, name}` list would fix it.
2. `view.address` has no setter; the UI keeps the selection locally and passes
   it as `to`. Either add `group_set_address` or note that `address` is only
   the engine's default.
3. A participant's departure resets the address. Whether `leave` events can
   also carry a public wording ("heads back to the shelter") is not stated.
4. No pacing hint for multi-NPC beats (e.g. several reactions arriving in one
   update). The UI shows them all at once; the 1:1 beat pacing is unchanged.
5. `group_invite` results don't say whether the invitee declined vs. is busy;
   the UI shows one neutral failure line.

Screenshots are llvmpipe placeholders from a fixture, not a device capture.
