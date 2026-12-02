# Phase 5E — UI contract (engineering → UI)

Status: **binding for M2 and M3**, written by engineering early in M2. The UI layer reads and calls **only** what this file lists. Anything not listed is hidden state, even if GDScript lets you reach it. Changes go through engineering and are announced as a new revision of this file.

Revision 4 (Dec 2, 2026). Rev 4 (close-out) adds the practical-request answers (§5.3): `request` in the view, `camp.answer_request()`, the `request_answered` event and the request follow-ups. Revision 3 (Dec 1, 2026). Rev 3 (M3) confirms the approach card (§5): `invitation`, `invitation_closed` and `familiarity` in the view, `camp.answer_invitation()`, `camp.conversation_distance()`, the `invitation_closed` event, `invited` on `conversation_opened`, the `invalid_answer` rejection, and Held being refused in shared/remote play. Rev 2.1 adds: the opening line in `transcript`, the OD8 action rule (§3.2), the frozen hookup call shapes (§1.1) and the M3 card setup (§5). Rev 2 adds: the engineering HUD hookup (§1.1), the clock preference key (§2.3), the 4-row panel cap (§2.2) and the M3 approach-card plan (§5). Ruleset: v9 test pathway only (OD4). Normal play stays v8 and keeps its existing dialogue UI unchanged until the owner authorizes v9.

## 1. Ownership

| Area | Owner |
|---|---|
| `simulation/*`, `persistence/*`, `simulation/local_game_session.gd`, `tests/exchange_*` | Engineering |
| Talk and clock glue in `tonsai/camp.gd` (`begin_talk`, `conversation_act`, `end_talk`, `_apply_talk_result`, the pause and lock calls) and the pause logic in `application/game_app.gd` | Engineering |
| New conversation scenes, scripts and components (suggested folder `tonsai/conversation/`), UI tests, `docs/phase5e/UI_UX.md` | UI |
| `tonsai/hud.gd`: only the dialogue region (topic buttons, `show_dialog`, `hide_dialog`, `reply`, the close button) and a new clock-mode control in the preferences region | UI |
| `simulation/conversation_lines.gd` (all player-visible text, including option labels) | Design (see TEMPLATE_CONTRACT.md) |

UI never edits the simulation, the session, the save code or the line content. If the UI needs a field that is not listed here, ask engineering.

### 1.1 Engineering hookup (outside the UI region)

- `tonsai/camp.gd` `_install_conversation_ui()` runs only when the session is v9 (`camp.conversation_v9()`). It does four things:
  - creates the `ConversationPanel` and `ConversationController` under the HUD;
  - sets `panel.name_resolver` from the public inhabitant display names;
  - applies the stored clock preference;
  - persists clock changes through `camp.remember_preference("conversation_clock", mode)`;
  - **M3:** creates the `ConversationApproachCard`, passes it as `controller.setup(self, session, panel, card)` and sets `hud.conversation_card`.
- v1–v8 never install them.
- `tonsai/hud.gd` has three engineering lines, each marked "engineering hookup":
  - the `conversation` and `conversation_panel` variables;
  - `conversation_panel.layout_in(safe, viewport size)` at the top of `_layout()`;
  - `conversation.refresh()` at the top of the 0.35 s `refresh()`;
  - **M3:** the `conversation_card` variable and `conversation_card.layout_in(safe, viewport size)` right after the panel's layout line.
- `camp._apply_talk_result` refreshes the controller on open, beat and close in v9. It never calls `hud.show_dialog`, `hud.touch.cancel()` or `player.locked = true` on v9; v8 is unchanged.
- **Frozen call shapes:** `hud.refresh()` calls `conversation.refresh()`, and `hud._layout()` calls `conversation_panel.layout_in(safe, viewport size)`. Engineering will not change these shapes. The controller is loaded by its class name `ConversationController`.
- `camp.dialogue_holds()` is true only for v1–v8 dialogue. `game_app.gd` and `camp.gd` pause and lock only when it is true.

## 2. What the UI may read

### 2.1 `camp.conversation_view() -> Dictionary`

This is the single read surface. It is a defensive copy, so mutating it has no effect. Poll it on every HUD refresh while a conversation panel is open, and once after every submitted command. It returns `{}` on v1–v8 and for connected/remote sessions in 5E.

