# Phase 5E — conversation and NPC-approach UI/UX

Status: UI/UX section of the Phase 5E specification package, reconciled with the owner decisions of 1 December 2026 (OD1, OD8, OD10, OD12, OD13, OD14). Base: `main` @ `8568992`. Implemented by the UI owner in `tonsai/conversation/` (Dec 2, 2026); nothing here is benchmarked on a phone. Part of [SPEC.md](SPEC.md), [AUDIT.md](AUDIT.md), [ACCEPTANCE.md](ACCEPTANCE.md), [MILESTONES.md](MILESTONES.md), [OWNER_DECISIONS.md](OWNER_DECISIONS.md) and [CHECKPOINT.md](CHECKPOINT.md).
**Owner iPhone acceptance for 5A–5D and for 5E is OUTSTANDING.** Desktop, headless, software-GL and Chromium evidence (section 8) is never a substitute. Layout and accessibility defaults in this document are provisional and subject to that device pass (OD12).

Authority: repo docs win. Cited repo files: `AGENTS.md`, `docs/design/UI_UX.md`, `docs/design/GAME_DESIGN_BIBLE.md`, `docs/design/ASSET_REGISTRY.md`, `docs/phase4d3_2/PRESENTATION.md`, `docs/phase2/ASSETS.md`, `marooning/assets/supplies/PROVENANCE.md`, `tonsai/assets/gathering/PROVENANCE.md`, `docs/TECHNICAL_DESIGN.md` (Phase 4A), `application/presentation/island_theme.gd`, `tonsai/hud.gd`, `controllers/camp_touch.gd`, `marooning/hud.gd`, `tonsai/camp.gd`, `simulation/living_camp_rules.gd`, `project.godot`, `export_presets.cfg`.
This document defines how the Phase 5E design (SPEC.md) results are *presented*. Game rules (what is said, who may know it, lapse windows, clock policy) belong to SPEC.md; where a number below touches a rule it is marked **[rule]** and mirrors SPEC.md. Clock, movement and asset decisions below supersede earlier recommendations in this file (Live as the default, Relaxed as optional, and a full-rate plus pause-while-reading preference).

Requested topic → section: overlay and approach layout 1–2 · components and states 3 · theme fit 4 · assets and provenance 5 · performance 6 · clock accessibility 7 · no-display preview 8 · open items 9.

---

## 0. Findings that shape everything else

| # | Finding (evidence) | Consequence |
|---|---|---|
| F1 | `project.godot`: viewport 1280×720, `stretch/mode=canvas_items`, `aspect=expand`. Measured on a development box (Godot 4.7.2, GL Compatibility): a 956×440 window reports a visible rect of **1564×720**. Scale is set by window *height*. | All three target sizes share one 720-unit-tall design space. One layout serves all three; only width slack, safe insets and the CSS size of each unit differ. |
| F2 | Design units ("dp") per CSS point: 440→0.611, 390→0.542, 375→0.521. A 44 pt target = 72 / 81 / 84.5 dp. `marooning/hud.gd` already encodes this (`max(90, 48*css_factor)`). | **Minimum touch target 88 dp** (≈ 45.8 pt at 375). |
| F3 | `IslandTheme.TOUCH = 48`, the camp HUD buttons (147×50 dp, 16 dp text, `tonsai/hud.gd`) and `BODY = 21` are **25–30 pt** tall / **8–13 pt** type. | None of these can be reused for conversation UI; new tokens in 4.2. |
| F4 | The shipped camp HUD (`tonsai/hud.gd`) is still the developer HUD: Run/Walk button, stacked text buttons, a right-docked 445×300 dp dialog with `CampSimulation.TOPICS` buttons. The premium HUD in `UI_UX.md` (status plaque, mm:ss plaque, Bag/Tasks/Menu, no Run button) is design intent, not code. | Components target the *intended* HUD zones (2.1) and are written so they also drop into `TonsaiCampHud` without moving existing nodes. |
| F5 | `tonsai/camp.gd:309`: standalone play calls `local_host.set_paused(partner valid, …)`, so **conversations currently pause the season clock** (`simulation/local_game_session.gd:107` also clears encounters). Running the clock is a v9-gated behaviour change. **OD1 (approved):** all three modes — **Relaxed (¼ rate) is the provisional default**, then Live, then Held (accessible, action-based). Timing parameters are centralised and tunable. v1–v8 saves keep today's pause. | The UI must work under all three modes (section 7). |
| F6 | Game time is ×120 (`living_camp_rules.gd`: `STEP_SECONDS := 30 # .25 real seconds * 120`): 1 real second ≈ 2 game minutes; a game day is 86,400 / 30 = 2,880 ticks = 12 real minutes in v3+ seasons (`LivingCampRules.calendar`); the `TICKS_PER_DAY := 2400` constant in `season_simulation.gd` applies only to pre-v3 seasons. | Reading time has a concrete game-time cost (7.1). |
| F7 | Exported `build/tonsai/index.html` has `<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0">`: **no `viewport-fit=cover`**. Safari may already inset the canvas and report zero `env(safe-area-inset-*)`. `CampTouch._resize` falls back to the full viewport when the DisplayServer safe area is empty or <60%. | Unknown whether the canvas is edge-to-edge on the owner's phone. Layout must work either way; first device pass logs `innerWidth/innerHeight`, `env()` insets and `CampTouch.safe`. |
| F8 | `window/handheld/orientation=4` (sensor landscape). | Both landscape directions occur; the notch may be left or right. Use the live, asymmetric safe rect. |
| F9 | `export_presets.cfg`: `thread_support=false`, `vram_texture_compression/for_mobile=false`. | Single-threaded Web; uncompressed UI textures. Budgets in 6. |
| F10 | SPEC §2.2/§6.4 revalidate presence at every beat and uses real movement for `aside`. The acceptance checklist requires that the overlay "doesn't block movement/orbit thumbs". Current code sets `player.locked = true` and hides the stick during talk (`_apply_talk_result`). | **OD8 (approved): no hard movement lock.** The panel must leave the stick and orbit zones clear. Walking out of reach ends the exchange cleanly as `left`, with no duplicate effects or stale lock (2.2, C7). |

---

## 1. Platform geometry

Planning insets are **assumptions** for layout tests only (landscape notch devices; bottom = home indicator). Real values come from the live safe rect on the owner's phone.

| Target (CSS pt) | dp per pt (scale) | Design viewport (dp) | 44 pt in dp | Assumed L/R, bottom inset (pt → dp) | Usable safe rect after 16 dp margin (≈ dp) |
|---|---|---|---|---|---|
| 956×440 | 1.636 (0.611) | 1564×720 | 72 | 60/20 → 98/33 | 1336 × 655 |
| 844×390 | 1.846 (0.542) | 1558×720 | 81 | 47/21 → 87/39 | 1352 × 649 |
| 812×375 | 1.920 (0.521) | 1559×720 | 85 | 44/21 → 85/40 | 1357 × 648 |

Rules:
- Lay out against `CampTouch.safe` (viewport-unit safe rect; `TonsaiCampHud._layout` already uses `safe.grow(-16)`). Expose it as one shared `SafeFrame` so HUD, panel and approach card cannot disagree.
- Re-layout on `size_changed`, orientation flip and focus-in (Safari toolbars change height). `CampTouch._resize` already calls `cancel()`; clear overlay press states too.
- No text entry in conversations. If free text is ever added, reuse the keyboard-aware menu scroller (`docs/TECHNICAL_DESIGN.md`, Phase 4A).
- Hit rect ≥ 88×88 dp even when the visible glyph is smaller.

