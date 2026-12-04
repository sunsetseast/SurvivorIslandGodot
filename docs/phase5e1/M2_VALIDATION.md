# M2 adaptive conversation Play Mode

Starting engine checkpoint: `82fb50b3a963f35c12d1721520c11b3aac00496b`.
Targets `phase5e1-lab`; no merges. The owner-corrected scope supersedes the
original contract's hard relationship gates and evidence-only subject list.
M1 definitions and `baseline_cedc8f9.json` remain immutable.

The isolated Play Mode reuses the real SeasonSimulation, synthetic fixtures,
NPC scheduler, owned evidence, relationship effects and practical agreements.
Its scoped ruleset-10 ledger, expectations and transient live exchange are kept
separately from the unchanged v8/v9 engine snapshot. No cloud/save bridge loads.

## Reproduction

Godot 4.7.2 Compatibility. `bash ci/test-simulation.sh` includes the targeted
M2 tests and the existing M1/core suites. `slice_demo_print.gd -- --out FILE`
prints all seven explicit A–D input scripts and captures their engine state,
transcripts, real elapsed ticks, gaps and deterministic hashes. These scripts
are test policies; Play Mode never makes player decisions.

Build with `SURVIVOR_CONVERSATION_SLICE=1 bash ci/build-tonsai.sh`, then use
`tools/tonsai/package_preview.py` with the exact source SHA. The URL must include
`?m2play=1`. Omitting either gate leaves the ordinary entry intact. Private
staging is unnecessary and forbidden for public CI. Owner-private hosting paths
and credentials are retained outside this public repository.

M2 storage key: `survivor-conversation-m2-slot-1`. Keep scene / Continue use a
checksummed envelope, real SaveCodec validation and exact live continuation.
Normal and v9 slots are never read or written. A 16 MiB supported-slice guard and
browser quota errors report failure without discarding memories or old saves.
This is not a full-season memory or persistence architecture.

## Targeted acceptance coverage

| Tests | Evidence |
|---|---|
| T1–T3, T17 | First-encounter prominence, identity versus prior conversation, all seven eligible other tribemates, exclusion/owned factual evidence, Day 1 strategy without relationship unlock |
| T4–T8 | Pure deterministic selection, respond-first uncertainty/refusal/counter-question, stable nonempty categories, exact subject/evidence binding, Back snapshot parity, bound subject reuse |
| T9 | 90 fixed-policy conversations; utility-based voluntary endings, varied lengths, no cap wraps, no missing question branches, correct NPC end attribution |
| T10, T13 | Significant same-owner retention under 40 competitors; exact mid-conversation continuation, corruption rejection and durable idempotent command receipts |
| T11–T12 | Authored slot validation, literal selected player statement, deterministic variants, full repeated-pair transcripts; descriptive comparison, no metric tuning gate |
| T14–T15 | Forced approach fixtures separated from real scheduler invitation, real agree/decline/defer outcomes, substantive three-personality Day 1 contrast |
| T16 | Actual audience, no aside-flag override, owned evidence only, no foreign ledger/provenance in ordinary selection |
| T18 | Existing M1 186 checks / 25 UI checks and baseline replay hashes; normal engine hooks default off |

Physical iPhone Safari acceptance remains unverified. Export, CI, hosted byte
integrity and touch evidence are recorded after those checks complete.

Targeted engine checks: 78 passed; flow checks: 880 passed; landscape checks:
11 passed. M1/core regression script completed successfully (including unchanged
186 scenario / 25 UI baseline checks, 184 initiative and 26 initiative-report
checks). The export review found and corrected a missing subject-switch
affordance and invitation decline/defer using the wrong core command names.
Scene/person selection is locked while elapsed-time scheduling runs.

## Remaining scope limits

The supported slice is authored and finite, with explicit response branches;
it is not open-ended AI dialogue. Personality divergence is measured from
actual responses, not assumed from stylistic labels. Semantic quality and
premium appearance require owner review. No general contradiction detector,
alliance/voting system, full-season indexing/migration or M3 archive exists.
The synthetic venue advances actual abstract camp work between interactions;
it is not a 3D navigation acceptance test. NPC availability and privacy remain
real constraints; a quiet conversation may be declined or delayed.

## Release findings

- All 90 seeded policy conversations close naturally, with zero engine gaps or
  cap wraps. T14 now requires actual call-site provenance from the NPC agenda,
  rather than counting an ordinary acknowledgement as independent initiative.
  Of 808 NPC lines: 180 are own-agenda moves, 538 ordinary replies and 90 forced
  fixture openings. 189 are meaningful authored-question-family lines; the
  maximum run is three NPC turns ending in a question. Rhetorical families are
  excluded. These are descriptive labels, not a semantic intelligence score.
- A separate real scheduling test receives and accepts a natural invitation at
  tick 736; it does not use the forced B opening. NPC-to-NPC activity is outside
  this player-conversation sample and retains the existing initiative coverage.
- Repeated-pair exact repeats: M2 74/142 (52.11%); matching M1 player-facing
  subset 122/178 (68.54%). M1's original all-NPC result is 353/792 (44.57%) and
  includes NPC-to-NPC activity, so it must not be compared directly to M2's
  player-only result. Content/policies differ: the delta is descriptive, not
  evidence of general semantic quality. Readiness is a declared benchmark
  fixture; ten 2400-tick windows cover actual calendar days 1–8.
- Significant personal disclosures receive real callbacks after elapsed time;
  Demo C reaches Day 2 at tick 2880 and permits a meaningful answer. A recorded
  introduction is recognized on return after autonomous work completes. Forty
  same-owner competing significant records do not evict the seeded commitment.
- The three Day 1 personalities differ in their substantive strategy response.
  An unsolicited agenda no longer refuses a personal question nobody asked;
  reserved NPCs still refuse an explicitly requested disclosure when warranted.
- The main dialogue card displays the complete NPC turn, including an answer
  followed by a question. Long text scrolls; History has an explicit Back state.
  Navigation, subject/evidence binding, actual invitation command names, consent
  and the actual invited partner are covered by targeted regressions.

[Representative transcripts](M2_TRANSCRIPTS.md) record actual synthetic names,
player inputs, NPC lines and elapsed ticks. `tools/conversation_m2/compare.py`
retains the original M1 baseline and generates future descriptive comparisons.
The exported touch driver records the exact build SHA, A–D outcomes, both target
sizes, chrome resize, full-turn scrolling, history position, live reload,
normal-entry gate, storage sentinels and browser errors. Final hosted integrity,
sole-owner access/anonymous denials and CI run IDs are retained in the release
verification and PR #30 evidence; private hosting locations stay out of GitHub.

No owner physical iPhone acceptance is inferred from these checks.