| Key | Type | Meaning |
|---|---|---|
| `active` | bool | A conversation with the player is open. |
| `phase` | String | Phase context (`day1_arrival`, `camp_life`). Display only. |
| `exchange` | String | Opaque 16-hex token. Echo it back in commands. Never display, parse or compare it beyond equality. |
| `step` | int | Beat counter. Echo it back in commands. |
| `with` | String | Partner contestant id. Resolve the display name through the existing public roster/projection only. |
| `privacy` | String | `open` or `aside` for the last beat. May drive a "quiet voice" visual. |
| `beats_left` | int | Player beats left before the partner wraps up (max 6). May be shown as a soft cue, not as a number of "moves". |
| `choices` | Array | Presentation-ready options (§2.2). The UI renders these and nothing else. |
| `options` | Dictionary | `{intent: Array[String] refs}`. Raw form of `choices`; UI should prefer `choices`. |
| `follow_ups` | Array[String] | Intents that naturally follow the last beat. Already flagged in `choices`. |
| `transcript` | Array | Up to 12 rows `{speaker, intent, response, text}`. `speaker` is a contestant id; `text` is final rendered text (may be `""` for a silent `leave`). **A conversation never opens empty:** row 0 is the partner's opening line, either `_recall` (CM10, at most once a day per pair) or `_greet`. |
| `exits` | Array[String] | Always contains `end`. `topic` means "change the subject" (show the choice list again). |
| `nearby` | bool | **M2.** Someone else is physically close enough to see you talking. It derives from what the player can already see; it is not a list of who. |
| `closed` | Dictionary | **M2.** Present for one view after a conversation ends: `{with, status}`, where `status` is `ended` (player ended), `wrapped` (partner ended), `left` (separation) or `interrupted` (urgent need or phase change). **Rev 4:** also `by`: `player`, `partner` or `unknown` (who walked away; for `left` the side whose own state broke presence, otherwise the player moving out of reach). Display only; a partner-ended or `unknown` close never costs the player anything. |
| `invitation` | Dictionary | **M3.** Present while an NPC is waiting for the player's answer (§5): `{token, from, label, progress, remaining_ticks}`. At most one at a time. |
| `invitation_closed` | Dictionary | **M3.** Present after a card closes without a conversation, until the next card: `{from, status, reason, by}`, where `status` is `later`, `brush_off` or `lapsed`, and `reason` is `answered`, `timeout`, `separated`, `busy` (the player started something, or entered the water) or `dawn`, and `by` (Rev 4) is who caused it (`player`, `partner`, `unknown`). A lapse not caused by the player is never a put-off and costs nothing. Not present after `accept` (the conversation opens instead). |
| `request` | Dictionary | **Rev 4.** Present while the partner's practical request in this conversation is unanswered (§5.3): `{category, answers}`, where `category` is `water` or `materials` and `answers` is always `["agree", "decline", "defer"]`. It disappears once answered or when the conversation ends. |
| `familiarity` | String | **M3.** Present whenever there is a partner (open conversation or pending card): `new`, `met` or `familiar` (§5). |
| `knowledge` | Dictionary | OD10: the knowledge-review UI is **deferred**. The UI must call with knowledge excluded and must not render this key in 5E. |

### 2.2 `choices` entries (M2)

```
{ "intent": "read_person:trust",           # opaque key; never display
  "label": "Do you trust {subject}?",      # from ConversationLines.OPTION_LABELS
  "category": "read",                      # one of ConversationCatalog.CATEGORIES
  "follow_up": true,                       # natural continuation of the last beat
  "subjects": [ {"ref": "7", "label": "Mara"}, ... ] }   # empty for subject-less intents
```

- If `subjects` is empty, choosing the entry submits `talk.act` with `subject: ""`.
- If `subjects` is not empty, show a second picker. Render each subject's `label` into the entry label's `{subject}`, then submit `ref`.
- Subject labels are produced by the engine **from the player's own facts only**: public names, or descriptions of the player's own memories such as "the water you carried". The UI must not build labels itself.
- **Panel cap (lead decision):** the panel shows at most **4 rows** at a time. Further entries are reached through the panel's own paging or category mode, never by dropping them.
- Order: follow-ups first, then `ConversationCatalog.CATEGORIES` order (`connect`, `camp_work`, `read`, `about`, `relationships`; `game` and `idols` hold only reserved rows in 5E), then catalog order. The UI may group by `category`, but must not reorder within a category and must not hide entries. Hiding entries would create false dead ends.

### 2.3 Clock

