# Phase 5G M0 audit: repository, legacy and attribute baseline

Status tags: verified, owner-approved, proposed, future dependency, experimental, open (see README.md). Inline labels `[E]` verified, `[P]` proposed, `[F]` future, `[O]` opinion, `[U]` unverified/limitation, `[open]` needs an owner decision.


Design/docs only; no code was changed, nothing was pushed.

**Labels.** `[E]` = verified evidence (file/function cited, read at the stated SHA). `[O]` = opinion or recommendation (never evidence). `[U]` = unverified or limitation. File paths are relative to the repository root; `func` names are GDScript functions unless stated.

## 0. Baselines audited

*Status: verified.*

| Item | Value |
|---|---|
| Godot repo / branch / SHA `[E]` | `sunsetseast/SurvivorIslandGodot`, `phase5e1-m5` @ `d37febe3d09b7c78c3e5b9683d867a467242474e` (read-only detached worktree; `git log -1`: "Keep the live island FPS readout in optional verification mode"). Stack: main `8568992` ← M3 ← M4 `632fd8c` (PR #32) ← M5 `d37febe` (PR #33). Not merged; experimental pathway. |
| Legacy repo / SHA `[E]` | `sunsetseast/SurvivorIsland2025`, default branch HEAD `cf894e578d77fce1e588d793dfc8d14f61ec7628` ("Merge pull request #361 … first-day-experience", 2026-10-12). `git ls-remote origin HEAD` returned the same SHA as the local read-only reference clone. Same snapshot as `docs/design/LEGACY_2025_MIGRATION.md`. Never written to. |
| Method `[E]` | Static source reading and `grep` over `.gd`/`.js`/docs. **No test or build was run in this audit**; CI/pass claims below are cited from repo docs and are not re-verified. |
| Private catalog `[U]` | **Not available to this work.** Every staged `private_cast/catalog.json` found on the box is the technical fixture: 18 entries, style `"Fixture"`, all 27 attributes = 5 (one distinct attribute vector). So real per-contestant ratings, real style assignments and attribute spreads **could not be verified**. Structure (27 keys, 3 traits, 1–10 range, 6 style strings) is verified from the validator only (`application/selection/catalog.gd: _valid_entry`). Per directive §5, architecture work must use synthetic fixtures, not invented contestant data. |

## 1. Executive summary (evidence-based)

*Status: verified.*

1. `[E]` The Godot baseline has **no alliance, vote, ballot, idol, immunity, Tribal Council or elimination system**. M5 says so explicitly (`docs/phase5e1/m5/CHECKPOINT.md`: "adds no voting, alliances, idols, jury"). The catalog categories `game` and `idols` exist but contain no enabled intent (`simulation/conversation_catalog.gd: INTENTS`, `CATEGORIES`).
2. `[E]` What exists is a strong **social substrate**: directed 4-dimension opinions (`SocialState`), owner-scoped claims/sightings/budgets (`SocialExchange`), four-tier season memory (`ConversationMemory`), deterministic NPC initiative and intentions (`SocialInitiative`), and six objective types (`ConversationObjectives`), all persisted in the isolated v10 pathway.
3. `[E]` **Gameplay Styles are read in exactly four places** (`ConversationObjectives.profile`, `ConversationObjectives.candidates`, `ConversationFlow._cite_evidence`, `ConversationSliceSession` fixture setup). They bias *which conversation objective* an NPC ranks first and a few disclosure/confrontation choices. They do not affect alliances, voting, threat, risk assessment, delegation, adaptation or commitments, because those systems do not exist. Style is also invisible when the catalog is the fixture (`"Fixture"` matches no bias row).
4. `[E]` **Attribute utilization (27):** 6 unused, 1 cosmetic-only in the social layer, 10 behavioral in the social/strategic layer, 10 behavioral only in camp/physical/Marooning code. `Leadership` is read only by Marooning raft code, never by any social or strategic code. `Idol hunting`, `Idol sharing`, `Memory`, `Puzzles`, `Fortitude`, `Fishing` have no runtime reader. See §6.
5. `[E]` A memory-weighting function exists but is **not wired**: `ConversationMemory.style_weights` has no runtime caller (only tests); `recall()` accepts `query.weights` but no caller passes it.
6. `[E]` Legacy 2025 has deep strategic work (alliances 1,740-line system, delegation with 15 purposes, deals, scramble/vote-convergence, Tribal, idols, season engine) built on browser DOM, string-keyed style `if` chains, and `Math.random` in several decision paths. Most of it migrates **semantically** (rules, scenarios), not structurally. See §5 and §7.

## 2. Verified Godot baseline (`phase5e1-m5` @ `d37febe`) `[E]`

*Status: verified.*

### 2.1 Social state
- `simulation/social_state.gd`: `SocialState.initial` builds, per owner, directed edges to every other contestant: `scores:[affinity, trust, contribution, familiarity]` (0–1000), daily positive/negative budgets (`CAPS [25,15,45,40]`), per-edge episode/topic/receipt state. `SocialState.apply` is the only signed-delta rule; `SocialState.weighted` scales deltas by the owner's `LivingCampRules.profile` work/social drives; `SocialState.remember` accepts only authoritative source events (cursor-guarded replay). Opinions are owned, never global truth.
- `simulation/tribal_dynamics.gd`: `TribalDynamics` keeps owner-specific evidence (first impressions, work/help counts, practical agreements, attempts); `cooperation value` formula at line 86 combines all four edge scores. This is camp-cooperation "tribal" (Phase 5D), **not** Tribal Council.
- `simulation/social_exchange.gd` (v9): per-owner `history`, `claims` (kinds `work_seen`, `help_seen`, `assessment`, `trust_read`, `seen_talking`), `sightings`, `expectations`, `intentions`, `invitations`, `budgets`; `SocialExchange.resolve` computes responses/deltas from a `view` (`knowledge_view`); `projection` is the owner-scoped, number-free view. Bounds: `ConversationTuning.HISTORY/CLAIMS` = 24.
- Edge reading by the player-facing layer is band-only (`SocialExchange.band`: stranger/guarded/tense/close/friendly/acquainted).

### 2.2 Memory (M3 tiers)
`simulation/conversation_memory.gd` (`ConversationMemory`): T1 `ring` (24 per owner, `RING`), T2 `digests` (lossy chatter via `_digest`, `compact_day`), T3 `ledger` (append-only significance, `remember`/`promote`), T4 `beliefs` (derived, support-cited: `believe`, `beliefs_about`). Channels `firsthand|told|own_statement|inferred`; provenance set `PROVS`; statuses `open|kept|broken|resolved|corrected|moot|superseded`. `recall` returns guaranteed rows (ledger/open obligations/promoted) first, then `SCORED_TOP`=3 scored rows. Indexes are rebuilt (`reindex`), never saved (`saved`). Memory classes already include `commitment`, `vote`, `betrayal`, `conflict`, `reconciliation`, `jury_moment` (`CLASSES`) but only commitment/observation/disclosure/chatter-type rows are produced today; `vote`/`outcome` appear only in the synthetic `simulation/conversation_memory_workload.gd`. `[E]`

### 2.3 Objectives, initiative, flow, selection (M4)
- `simulation/conversation_objectives.gd` (`ConversationObjectives`): six types in `TYPES` — `learn_unfamiliar`, `form_relationship`, `learn_trust`, `investigate`, `verify_claims`, `share_information`. `candidates` builds ≤6 per owner from `SocialInitiative.pool` + owned recall; `evaluate` runs at semantic boundaries (initiative boundary, close, first evaluation of a day = dawn reconsideration), keeps `MAX_OPEN`=3, appends status rows (append-only), marks stale after `STALE_DAYS`=3. `intention` feeds the existing initiative pipeline. State is v10 slice state `objectives`, **not** a SocialExchange key. `interpret`, `assess_source`, `claim_weight`, `effective_weight`, `source_interest` model listener interpretation and source credibility.
- `simulation/social_initiative.gd`: motives `get_acquainted`, `bond`, `share_news`, `gratitude`, `practical` (+ request follow-ups) in `ConversationTuning.MOTIVES`; `motives`, `pool`, `evaluate`, `preference`, `valid_intention`. Intentions have a lifecycle (seek → travel → invitation) with held presence checks (`INTENTION_STEP_TICKS`).
- `simulation/conversation_flow.gd` (`ConversationFlow`): NPC agenda turns (`npc_turn`), `_cite_evidence`, `npc_stance` (sincere/withheld/false from attributes + style; M4 "truth modes" are therefore partially live even though `ConversationCatalog.TRUTH_MODES` still lists only `sincere|withheld`).
- `simulation/conversation_select.gd` (`ConversationSelect`): five-layer move selection (possible → appropriate → NPC wants → prominent → accessible), deterministic (`SocialExchange.roll`), builds only from player-legitimate state.
- `simulation/conversation_moves.gd`: 8 player move rows in `ROWS` (5 `relationships`, 2 `move` = `bluff_trust`, `stir_conflict`, 1 `read` = `ask_source`) plus 7 UI categories (`CATEGORIES`, "Idols omitted").
- `simulation/conversation_catalog.gd`: 20 v9 intents; categories: connect 7, camp_work 4, read 1, about 3 (`share_heard` disabled), relationships 2 (`clear_the_air` disabled), game 3 (`play_style`, `if_we_lose`, `pitch` all `DISABLED`), idols 0.

### 2.4 How Gameplay Styles actually change behavior today `[E]`
Source of truth: catalog `style` string → `SeasonSimulation.configure` fills `gameplay_styles[id]` (`simulation/season_simulation.gd: configure`, line 534). `gameplay_styles` is read by:

| # | Reader | Effect |
|---|---|---|
| 1 | `ConversationObjectives.profile` + `STYLE_BIAS` | Adds to five derived tendencies (`info`, `social`, `candor`, `guard`, `risk`): Power Player info+3 risk+3; Social Genius social+4; Shadow Strategist info+4 guard+3; Competitive risk+2; Wildcard risk+4; Lethal Charmer social+3 guard+2 candor−3. These tendencies feed objective scoring, `ConversationFlow.npc_stance`, source-protection (`ConversationSlice` lines ~427/531, `ConversationFlow` ask_source guard test). |
| 2 | `ConversationObjectives.candidates` + `OBJECTIVE_BIAS` | Adds a per-style score bonus per objective type (e.g. Social Genius `form_relationship`+140, Shadow Strategist `investigate`+90/`verify_claims`+80, Power Player `learn_trust`+90/`share_information`+70, Lethal Charmer `share_information`+100). Competitive-only extra: `form_relationship`+25 when it has observed work/help from the target. |
| 3 | `ConversationFlow._cite_evidence` | Only Power Player and Wildcard openly confront a sighting; other styles use `probe_pair`. Only Wildcard with `risk ≥ 5` names a told-source. |
| 4 | `ConversationSliceSession` (synthetic lab only) | Demo E assigns styles round-robin from `OBJECTIVE_BIAS.keys()`. |

What styles do **not** touch `[E]`: `SocialInitiative` motives, `SocialExchange.resolve`, `ConversationSelect`/`ConversationMoves` (player menu), `ConversationMemory` recall weights, any alliance/vote/delegation/target/threat logic (none exists), and any physical activity choice (`LivingCampRules.choose`).
Test evidence `[E]`: `tests/conversation_m4_test.gd:_styles` ranks objectives per style with attributes neutral (Social Genius → `form_relationship` first; Shadow Strategist → `investigate`; Power Player → `share_information`; asserts styles do not all rank investigation first); `tests/conversation_objectives_test.gd` I1/I-style checks. Only the objective-ranking layer is covered. Directive §4 lists 20 areas styles must influence; **2 are present** (preferred strategic objectives; secrecy/disclosure), **3 exist only as weak inputs** (social investment, information gathering, risk assessment), **15 have no implementation** (see §8).
`[E]` Wildcard has no stochastic component (the whole stack is deterministic; `SocialExchange.roll` is a keyed hash). Wildcard differs from the others only via `risk`+4 and open confrontation/naming.

### 2.5 Attribute plumbing (summary; per-attribute detail in §6)
Ratings are read as 1–10 either via `LivingCampRules.rating` (÷10) or raw ints (objectives/memory/flow). Two derived paths: `LivingCampRules.profile` (`work`, `social`, `fire`, `ability`) and `ConversationObjectives.profile` (`info`, `social`, `candor`, `guard`, `risk`). `SeasonSimulation.knowledge_view` hands a fixed six-attribute `ratings` dictionary (`likeability, connections, honesty, paratend, aggression, awareness` + derived `social`) to `SocialExchange`.

### 2.6 Persistence and saves `[E]`
- Engine ruleset: `ConversationTuning.RULESET_VERSION := 9` (test pathway only); normal play is capped at `SeasonSimulation.NORMAL_PLAY_MAX_RULESET := 8` (`normal_play_admits`); `SLOT_RESTORE_TARGET := 8`; server restore target 7 (`SERVER_RESTORE_TARGET`). `SeasonSimulation.snapshot`/`restore` gate `social_state` (≥7), `tribal_dynamics` (≥8), `social_exchange` (≥9). v8 and v9 saves are never downgraded or rewritten by the pathway.
- v10 slice: `ConversationSlice.SLICE_RULESET := 10`, state `{format, ruleset, seq, memory, shown, live, archive, receipts, objectives}` (`ConversationSlice._init`, `to_dict`).
- `simulation/conversation_season_store.gd` (`ConversationSeasonStore`): generation-safe archives under `user://conversation-m4`, read-back verify then manifest switch, N−1 recoverable, no silent fallback (`manifest`, `census`, recovery). `simulation/conversation_island_save.gd` (`ConversationIslandSave`): M5 island envelopes under `user://conversation-island-v10/<prefix>/slot-N`, build flag + `?v10test=1` required (`enabled`), expected-revision write (`write`), `recover_slot`, `import_archive`. Size cap `ConversationSliceSave.MAX_BYTES = 16 MiB`. Web `user://` is IndexedDB. No cloud sync of v10 data.
- `simulation/conversation_v9_migration.gd: migrate` is non-destructive and records `LIMITATIONS` (no conversation content in v9, sighting place unknown, repeats collapsed…).
- `persistence/save_codec.gd`, `local_save_provider.gd`, `local_data_store.gd` are the checksummed envelope/provider layer reused by v10.
- Implication `[O]`: any 5G state must be a new v10 slice store like `objectives`, additive and rebuildable, not a new SocialExchange key (consistent with M4's rule).

### 2.7 Season authority `[E]`
`SeasonSimulation` (`simulation/season_simulation.gd`, 1,822 lines) is the deterministic authority: `command`, `advance_locations`, `_initiative_boundary`, `_intentions_step`, `_npc_exchange`, `_close_exchange`, receipts (`_receipts`), snapshot/restore. `LocalGameSession` wraps it and owns the island slice (`enable_island_conversations`, `sync_island_conversation`, `_island_record_npc_exchange`); the slice binds callbacks into the sim (`sim.slice_command/slice_view/slice_objectives` in `ConversationSlice._init`). The dedicated server (`server/main.gd`, `checkpoint_store.gd`) uses `SERVER_RESTORE_TARGET = 7` (seasons never upgraded past v7); v9/v10 are test-pathway only. Season **phase** is always `"camp"` (`snapshot`: `"phase":"camp"`); `phase_context()` returns only `day1_arrival` or `camp_life` (`season_simulation.gd: phase_context`); `ConversationCatalog.PHASES` lists later phases but only `LIVE_PHASES = [day1_arrival, camp_life]` are enabled. There is no challenge, immunity, Tribal or elimination authority (`docs/TECHNICAL_DESIGN.md` puts ballots/immunity/advantages in later phases). The Marooning "scramble" (`marooning/scramble.gd`) is the Phase 4D supply scramble, **unrelated** to the legacy post-immunity scramble.

### 2.8 Laboratory `[E]`
- Conversation Laboratory (owner-only, `?convlab=1`, `SURVIVOR_CONVERSATION_LAB=1`): `simulation/conversation_lab.gd`, `conversation_lab_*` (assessment, metrics, baseline, scenarios, fixture, simulation), `application/lab/*`, `tools/conversation_lab/*`. 16 scenarios L1–L16 (`ConversationLabScenarios.DEFINITIONS`; L14 personality contrasts, L16 NPC-to-NPC). Fixture cast = 18 synthetic contestants, **every rating 5** (`ConversationLabFixture.entries`); demos A–D use role-named overrides (`WARM`, `RESERVED`, `SCHEMER`, `DIRECT` in `ConversationSliceDemos`). Demo E (all six styles round-robin) is deferred (M4 limitation). Play and Analysis modes exist; reports download explicitly (`docs/phase5e1/LAB_TEST_PATHWAY.md`).
- Character Lab (`character_lab/lab.gd`, `actor.gd`, CI `character-lab.yml`) is a 3D actor/pose viewer; it has no social, style or attribute logic.
- `[O]` The existing Lab is the right extension point for a Strategic Intelligence Lab, but its fixtures cannot differentiate styles or attributes today (uniform 5s + a handful of overrides), and its scenario set has no multi-NPC strategic scenarios.

### 2.9 Tests `[E]` (not re-run here)
`tests/` has 89 files. Relevant to 5G: `exchange_*_test.gd` (engine/state/resolver/privacy/storage/initiative; ~425 `check(` calls), `social_*_test.gd`, `tribal_*_test.gd` (camp dynamics), `conversation_memory_test`, `conversation_long_memory_test`, `conversation_objectives_test` (39 checks), `conversation_m4_test` (38), `conversation_authenticity_test` (14), `conversation_persistence_test` (28), `conversation_island_*_test`, `conversation_lab_test` (48), `conversation_slice_test` (58), `conversation_ui_test` (103). `ci/test-simulation.sh` runs the headless list in a staged copy; CI workflows: `tonsai.yml`, `character-lab.yml`, `ios-safari-web-export.yml`, `native-readiness.yml`. Gaps: no test touches alliances, votes, coalitions, plans, negotiation, delegation or multi-hop rumor; style coverage is the objective-ranking comparison only; no test varies attributes across a realistic distribution `[U: real catalog unavailable]`.

### 2.10 Active branch conflicts `[E]`
Stack: M5 PR #33 → M4 PR #32; 5B.4 interaction PR #35 → M5; art registry PR #34 (docs). Both #33 and #35 are owned by other work and were not touched. The 5G docs branch is planned off `main 8568992`; 5G design must therefore describe contracts against the M5 stack that is not yet in `main`.

## 3. Governing contracts already written into the repo `[E]`

*Status: verified.*
`docs/phase5e/SPEC.md` (phase-context table §11; clock policy §11.2 "unresolved" for scramble/Tribal-day; §9.1 "future required: pitch, ask_vote, promise, conditional, withdraw, backup, split, decoy, bluff, delegate, bring, deal" gated on later systems; NEG-3 "pre-immunity talk is hypothetical"), `docs/phase5e/OWNER_DECISIONS.md` (OD6 cadence), `docs/design/PHASE_5_ROADMAP.md` (5G autonomous strategy), `docs/design/LEGACY_2025_MIGRATION.md` (5G rows), `docs/TECHNICAL_DESIGN.md` (ballots/immunity belong to later phases).

## 4. Legacy SurvivorIsland2025 strategic systems (`cf894e5`) `[E]`

*Status: verified.*
Sizes are `wc -l`; behaviors from file/method names and the repo's own docs. Docs' test counts are cited, not re-run.

| Directive §3 area | Legacy files (src/modules/…) | Facts |
|---|---|---|
| Alliance architecture | `systems/AllianceSystem.js` (1,740), `AllianceConversation.js` (644), `screens/camp/Alliance*Overlay*.js`; docs `docs/alliances/` | Directional affinity (`getAllianceAffinity`, `getEffectiveAllianceStrength`), ranked overlapping alliances per member (`getRankedAlliancesForMember`), personal knowledge (`recordClaim`, `recordRoster`, `knownRoster`, `getKnownAlliances`), individual consent (`propose/respond`, `proposeRecruitment/respondRecruitment`, `formGroup`), `exclude/leave/distance/disclose/raiseConcern/recommit`, post-Tribal fallout (`processPostTribalFallout`, `perceiveBetrayal`), `onTribeSwap/onMerge/onElimination`. 7 `Math.random` uses. Serialized state v2. |
| Strategic delegation | `StrategicTaskSystem`, `StrategicObjectivePlanner` (600), `StrategicWorkPlanner` (555), `StrategicTaskActions`, `StrategicTaskReports`; docs `docs/strategic-delegation/ARCHITECTURE.md` | Need-before-messenger planner; 15 purposes: recruit, verify_vote, verify_rumor, warn, reassure, decoy, gather, bring, repair, pass_info, check_loyalty, backup, split, leak, protect_source. Reads owner's last 80 knowledge entries, ≤6 connections, returns 5 strongest needs; self/NPC/human/wait choice by trust, affinity, reliability, prior refusals, secrecy risk; no hidden-information lookup. Task reliability/verification of reports (`reliability`, `verifyReport`, `learnReportEvidence`). Natural-simulation harness (710 lines). |
| NPC initiative / negotiation | `NpcInitiative.js` (1,397), `NpcNegotiation.js` (464); docs `docs/npc-initiative/`, `docs/npc-negotiation/` | Lifecycle identify → seek → travel/wait → invitation → conversation → resolved/follow-up/abandoned/expired (`candidates`, `adopt`, `reprioritize`, `boundary`, `resolve`, `respond`). 0 `Math.random`. Negotiation: hesitation is not agreement; unrelated promise never settles a proposal (`test/NpcNegotiation.test.mjs`). Style weights in `ConversationSystem` approach purposes (Power Player deal+3, Social Genius connection+3, Shadow Strategist gossip+3, Wildcard random 0–2 on all, Lethal Charmer connection+3). |
| Conversation action catalog | `ConversationActionCatalog.js` (544), `ConversationActionHandlers.js`, `ConversationSystem.js` (3,099 after cleanup), `ConversationResolver.js` | `definitions` rows: read 17, move 13, connect 7, idol 4, relationships 3 = 44, plus `PERSON_READ_ANGLES` (9) and pre-camp "if we lose" labels (11). Move rows: reply, pitch, ask_vote, promise, withdraw, backup, decoy, warn, reassure, threaten, leak_test, leak, deal. Idol rows: idol_ask/search/reveal/deny. Docs claim "74 reusable capabilities" `[U: total not recomputed]`. |
| Social memory / knowledge | `SocialMemorySystem.js` (1,476), `CampKnowledge.js`, `TribalKnowledgeModel.js` (262), `Day1CampMemory.js` | Owned beliefs/claims with confidence and source; tribal knowledge model: who knows which alliance/deal, `perceivedDanger`/`perceivedDangerBreakdown`. |
| Strategic objective & work planning | `StrategicObjectivePlanner.js`, `StrategicWorkPlanner.js` | See delegation row; stateless candidate generator at camp activity boundaries. |
| Deals / commitments | `DealSystem.js` (589), `DealConsequencesSystem.js` (152) | `createDeal/accept/refuse/break/expire/complete`, stakes, history, `processTribalOutcome`, trust/suspicion deltas on breach (`learnBreach`). |
| Post-immunity scramble | `ScrambleStrategy.js` (619), `ScrambleActivityPlan.js` (174), `ScrambleConversation.js` (144), `StrategyPhaseSystem.js` (1,138), `ui/Scramble*`; docs `post-immunity-scramble-architecture.md`, `post-immunity-strategy-intelligence.md` | Per-owner vote intent (`setIntent`), `voteRead`, `viability`, `credibility`, `contradictions`, `decoy`, `backup/activateBackup`, `splitCapacity/split/acceptSplit`, `inferLeak`, `resolveMeeting`, serialization. `StrategyPhaseSystem`: tribal target board, threat score, sway probability with per-style modifiers (string `if` chains for Wildcard/Power Player/Shadow Strategist/Social Genius, `calculateStyleModifierForSwayMember`), 1 `Math.random`. 0 `Math.random` in `ScrambleStrategy`. |
| Strategic intelligence / vote convergence | `TribalKnowledgeModel`, `TribalThreat`, `ScrambleStrategy`; `qa/StrategicIntelligenceHarness.mjs`, `qa/VoteConvergenceHarness.mjs`; `docs/vote-convergence/` | Doc baseline: 624 tests, 623 pass, 1 known failure on main at that time; warns that lost workspace evidence must be regenerated, not trusted (`COMPLETION-AUDIT.md`). |
| Tribal Council interfaces | `TribalCouncilSystem.js` (1,338), `screens/TribalCouncilView.js` (1,248), `TribalQuestionEngine.js` (602), `TribalBeatRunner.js`, `TribalVoteRevealPlan.js`, `TribalDeadlock.js` | NPC vote = `_scoreNpcTarget`: alliance weight + intent confidence + strategy intent + distrust + threat + paranoia + `Math.random()*0.05` chaos (3 `Math.random` in file). Idols, shot-in-the-dark, revotes, rock draw, deadlock consensus. |
| Idol / advantage knowledge | `IdolSystem.js` (1,144), `NpcIdolHuntAI.js` (236), `TribalIdolPerception`, `CampIdolRisk`, `IdolPossession`, `ui/IdolHuntOverlay.js` | Physical spawn/clue/hunt/find; NPC hunt decision; camp risk. |
| Season progression | `core/SeasonEngine.js` (387) | `swap`, `merge`, `resolveChallenge`, `applyChallengeResult`, `enterEndgame`, `resolveNpcTribal`, `recordTribal`, `validateSeasonState`. |
| Gameplay styles in legacy | grep `Shadow Strategist` etc. | Used in `ConversationSystem` approach weights, `StrategyPhaseSystem` sway/reaction tweaks, challenge engines and `GameManager` boosts — as hard-coded string branches with small numeric nudges, not a declarative profile. |
| Legacy tests | `test/` (44 files incl. AllianceSystem, AllianceHarness, ConversationDelegation, AutonomousStrategicWork, NpcInitiative(+NaturalSimulation), NpcNegotiation, StrategicIntelligence, StrategicBehaviorRefinement, StrategyPhaseSystem, PostImmunityScramble, VoteConvergence(+Harness), Tribal*, SeasonEngine) | Scenario semantics are the migration asset; JS APIs and tuned numbers are not. |

Implementation quality observations `[O]`: strong, well-documented semantics (individual consent, personal knowledge, no hidden-information lookup, perceived vs objective membership); weaknesses for Godot reuse: DOM/overlay coupling, global manager singletons, residual `Math.random` in Tribal/alliance/phase paths (non-deterministic, not replayable), style logic as string branches, and parallel "intent" stores that later work had to reconcile (`captureRoundPlan` explicitly "never a second vote-intention store").

## 5. Migration matrix (7 directive categories) 

*Status: verified (classification) and proposed (dispositions).*
Source of categories: directive §3. Godot evidence is from §2; legacy from §4.

| Category | Legacy system / rule | Godot status / evidence | Note |
|---|---|---|---|
| **A. Already implemented in Godot** | Relationship/trust scores (`RelationshipSystem`, `TrustSystem`) | `SocialState` edges (`social_state.gd`) | Directed, owned, budgeted. |
| | Camp observation / evidence of work and help (`CampKnowledge`, `CampSocialResolution`) | `TribalDynamics.observed`, `SocialExchange` sightings/claims | Tested (`tribal_*`, `exchange_*`). |
| | Day-1 / first impressions (`Day1CampMemory`) | `TribalDynamics.first`, `ConversationSlice` intro flows | |
| **B. Partially implemented** | NPC initiative lifecycle | `SocialInitiative` + intentions/invitations (5 motives; no negotiation/deal motives) | Lifecycle superseded in structure (see E), scope partial. |
| | Strategic objective planning | `ConversationObjectives` (6 social/info types; none about votes, alliances, plans, targets) | |
| | Social memory with provenance and confidence | `ConversationMemory` T1–T4 + `assess_source`/`interpret` | Missing: alliance/roster knowledge, vote claims, multi-hop chains beyond `chain` field. |
| | Conversation action catalog | 20 intents / 8 move rows vs. 44+ legacy rows | `game`, `idols` empty; `pitch`, `if_we_lose`, `play_style` disabled. |
| | Disclosure/deception | `ConversationFlow.npc_stance`, `bluff_trust`, `stir_conflict` | No fabricated plans/cover stories. |
| **C. Suitable for semantic migration** | Alliance semantics (directional affinity, ranked overlapping loyalties, personal knowledge, individual consent, fake pact, exclusion/leave/repair, fallout) | none | Rebuild on `SocialState` + new v10 store; no objects with shared IDs as truth. |
| | Strategic work planner (15 purposes, need-before-messenger) | none (`ConversationObjectives` is the seed) | Port purposes and arbitration, not JS. |
| | Deal/commitment semantics and breach consequences | `ConversationMemory` `commitment`/status vocabulary only | `DealSystem`/`DealConsequencesSystem`. |
| | Negotiation rules (hesitation ≠ agreement; unrelated promise never settles) | none | `NpcNegotiation` tests as scenarios. |
| | Vote read / viability / split / backup / decoy / leak inference | none | `ScrambleStrategy`; produce intentions only — **no ballot writing** in 5G. |
| | Legacy regression scenarios | Lab scenario format exists (`conversation_lab_scenarios.gd`) | Convert test stems listed in §4 to Lab scenarios. |
| **D. Requiring significant improvement** | Style effects (string `if` chains, tiny nudges) | `STYLE_BIAS`/`OBJECTIVE_BIAS` only | Needs declarative per-style profile across the 20 directive areas. |
| | Threat/paranoia/target scoring with `Math.random` chaos (`_scoreNpcTarget`, `calculateThreatScore`) | none | Must be deterministic (`SocialExchange.roll`-style keyed hash), subjective, owner-scoped. |
| | `StrategyPhaseSystem` sway probabilities | none | Replace global/numeric sway with per-owner beliefs and observable behavior. |
| **E. Superseded by superior Godot architecture** | NPC initiative scheduling/time handling, disconnected timers | `SeasonSimulation._intentions_step`, `SocialInitiative`, ticks/clock modes | Deterministic, physical presence, saved. |
| | Social memory storage and retention | `ConversationMemory` tiers, `reindex`, generation-safe store | |
| | Save/recovery (JS local JSON) | `ConversationSeasonStore`, `ConversationIslandSave`, `SaveCodec` | Legacy risks (in-flight state) documented in `docs/save-state-audit.md`. |
| | Conversation view/resolver DOM coupling | `ConversationSelect`/`SocialExchange.resolve` + Godot UI | |
| **F. Dependent on a later gameplay phase** | Tribal Council, ballots, immunity, idol plays, revotes, jury | Phase 6/7 | `TribalCouncilSystem`, `TribalQuestionEngine`. 5G may only define interfaces/contracts. |
| | Idol hunting/possession/advantage knowledge | Phase 5H | `IdolSystem`, `NpcIdolHuntAI`; attributes `idolhunt`/`idolshare` unused until then. |
| | Season progression (swap, merge, endgame, challenges) | Phase 6/7 | `SeasonEngine`. |
| | Post-immunity scramble timing and clock policy | needs challenge/immunity authority | Clock policy unresolved in `docs/phase5e/SPEC.md` §11.2. |
| **G. Obsolete or unsuitable** | DOM overlays/views (`AllianceOverlayUI`, `ScramblePresentation`, `TribalCouncilView`, `TribalBeatRunner`), browser QA fixtures, debug banners/hooks | — | Replace with Godot mobile UI. |
| | `Math.random`-driven decisions in vote/alliance paths | — | Non-replayable. |
| | Historical pass counts (e.g. 624 tests) | — | Regenerate evidence on the Godot tree. |
| | Parallel intent stores | — | Single owner-scoped store required. |

## 6. Attribute Utilization Matrix (current, `d37febe`) `[E]`

*Status: verified.*
Class key: **B-S** = behavioral in social/strategic layer; **B-P** = behavioral only in camp/physical/Marooning code; **C** = cosmetic (text/line selection only); **U** = unused (no runtime reader beyond catalog validation and the selection screen's display). Cells list reader `file: function`. Selection-screen display (`application/selection/selection_screen.gd`) reads all 27 and is a display consumer for all; it is ignored below. Tribe balancing reads only the three trait totals (`application/selection/season_configuration.gd`, `_ratings`).

| # | Attribute (catalog key) | Class | Runtime readers | Notes |
|---|---|---|---|---|
| 1 | Strength (`strength`) | B-P | `living_camp_rules.gd: profile` (ability), `harvesting.gd: cadence`, `season_simulation.gd: advance_locations`, `_enable_camps`; `marooning/race.gd: apply_stroke`; `marooning/scramble.gd: multiplier`; `scramble_adapter.gd: decide` | Camp work, carrying, paddling. Not social. |
| 2 | Speed (`speed`) | B-P | `race.gd: swim_speed`; `marooning/session.gd: choose_early_swimmers`; `deck_traffic.gd: step` | Marooning only. |
| 3 | Endurance (`endurance`) | B-P | `season_simulation.gd: advance_locations`, `_enable_camps`; `harvesting.gd: cadence`; `race.gd: swim_speed`, `step_at`; `session.gd: choose_early_swimmers` | |
| 4 | Dexterity (`dexterity`) | B-P | `living_camp_rules.gd: profile` (fire, ability); `race.gd: schedule_stroke`; `scramble.gd: request`, `advance_to` | |
| 5 | Balance (`balance`) | B-P | `race.gd: swim_speed`; `session.gd: choose_early_swimmers` | Marooning only. |
| 6 | Memory (`memory`) | U | — | (String "memory" hits are state keys, not the attribute.) |
| 7 | Puzzles (`puzzles`) | U | — | |
| 8 | Fortitude (`fortitude`) | U | — | |
| 9 | Awareness (`awareness`) | B-S | `season_simulation.gd: knowledge_view` → `social_exchange.gd: resolve` (negative-reaction amplifier); `conversation_objectives.gd: profile` (info); `conversation_flow.gd: _remember_target_fishing` (suspicion weight); Marooning: `race.gd: strategy`, `scramble.gd: advance_to`, `scramble_adapter.gd: decide`, `session.gd: choose_early_swimmers` | Narrow social effect. |
| 10 | Focus (`focus`) | B-P | `living_camp_rules.gd: profile` (fire) | 0.1 weight in fire drive only. |
| 11 | Connections (`connections`) | B-S | `living_camp_rules.gd: profile` (`social` drive → `SocialState.weighted`, `LivingCampRules.choose`, `SocialExchange.resolve` willingness); `social_exchange.gd: style` (playful label); `conversation_objectives.gd: profile` (social, −guard); `conversation_slice.gd: _personal_callback_affinity` | Double-counted: `social` drive + objectives `social` + style label. |
| 12 | Likeability (`likeability`) | B-S | Same as Connections except guard term | Same double-count. |
| 13 | Interrogation (`interrogation`) | B-S | `conversation_objectives.gd: profile` (info) only | Sole reader. |
| 14 | Deception (`deception`) | B-S | `conversation_objectives.gd: profile` (candor, guard); `conversation_flow.gd: npc_stance`; `scramble.gd: advance_to` (steal chance) | Only gate for false covers. |
| 15 | Alliances (`alliances`) | B-S | `conversation_objectives.gd: profile` (social) only (`ConversationMemory.style_weights` reads it but is not wired) | No alliance system exists; acts as a sociability term. |
| 16 | Big moves (`bigmove`) | B-S | `conversation_objectives.gd: profile` (risk) only (+ unwired `style_weights`) | No big-move actions exist. |
| 17 | Idol hunting (`idolhunt`) | U | — | Phase 5H dependency. |
| 18 | Idol sharing (`idolshare`) | U | — | Phase 5H dependency. |
| 19 | Honesty (`honesty`) | B-S | `social_exchange.gd: resolve` (withhold vs deflect/hedge); `social_initiative.gd: motives` (share_news score); `conversation_objectives.gd: profile` (candor); `conversation_flow.gd: npc_stance` | Used at 3+ layers (see §7 redundancy). |
| 20 | Risk (`risk`) | B-S | `conversation_objectives.gd: profile` (risk); Marooning: `race.gd: strategy`, `session.gd: configure`, `departure_time`, `choose_early_swimmers`, `scramble_adapter.gd: decide` | Affects false-cover incentive and source naming. |
| 21 | Aggression (`aggression`) | C | `social_exchange.gd: style` ("direct" line variant); Marooning theft gate `scramble_adapter.gd: decide` | In social code it only selects a wording variant. |
| 22 | Paranoia tendency (`paratend`) | B-S | `social_exchange.gd: resolve` (decline/deflect thresholds, amplifier), `style` ("reserved"); `conversation_objectives.gd: profile` (info, candor, guard, risk); `conversation_flow.gd: npc_turn`, `_remember_target_fishing`; `conversation_slice_session.gd: begin` (quiet-request refusal) | Most-used attribute; (`ConversationMemory.style_weights` unwired). |
| 23 | Leadership (`leader`) | B-P | `marooning/race.gd: move_raft`; `session.gd: configure`, `evaluate_launches`, `departure_time`; `scramble_adapter.gd: decide` | **No social/strategic reader.** |
| 24 | Fishing (`fishing`) | U | — | ("fishing" string hits are a mesh name and a lab scenario label.) |
| 25 | Camp-work avoidance (`laziness`) | B-P | `living_camp_rules.gd: profile` (work drive); `harvesting.gd: cadence`; `race.gd: apply_stroke`; `session.gd: departure_time` | Work drive feeds `SocialState.weighted` contribution scaling (indirect social effect). |
| 26 | Firemaking (`firemaking`) | B-P | `living_camp_rules.gd: profile` (fire) | |
| 27 | Campcraft (`campcraft`) | B-P | `living_camp_rules.gd: profile` (ability); `scramble_adapter.gd: decide` | |

**Counts `[E]`:** B-S 10 (awareness, connections, likeability, interrogation, deception, alliances, bigmove, honesty, risk, paratend); B-P 10 (strength, speed, endurance, dexterity, balance, focus, leader, laziness, firemaking, campcraft); C 1 (aggression); U 6 (memory, puzzles, fortitude, idolhunt, idolshare, fishing). Interrogation, alliances and bigmove are read only inside `ConversationObjectives.profile` (alliances and bigmove also in the unwired `style_weights`). Attributes feeding Directive §6/§7 areas (leadership, alliance preference) are the least wired. Approved ratings and style assignments were not changed.

**Intended meanings, proposed Phase 5G applications, style interactions, double-counting, future dependencies and required tests** are design outputs, not audit facts; they belong to ARCHITECTURE.md (step 4) and are deliberately not prejudged here. `[O]` Candidate groupings for that step: strategic-core (alliances, bigmove, deception, honesty, interrogation, leader, paratend, risk, aggression, awareness, connections, likeability); indirect-via-outcomes (strength…, puzzles, memory, fortitude, focus: future challenges); specialized (idolhunt, idolshare: 5H; fishing, firemaking, campcraft, laziness: survival work, evidence of contribution only).

## 7. Findings: gaps, redundancy and risks

*Status: verified (findings) and proposed (recommendations marked [O]).*

### 7.1 Evidence-based gaps (missing capabilities) `[E]`
G1 No alliance/coalition representation or knowledge. G2 No plans, target proposals, negotiation, conditional agreements or commitments binding future action (only memory `commitment` rows and 5D practical agreements). G3 No delegation or autonomous strategic work. G4 No threat/reputation/position assessment (beyond four social edge scores and `TribalDynamics` cooperation value). G5 No vote/immunity/Tribal authority to ground decisions (all phases `camp`). G6 `game` and `idols` intents empty/disabled; `TRUTH_MODES` lists only sincere/withheld although `npc_stance` can return `false`. G7 Styles read in four places only; 15 of 20 directive §4 areas have no implementation (3 more are weak inputs). G8 `style_weights` unwired. G9 Fixture catalog/Lab fixtures are uniform 5s, so no automated test can show attribute or style differences at season scale; demo E and the performance pass are deferred. G10 Leadership has no social consumer. G11 No NPC-to-NPC planning: `npc_exchange` supports objectives, not coordination between NPCs.
Known M4 residual defects `[E per M4 hand-off]`: style-scaled objective weights incomplete (Day-1 warm profiles still rank `investigate` above `form_relationship`), `conflicting_claims` false alarms, false trust claims not rare enough before first Tribal, share-motive serves trust but not sharer benefit, "intent to stir conflict" naming case.

### 7.2 Redundancy / double-counting `[E]`
R1 `connections`+`likeability` appear in `LivingCampRules.profile.social` (consumed by SocialState deltas, activity choice, willingness), again in `ConversationObjectives.profile.social`, and a third time as `SocialExchange.style` labels. R2 `honesty` enters stance (`candor`, `protection_value`), response (`resolve`), and `share_news` scoring. R3 `paratend` enters `info`, `candor`, `guard`, `risk` in one profile plus separate thresholds elsewhere. R4 Style bias is added to profile tendencies *and* as objective bonuses (two additive layers).

### 7.3 Opinions / recommendations (not evidence) `[O]`
O1 Build 5G as a new v10 slice store family (e.g. alliances, plans) beside `objectives`, with append-only rows, owner scoping and rebuildable indexes; do not extend `SocialExchange` keys. O2 Replace per-site style tables with one declarative style profile consumed by a single decision layer, keeping style as preference not gate (directive §4). O3 Make `Leadership`, `Alliances`, `Big moves`, `Interrogation`, `Deception` first-class inputs and retire attribute reads that duplicate derived drives. O4 Keep deterministic keyed-hash tie-breaks, no season RNG, bounded per-owner work (≤6 candidates pattern) to protect mobile performance. O5 Ballots stay out of 5G: produce owner-private vote *intentions* only, mirroring legacy `captureRoundPlan` ("never a second vote-intention store"). O6 Create synthetic 18-contestant fixtures with realistic attribute/style spread (explicitly synthetic) so style/attribute behavior can be tested without the private catalog. O7 Convert legacy test stems (§4) into Lab scenarios before designing tuning numbers.

## 8. Directive §4 style-influence coverage (20 areas)

*Status: verified.*
Present: preferred strategic objectives (§2.4 #2); secrecy and disclosure (§2.4 #1, #3). Weak inputs only (a tendency number exists but no decision layer consumes it for that purpose): social investment, information gathering, risk assessment. Absent (15): alliance formation; desired position within alliances; preferred coalition structure; leadership vs indirect influence; negotiation; persuasion; threat assessment; strategic delegation; target selection; commitment decisions; responses to uncertainty; responses to minority positions; responses to losing influence; adaptation when preferred strategies fail; long-term approaches to winning. `[E]`

## 9. Open questions that need an owner decision `[U]`

*Status: open.*
Q1 Access to the real private catalog for aggregate-only calibration (otherwise all attribute/style calibration remains synthetic). Q2 Whether 5G may add scenario-only Lab fixtures with differentiated attributes. Q3 Clock policy for post-immunity scramble/Tribal day (SPEC §11.2 unresolved). Q4 Whether the 5G contracts target the M5 stack or wait for it to land in `main`.

## Errata (after authenticity review)

*Status: verified.*
- §5: legacy `TribalKnowledgeModel` (owner-scoped knowledge of alliances/deals, `perceivedDanger`) belongs explicitly in category C.
- §8: "secrecy and disclosure: present" holds, but `ConversationObjectives.profile` mis-centres `candor` (−4 at all-5 attributes). `npc_stance` still returns `sincere` at all-5 (guard 0), but neutral `share_information` scores lose 24 and LC/SS reach `withheld` through guard, not honesty. Category C breach semantics (`learnBreach`, `processPostTribalFallout`) must be knowledge-gated.

## 10. Reproduction

*Status: verified.*
Godot: detached worktree of `d37febe`; `grep -rnE "[\"']<key>[\"']" --include=*.gd simulation application tonsai controllers world marooning character_lab persistence`, then manual read of each hit's enclosing function (names above resolved by script). Legacy: read-only clone at `cf894e5`; `wc -l` and method listings per module. No builds, tests, pushes or writes to either legacy repo.
