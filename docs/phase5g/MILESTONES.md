# Phase 5G implementation milestones and handoff

*Status: proposed. Refines the directive's M0–M7 into a dependency-ordered sequence of vertical slices. Nothing here authorizes implementation; each milestone needs owner approval before work starts.*
Baselines: `main` 8568992, `phase5e1-m5` d37febe, legacy `SurvivorIsland2025` cf894e5. Section references follow README.md.

## Mapping to the directive's M0–M7

*Status: proposed.*
| Directive | This sequence |
|---|---|
| M0 Audit | Done in this package (AUDIT.md) |
| M1 Architecture and profiles | P0, then G1 |
| M2 Alliances and commitments | G2 (G2a group conversations, G2b alliances from arrival, G2c journal) |
| M3 Plans and negotiation | G3 |
| M4 Strategic work and delegation | G4 |
| M5 Conversation and player experience | integrated per milestone (moves and payload arrive with each slice); G5 completes it |
| M6 Laboratory | G1 (fixtures, trace), G3 (vote fixture and driver), G5 (batch) |
| M7 Validation and integration | G5 |

## Dependency order

*Status: proposed (future-dependency steps marked).*
| Step | Tag | Content | Depends on | Exit evidence |
|---|---|---|---|---|
| **P0a** | proposed, prerequisite | M4 residual fixes: Day-1 bonding priority over investigation, `conflicting_claims` false alarms, neutral-centred candor, remaining false-claim rarity | M4/M5 merged or an approved base branch | existing M4 tests plus new cases; transcripts re-reviewed |
| **P0b** | proposed, prerequisite | Deferred M4 performance pass on the Web export (per-tick cost, save size, reindex time) | M5 stack | measured baseline recorded |
| **G1** | proposed | StrategyProfile (neutral-centred, single style layer); appraisal; reason log; differentiated Lab fixtures and paired counterfactual mode; Lab trace view; mistake reason codes; intake of aggregate calibration figures when received; Play and Lab payload split with the number-free test | P0a, P0b | all-5 direction tests; attribute counterfactual tests; number-free payload test; v8/v9 suites unchanged |
| **G2a** | proposed | Group conversations on the existing exchange: `live.others[]`, presence tiers, `heard_as`, per-listener truth and detection, turn-taking, labelled speakers and everyone/one-person menu targets (ARCHITECTURE.md §10.6). 1:1 fallback | G1 | S38–S46; 1:1 transcripts byte-identical; per-move NPC beats ≤3 |
| **G2b** | proposed | `strategy` store (agreements, player rows); alliances and hypothetical vote talk from arrival; formation, acceptance, loyalty, knowledge-gated breach; "Make a Move" rows with the Plan subcategory; truth modes; group pitches. **Lab acceptance first, then the Play flag is enabled** (D-OWN4) | G2a | S1, S2, S7, S10, S32, S33, S35, S47 pass in the Lab, then in Play with the Play-only substitutes; save and reload continuity; no real vote commitment or deadline in Play |
| **G2c** | proposed | Journal "What I Know": derived on demand, six sections, feature-flagged; last slice so it cannot delay the core simulation (ARCHITECTURE.md §10.4) | G2b | S48; truth-diff test; no new store; journal never inside the sim step |
| **G3** | proposed, experimental | Vote-context provider (empty in Play), Lab vote context and season driver; vote intentions; plans, pitches, viability, leaks and decoys; **strategic time-window pacing study** with no conversation counter (D-OWN5) | G2b | scenarios S3–S6, S8, S9, S11–S19, S23, S25, S26, S30, S49; determinism; pacing report with frustration proxy 0 |
| **G4** | proposed | Delegation tasks and reports; NPC-to-NPC agendas; **NPC-only group conversations in the physical world (required for final 5G acceptance, D-OWN14)** for all new objective types; threat and adaptation | G3 | S20–S22, S24, S27, S28; reason coverage 100% |
| **G5** | proposed | Natural-season batch, outcome predicates, style coverage, controlled comparisons C1–C6, anti-stereotype checks, mistake classification reports (S50), mobile performance, save certification, qualitative authenticity sign-off; plan for the private-environment final validation | G4 | acceptance criteria in ARCHITECTURE.md §14 |
| **V** | proposed, outstanding | Final validation on the actual approved 18 contestants inside the authorized private environment, with aggregate calibration received through the established private-asset workflow | G5 and private-environment access | per-contestant behavior review; real-cast calibration recorded |
| **F** | future dependency | Phase 5H idols; Phase 6 challenges and immunity (real vote-context provider); Phase 7 Tribal ballots, swaps, merge and jury | G5 | per ARCHITECTURE.md §16 |

