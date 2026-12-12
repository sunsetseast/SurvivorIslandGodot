# Phase 5G P0/G1 implementation baseline

*Status: verified (SHAs, diffs, code reads, one headless test run); proposed (branch plan, integration strategy). Written before any code. Docs only; nothing here changes behavior.*

Authorization (D-OWN11): only P0a, P0b and G1 may be implemented. G2 and later need separate approval. No merge, deploy or preview change. The shared-system branches below are read-only for this work.

## 1. Baseline and branch

*Status: verified.*
| Item | Value |
|---|---|
| Implementation baseline | `phase5e1-m5` @ `d37febe3d09b7c78c3e5b9683d867a467242474e` (PR #33 head, unchanged since the audit) |
| Implementation branch | `phase5g-g1`, created from that SHA (no upstream, no changes to `phase5e1-m5`) |
| Draft PR base | `phase5e1-m5` (stacked, like PR #35); the diff shows only 5G work |
| Why not `main` | `main` (`8568992c1d1d90ea0c67ddda02530bfac0bb38ef`) has none of M3, M4 or M5; the conversation, memory, objective and island-save systems that 5G extends exist only in the stack |
| Why not PR #35's head | 5B.4 (physical interaction, `62fb6994f3d42363683d683c11059b7d3b47369f`) is orthogonal to P0/G1; basing on it would couple 5G to an unmerged, unrelated change |
| Docs branch (separate) | `docs/phase5g-strategic-intelligence` @ `b22c2d12f322dd1671ebcca6024f177b4bbac9f7` (PR #36 into `main`, docs only) |
| Legacy reference (read-only) | `SurvivorIsland2025` @ `cf894e578d77fce1e588d793dfc8d14f61ec7628` |

## 2. Branch dependencies

*Status: verified.*
```
main 8568992
 └─ phase5e1-m3 3581695   (PR chain base; 81 commits ahead of main)
     └─ phase5e1-m4 632fd8c   (PR #32, draft, base m3)
         └─ phase5e1-m5 d37febe   (PR #33, draft, base m4)
             ├─ phase5b4-interaction 62fb699   (PR #35, draft, base m5; 8 commits)
             └─ phase5g-g1 (this work, base m5)
docs/art-asset-registry-v1 fbda74a (PR #34, base main, docs)
docs/phase5g-strategic-intelligence b22c2d1 (PR #36, base main, docs)
```
`phase5e1-m4` is an ancestor of `phase5e1-m5`, and `phase5e1-m5` is the merge base of `phase5b4-interaction` and `phase5g-g1`. Nothing in the stack is merged. Anything that lands must land in order (M3, M4, M5), then the siblings (5B.4 and 5G) in either order.

## 3. Findings on PR #33 and PR #35

*Status: verified (diffs read; one headless run at d37febe).*
| | PR #33 (M5, `phase5e1-m5`) | PR #35 (5B.4, `phase5b4-interaction`) |
|---|---|---|
| Head | `d37febe` (draft, mergeable, updated Dec 5) | `62fb699` (draft, mergeable, updated Dec 6) |
| Base | `phase5e1-m4` | `phase5e1-m5` (so it already includes M5) |
| Size | 29 files, +1,886/−46 | 20 files, +1,128/−7 |
| Changes | live-island integration of the conversation slice: `conversation_island_save/session`, `local_game_session`, `season_simulation` (+26), `conversation_slice` (+5), `conversation_slice_session`, `tonsai/camp.gd`, `npc.gd`, `hud.gd`, island panel, `application/game_app.gd`, CI scripts and two workflows, tests and QA tools | owner-scoped interaction registry and exact-object inspection: `tonsai/interaction_registry.gd`, `object_interaction.gd`, `simulation/physical_object_observations.gd`, camp touch and gathering scene, `application/game_app.gd`, CI scripts, tests; adds a `physical_observations` key to the island save payload |
| Touches conversation logic | no change to `conversation_objectives.gd`, `conversation_flow.gd`, `conversation_moves.gd`, `conversation_select.gd` or `conversation_memory.gd` | none |

Both PRs are read-only for this work. The PR #32 head moved from `66801dc` (used by the earlier hand-off note) to `632fd8c`; the M4 fixes below are in the later commits `a484162` and `0b639c8`, which are inside `phase5e1-m5`.

## 4. P0a status (what is already done in the stack)

*Status: verified by code read at `d37febe`; the M4 test suites pass in the headless run (section 9).*
P0a in MILESTONES.md is: Day-1 bonding priority over investigation, `conflicting_claims` false alarms, neutral-centred candor, and remaining false-claim rarity. The M4 hand-off numbered its authenticity review fixes #1–#7.
| Item | State at `d37febe` | Evidence | Remaining for P0a |
|---|---|---|---|
| #3 style-scaled objective weights (Day-1 bonding over investigation) | **Done in M4** (`a484162`) | `conversation_objectives.gd`: `investigate` and `verify_claims` base lowered 380→280; `OBJECTIVE_BIAS` per style; relationship, trust and familiarity terms; Day-1 sighting penalty; `conversation_m4_test._styles` asserts Social Genius ranks `form_relationship` first, Shadow Strategist `investigate`, Power Player `share_information` | none; do not redo. Retune inside G1's StrategyProfile only |
| #6 time-weighted `conflicting_claims` | **Done in M4** (`a484162`) | `claim_weight` (confidence, age, provenance, hops) and `effective_weight`; belief confidence from the weaker weight; only `seen_together`/`says_trusts`/`says_distrusts` from firsthand or told rows qualify; `verify_claims` score uses weight ambiguity | none |
| #2 stir-conflict intent | **Done in M4** (`a484162`) | player move `stir_conflict` in `conversation_moves.gd`, host truth with `intention: stir_conflict` in `conversation_slice.gd`, listener reaction line | NPC-side source naming does not yet consider a stirring speaker (naming rule is Wildcard with risk ≥ 5); folded into G1's speaker-belief stance work |
| #5 false-claim rarity before the first Tribal | **Largely done in M4** (`0b639c8`) | `conversation_flow.gd` stance: false covers need deception ≥ 7, guard ≥ 4, a protected relationship, and protection value above a day-scaled cover cost; all-5 contestants return `sincere`; no seed or identity unlocks lying | calibration belongs to the G1 `StrategyProfile`/`stance` replacement; a rarity measurement on the synthetic fixtures |
| #7 sharer's motive | **Partly done** | listener-side `possible_sharer_interest` belief (`assess_source`) discounts a source with a prior conflicting statement; told confidence cap 600 remains | speaker-side motive (what the sharer gains) is a G1 appraisal input, not a P0a patch |
| Neutral-centred candor | **Done in P0a** (was not done at `d37febe`) | `ConversationObjectives.profile`: `candor = honesty·2 − deception − paratend/2 − 7` is −4 at all-5, and `STYLE_BIAS` still carries `candor −3` for Lethal Charmer | **P0a:** minimal centred formula; superseded in G1 by the StrategyProfile (ARCH §2.2) |
| Tonsai deck-traffic CI flake | out of scope | documented as intermittent physics/test-order in the M4 validation file | none for 5G; v8/v9 untouched |
**Net P0a work:** one small, tested change (neutral-centred candor and its dependants) plus an evidence pass; everything else is verification only. No fix is duplicated.

## 5. P0b definition and what already exists

*Status: verified (existing measurements); proposed (the remaining work).*
P0b (MILESTONES.md): the deferred performance pass and persistence baseline, per the owner's "performance and persistence baseline verification" (no change to behavior).
- **Exists:** M4 measurements (18 owners per evaluation batch 8.7–12.4 ms, NPC exchange 0.30–0.34 ms, three seeds × 8,640 ticks, desktop headless); M3 storage figures from `conversation_persistence_test` (synthetic 18 contestants × 39 days: about 52,959 bytes per day, envelope about 2.9 MB, encode about 1.07 s, load and decode about 0.50 s, reindex about 93 ms, compaction about 1.9 s total) (re-observed in the run below); the pinned v8/v9 state hashes (60 checkpoints).
- **Missing:** a recorded baseline from one script at this exact SHA covering per-boundary evaluation at 18 owners, save size at day 14 and 39, encode, decode and reindex time, and the v8/v9 hash result; the Web export (iPhone) figures remain outside this box (headless and desktop are labelled as such).
- **P0b deliverable:** a measurement tool (new file under `tools/`), a recorded results file, and a limits statement. No production code change.

## 6. Shared files G1 will touch

*Status: proposed.*
| File | Owning branch | Planned G1/P0 change | Integration path |
|---|---|---|---|
| `simulation/conversation_objectives.gd` | M4 (PR #32, inherited by M5) | P0a candor centring; G1: profile and candidate hooks call the new StrategyProfile (small call-site edits, original logic kept behind it) | rebases cleanly if M4/M5 merge first; any M4 edit to the same lines is resolved in favor of M4 text plus the 5G call-site |
| `simulation/conversation_flow.gd` | M4 | G1: `npc_stance` delegates to `stance(owner, topic, audience)` using the speaker's knowledge only | same |
| `simulation/conversation_slice.gd` | M2/M4, +5 lines by M5 | G1: `strategy` key created empty by `ensure()`; **no format change in G1** (the format fence starts in G2, when real strategic rows exist) | small, localized |
| `simulation/conversation_tuning.gd` (if needed) | M4 | constants only | trivial |
| `ci/test-simulation.sh` | PR #33 (+3), PR #35 (+5), M4 | register the new tests by appending one line (kept apart from the long existing `cp` line) | **expected textual conflict** with #33 and #35; resolved by keeping every side's test names |
| `docs/phase5g/` | PR #36 (docs, base `main`) | add `IMPL_BASELINE.md` only | none (a new path on this branch) |
| **New files** (no owner): `simulation/strategy_profile.gd`, `strategy_appraisal.gd`, `strategy_reason.gd`, `strategy_fixtures.gd`, `application/lab/…` Lab view, `tests/strategy_*_test.gd`, `tools/strategy/*` | 5G | all G1 logic | none |
**Not touched in P0/G1:** v8/v9 code, `season_simulation.gd` snapshot/restore, `conversation_slice_save.gd`, `conversation_island_save.gd`, `conversation_season_store.gd` (these are modified by #33 and #35 and are G2 fence territory), `local_game_session.gd`, CI workflows, `ci/build-*.sh`, `tonsai/*`, `application/game_app.gd`, art and fonts.

## 7. Expected conflicts

*Status: proposed.*
| With | Where | Likelihood | Resolution |
|---|---|---|---|
| PR #33 / M5 | `ci/test-simulation.sh` | certain, textual | keep both test lists |
| PR #35 / 5B.4 | `ci/test-simulation.sh` | certain, textual | keep both test lists |
| PR #33 | `conversation_slice.gd` (+5 lines) | possible if G1 edits near the same lines | G1 edits only `ensure()` area and adds new members |
| PR #35 | `conversation_island_save.gd`, `conversation_season_store.gd` | none in G1 (not touched); **G2 will conflict**: 5B.4 adds a top-level `physical_observations` key to the island payload and changes `encode`'s signature | handle at G2 approval; the fence and `strategy` live in the slice state, not the island envelope |
| PR #32 (M4) | `conversation_objectives.gd`, `conversation_flow.gd` | possible if M4 gets further commits | rebase `phase5g-g1`; the M4 lines win and 5G call-sites are re-applied |

## 8. Reconciliation strategy

*Status: proposed.*
1. **Never modify** the M3–M5, 5B.4 or art branches. All work is on `phase5g-g1`; the draft PR targets `phase5e1-m5` so its diff is only 5G.
2. **If M5 or M4 gets new commits:** rebase `phase5g-g1` onto the new head (no merge commits); re-run the baseline suites; update this file's SHAs in the same push.
3. **If a stack branch merges toward `main`:** retarget the draft PR to the new base (GitHub does this when the base branch is merged), rebase, and re-run.
4. **If 5B.4 lands first:** rebase `phase5g-g1` onto the new base; the only expected conflict is the CI list (section 7). If 5G lands first, 5B.4 resolves the same line.
5. **Keep shared-file edits minimal and localized** (call-site hooks and new files), so a conflict is a few lines, never a rewrite.
6. **Evidence at each rebase:** the full `ci/test-simulation.sh` run, the pinned v8/v9 hashes, and the P0b measurement tool.
7. **Document before touching** any additional shared file (add a row to section 6 first).

## 9. Baseline evidence recorded at `d37febe`

*Status: verified.*
Run: `GODOT_BIN=<godot-4.7.2> bash ci/test-simulation.sh` (Godot 4.7.2, Linux headless, synthetic fixtures) on a detached worktree at `d37febe` with no source changes, Dec 8, 2026.
- **Result:** every check line reported zero failures, and no failure line appeared (`conversation_m4_test` 66 checks, `conversation_objectives_test` 38, `conversation_persistence_test` 28, `conversation_island_test` 70, the season compatibility hotfix test 0 failures, initiative and exchange suites clean). The log is kept in the working folder (`phase5g/tools/m5_test_run.log`, not committed).
- **Persistence (M3 synthetic 18 × 39 days):** about 52,959 bytes per day, envelope 2,911,685 bytes; encode 1,069.5 ms, write 274.8 ms, load and decode 503.7 ms.
- **Autonomous boundary cost (day 4, 18 contestants, desktop headless):** the M4 autonomy test reports a boundary-including-exchange mean of about 0.34 ms (p95 0.89 ms, max 1.47 ms, 720 samples).
- These are desktop, headless figures, not iPhone or Web-export measurements; they are the starting point for P0b, not its result.

## 10. Proposed P0/G1 plan (for the owner gate)

*Status: proposed.*
| Step | Scope | Exit evidence | Size (usage points, estimate) |
|---|---|---|---|
| P0a | neutral-centred candor and its dependants; rarity measurement; evidence that #3/#6/#2/#5/#7 hold at this SHA (no duplicate fixes) | all M4 suites unchanged and green; new candor test; all-5 directions | 1.5–2 |
| P0b | measurement tool and recorded baseline (per-boundary cost at 18 owners, save size at day 14/39, encode, decode, reindex, v8/v9 hashes) | recorded results and limits statement | about 1 |
| G1a | StrategyProfile (neutral-centred, one style layer), attribute table with double-counting audit and dominance diagnostic | all-5 direction tests; attribute counterfactuals; determinism | 3–4 |
| G1b | knowledge view, appraisal, candidates, utility, choice, reason log with mistake codes; speaker-belief-only stance | paired hidden-state tests; reason coverage 100% | 3–4 |
| G1c | differentiated synthetic fixtures, controlled comparisons C1–C6 (G1 subset), Lab trace view, number-free Play payload test, perf and save evidence, gate report | comparison and trace evidence; performance and save compatibility figures | 3 |
| **Total** | | | about 12–14, in two usage windows with a checkpoint after P0 and after G1a |

## 11. P0 results

*Status: verified (full `ci/test-simulation.sh` run on this branch, exit 0).*
- **P0a:** candor is centred (an all-5 contestant is 0 on every profile term); the change preserves behavior exactly (`CANDID_OPEN = 4`, `share_information` base 380 to 356). New suite `tests/conversation_p0a_test.gd` (21 checks, 0 failures) is registered in `ci/test-simulation.sh`. Before/after evidence: `docs/phase5g/P0A_TRANSCRIPTS.md`.
- **P0b:** measurement tool `tools/strategy/p0b_baseline.gd` and recorded figures in `docs/phase5g/P0B_BASELINE.md`, with the v8/v9 result and the desktop-only limits statement.
- No G2-or-later work is started; D-OWN11 still applies.

## 12. G1 results

*Status: verified (local full `ci/test-simulation.sh`, exit 0; CI on the PR head).*
- StrategyProfile, appraisal and decision core added as three new simulation files; shared files changed at call sites only (`conversation_objectives.gd` scoring, `conversation_flow.gd` stance, `conversation_slice.gd` trace and sighting check).
- Owner calibration directives recorded as D-F37 to D-F43 (`G1_DECISIONS.md`); evidence in `G1_GATE_EVIDENCE.md`.
- No saved field added; v8/v9 hashes unchanged; G2 not started.

### 12.1 G1 review fixes (D-F44 to D-F50)
- `StrategyProfile.freeze(sim)` runs in `ConversationSlice._init` (season creation and load); the anchor and its hash are kept as season-object metadata, not saved. Profiles are cached per season instance, anchor hash, contestant ratings and style. Lab fixtures call `freeze` after editing the cast.
- `StrategyAppraisal.build` returns `inputs` (rows read), `pressure_from`, and clears a claim contradicted by a later `says_trusts` row. `ConversationObjectives.manifest` attaches the input manifest to each trace entry; `StrategyDecision.lab_line` prints it.
- `StrategyProfile.STYLE_CAP = 60` bounds every style component; `STYLE_OBJECTIVE` is the capped, D-O8-retuned table; the share_information base is 340.
- `StrategyDecision.play_view` returns a generic label only; `PLAY_FORBIDDEN` is checked by `strategy_g1_test`.
- `tools/strategy/g1_review_evidence.gd` prints the review evidence (REV_M1 to REV_M7).
