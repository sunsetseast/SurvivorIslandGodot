# Phase 5E — template contract (engineering → design)

Status: **binding for M2 and M3**, written by engineering early in M2. Defines where dialogue content lives, its exact data format, the keys and slots available, how lines are chosen, and the validation every edit must pass. The schema changes only through engineering, announced as a new revision of this file.

Revision 4 (Dec 2, 2026). Rev 4 (close-out) adds the practical-request families `_invite_thank_request`, `_invite_check_request` and `_request_agreed`/`_declined`/`_deferred`/`_unable` (final, design f4d8de8) and their rules; design's `_invite_callback` and `_invite_practical` lines are final (686d6b9). Revision 3 (Dec 1, 2026). Rev 3 (M3) adds the four approach-opener families `_invite_get_acquainted`, `_invite_bond`, `_invite_gratitude` and `_invite_share_news` (§2), their slots (§3), the engine fallback for families design has not written yet, and the CM10 anti-repeat rule (§2). Rev 2 adds: combined `style+band` keys, the `{source}` and `{condition}` slots, the `_wrap_need` and `_source_relayed` families, optional `{subject}` in the share and source intents, and per-slot length caps checked after filling (§2, §3, §6). OD11: lines are chosen by personality and context, never by contestant identity. There is room for later data-driven individual flavor (§7).

## 1. Files and ownership

| File | Owner | Contents |
|---|---|---|
| `simulation/conversation_lines.gd` (`class_name ConversationLines`) | **Design** | `LINES` and `OPTION_LABELS` constants. Pure data: no functions, no other constants. |
| `simulation/conversation_templates.gd` (`ConversationTemplates`) | Engineering | `STYLES`, `BANDS`, `SLOTS`, `SPECIAL`, `MAX_LINE`, plus selection, rendering and the validator `errors()`. |
| `simulation/conversation_catalog.gd` (`ConversationCatalog`) | Engineering | Intents, their reachable `responses`, subjects, effects and retention. Design proposes changes through SPEC.md; engineering applies them. |

Design edits only `conversation_lines.gd`. Formatting rules:
- Strictly valid GDScript constant dictionaries.
- 4-space indentation.
- Double-quoted strings.

Commit on `phase5e-spec` after `git pull --rebase`.

## 2. `LINES` format

```
const LINES := {
    "<intent or special>": {
        "<response>": {
            "default": ["line", "line", ...],    # REQUIRED, at least one line
            "<style>":  ["line", ...],           # optional
            "<band>":   ["line", ...],           # optional
            "<style>+<band>": ["line", ...],     # optional, e.g. "warm+close"
        },
    },
}
```

**`<intent>`** is a key of `ConversationCatalog.INTENTS`. 5E live intents:
- `check_in`, `get_to_know`, `joke`, `encourage`
- `thank_for_help`, `compliment_work`, `spend_time`
- `camp`, `water`, `what_needs_doing`, `practical_request`
- `camp_mood`, `read_person:helping`, `read_person:close_with`, `read_person:trust`
- `share_observation`, `ask_source`, `keep_between_us`

Reserved rows that need lines but are not offered in 5E: `share_heard`, `play_style`, `if_we_lose`, `pitch`, `clear_the_air`.

**`<special>`** (engine-owned families, `ConversationTemplates.SPECIAL`):