---

## 2. Layout

### 2.1 HUD zone map

Zones inside the safe rect, from `docs/design/UI_UX.md` and `CampTouch` (sizes are proposals):

| Zone | Anchor | Size / extent | Notes |
|---|---|---|---|
| Z1 status plaque | top-left | ≈ 330×88 (3.8:1) | portrait opens the character overlay; hit ≥ 88×88 |
| Z2 time plaque | top-centre | ≈ 220×72 | mm:ss; **visible in every conversation state** (`UI_UX.md`: "countdown stays visible") |
| Z3 Bag/Tasks/Menu | top-right | 3 × 88×88 circles | |
| Z4 move stick | claim zone x < 47%, y > 39% (`CampTouch._unhandled_input`), floating | visible radius `clamp(0.094·H, 38, 64)` | hidden/ignored while `motor.locked` |
| Z5 camera orbit | x ≥ 47% | whole area, no visible control | a finger that owns look/move keeps it while crossing UI |
| Z6 context-action dock | bottom-right | one 88-dp-tall column today (`nearby_button`) | approach card and conversation panel share this dock |

Boundary at 47% = 735 dp (viewport 1564 wide). With the three target sizes, the right-dock panel below may be **at most ≈ 715 dp wide** before it covers the stick claim zone, so the dock width is fixed at **700 dp**.

### 2.2 Conversation panel (right dock)

Bottom-right dock: x from (safe right − 716) to (safe right − 16), bottom at safe bottom − 16. **700 × 404 dp** (56% of screen height, 45% of width); the left ~55% of the screen, including the stick, remains clear. Same geometry at all three sizes (F1).

```
┌ safe rect ───────────────────────────────────────────────────────────────┐
│ [Z1 status plaque]            [Z2 time 04:12]              [Bag Tasks Menu]│
│                                                                            │
│   scene, NPC, stick zone (Z4) and orbit area above the dock stay live      │
│                          ╔═══════ ConversationPanel 700×404 ═══════╗       │
│                          ║ [●Name ▾][Open]        [‹ Back][ End ]   ║ 88   │
│                          ║ ┌ parchment inset ──┐ ┌ choices ───────┐ ║      │
│                          ║ │ NPC line 28 dp    │ │ ▸ Choice 1     │ ║ 284  │
│                          ║ │ ≤ 6 lines, scroll │ │ ▸ Choice 2     │ ║      │
│                          ║ │ [chip] [pace chip]│ │ ▸ Choice 3     │ ║      │
│                          ║ └───────────────────┘ └────────────────┘ ║      │
│                          ╚═════════════════════════════════════════╝       │
└────────────────────────────────────────────────────────────────────────────┘
```

| Element | Spec (dp) |
|---|---|
| Header row (88) | speaker plaque 260×88 hit (monogram token 56 + name 32 dp; tap toggles collapse, ▾ glyph) · mode chip (Open / Aside / Walk, icon + word) · `‹ Back` 88×88 (only when depth > 0) · **`End` 88×88, always visible, enabled in every state** (SPEC §6.1; acceptance CP3: also while an NPC question is unanswered) |
| Dialogue column | ≈ 300 wide, parchment inset, 28 dp ink, ≈ 18–20 characters/line, ≤ 6 visible lines (36 dp line height), scrolls beyond; **NPC lines ≤ 120 characters [rule]** so they fit unscrolled |
| Chip row (bottom of dialogue column) | ≤ 2 chips, 44 tall: relationship read or context cue, and the pace chip (7.4) |
| Choice column | ≈ 340 wide; 3 full rows × 88 + 10 gap, label 27 dp, ≤ 2 lines ≈ 21 characters/line (**choice labels ≤ 40 characters [rule]**); 4th+ rows scroll with a half-row peek |
| Frame | 20 dp padding, 2 px bronze border |