- `session.clock_mode() -> String` returns one of `ConversationTuning.CLOCK_ORDER` (`relaxed`, `live`, `held`). The default is `ConversationTuning.DEFAULT_CLOCK_MODE` (`relaxed`, provisional, OD1).
- `ConversationTuning.CLOCK_ORDER` is the list for a settings toggle. Display labels belong to UI_UX.md.
- The mode is a **player preference**, stored under `PlayerProfile.preferences["conversation_clock"]`. Values are in `CLOCK_ORDER`; anything else loads as the default. It is never stored in the season save.
- Engineering's install code applies the stored value and persists changes, so the UI only emits `clock_preference_changed`.

### 2.4 Static data the UI may read

| Data | Allowed fields |
|---|---|
| `ConversationCatalog.INTENTS[intent]` | `category`, `act` (ask, tell, request, offer) and `privacy` (open, aside), for icons and tone only. |
| `ConversationCatalog.CATEGORIES` | Grouping order. |
| `ConversationTuning` | `CLOCK_ORDER`, `DEFAULT_CLOCK_MODE`, `MAX_PLAYER_BEATS`, `INVITATION_LAPSE_TICKS` (M3). |

Nothing else in those files is a UI input.

## 3. What the UI may call

All gameplay changes go through `camp.gd` methods (engineering-owned). They wrap `session.submit()` with a fresh `GameStateData.new_id()` and the controlled actor, so the UI never builds raw requests.

| Call | Effect | Returns |
|---|---|---|
| `camp.begin_talk() -> bool` | Opens a conversation with the nearest eligible contestant. This is the existing talk interaction; it reports the observation itself. | `true` if opened. |
| `camp.conversation_act(intent: String, ref := "") -> Dictionary` | **M2.** Submits `{kind: "talk.act", target, exchange, step, intent, subject: ref}` using the token and step from the latest view. | The command result (§4). |
| `camp.end_talk() -> void` | Submits `talk.end`. | — |
| `session.set_clock_mode(mode: String) -> bool` | **M2.** Changes the clock mode. Rejects unknown modes. Takes effect immediately, including mid-conversation. **M3 (TM3):** `held` is refused (`false`) in a shared world, and a remote session accepts only `live`. | `true` if accepted. |
| `session.clock_modes() -> Array` | **Close-out.** The modes this session offers, in `CLOCK_ORDER` (no `held` in a shared world; remote: `["live"]`). | Array of mode ids. |
| `camp.answer_invitation(token: String, answer: String) -> Dictionary` | **M3.** Submits `{kind: "talk.answer", target: invitation.from, token, answer}`. `answer` is `accept`, `later` or `brush_off`. A token that is not the current card's returns `{ok: false, reason: "stale"}` without submitting. | The command result (§4). |
| `camp.answer_request(exchange: String, answer: String) -> Dictionary` | **Rev 4.** Submits `{kind: "talk.request", target: with, exchange, answer}`. `answer` is `agree`, `decline` or `defer`. Returns `{ok: false, reason: "stale"}` without submitting when no request is open or the token is not current. Does not use or advance `step`. | The command result (§4). |
| `camp.conversation_distance() -> float` | **M3.** The partner's (or the inviting NPC's) rendered distance from the player divided by `REACH`, clamped to 0..1; 1.0 when separated, 0.0 with no partner. Glue only, not simulation state. | 0..1 |

### 3.1 Fencing (replaces `expected_revision` for dialogue)

- v9 dialogue commands carry the **exchange token and step**, not `expected_revision`. A command for an old step, an old exchange, or a conversation the player is no longer in is rejected with `stale` and has no effect.
- Re-sending the same command `id` returns the original receipt (idempotent). A double tap therefore never applies twice.
- Other commands (camp, gather and practical commands outside conversations) keep `expected_revision` unchanged.

### 3.2 Pause and movement (OD1, OD8)

- On v9, opening a conversation **does not pause the world and does not lock the player**.
  - Engineering removes the v9 dialogue `set_paused` and `player.locked` calls in `camp.gd` and `game_app.gd` during M2.
  - The world runs at the clock mode's rate: Relaxed ¼, Live ×1, or Held. In Held, world time advances only by a fixed charge per beat.