| Key | Response | When it is used | Status |
|---|---|---|---|
| `_wrap` | `leave` | The partner ends the conversation neutrally: beat cap reached or phase change. Lines must not assume an activity (no fire, no water). | Live |
| `_greet` | `engage` | The partner's opening line when there is nothing to recall, so a conversation never opens empty. Keyed like any family. | Live |
| `_wrap_need` | `leave` | The partner leaves because of their own urgent need. `{condition}` names it ("thirsty", "worn out"). | Live |
| `_source_relayed` | `engage` | `ask_source` when the partner heard it from someone. `{source}` is the teller as the asker may know them: a name the asker has met, otherwise "someone". Inert in 5E: every read in 5E rests on firsthand evidence. | Reserved |
| `_repeat` | `brief` | The same subject-less intent was asked again the same day (no new effect). | Live |
| `_recall` | `engage` | The partner refers to an earlier exchange (CM10). `{topic}` is an option label. | M2 |
| `_span_end` | `engage` | A `spend_time` shared span ends (CC8). | M2 |
| `_invite_get_acquainted` | `engage` | **M3.** The opener on an approach card when an NPC wants to get to know the player (they have barely talked). Shown on the card, then as transcript row 0 if accepted. Must work as a question the player can answer with Talk now, Later or Brush off. `{condition}` allowed. | M3 (provisional fallback) |
| `_invite_bond` | `engage` | **M3.** The opener when a friend, or a sociable NPC who already knows the player, wants to check in. `{condition}` allowed. | M3 (provisional fallback) |
| `_invite_gratitude` | `engage` | **M3.** The opener when the NPC saw the player help them and wants to say thanks. Must not describe what the help was (the NPC's own memory picks the topic once the talk opens). `{condition}` allowed. | M3 (provisional fallback) |
| `_invite_share_news` | `engage` | **M3.** The opener when the NPC saw something today about a third tribemate and trusts the player enough to share it. `{subject}` is that tribemate's public name. Must not say what happened (that is the conversation's first beat). `{condition}` allowed. | M3 (provisional fallback) |

| `_invite_callback` | `engage` | **Close-out (AS15).** The opener when the NPC remembers something the player asked it on an earlier day. `{topic}` is that option label (as in `_recall`). Used instead of the motive family. | Close-out (design lines, 686d6b9) |
| `_invite_practical` | `engage` | **Close-out.** The opener when the NPC asks the player for practical help. `{need}` is `water` or `materials`. Must ask, not order. | Close-out (design lines, 686d6b9) |
| `_invite_thank_request` | `engage` | **Rev 4 (request follow-up).** The opener when the NPC saw the player do the help it asked for and comes back to thank them. `{need}` = the category asked for. Must not claim more than "you helped with {need}". | Rev 4 (design lines, f4d8de8) |
| `_invite_check_request` | `engage` | **Rev 4 (request follow-up).** The opener when the agreement window has passed and the NPC did not see how it went; it checks back, without accusing. `{need}` = the category asked for. | Rev 4 (design lines, f4d8de8) |
| `_request_agreed` | `engage` | **Rev 4.** The NPC's reply when the player agrees to help. Grateful, not presumptuous; must not set a time or a quantity. `{need}` allowed. | Rev 4 (design lines, f4d8de8) |
| `_request_declined` | `engage` | **Rev 4.** The reply when the player declines. Gracious; never guilt-tripping (declining has no cost). `{need}` allowed. | Rev 4 (design lines, f4d8de8) |
| `_request_deferred` | `engage` | **Rev 4.** The reply when the player says "not now". Neutral; no promise implied. `{need}` allowed. | Rev 4 (design lines, f4d8de8) |
| `_request_unable` | `engage` | **Rev 4.** The reply when the player agrees but the 5D rules can't take it on now (someone already has a running task, or two today). The NPC withdraws the ask politely; nothing was committed. `{need}` allowed. | Rev 4 (design lines, f4d8de8) |

**Rev 4 rules for the request families.** `_invite_*` and `_request_*` are engine-owned families selected by the engine, never player intents and never shown as choices. Each takes `{condition}` and `{need}` only (`SPECIAL_SLOTS`), uses `engage` only, and is keyed like any family (`style+band`, band, style, `default`). A `_request_*` reply is appended to the transcript with `intent: practical_request`. Lines must keep the player's agency: no line may assume the player will do it, set a deadline, or blame.

**M3 provisional fallback.** The six Rev 4 request families have no engine fallback: design's lines are final, and the validator fails if any of them goes missing (missing-family safety). For the other `_invite_*` families, engineering ships two neutral `default` lines per family in `ConversationTemplates.PROVISIONAL` so the card is never empty. As soon as `ConversationLines.LINES` has a key for a family, design's lines replace the fallback entirely for that family (no merging). The validator checks design's lines and the fallback the same way.