P0a and P0b come first because later work inherits their behavior and measurements. G1 comes before alliances because every later behavior reads the profile and the trace. **G2 is not Lab-only (D-OWN4):** alliances, relationships, hypothetical vote talk and group conversations are validated in the Lab first and then enabled in Play Mode, with the Play-only substitutes standing in for votes. G3 is the first milestone that needs the Lab-only vote fixture, and the one that studies the time window.

**Journal placement.** The journal is G2c: its distinctive rows (the player's agreements, told plans, who heard what) exist only after G2a and G2b, and it is a feature-flagged last slice so it can slip without blocking anything else (D-OWN7). **Group conversations** are G2a, ahead of alliances, because group pitches and pacts depend on them; the 1:1 fallback is ARCHITECTURE.md §10.6.7.

## Owner gates

**G2 entry criteria (D-F49, from the G1 review):** style-aware candidate generation and a framing chooser, so a style chooses who, how and when rather than only reranking a fixed candidate pool (L1); listener-side graded detection, vote-intention rows, per-style minority, failure and long-term hooks and a mistake-frequency check (L6); the legacy style layer retired (L2); a build stamp and the version fence before any new state (L7).

*Status: owner-approved. The owner approved the architecture at commit 57a8729 and authorized only P0a, P0b and G1 (D-OWN11). G2 and later need separate approval. After P0 and G1 a gate report is required: implementation summary, exact commit and draft PR, controlled comparisons, style differentiation and attribute utilization evidence, representative decision traces, performance measurements, save compatibility evidence, known limitations, remaining integration risks and a recommended next milestone.*
The owner has answered every earlier question (README.md, D-OWN1–D-OWN10) and approved the architecture with six clarifications (D-OWN11–D-OWN17). Only P0a, P0b and G1 may start; G2 needs separate approval, and any merge needs approval. The time-window pacing study (G3) must report before any permanent timing system is proposed.

## Handoff to the implementing team

*Status: proposed.*
1. **Read in order:** README.md, AUDIT.md (§2, §6), ARCHITECTURE.md (§1–§3, §11), STYLE_AND_SCENARIOS.md Part 1 §A and §F, ARCHITECTURE.md §21.
2. **Starting points in code (verified in AUDIT.md):** `simulation/conversation_objectives.gd` (profile, candidates, evaluate), `simulation/social_initiative.gd`, `simulation/conversation_flow.gd` (npc_stance, cite evidence), `simulation/conversation_select.gd`, `simulation/conversation_moves.gd`, `simulation/conversation_memory.gd`, `simulation/conversation_slice.gd` (state, `objectives` key), `simulation/conversation_lab*.gd`, `simulation/conversation_slice_save.gd`, `simulation/conversation_island_save.gd`.
3. **Rules:** deterministic, owner-scoped, bounded; no season RNG; one additive v10 slice key; do not touch v8, v9, the snapshot or the size limits; no contestant ids or names in decision code; never put private catalog data, likenesses or credentials in the repository; extend existing systems.
4. **First slice checklist:** neutral profile with all tendencies 0 at all-5; style cap as a fraction of the full range; reason codes (including mistake reason codes) stored; Lab fixtures that pass the catalog validator; Play payload allowlist test; Lab import lint; no conversation-counter constant anywhere (lint).
5. **Evidence discipline:** record exact commands, commit and results; headless or desktop timing is not iPhone acceptance; do not describe planned behavior as implemented.
6. **Known unresolved items:** real-cast calibration and the final validation in the private environment (outstanding); the Lab pacing study; risks in README.md. No owner decision is open.