- Walking out of reach ends the conversation cleanly (`closed.status == "left"`) with no partial effects. The UI must not prevent movement.
- **Actions while talking (decision, citing OD8):** OD8 says "No hard movement lock. Presence requirements stay; separation ends the conversation cleanly with no duplicate effects." It removes the movement lock only. It does not make the player able to act while talking.
  - `camp.*` (drink, rest, start) and `gather.*` commands stay refused with `unavailable` while the player is in a conversation, as in v8. A refused action costs nothing and changes nothing.
  - To act, the player taps End or walks away. Walking away closes the conversation as `left`, and the actions work again.
  - UI: hide or disable the gather, rest and drink controls while the panel is open, as with Run, Dive and Talk. Don't offer buttons that will be refused.
  - `tests/exchange_engine_test.gd` covers this deterministically.
- v1–v8 keep the existing full pause and lock exactly.
- Menus and screens other than the session still pause exactly as today. That is not dialogue.

## 4. Command results and events

`submit` results are `{ok: bool, reason?: String, event?: Dictionary}`. The UI reacts to `event.type`:

| `event.type` | Fields | UI response |
|---|---|---|
| `conversation_opened` | `with`, `exchange`, `step`, `reply`, `recall`, `invited`? | Open the panel, then read the view. `reply` is the opening line, already in `transcript[0]`. `recall` is true when that line is a recall. **M3:** `invited: true` when the player accepted an approach card; `transcript[0]` is then the NPC's opener (its `intent` is the approach intent, e.g. `get_to_know`). |
| `invitation_closed` | `with`, `status`, `reason`, `by` | **M3.** The card closed without a conversation (`later`, `brush_off`). Hide the card; optional soft "moved on" cue. |
| `request_answered` | `with`, `exchange`, `answer`, `outcome`, `category`, `reply`, `deadline_ticks`? | **Rev 4.** The NPC's reply to the player's answer; `reply` is already appended to `transcript` (speaker = partner). `outcome` is `agreed`, `declined`, `deferred` or `unable` (agree could not be taken on now: the player or the NPC already has a running task or two today; nothing was committed). `deadline_ticks` (only on `agreed`) is the agreement window in simulation ticks (240). The conversation stays open. |
| `conversation_beat` | `with`, `exchange`, `step`, `intent`, `response`, `reply`, `ended` | Append `reply`. If `ended`, close after showing it. |
| `conversation_closed` | `with`, `status`?, `by`? | Close the panel. **Rev 4:** `by` as in `closed`. |

| Rejection `reason` | Meaning | UI response |
|---|---|---|
| `stale` | Old step or token. | Re-read the view; no message. |
| `left` | The partner is no longer present; the conversation is closed. | Close quietly. |
| `unavailable` | The option is no longer offered. | Re-read the view. |
| `invalid_conversation_action` | Not in a conversation. | Close the panel. |
| `unknown_command` | v1–v8. | Not reachable from the v9 panel. |
| `invalid_answer` | **M3.** Answer not in the three (card or request). | Not reachable from the card or request buttons. |
| `left` (on `talk.answer`) | **M3.** Accept arrived after the NPC was out of reach or busy; the card lapses. | Hide the card quietly. |

`response` values (`engage`, `brief`, `flat`, `withhold`, `deflect`, `hedge`, `decline`, `busy`, `leave`) may select an animation or tone. They must never be shown as text, scores or icons that reveal a numeric judgement.

## 5. Approach card (M3, confirmed)