**CM10 anti-repeat (M3).** When the engine would give a listener the same line (same `set:variant`) that the same speaker used to them last time for the same intent, it moves to the next variant in the list. A list with one line therefore always repeats; two or more lines per frequent pair avoid it. The six-seed report counts repeats that remain.

**`<response>`** must be one of the intent's `responses` in the catalog:

| Response | Meaning |
|---|---|
| `engage` | A full, willing answer. |
| `brief` | A short or low-information answer. |
| `flat` | A joke that did not land. |
| `withhold` | Declines to share. Also used for prying. |
| `deflect` | Changes the subject. |
| `hedge` | Partial agreement (secrecy). |
| `decline` | Refuses a request or offer. |
| `busy` | Can't right now. |
| `leave` | Ends the conversation. |

**Required coverage (validator-enforced):**
- Every catalog `(intent, response)` pair has a `default` list.
- Every person-subject intent also has `withhold`, because prying always resolves as `withhold`.

**`<style>`** (`ConversationTemplates.STYLES`) is the **listener's** conversational style, derived from public-profile ratings above 0.69, with the strongest one winning:

| Style | Derived from |
|---|---|
| `direct` | aggression |
| `reserved` | paratend |
| `warm` | likeability |
| `playful` | connections |
| `steady` | none above the threshold |

**`<band>`** (`ConversationTemplates.BANDS`) is the **listener's** relationship band toward the speaker:

| Band | Condition |
|---|---|
| `stranger` | Not yet met. |
| `guarded` | Negative today, or low trust. |
| `tense` | Low affinity. |
| `close` | High affinity, trust and familiarity. |
| `friendly` | Good affinity and familiarity. |
| `acquainted` | Everything else. |

Thresholds live in `SocialExchange.band()` and are not content.

**Selection** is deterministic (`ConversationTemplates.key_for`):
1. Use the combined `<style>+<band>` list if one exists, e.g. `warm+close`.
2. Otherwise use the band list if one exists.
3. Otherwise use the style list if one exists.
4. Otherwise use `default`.

A band list therefore overrides every style for that band. If a style's voice should survive in a band, add the combined key for it.

Within the chosen list, the variant is picked by a keyed hash of the pair, the exchange's open time and the beat. The same game therefore always shows the same line, while different pairs and moments vary.

## 3. Slots

Write slots literally in braces. Only these exist (`ConversationTemplates.SLOTS`):

| Slot | Filled with | Allowed in |
|---|---|---|
| `{subject}` | The public name of the person being discussed. | Person-subject intents and their responses. |
| `{need}` | A public camp need (`water`, `materials`, …). | `what_needs_doing`, `practical_request`, `_invite_practical`, `_invite_thank_request`, `_invite_check_request` and the four `_request_*` families. |
| `{role}` | A short role phrase, e.g. "bringing water". | `read_person:helping` `engage`. |
| `{mood}` | `busy and productive` / `steady` / `quiet`. | `camp_mood` `engage`. |
| `{other}` | The public name of a third person. | `read_person:close_with` `engage`. |
| `{level}` | A complete short sentence about trust. | `read_person:trust` `engage`. |
| `{topic}` | An option label of an earlier intent, `{subject}` filled. | `_recall`. |
| `{source}` | The teller, as the asker may know them: a public name the asker has met, otherwise "someone". Never the asker's own private knowledge. | `_source_relayed`. |
| `{condition}` | The speaker's own visible state: `thirsty`, `worn out`, `hungry`; the fallback is "busy". | Any line, and `_wrap_need`, `_span_end`, every `_invite_*` and `_request_*` family. |

`{subject}` is also allowed (optional) in `_invite_share_news`, filled with the public name of the tribemate the NPC's news is about.

