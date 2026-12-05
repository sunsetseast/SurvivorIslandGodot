# M1 validation

Engine baseline: `cedc8f96e25514c905f2e447b2ddd4712733cfd9`.
Starting checkpoint: `76af23e95db9fd7430397513a4a08ffc824751b5`.
Godot: `4.7.2.stable.official.ed1daf0bf`, Compatibility renderer.

Released M1 runtime candidate: `99013c1ee59b0cffa7a8e8ca8665729dd487f8ac`.
Owner-private publication is complete on the isolated Laboratory path. This
validation/QA follow-up does not change the published game, engine or baseline.

Final candidate CI (all successful, exact runtime SHA above):

| Workflow | Run |
|---|---|
| Tonsai Camp | [47242396173](https://github.com/sunsetseast/SurvivorIslandGodot/actions/runs/47242396173) |
| Web Preview | [47242396272](https://github.com/sunsetseast/SurvivorIslandGodot/actions/runs/47242396272) |
| Character Lab | [47242396368](https://github.com/sunsetseast/SurvivorIslandGodot/actions/runs/47242396368) |

Final exported Web verification on 2026-12-04 (Chromium with real browser touch
input, not physical Safari acceptance):

- Browser reports exact build SHA `99013c1…`; all sixteen scenarios selected by
  touch, including swiping to offscreen rows. Real replies and third-person
  subject choices work. Synthetic player 18 and a different partner are verified
  through the downloaded real-engine report.
- Full L3 replay/download hash is
  `1699786d8378b4933a6dcb905e0d0eb539c660edaee5d9fddd37f92e8f63f44b`.
  The embedded baseline comparison is identical. Analysis touch scrolling,
  transcript download and reset work.
- Agree, decline and defer all reach the existing request branch. Long dialogue,
  transcript touch scrolling and retention of a settled review position pass at
  956×440 and 812×375; a 956×360 browser-chrome resize also fits. Replay can be
  paused/reset without advancing the paused clock.
- Laboratory entry creates no save/cloud bridge, makes no external requests and
  leaves seeded normal/v9 browser-storage sentinels unchanged. Omitting the URL
  flag reaches the ordinary MAIN entry with no Laboratory object. Pack validation
  separately confirms the normal v9 build flag is false and the private catalog
  is absent. Zero browser errors were recorded.
- Sole-owner access was reconfirmed. All 28 hosted files match the staged bytes;
  all fifteen original game/archive files retain their recorded SHA-256 values.
  Forty anonymous GET/Range probes are denied (36 HTTP 401, four HTTP 403)
  after authorized cache population,
  covering page, pack parts and the private continuity archive.

The Web driver now tolerates half a CSS pixel of telemetry rounding when checking
that a full response row is visible. The original strict comparison rejected a
visible row at 182.9999847 versus a computed boundary at 182.9999910. This corrects
a test-driver precision error; no game control, assertion about engine behavior,
scenario or deadline was weakened.

No reproducible blocking issue remains in the verified M1 flow. Long scripted
replays and complete reports still cost simulation time and memory. Semantic
quality judgments and physical iPhone Safari acceptance remain unverified.

Completed local checks:

- `conversation_lab_test.gd`: 186 checks, 0 failures (including saved baseline hashes); all sixteen scenarios
  replayed twice with identical complete report hashes. Actual accepted beats,
  bounded full capture, synthetic selection, state/RNG observer parity, rejection
  handling, fixture catalog isolation and nonvacuous detector status checked.
- `conversation_lab_layout_test.gd`: 25 checks, 0 failures. Geometry at 956×440,
  812×375, 667×320, optional Analysis, long transcript scroll preservation and
  synchronous/frame-yield report parity, including the active-player proxy. This is not physical device evidence.
- Real SaveCodec reload succeeds at all L7 pressure checkpoints and L15 invitation,
  live and next-day checkpoints. Persisted snapshots/social state match; live
  dialogue intentionally releases. No normal slot or v9 slot is written.

Baseline findings (expected limitations are observations, not test passes):

- L3 initially offers five of seven independently expected known tribemates.
  Further status/encounter probes expose selector limitations without implementing
  the proposed subject resolver.
- L5 records 61 partner-wrapped closes and 29 explicit player closes across
  ninety samples. The recorded engine event step is seven on those cap closes;
  this is the actual emitted step, not a fabricated natural-ending score.
- L6 exact normalized repeats occur on 353/792 NPC lines (44.57%) within each
  recipient's previous twenty lines. Mean reused trigram share is 46.83% across
  747 eligible lines. Structural repetition still requires human annotation.
- L7 accepts a real secrecy promise. Its original expectation survives four new
  same-owner class-5 records and is gone after eight; history reaches its 24-row
  bound. This is confirmed retention loss, not a global-volume approximation.
- L8: two unknown separations cost zero; observed player movement during a pending
  request costs the existing `[-2,0,0,0]` once. Prior walk-away corrections remain.
- L1 records one forced opener and one genuinely scheduled player approach;
  the latter uses the declared active-human proxy (independent seed 9042).
  L16 records 28 actual NPC-to-NPC beats from thirteen normal scheduled exchanges.
  All eight NPC owner projections/provenance are captured. No NPC scores or
  production decisions were changed to obtain these observations.
- No Day-1 strategic intents, semantic contradiction/deception/correction detector,
  direct player social assertion, or autonomous in-exchange NPC development is
  credited. Meaningful-question response gaps remain future-engine defects.

The required synthetic Lab build completed with
`SURVIVOR_CONVERSATION_LAB=1 bash ci/build-tonsai.sh` at `ff5637d`.
All three workflows passed there: Tonsai Camp 47196953451, Web Preview
47196953378, Character Lab 47196953368. The actual exported PCK contains all
sixteen scenarios and the saved baseline; every packed scenario reproduced its
baseline hash. The pack has no private contestant catalog.

Initial isolated owner-private Web publication preserved all fifteen existing
root game/archive files byte-for-byte. Owner retrieval matched all 28 hosted
files; forty anonymous GET/Range probes were denied, including pages, pack parts
and the continuity archive. Exported touch QA then found native popup selection
needed mouse emulation, which normal gameplay disables for two-thumb input.
The Lab enables/restores it only during its own lifetime, adds transcript touch
scrolling, resets subject-menu scroll, and locks manual actions during replay.
Baseline comparison now normalizes persisted JSON integer/float representations.
At `ce35d56`, exported UI input reached all sixteen scenarios, subject choices
produced real replies, L3 downloaded the exact baseline replay hash, and all three
practical request answers worked. Targeted long-text checks verified touch scroll,
settled scroll retention, 956×440/812×375 geometry, browser-chrome height resize
and replay pause/reset. Pending request answers now precede optional topics.
The reusable Web driver waits for native scrolling to settle and accounts for
the actual visible scroll bounds. The full required Lab build passed at `68e6a6b` (all gameplay regressions and Web
export). Subsequent touch QA demonstrated that native PopupMenu finger swipes
select a row rather than scroll. Lab-only selectors now use ordinary bounded
scroll lists with 48-pixel rows and resize with the safe content area. Explicit
touch drag handling covers selectors, responses, transcript and Analysis; swipe
release guards prevent accidental selection or conversation commands. The
conversation engine and definitions are unchanged. Consolidated exported checks
and exact candidate CI are recorded with the release evidence in PR #29.
Owner physical iPhone Safari acceptance remains outstanding.

An initial broad build hit the existing three-tribe physical arrival deadline
while multiple test processes were running. The unchanged physical test passed
in isolation at 198.68 simulated seconds for three tribes. No assertion, timeout
or gameplay was altered; retain this intermittent physical-test evidence. The
existing initiative-report suite also passed (26 checks), measuring 3.67 human
approaches/full camp day with its standard active-human proxy.

CI 47196238262 failed before tests while importing NotoSans: Godot 4.7.2
reported a worker-thread `propagate_notification` violation and signal 11. The
simulation stage now uses the same serial-import setting already established in
the Tonsai stage. No font or runtime behavior was replaced.

M4 targeted and release evidence is tracked separately in
[M4_VALIDATION.md](M4_VALIDATION.md), preserving this M1 baseline record.