**Choice-column modes** (one column, breadcrumb in the header; content is SPEC.md's, UI only renders what the projection offers). **OD12:** contextual suggestions sit *alongside* expandable categories; they do not replace them, and the list must never become an enormous menu as later strategic depth arrives.

| Mode | Contents (SPEC §2.3, §3.2, §6.2) | Layout |
|---|---|---|
| Opening | **2–4 contextual suggestions** on the first screen, then a compact `More topics ›` row | rows; this is the default first beat |
| Categories | Connect, Camp & Work, Read the Camp, Talk About Someone, Relationships (Game Talk only if live; Idols hidden entirely until a backing system exists) | rows, reached only through `More topics`; at most the live categories, never a flattened catalog |
| Intents | that category's *currently live* intents only | rows; future or disabled rows are not shown |
| Subject: person | only contestants the player has a first-impression record for | 2-column tiles 88 tall, scroll |
| Subject: memory | only the player's own records, each with its attribution line ("Saw this", "Heard from X") | rows with 2-line label |
| Privacy prompt | Open / Aside (Walk only if later approved) when an intent's `privacy_min` asks, with a one-line risk caption | rows |
| Response | when the NPC asked something: accept / decline / defer / withhold / deflect / ask why, as offered | rows |
| Closing | single `Close` row | |

Keep at most **four visible choice rows** on a beat (SPEC writing limits). Deeper catalogs drill in (`More topics` → category → intent → subject) rather than growing a single scroll. Reserved future systems (alliances, vote plans, idols, Tribal) add a category or intent row later; they do not unlock a second overlay or a long catch-all list.

**Coexistence rules**
- **Stick and orbit (OD8, approved):** no hard movement lock. The dock stays clear of Z4 so the left stick remains usable; the right-half orbit claim is unchanged. The panel root is `MOUSE_FILTER_STOP` over its own rect only; the HUD root stays `MOUSE_FILTER_IGNORE` (`TonsaiCampHud._ready`). A new touch that starts on the panel is the panel's; a finger already owning look/move keeps ownership when it crosses the panel (existing `CampTouch` contract). Do **not** set `player.locked` or hide the stick for v9 conversations. Today's `_apply_talk_result` lock/hide path is a required v9 change, not a fallback.
- **Arming:** after the panel appears, taps are ignored for 150 ms so a thumb coming off the orbit area cannot select by accident. Choices activate on release inside the button.
- **Other prompts:** `gather_button`, `rest_button` etc. stay hidden while a panel is open, as `TonsaiCampHud.refresh()` does for `dialog.visible`. Gathering and similar actions are not started from under the panel; the player may walk away instead.
- **Z1/Z2/Z3 stay visible.** Hiding the time plaque would hide the cost of talking.
- **Partner distance:** the panel shows a one-line "Stay close" hint (icon + word) in the chip row when the partner is beyond ~80% of the conversation reach. Crossing it ends the exchange as `left` (SPEC §2.2) with a clean, single close (C7): no second `talk.end`, no leftover lock, no duplicate social effect. Needs a distance value from the projection (the interface contract).
- **Scene framing:** the dock covers the lower-right; the partner should stay left of x ≈ 55% and above y ≈ 300 dp. Today the camera only turns the player toward the partner (`player.face_point`); a small framing nudge is a presentation task to be priced in the engineering audit (AUDIT.md).
- **HUD integration:** C1 extends the existing `dialog` / `talk_scroll` ownership in `tonsai/hud.gd` and keeps `show_dialog` / `hide_dialog`, the `practical_buttons` show/hide pattern and `TonsaiCampHud._layout` as the single layout entry. The new dock rect and 88 dp rows replace the 445×300 dp card and 147×50 buttons. No new autoload or second overlay. Edit `tonsai/hud.gd` only in the regions the interface contract assigns (see 2.4).
- **Transcript length:** the panel shows the current NPC line plus one dimmed previous line; scrolling the dialogue column reveals up to **12 recycled `Label` rows**, never per-message node creation.
- **Reload mid-talk:** do not reopen; on restore the exchange closes as `interrupted` (SPEC §6.4) and the panel stays hidden, with no stale lock.
- **Large text (≥ 130%):** dock widens to **≤ 960 dp** (starts to cover part of the stick claim zone; auto-suggest Held, 7.4), height ≤ 460 dp, dialogue column ≈ 520, choice column ≈ 400, rows grow to 100 dp. At 150% long lines scroll. Verify on device; this is the weakest layout.

### 2.3 NPC-approach card (inline, non-modal)

SPEC §5.5: the NPC walks up and speaks its actual opener; the player then chooses one of **three answers: Talk now (`accept`) / Later (`later`) / Brush off (`brush_off`)**. Never auto-accepts, never auto-opens a modal, never interrupts the player's own exchange, action, carry or swim. Same dock as the panel (so accept → panel is in place): **700 × 264 dp** (344 when a `walk` opener is offered; `walk` is deferred, so normally 264).

```
┌ ApproachCard 700×264 ─────────────────────────────────────┐
│ (●) Name                    [Open]                          │ 56  token, name 30 dp
│ "Opener line, up to 2 lines, 26 dp"                         │ 72  ≤ 90 characters [rule]
│ [  Talk now  ] [   Later   ]  │  [ Brush off ]              │ 88  2 × ≥ 240 wide | gap + divider | ≥ 190
│ ▂▂▂▂▂▂▂▂▁▁▁  (thin lapse bar, no digits)                    │ 8
└─────────────────────────────────────────────────────────────┘
  If a walk opener is ever approved: extra full-width 88 row "Walk somewhere quieter" above the main row
```

- **Talk now** accepts; **Later** ("Give me a minute") defers and is free or low cost; **Brush off** is the explicit rejection and costs more (SPEC §3.1, §5.5). Brush off sits behind a gap and a vertical divider with a quieter fill, so it is a deliberate choice and never the nearest-thumb default. It is a full 88-dp target, not hidden behind an overflow.
- Labels may wrap to two lines at 26 dp ("Give me / a minute").
- **Never steals input:** appears without cancelling current stick/orbit fingers; `Talk now` uses the existing `talk.begin` path, which cancels touches (`_apply_talk_result`). The existing "Talk to NAME" button is hidden while the card shows.
- **Arming delay 150 ms** after appearing, as above.
- **Lapse:** a ticking lapse is the only timeout allowed in camp life (SPEC §11.2). It is **80 ticks ≈ 20 real seconds** (SPEC §5.5; this resolves the earlier 10 s vs 20 s difference). Show it as a **thin bar without digits** (no pressure countdown). On lapse the card becomes a one-line "Name moved on" note for 4 s (visible note, counts as Later, free). In the **Held** (accessible) mode there is no lapse: a pending card holds the clock and the bar is static.
- **Busy variant (peek chip):** only for an NPC *already waiting* nearby while the player is mid-action (SPEC §5.3: NPCs do not approach a player who is carrying, harvesting or swimming). The card is an 88-dp chip (token + name); tap expands once the action ends; nothing is accepted mid-action. One invitation at a time (SPEC §5.4), so no queue badge is needed.
- **Off-screen cue:** if the approaching NPC is outside the camera frustum, a small bronze chevron on the screen edge points toward them (one `_draw` triangle + initial). Not drawn when they are in view.
- **World cue (later):** NPC slows and turns before the opener appears; owned by simulation/animation, not this UI.

### 2.4 Implementation constraints (until the interface contract lands)

Engineering writes `docs/phase5e/UI_CONTRACT.md` early in M2. Conversation UI is implemented against that contract and does not invent a parallel data path or command set. Until it exists, this subsection is the UI-side assumption:

- **Edit surface.** Touch `tonsai/hud.gd` only in the regions the contract assigns. The expected surface is the existing `dialog`, `talk_scroll`, `speaker`, `reply`, `topics`, `practical_buttons`, `close_button`, `show_dialog`, `hide_dialog` and `_layout` path, plus new child scenes for C1–C7 hosted under `dialog`. Do not rearrange unrelated developer-HUD controls (Run/Walk, quality, diagnostics) in the same change. Do not add an autoload or a second conversation `CanvasLayer`.
- **Input.** Reuse `CampTouch` for stick and orbit. The conversation controls must not steal an in-flight move or look finger, and must not claim the left stick zone (2.2). v9 must drop the current `player.locked = true` / stick-hide in `_apply_talk_result`.
- **Exits.** `End` is always visible and enabled. Walking out of reach, an NPC leaving, a camp-wide interrupt and a mid-talk reload each close through one path (C7) and leave no duplicate receipt or leftover lock.
- **Theme.** New styleboxes are additive type variations on `IslandTheme` (4.2). Components are built so a later premium-art pass can swap `StyleBoxFlat` for nine-slice textures without changing state machines or layout (OD13).
- **Clock.** The pace chip and time plaque only display and request the active mode. The simulation owns the rate. All three modes (Relaxed / Live / Held) must be selectable from the chip and from Settings; Relaxed is the provisional default (7.4).
- **Timing parameters** (lapse length, beat charge, rates) are centralised in the engine (OD1). The UI reads them and must not hard-code a second set of tick values, except as documented fallbacks for the UI lab. If the invitation lapse stays 80 ticks, Relaxed will stretch it to about 80 real seconds; the contract should state whether lapse is tick-based or real-time so the bar matches the engine.

### 2.5 M2–M3 / Rev 4 implementation notes (built against UI_CONTRACT revisions 2 to 4)

The reusable components live in `tonsai/conversation/` (`ConversationPanel`, `ConversationTranscript`, `ConversationChoiceList`, `ConversationChip`, `ConversationApproachCard`, `ConversationLapseBar`, `ConversationGlyph`, `ConversationStyle`, `ConversationController`). Tests: `tests/conversation_ui_test.gd` (components with fixture views at the three sizes) and `tests/conversation_camp_test.gd` (the real camp on a v9 test season, fixture cast). Differences from the proposals above:

- **Panel height ≈ 504 dp, not 404 (provisional default under OD12, pending iPhone testing).** The four-visible-row cap (2.2, UI_CONTRACT 2.2) needs a 376 dp choice column (4 × 88 + 3 × 8). Three rows would fit 404 but hide `More topics` under a scroll on the opening beat. Studio decision: keep the 4-row cap and this height as the default as long as the dock stays clear of the stick and camera-orbit zones. The tests assert, at 956×440, 844×390 and 812×375: the dock's left edge is right of the 47% claim split and does not intersect the stick claim zone; it is at most 72% of the screen height; at least 25% of the screen height stays free above it for camera orbit; it covers under 62% of the orbit zone and stays below the top-right HUD row; and (real camp) a look finger above the dock still orbits, a look finger that started in the orbit area keeps orbiting when it crosses the panel, and the stick still claims a finger in its zone while the panel is open. **Not verified on a device**: whether 72% of the height still leaves a comfortable camera thumb target on an iPhone, and whether a collapsed strip (speaker tap, "Reply") is enough when the player wants more of the scene.
- **Choice column 300 dp, dialogue column ≈ 360 dp**, so the chip row (context chip + 140 dp pace chip, 88 dp hit) fits inside the 700 dp dock without widening it. The dock is flush with the HUD's already-inset safe rect.
- **Opening list:** the view's follow-ups (at most three) and then `More topics ›`. With no follow-ups, the first three entries in contract order are shown. When four or fewer entries are offered, all are shown flat. The HUD re-reads the view every 0.35 s; the panel rebuilds only when the beat's transcript or choices change, so a drilled-in category, subject picker or pace list is not reset by polling. A new step returns to the opening list.
- **Context chip (one at a time, highest first):** "Stay close" when `camp.conversation_distance()` is ≥ 0.8 of reach (UI_CONTRACT 5; the same cue shows on the pending approach card); "Wrapping up" when `beats_left ≤ 1`; "In view" for `nearby`; then the planned `familiarity` (`new`, `met`, `familiar`) as "New to you", "You've met", "Old friends". No chip shows a number.
- **Approach card (UI_CONTRACT 5):** exactly three answers (studio decision): `accept` "Talk now", `later` "Give me a minute", `brush_off` "Not right now" (behind a gap and divider with a quieter fill). There is no overflow and no fourth answer. The controller shows the card whenever the view carries an `invitation` (name through the public roster, engine label as the line), and answers through `camp.answer_invitation(token, answer)`; `token` is only passed back, never read. The card hides itself once the answer is out, with no note. The header carries one chip: "Stay close" when `camp.conversation_distance()` is ≥ 0.8 (the call is valid while a card is pending), otherwise the `familiarity` word. The lapse bar follows `invitation.progress` (0 offered … 1 lapsing) and the UI never converts ticks to seconds. **Held:** the engine stops lapsing, so the bar stands still at its true position, dimmed (it is not drawn full). A card that closes without the player's answer (`invitation_closed` of `lapsed`, `later` or `brush_off` arriving while the card is waiting) turns into a soft "<name> moved on" note for 4 s, shown once however often the view is re-read; a closure that persists in the view never brings the card back. Accepting produces `conversation_opened` with `invited: true`; the panel records the flag, opens from the view, and shows the NPC's approach opener (`transcript[0]`) as the first line.
- **Clock modes offered:** the contract refuses Held in a shared world and lets a remote session accept only Live, but exposes that only as `session.set_clock_mode(mode)` returning `false`; there is no capability query. At install the controller probes each mode once, restores the session's own mode, and offers only the accepted ones in the pace list. A stored preference that is refused falls back to Relaxed (or the first accepted mode), and a mode refused later is withdrawn from the list. See the gap noted for the contract owner (a `session.clock_modes()` query would remove the probe).
- **Practical request answers (UI_CONTRACT §5.3):** when `conversation_view().request` is present, the choice list leads with three 88 dp rows (priority within the 4-row cap; remaining slot is a follow-up or `More topics ›`). Labels are UI-owned, short and neutral: `agree` is "I'll get water" / "I'll find some" (or "I'll help"); `decline` is "Not this time"; `defer` is "Maybe later". No penalty language. They are one-commit and ignore taps inside the 150 ms arming window. Answers go through `camp.answer_request(exchange, answer)`; a stale result is re-read quietly and the rows unlock. The request rows then disappear, the NPC's reply is already in `transcript`, and the conversation stays open (`step` is not advanced). On `outcome == agreed`, a "Agreed: water" / "Agreed: materials" chip (check glyph, not colour alone) is shown; `deadline_ticks` is never drawn as a number. Decline and defer are free and show no chip. `thank_for_help` and `check_in` follow-ups reuse the ordinary approach card; no extra card UI.
- **HUD:** while the dock is open, `TonsaiCampHud.refresh()` hides, through `_conversation_docked()`, the Run/Walk, Dive and "Talk to …" buttons (which sit under the dock; a visible approach card hides the same three) and the practical actions the simulation refuses during a talk (UI_CONTRACT §3.2): Gather, Place, Rest, Fill my canteen, Water for tribe, Drink canteen, Eat fruit and Eat coconut. OD8 removes the movement lock only; to act, the player taps End or walks away. Condition (a display toggle) stays. A pending card does not hide the practical actions: starting a busy one lets the card lapse, which is the engine's rule.
- **Opening line:** a conversation never opens empty. Row 0 of `transcript` is the partner's line (`_recall` or `_greet`). The panel shows it as soon as the view is read. The `conversation_opened` event also carries `reply` and a `recall` flag; the panel still takes the text from the view, not from the event.

## 3. Components and states

All components are scenes/`Control` subclasses built from theme variations (4.2), created once at HUD build and pooled (6). They render projection results and never decide eligibility, knowledge or outcomes.

State vocabulary: **hidden · appearing · idle/active · focused · pressed · selected(committed) · disabled · timed-out · interrupted · dismissed**. Transitions are 120–200 ms on `modulate`/`position` of a wrapper Control only. **Reduced motion:** instant swap or ≤ 80 ms fade.

### C1 ConversationPanel

| State | Visual | Transition |
|---|---|---|
| hidden | `visible=false`, processing off | initial |
| appearing | slides up 24 dp + fades in, 160 ms; inputs armed after +150 ms | `conversation_opened` → active |
| active | layout above | |
| collapsed | 104-dp strip: token, last line (1 line, ellipsis), `Reply ▴` (88×88); `End`, time plaque stay | speaker plaque tap; auto-expands when a new NPC line arrives |
| drifting | active + "Stay close" chip | partner beyond ~80% reach |
| closing | banner (C7) replaces choices, transcript readable; 2 s | spec statuses `ended / left / interrupted / expired` |
| dismissing | fade 120 ms; existing `partner.resume()` path, **without** leaving `player.locked` set in v9 | → hidden |

### C2 DialogueBlock

| State | Visual |
|---|---|
| waiting | speaker name + three static dots "…"; choices disabled with reason "Listening…". Mostly relevant to a remote session; deterministic local templates resolve in one frame. **No artificial reply delay** (it would cost live-clock time). |
| showing | full text immediately (**typewriter OFF by default**) |
| long | scroll with edge fade and "▾ more"; position kept across collapse |
| history | previous line dimmed above the current line (optional) |

### C3 ChoiceRow / ChoiceList

Wood styles reuse the `IslandTheme` Button tints (normal wood, `hover` `#fff0cb`, `pressed` `#b7a18c`, `disabled` `#81786d`).

| State | Non-colour cue | Notes |
|---|---|---|
| idle | 6 dp bronze left rule + label | |
| focused | 2 px focus border (existing `IslandTheme` focus box) **and** `▸` marker | keyboard/controller/UI-lab only; touch buttons stay `FOCUS_NONE` as today |
| pressed | pressed tint + 2 px inset, instant | action on release inside |
| selected(committed) | check glyph, row dims, other rows lock until the reply arrives (≤ 400 ms locally) | one commit per choice; no double-submit |
| disabled | lock glyph + one-line reason | **[rule]** an option whose mere presence or absence would reveal hidden state is not rendered at all (SPEC §2.3 "no leaks") |
| timed-out | n/a | there are **no timed choices** (SPEC §11 item 3) |
| End | never disabled | |

### C4 Context cues

Chips are **icon + word**, never colour alone, ≤ 2 in the panel (plus the header mode chip). Content only from the player's own legitimate knowledge (`UI_UX.md`; SPEC §7.5, §8: tone shows the band, never numbers).

| Chip | Examples (wording is SPEC.md's) | Icon |
|---|---|---|
| Mode | Open / Aside (Walk only if approved) | open circle / apart / path |
| Relationship read | "Haven't spoken yet", "You worked together" | person / link |
| Context | place, activity, time of day | pin / dot |
| Source (inside memory/claim rows) | "You saw this", "Heard from X, this morning" | eye / ear-wave |
| Pace | "Relaxed" / "Live" / "Held" (7.4) | ¼ / clock / pause bars |

States: `normal`; `unknown` (dashed outline, "Not yet known"); `changed` (one-shot dot after an exchange changes it); `hidden` (no placeholder). **No numbers, bars, arrows or percentages** for opinion, trust, loyalty or confidence (spec IP6). The mode chip shows the player's own chosen mode; it must **not** show who saw them (SPEC §6.3: participants are not told). Whether to add a "someone is close" hint, derived only from what the player can see, is Q9. Dev-only score feedback from the concept board stays behind a debug flag excluded from the export allowlist.

### C5 ApproachCard

| State | Visual / behaviour |
|---|---|
| hidden | nothing |
| appearing | slide from right 32 dp + fade, 180 ms; armed +150 ms |
| waiting | full card, thin lapse bar (static in Held, no lapse) |
| pressed(Talk now) | pressed tint; card fades 100 ms while C1 appears |
| pressed(Later) | pressed tint; card collapses; copy and cool-downs per SPEC §5.4 |
| pressed(Brush off) | pressed tint; same collapse; the NPC's response line may acknowledge it; costs per SPEC §3.1 |
| disabled | not used: the spec never makes the human unreachable |
| timed-out | "Name moved on" note 4 s → dismissed; counts as Later |
| peek | 88-dp chip while busy, only for an NPC already waiting |
| dismissed | removed; no persistent badge (a log is a later journal feature) |

### C6 ClockCue

- **Time plaque (Z2)** keeps the shared silhouette. Phase states `normal · warning · critical` each use **three redundant cues**: colour (`#9fd18b / #f2b84b / #ff7b6b` on `#1f150d`, contrast 10.2 / 10.0 / 7.1), **carved notch count** (0/1/2 rope ticks above the digits), and a short word under the digits from warning up ("LOW", "NOW"). Conversation-pace overlays, never colour alone: `relaxed` = a small "¼" glyph + the word "SLOW"; `held` = two bars glyph + the word "HELD". No pulsing; one 120 ms flash on entering a phase state, suppressed by reduced motion. Thresholds are a rule **[rule]**.
- **Pace chip** (C4) opens a 3-option popover (88 dp rows): **Relaxed** (provisional default), **Live**, **Held**. Labels stay short: "Relaxed", "Live", "Held". A one-line caption under the selected row can spell out the rate ("¼ speed", "normal speed", "time moves when you answer").
- **Beat cost note** (Held only): after each resolved beat the plaque shows "+10 min" for 1.5 s (each beat costs 20 ticks = 10 sim minutes, SPEC §11; the exact charge is a centralised engine parameter).
- **Elapsed counter** ("Talked 0:18", count-up): **off by default**, optional in settings, because the spec forbids pressure UI tied to the exchange (SPEC §11.2 item 3).
- **Phase alert:** if the plaque enters warning/critical, an inline one-line banner appears in the header strip; it does not take focus or move choices.

### C7 Interrupt / decline / exit

| Case (spec status) | Presentation |
|---|---|
| Player ends | `End` → existing `talk.end`; no confirmation; panel dismisses |
| NPC leaves politely (`left`, e.g. "I need water") | the NPC's own line; panel stays readable 2 s; then only `Close` |
| Presence failed (`left`, someone walked off) | neutral banner "Name walked away"; no blame wording |
| Camp-wide event or save/restore (`interrupted`) | banner with icon + reason ("Something is happening in camp" / "Conversation ended"); choices disabled; `Close` 88 dp; no auto-dismiss before 4 s |
| Invitation lapse (`expired`) | "Name moved on" note (C5) |
| Player declines an approach | C5 pressed states |
| NPC declines the player's overture (SPEC §4.2 `decline/defer/busy`) | the NPC's response line in C2; no extra explanation beyond what the player legitimately knows |

### C8 Knowledge review surface (OD10, deferred)

**OD10 is approved: defer** the dedicated "heard / seen" list until the character-interface redesign. Keep in-panel source tags (C4) as the 5E surface. The underlying attributed records stay in the simulation so the later list can be built without a schema rewrite. When it is scheduled, it belongs on the character overlay's **Relationships** tab (`docs/design/UI_UX.md`: relationship information only as legitimately known): read-only 88 dp rows, source icon, attributed line ("Heard from X, this morning: …"), newest first, no confidence or score values, and **no hidden NPC information**.

---

## 4. Fit with hardwood · parchment · bronze, the HUD and `IslandTheme`

### 4.1 What exists (`application/presentation/island_theme.gd`)

`IVORY` white, `GOLD #edc574` (focus accent), `INK #291a10`, `SPACE 6`, `TOUCH 48`, `BODY 21`, `HEADING 30`. `font()` = private `Survivant.ttf` with Noto Sans fallback, else Noto Sans. Public fallback surfaces are `StyleBoxFlat`: wood `#714321`/border `#bd8a4c`; parchment `#e7c790`/`#855c31`, margin 24; `PanelContainer` `#291c12e8`/`#8d673b`, radius 3. With private art staged, wood and parchment become nine-slice `StyleBoxTexture` (wood margins 25/20, parchment 105/70). Variations: `CompactButton`, `PrimaryButton`, `ParchmentHeading`, `SectionHeading`. Buttons/labels: white with 3 px black outline; parchment headings ink, no outline. The HUD sets `theme = IslandTheme.create()` on its root and `install()` sets the default theme.

### 4.2 Proposed additions (names are proposals; additive)

| New item | Based on | Spec |
|---|---|---|
| `TOUCH_MIN := 88` | — | used by every 5E control instead of `TOUCH` |
| `DIALOGUE 28`, `CHOICE 27`, `SPEAKER 32`, `CHIP 24`, `DIGITS 34` (dp) | `BODY/HEADING` | × text scale (7.4) |
| `DialoguePanel` (PanelContainer variation) | `surface()` | fill `#291c12` α .94, border 2 px `#8d673b`, radius 4, margins 20/16, **no shadow** |
| `DialogueInset` (PanelContainer variation) | `parchment()` fallback | fill `#e7c790`, border 1 px `#855c31`, margins 16/12, text `INK`, no outline |
| `ChoiceButton` (Button variation) | `CompactButton` | wood tints as C3, min height 88, left-aligned, 27 dp, outline 2 |
| `Chip` (Panel/Label variation) | `surface()` | fill `#3a2a1c`, border 1 px `#8d673b`, text `#d9c7a5`, icon 24 dp |
| `ApproachCard` (PanelContainer variation) | `DialoguePanel` | fill `#33241a` (separates it from the scene) |
| `SpeakerName` (Label variation) | `SectionHeading` | 32 dp; brand font allowed here only |

Contrast (WCAG relative-luminance, computed): ink on parchment `#e7c790` 10.4:1 (on `#f0d7aa` 12.0); white on panel 12.8–16.6 (worst case: panel over white sky at α .91); white on wood `#714321` 8.3; chip text `#d9c7a5` on `#291c12` 10.0; bronze `#bd8a4c` on panel 5.4; `GOLD` focus ring 10.1. The existing border `#8d673b` on panel is only **3.3:1**: fine as decoration, **never the sole cue** for focus or selection. Disabled grey `#a6a29a` on dimmed wood ≈ 4.3:1, so disabled rows also carry the lock glyph and a reason.

### 4.3 Material language

These components follow the approved premium direction (OD12): weathered hardwood, parchment, restrained antique bronze, natural rope, stone where it already exists in the theme, and compact readable typography. They are built as reusable scenes and theme variations so a later art pass can drop in premium nine-slice textures and carved plaques **without rewriting state machines, layout or gameplay** (OD13). 5E ships procedural and existing placeholders only; that is not the final visual quality target.

- **Hardwood frame:** dark `StyleBoxFlat` + 2 px bronze border; with private art staged the same slot becomes the existing nine-slice wood. One stylebox per type, so the swap is a theme change (the `wood()` / `parchment()` pattern).
- **Parchment** only for the NPC line (the "document" being read); choices stay wood so "what was said" and "what I can do" are visually separate.
- **Bronze** only as thin trim (border, left rule on choices, notches on the time plaque): `#bd8a4c`, no gradients or highlights. `GOLD #edc574` stays a 2 px *focus* accent, not decoration; owner to confirm this reading of "no glossy gold" on device (Q4).
- **Rope lashings:** four small corner wraps drawn in one `_draw` pass (≈ 3 short diagonal `draw_line` per corner, hemp `#b79a6b`); none on chips or choices.
- **Carved pattern:** at most one 1 px bronze line along the panel's top edge; no tribal motif geometry in 5E (the reference-board ornament was judged too heavy, `UI_UX.md`).
- **Forbidden:** teeth/fangs/bones/skulls, leaf ornaments, glossy gold, cartoon bars, baked-in text/numbers, pasting concept boards as UI (`UI_UX.md`).
- **Type:** the speaker name may use the brand font (`IslandTheme.font()`); **dialogue and choices stay Noto Sans in every build** until the owner confirms the private font's legibility at 14–17 pt (Survivant is approved for private review only, `docs/TECHNICAL_DESIGN.md` Phase 4A). Points at 440 / 390 / 375: dialogue 28 dp = 17.1 / 15.2 / 14.6 pt; choice 27 dp = 16.5 / 14.6 / 14.1; chip 24 dp = 14.7 / 13.0 / 12.5 (floor for any essential text).
- **Public vs private:** the public CI build must look correct with procedural fallbacks only (no `private_brand/*`), preserving the private-staging guard.

---

## 5. Assets (public placeholders only) and provenance

**OD13 (approved):** Phase 5E uses existing and procedural placeholder assets only. That is not the final visual quality target. Every component in sections 3–4 renders from `StyleBoxFlat`, `_draw`, and fonts already in the repo, and is structured so premium artwork can be swapped in later (4.3). **Ship no new binary in 5E.** Optional textures below are listed so a later art pass starts from verified public sources. Nothing is downloaded or imported by this document.

| Need | Default (no import) | Optional public source | License (verified Dec 1, 2026) | Status |
|---|---|---|---|---|
| Hardwood frame | `StyleBoxFlat` + optional procedural grain (`NoiseTexture2D`/FastNoiseLite at runtime) | Poly Haven *Dark Wood* https://polyhaven.com/a/dark_wood ; ambientCG *Wood 051* (dark, procedural PBR) https://ambientcg.com/a/Wood051 | Poly Haven: all assets CC0 (https://polyhaven.com/license). ambientCG: all assets CC0 1.0 (https://docs.ambientcg.com/license/). Both asset ids confirmed to exist via each site's public API | candidate only; if used, downsized ≤ 512 px, one tileable texture |
| Parchment | flat `#e7c790` + faint noise | ambientCG *Paper 002* as a grain source https://ambientcg.com/a/Paper002 (not true parchment) | ambientCG CC0 | procedural recommended |
| Rope lashing | `_draw` lines | — | n/a | no asset |
| Icons (person, pin, ears, eye, lock, check, clock, pause) | `_draw` glyphs ≤ 24 dp, single colour, no skull/bone shapes | Kenney *Game Icons* https://kenney.nl/assets/game-icons | listing states CC0; the archive's own `License.txt` must be read at download (same practice as `marooning/assets/supplies/PROVENANCE.md`) | fallback only; generic gamepad/prompt icons may not cover the cue set |
| Fonts | Noto Sans, Noto Serif Display (`application/presentation/fonts/`) | — | SIL OFL 1.1 per `fonts/LICENSE.txt` (`Files: *`). Noto Serif Display is tracked, but no script or doc in the repository references it; confirm before relying on it | in repo; Serif Display for the speaker name only (display cut, poor at small body sizes) |
| UI sound (optional) | none | Kenney *Interface Sounds* | CC0 per listing; **not verified** (kenney.nl blocked the sound-pack page from the audit box) | defer; sound is never the only cue |

Rejected: Kenney UI/"Adventure" panel packs and game-icons.net (cartoon style, skull/fang risk, game-icons.net attribution; licence not re-checked here, so unverified); any AI-generated, marketplace or paid art; owner reference boards (`docs/design/ui-references/` stays off-repo and reference-only); any real-contestant likeness, show logo or private catalog item (`AGENTS.md`). Portraits in 5E UI are neutral monogram tokens; a 3D-rendered portrait is a separate approved workflow.

**Provenance record** (repo pattern; one `PROVENANCE.md` beside any future asset): Author · source URL and direct file URL · license and the URL where it is stated · acquisition date · SHA-256 of the original archive/file · modifications (crop, resize, bake) · final dimensions/format · where used · original unchanged yes/no · private-asset statement ("none") · **visual and device acceptance: pending**. No row above has a hash because nothing is acquired; do not invent one.

---

## 6. Performance budget (proposed; none measured on a phone)

Targets are for conversation/approach UI *on top of* an already expensive 3D camp: GL Compatibility, single-thread Web, 60 FPS goal.

| Area | Budget | Why |
|---|---|---|
| Draw calls added | ≤ 25 | each `StyleBoxFlat` fill/border and each `Label` is a canvas item; same-texture nine-slices batch |
| Canvas items | ≤ 60 live, ≤ 120 created (pooled) | small tree, cheap layout passes |
| Overdraw | ≤ 3 layers at any pixel (frame, parchment/wood row, text); panel ≤ 45% of screen width × 56% height; **no full-screen scrim, no blur or screen-texture shader** | `hint_screen_texture` forces a backbuffer copy in Compatibility |
| Shadows | none on panels; only the existing 3 px focus-ring shadow on the focused row | a shadow is an extra draw plus overdraw |
| Texture memory | default 0 (procedural). If textures are added: ≤ 2 MiB total, ≤ 512×512 each, no mipmaps. One 512×512 RGBA ≈ 1 MiB (×1.33 with mipmaps) | `for_mobile=false`, so no VRAM compression |
| Fonts | ≤ 2 font files; ≤ 6 distinct (size × outline) pairs across the HUD; use the cached size set 24/27/28/32/34 × text scale (≤ 4 scales alive). The dev HUD uses 15/16/17/23/26 with differing outlines | each (font, size, outline) is its own glyph raster |
| Glyph prewarm | draw an off-screen label with the needed character set during HUD build | first-use rasterization blocks the single thread for a frame |
| Tweens | ≤ 3 concurrent; `modulate`/`position` of wrapper Controls only; 120–200 ms; killed on state change; none in reduced motion | avoids container re-layout every frame |
| Shaders | none in 5E UI | Compatibility shader-compile stalls on Safari |
| Per-frame work | plaque text updated at 1 Hz; `set_process(false)` on hidden components; theme lookups cached at build. UI is **event-driven**: it redraws on the `resolved` signal and on the HUD's existing 0.35 s `refresh()`; it never calls `session.view()` itself (each `project()` deep-copies the journal and memories, per AUDIT.md §6.4) and never adds the transcript to `project()` | |
| Text | `Label` with autowrap, text set once per line, only when changed; `RichTextLabel` only if emphasis is needed, fixed size, no `fit_content` | autowrap re-shapes on size change |
| Allocation | build panel, 6 pooled rows, 2 chips and one approach card once; show/hide only; no runtime `load()` of textures/fonts in the talk path | avoids GC/sync-decode hitches |
| Frame cost | UI CPU ≤ 1 ms/frame average, ≤ 3 ms worst frame on iPhone | validate with `diagnostics/mobile_benchmark.gd` on the owner's phone |

---

## 7. Accessibility of a running clock during conversation

**OD1 is approved:** offer all three modes, with **Relaxed (¼ speed) as the provisional default**, then Live, then Held (accessible, action-based). Socialising should keep a meaningful opportunity cost without disproportionately penalising reading speed. Timing parameters are centralised and adjustable after playtesting. Historical rulesets keep today's full pause. This section describes how the UI presents those modes and the remaining accessibility risks.

### 7.1 Cost of reading

Conversion: 1 real second = 2 game minutes (F6). Reading rates: Brysbaert (2019), *J. Memory and Language* 109:104047 (190 studies, 18,573 adults): average silent English reading **238 wpm** non-fiction, typical range 175–300, lower for older adults, children and second-language readers. For on-phone reading with a decision attached this analysis plans for **150 wpm** (a planning assumption, not measured) and show 100 wpm as a slow case. "Ceiling" = 25-word line + 3 choices × 10 words; "target" = 18-word line + 3 choices × 8 words.

| One beat | 238 wpm | 150 wpm | 100 wpm | Sim time at 150 wpm, full rate | Same, if the clock runs at ¼ rate |
|---|---|---|---|---|---|
| NPC line only (25 words) | 6 s | 10 s | 15 s | 20 min | 5 min |
| Ceiling beat (55 words) | 14 s | 22 s | 33 s | 44 min | 11 min |
| Target beat (42 words) | 11 s | 17 s | 25 s | 34 min | 8 min |
| **6 target beats** (the spec's cap) | **64 s** | **101 s** | **151 s** | **3.4 h (≈ 14% of a 12-min day)** | **50 min** |

With the stricter writing limits adopted in SPEC §2.3 (18-word NPC line, 8-word choices) the ceiling beat equals the 42-word target beat; the 25-word and 55-word rows are kept as a sensitivity case.

An earlier design estimate put a full 6-beat chat at "20–40 real seconds (≈ 40–80 sim minutes)". Reading alone takes ≈ 11 s per beat for an average reader, so the realistic figure is **≈ 60–100 s**. At Live that is 2–3.4 sim hours (up to about 14 % of a game day); at Relaxed, about 30–50 sim minutes; at Held, a fixed 60 sim minutes (6 × 10). Relaxed as the default keeps a visible cost without the full-rate reading penalty. The beat cap, line limits and Held remain available if that cost still feels high.

### 7.2 Standards used

WCAG 2.2 SC 2.2.1 *Timing Adjustable* (checked at w3.org/WAI/WCAG22/Understanding/timing-adjustable.html): turn off, adjust (≥10×) or extend a time limit; real-time and essential exceptions exist. A survival clock arguably qualifies for the essential exception, but a single-player conversation is not a real-time event with other humans, so 2.2.1 is treated as the target for an *option*, not a legal requirement on the game. Also: Apple HIG 44×44 pt targets; WCAG 2.3.1 (≤ 3 flashes/s; the design has none). Not claimed: any iOS accessibility certification.

### 7.3 Modes (unified names)

| Mode (UI label) | Behaviour | For | Against |
|---|---|---|---|
| **Relaxed** ("Relaxed", provisional default) | accumulator scaled to ¼ while the panel or a pending invitation is open | softer, bounded cost; clock visibly runs; four-fold less reading penalty than Live (table in 7.1) | still somewhat reading-speed dependent; the world animates at 1× while game time crawls (rate lives only in `LocalGameSession`, AUDIT §8.3) |
| **Live** ("Live") | the world keeps running at full rate during an exchange | authentic cost, others can see you, matches multiplayer | reading penalty at ×120, hardest on slow readers and low vision |
| **Held** ("Held") | world held between beats; each resolved beat costs a fixed 20 ticks (10 sim min) | predictable cost independent of reading speed; per-beat sighting checks kept | world freezes between beats; single-player only |
| **Full pause** (v1–v8 only) | clock and NPCs frozen (today, `camp.gd:309`) | fully readable | free talk, farmable, breaks shared presence; not offered in v9 |

### 7.4 Provisional defaults and settings (OD1, OD12)

These are approved provisional defaults, subject to playtesting and the outstanding iPhone pass.

1. **Default: Relaxed.** The pace chip and Settings entry offer all three modes, labelled "Relaxed", "Live" and "Held". Relaxed keeps a visible opportunity cost (about 30–50 sim minutes for a realistic 6-beat chat at 150 wpm) without the full-rate reading penalty. Held remains the accessible action-based mode and removes reading speed from the equation while still charging each beat 10 sim minutes. Live is available for players who want the full camp tempo. Offer a one-time, skippable explanation the first time a conversation opens ("Time still passes while you talk, at a quarter of normal speed. You can switch to Live or Held in Settings."). Auto-suggest Held once when text scale ≥ 130 %.
2. **No timed choices, no exchange countdown, no auto-answer**; a conversation ends only by `End`, an NPC leaving, a presence break, or a world event (SPEC §11).
3. **Invitation lapse** (the only timeout): **80 ticks**, and no lapse in Held (the bar is static). At Live, 80 ticks is 20 real seconds. At Relaxed, if lapse is tick-based, the same window is about 80 real seconds; the interface contract must say whether the engine keeps a tick window or a real-time window so the bar matches. An opener of up to ~14 words read at 150 wpm takes ≈ 6 s, plus a decision with a thumb possibly on the orbit area, so a 10-second live window was too short.
4. **Writing limits [rule]** (SPEC §2.3): NPC line ≤ 18 words / 120 characters; choice ≤ 8 words / 40 characters; opener ≤ 14 words / 90 characters; ≤ 4 choices per list; no information that appears only briefly.
5. **Text size:** 100 / 115 / 130 / 150 % (dp sizes × scale, rounded onto the cached size set). ≥ 130 % switches to the large-text layout (2.2).
6. **Visible cost without pressure:** the time plaque stays, with the Relaxed or Held cue (C6); Held shows "+10 min" per beat; the elapsed counter is optional and off by default.
7. **Non-colour cues** for every state: plaque notches + word + glyph; chips icon + word; choices lock/check/marker glyphs.
8. **Reduced motion:** no slides/fades; instant swaps; no flashing.
9. **Typewriter reveal:** off by default (it burns running-clock time); if on, a tap shows the full text.
10. **High contrast variant:** parchment `#f6e6c4` / wood `#1a110a` with 3 px borders, same layout.
11. **Haptics and audio:** do not depend on either (the Vibration API is not available on iOS Safari to the best of current knowledge, unverified; sound can be muted).
12. **Screen readers (stretch):** the Godot Web canvas exposes no DOM accessibility tree, so VoiceOver cannot read the overlay. An optional hidden `aria-live` text region updated through `JavaScriptBridge` (new NPC line, pace change, phase alerts) is a low-cost mitigation; it needs an iPhone spike and is **not** claimed as supported. Deferred unless requested (OD12).

### 7.5 Trade-offs (now decided, retained for later retuning)

- Relaxed as the default is the compromise the owner chose: talk still costs time, but a realistic chat is about 30–50 sim minutes rather than 2–3.4 hours.
- Live remains available and is the harshest on slow readers. It is the closest match to multiplayer tempo.
- Held is the accessible option: every beat still costs 10 sim minutes, but reading speed does not change the bill. It freezes the world between beats and is single-player only.
- A full pause (today's v8 behaviour) is not offered in v9, because it makes talk free.
- Parameters (the ¼ rate, the 20-tick Held charge, the lapse window) are centralised so they can move after playtesting (OD1).

---

## 8. Previewing the UI without a display

Checked on a development box (Godot 4.7.2; no repo files touched):

| Tool | State on the development box |
|---|---|
| `xvfb-run` / `Xvfb` | installed and working |
| Godot `--headless` | runs scene scripts and layout, but the dummy renderer has **no frame buffer**: `root.get_texture()` is null (verified), so no screenshots |
| Godot under Xvfb, `--rendering-driver opengl3` | **works**: Mesa llvmpipe (LLVM 19.1.7), OpenGL 4.5 compatibility context. A 956×440 window gave a 1564×720 visible rect and a saved 956×440 PNG of a `StyleBoxFlat` panel with a label (throwaway probe project kept outside the repository) |
| Google Chrome | 156 at `/usr/bin/google-chrome`. `/usr/bin/chromium` (hard-coded in `tools/marooning/review_web.py`) is **not** installed; `tools/tonsai/review_web.py` accepts `--chromium /usr/bin/google-chrome` |
| Python Playwright | **not installed**; CI installs `playwright==1.62.0` and `chromium --only-shell` (`.github/workflows/tonsai.yml`). Node 24 is present |
| Imaging | ImageMagick not installed; Pillow 13 is (enough for contact sheets) |
| GPU / Docker | none |

Layered approach, cheapest first:

| Tier | What | Proves | Does not prove |
|---|---|---|---|
| T0 headless Godot scene scripts (pattern: `tests/tribal_ui_test.gd` sets `root.size = 956×440`) | A UI-lab scene instantiates each component at all three sizes × insets × text scales and asserts: every interactive rect × dp/pt ≥ 44 pt; all rects inside the safe rect and outside Z1–Z3 and the stick claim zone; no label overflow (`get_line_count × line_height ≤ box`); contrast ≥ 4.5 text / 3.0 UI; node count and distinct (font size, outline) pairs within budget; state-machine transitions; a hidden state renders nothing from private data | layout, hit areas, text fit, state logic | pixels, GPU cost, touch feel |
| T1 Xvfb + llvmpipe screenshots | same lab scene; one PNG per component state × size × text scale, then a Pillow contact sheet | StyleBoxes, fonts, outlines, overlap by eye | iPhone look, speed, Safari |
| T2 Web export + Playwright/Chromium (SwiftShader) | export a small **UI Lab** scene (not the ~20-minute integrated build), serve statically, drive `?ui=<component>&state=<state>&size=956x440&insets=60,20&scale=1.3&motion=reduced` with the repo harness style (`has_touch=True`, SwiftShader flags, `touchscreen.tap`, CDP two-finger input). Capture 956×440, 844×390, 812×375 at DPR 1 | Web template behaviour, scroll-then-tap, multitouch cancel over stick/orbit, pause/resume, console errors | real safe areas (`env()` cannot be faked; the lab applies simulated insets itself, as 4D.3.1 validated), speed, thermals |
| T3 owner iPhone | real Safari landscape, both directions, both steering modes | everything | **OUTSTANDING** |

Notes: software-GL timings are not iPhone numbers (`docs/phase4d3_1/VALIDATION.md`: "software browser capture at DPR .25 is not an iPhone quality/performance benchmark"). A UI Lab matches the `UI_UX.md` request for isolated previews, safe-area variants and state comparisons, and would host the pace and text-scale toggles. Record commands, exact commit and outcomes (`AGENTS.md`), labelled as headless/desktop evidence. No CI workflow change is proposed in this docs task.

---

## 9. Open items and risks

Owner decisions in [OWNER_DECISIONS.md](OWNER_DECISIONS.md) that affect this document are recorded as approved below. Remaining items are either provisional (subject to the outstanding iPhone pass) or implementation follow-ups.

| # | Item | Status / needs |
|---|---|---|
| Q1 | **Clock policy** | **OD1 approved:** Relaxed (¼) is the provisional default; Live and Held are the other modes. Earlier Live-default and full-rate-plus-pause-while-reading recommendations are withdrawn (7.4). |
| Q2 | Is the canvas edge-to-edge on the owner's phone (F7, missing `viewport-fit=cover`)? First device pass must log `innerWidth/innerHeight`, `env()` insets, the DisplayServer safe area and `CampTouch.safe` in both landscape directions. | **OD12**; owner device |
| Q3 | Player movement during talk | **OD8 approved: no hard lock.** Stick and orbit stay usable; leaving reach ends the exchange cleanly as `left` (2.2, C7). |
| Q4 | Does `IslandTheme.GOLD` as a thin focus ring satisfy "no glossy gold", and is bronze `#bd8a4c` right on device? | **OD12**; owner |
| Q5 | Is Survivant legible at 14–17 pt for the speaker name; keep dialogue/choices in Noto Sans? | **OD12**; owner |
| Q6 | Invitation lapse | **Resolved: 20 s (80 ticks)**; none in Held (SPEC §5.5) |
| Q7 | Disabled-choice policy vs privacy | **Resolved**: disabled-with-reason only when the reason is the player's own or public state; otherwise hidden (SPEC §2.3) |
| Q8 | Relationship-chip vocabulary and source taxonomy | **Resolved**: SPEC §7.5 (5E: "You saw this", "You were there", "X told you", "You saw A and B talking") |
| Q9 | Optional "someone is close" hint derived only from what the player can see. | Open; recommendation: do not add in 5E |
| Q10 | Camera framing during talk (partner left of 55% / above the dock); partner-distance value for the "Stay close" hint. | Engineering, M2 |
| Q11 | Scroll-then-tap in the choice list, tap-while-orbiting and finger-ownership over the dock are untested on device. | QA; owner device (OUTSTANDING) |
| Q12 | Screen reader mirror (`aria-live`) wanted? | **OD12** (owner) |
| Q13 | Where do text scale, high contrast and reduced motion live (no in-game settings screen exists today)? | **OD12**; scheduling |
| Q14 | Knowledge-review surface (C8) in 5E scope? | **OD10 approved: deferred** until the character-interface redesign; in-panel source tags suffice; keep the data; never expose hidden NPC information. |
| R1 | Current sizes (`TOUCH 48`, 147×50 dp buttons, 15–17 dp dev-HUD text) fall below 44 pt / legible size; the premium HUD is not scheduled. | Scheduling |
| R2 | Large-text layout (≥ 130%) is the weakest and may need a rethink after the first device pass. | Owner device |
| R3 | Budgets are unmeasured proposals. | Device benchmark |
| R4 | Provenance rows are candidates, not acquisitions; no hashes; Kenney sound and game-icons.net licence detail unverified; **nothing is acquired**. | At acquisition; **OD13** |
| R5 | All preview evidence is software-rendered; font hinting, outline, antialiasing and gamma differ from iPhone. | Owner device |

**Owner iPhone acceptance is OUTSTANDING for 5A–5D and for 5E. No acceptance is assumed or claimed by this document.**