`{subject}` is optional in `share_observation`, `ask_source` and `share_heard`, as in every intent whose subject is a person, memory or claim. It is filled with the public name of the person the memory or claim is about.

Slots are filled only from facts the speaker owns or from public names. If the engine has no value for a slot, it fills a neutral fallback (`ConversationTemplates.SLOT_FALLBACK`), so braces never show.

**Length caps after filling** (`ConversationTemplates.SLOT_MAX`, in characters):

| Slot | Cap | Slot | Cap |
|---|---|---|---|
| `{subject}` | 24 | `{other}` | 24 |
| `{need}` | 24 | `{level}` | 40 |
| `{role}` | 20 | `{topic}` | 64 |
| `{mood}` | 20 | `{source}` | 24 |
| `{condition}` | 12 | names (`MAX_NAME`) | 24 |

`render()` clamps each value to its cap and the line to 120 characters. The validator computes every line's **worst case**: the template with each slot at its cap. That worst case must be at most 120 characters. In practice, a line using one name slot has about 100 characters for its own text.

## 4. `OPTION_LABELS` format

```
const OPTION_LABELS := { "<intent>": "Label text", ... }
```

- Exactly one entry per catalog intent, live and reserved.
- At most 60 characters each, and at most 64 once `{subject}` is filled at its cap (labels become `{topic}`).
- `{subject}` is the only slot, and only for intents whose subject is a person, a memory, a claim or a need. Subject-less labels have no slot.
- The engine fills `{subject}` with a public name or a description of the player's own memory.

## 5. Content rules (review + validator)

1. **No identity keys or names.** No contestant names, ids, cast numbers or brand names, in keys or text. Names only arrive through slots.
2. **Length.** Each line is 1–120 characters (`MAX_LINE`). Lines are single sentences or two short ones. No line breaks.
3. **No hidden numbers.** Never state trust, affinity, scores, percentages, counts of private events, or anything the speaker could not know firsthand.
4. **Speaker-true.** A line says only what its listener could plausibly know. A `brief` or `withhold` line must not leak the information it withholds.
5. **Tone fits the response.**
   - `decline` and `withhold` are civil, never hostile, unless the band is `tense`.
   - `flat` is a mild miss, not an insult.
6. **Stable keys.**
   - Do not rename intents, responses, styles, bands or slots.
   - Adding, removing or reordering lines inside a list is safe. Saved history stores only a diagnostic `set:variant` reference that is never re-rendered.
7. **Variety.** Aim for at least two `default` lines for frequent pairs (`engage` and `brief` of connect, camp and read intents), and style or band lines where the voice should differ. The M3 repetition report (CM10) measures this.

## 6. Validation

- `ConversationTemplates.errors()` returns an empty array for valid content. It checks:
  - the schema;
  - known intents, responses, styles, bands and slots;
  - required coverage, including special families;
  - line length;
  - unknown slots;
  - option labels.
- CI runs it in `tests/exchange_state_test.gd` (the "template validator clean" check), as part of `ci/test-simulation.sh`.
- Design runs the targeted check only:
  ```
  GODOT_BIN=... XDG_*=... (scoped) godot --headless --path <stage> --script res://exchange_state_test.gd
  ```
  Full regressions are engineering's.
- **M2 additions to the validator (done):**
  - each slot only in the contexts in §3 (`ConversationTemplates.allowed_slots`, `SPECIAL_SLOTS`);
  - `{topic}` only in `_recall`, and `{source}` only in `_source_relayed`;
  - combined keys must be a known style and a known band;
  - worst-case filled length at most 120.
- The identity scan runs in `tests/exchange_state_test.gd`: no line contains a fixture contestant name, and every name fits `MAX_NAME`.

## 7. Future flavor (not in 5E)

A later phase may add an optional layer keyed by **data traits**, never by contestant id. Examples: a `voice` attribute in the contestant profile, or phase keys such as `post_merge`. It will arrive as additional optional set keys under a response, with precedence above band. Nothing in 5E content needs to change for that.