| Item | Contract |
|---|---|
| Invitation | `conversation_view().invitation` is `{token, from, label, progress, remaining_ticks}`, or absent. At most one exists at a time (OD6, CP1). `token` is opaque: echo it, compare only for equality. `from` is a contestant id (resolve the name through the public roster). `label` is the NPC's rendered opener line; it never names the motive. |
| Answers | **Exactly three (lead decision):** `accept`, `later` and `brush_off`. No fourth answer. A card that is not answered lapses; a lapse counts as Later and is never worse. |
| Call | `camp.answer_invitation(token, answer)` (§3). Accept opens the conversation (`conversation_opened` with `invited: true`); the panel then reads the view as usual. |
| Held is host-side | Held freezes the clock in the **host's ticking** (`LocalGameSession.step` scales elapsed time to zero while a card or conversation is open). `SeasonSimulation.advance()` itself does not know about Held: a test that calls `advance()` directly will see the card lapse. |
| Lapse progress | `progress` is 0..1 (0 when offered, 1 when lapsing). `remaining_ticks` counts simulation ticks left (80 at offer). Both are mode-agnostic: in Relaxed the bar moves at ¼ speed, in Live at full speed, and in **Held it stands still** — a pending card holds the world clock in Held, exactly like an open conversation. The UI must not convert ticks to seconds itself. |
| Closing | The card disappears when `invitation` is absent. If `invitation_closed` is present, the card closed as `later`, `brush_off` or `lapsed` (separation, the player starting a busy action, dawn, or the window running out). |
| Distance cue | `camp.conversation_distance() -> float` (§3); also valid while a card is pending (distance to the inviting NPC). |
| Relationship chip | `conversation_view().familiarity`: `new` (no first impression and no talk history with this person), `met` (a first impression or at least one exchange), `familiar` (three or more distinct exchanges in the player's own history). Only the player's own facts; never trust, affinity, bands or the partner's view of the player. |
| Card wiring | `camp._install_conversation_ui()` creates the `ConversationApproachCard` and passes it as `controller.setup(self, session, panel, card)`. The HUD lays it out with `card.layout_in(safe, viewport size)` in `_layout()`, an engineering hookup line beside the panel's. Frozen. |
| Callback and requests (close-out) | An accepted card may open on an earlier topic (AS15): `transcript[0].intent` is then that earlier intent and its follow-ups are offered. A `practical` approach opens with `transcript[0].intent == "practical_request"` (the NPC asks for help) and `request` present; the player answers with the three request buttons (§5.3). |
| Multiplayer | In a shared world or remote session the card works the same, but Held is not offered (TM3). |

### 5.3 Practical request answers (Rev 4)

| Item | Contract |
|---|---|
| When | `conversation_view().request` is present: the partner asked the player for help (`transcript[0].intent == "practical_request"`). Show three buttons beside the normal choices; the player may also just talk on or end. |
| Answers | **Exactly three:** `agree` ("I'll help"), `decline` ("Can't, sorry"), `defer` ("Not now"). Button text is UI-owned; the NPC's reply line is engine-owned (`reply`). Never auto-answer, pre-select or time out a request. |
| Agree | Creates the ordinary 5D practical agreement with the player as helper (240-tick window). It then shows in the existing practical memory (`practical_memory`: `{with, category, tick, status}`; `status` `accepted`, then `fulfilled` or `expired`). The player is not moved, steered or locked: doing the work (deliver materials, refill tribal water) is up to them. |
| Decline / defer | No relationship cost. Decline is remembered like any 5D refusal (the NPC won't ask for that same thing again today); defer records nothing. |
| Unanswered | Ending or walking away before taking any beat and without answering costs the NPC's affinity a little (CC7, unchanged). After any answer there is no walk-away cost. |
| Additive (Rev 4.1) | `request.exchange` is the current exchange token (equal to the view's `exchange`; pass it to `camp.answer_request`). `conversation_view().agreement` is present during a talk when the player has agreed to help this partner: `{with, category, status}`, `status` `accepted`, `fulfilled` or `expired` (the player's own 5D record as helper). It updates as the world ticks. `unable` appears only through `request_answered` and the NPC's reply. |
| Follow-ups | The NPC may later come back with an ordinary approach card: thanks when **it saw** the help itself (opens as `thank_for_help`), or a check-back after the window when it didn't see an outcome (opens as `check_in`). At most one of each per agreement, within a day. No UI change beyond the normal card. |

## 6. Never (hidden-state rules, checked in review and by `exchange_privacy_test`)

The UI must never:

- Read `SeasonSimulation` fields directly. That includes `social_state`, `social_exchange`, `tribal_dynamics`, `_live`, `conditions`, `rng`, `knowledge_view()`, `opportunities()`, `conversation_options()` and `_profiles`.
- Call `SocialExchange.resolve()`, `willingness()`, `band()`, `style()` or `roll()`.
- Infer or display trust, affinity, willingness, relationship band, listener style, claim confidence, sources, memory ids, global counters or another contestant's knowledge.
- Display or compare `exchange` tokens or `ref` values beyond equality.
- Show who overheard a conversation, or anything about conversations the player was not part of.
- Cache `choices` across beats. Always re-read after every result.
- Write line text. All text comes from `transcript[].text`, `choices[].label` and `subjects[].label`.

## 7. Test hooks for UI tests

`sim.offer_invitation_for_test(npc, motive := "get_acquainted") -> bool` puts a real card in front of the player through the normal rules (it refuses when they would). Tests only.

UI tests may construct a v9 sim with `initialize_opening(packet, ConversationTuning.RULESET_VERSION)` (the OD4 test pathway) and drive it only through the calls above. Engineering-owned fixtures live in `tests/exchange_*_test.gd`. UI tests go in UI-owned files.
