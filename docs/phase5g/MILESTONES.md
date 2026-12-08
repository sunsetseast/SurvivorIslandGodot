# Phase 5G implementation milestones and handoff

*Status: proposed. Refines the directive's M0–M7 into a dependency-ordered sequence of vertical slices. Nothing here authorizes implementation; each milestone needs owner approval before work starts.*
Baselines: `main` 8568992, `phase5e1-m5` d37febe, legacy `SurvivorIsland2025` cf894e5. Section references follow README.md.

## Mapping to the directive's M0–M7

*Status: proposed.*
| Directive | This sequence |
|---|---|
| M0 Audit | Done in this package (AUDIT.md) |
| M1 Architecture and profiles | P0, then G1 |
| M2 Alliances and commitments | G2 |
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
| **G1** | proposed | StrategyProfile (neutral-centred, single style layer); appraisal; reason log; differentiated Lab fixtures and paired counterfactual mode; Lab trace view; Play and Lab payload split with the number-free test | P0a, P0b | all-5 direction tests; attribute counterfactual tests; number-free payload test; v8/v9 suites unchanged |
| **G2** | proposed | `strategy` store (agreements, player rows); formation, acceptance, loyalty, knowledge-gated breach; alliance moves in existing categories; truth modes | G1 | S1, S2, S7, S10, S32, S33, S35 pass; save and reload continuity |
| **G3** | proposed, experimental | Vote-context provider (empty in Play), Lab vote context and season driver; vote intentions; plans, pitches, viability, leaks and decoys | G2 | scenarios S3–S6, S8, S9, S11–S19, S23, S25, S26, S30; determinism |
| **G4** | proposed | Delegation tasks and reports; NPC-to-NPC agendas for all new objective types; threat and adaptation | G3 | S20–S22, S24, S27, S28; reason coverage 100% |
| **G5** | proposed | Natural-season batch, outcome predicates, style coverage and blind classification, mobile performance, save certification, qualitative authenticity sign-off; journal if approved | G4 | acceptance criteria in ARCHITECTURE.md §14 |
| **F** | future dependency | Phase 5H idols; Phase 6 challenges and immunity (real vote-context provider); Phase 7 Tribal ballots, swaps, merge and jury | G5 | per ARCHITECTURE.md §16 |

P0a and P0b come first because later work inherits their behavior and measurements. G1 comes before alliances because every later behavior reads the profile and the trace. G3 is the first milestone that needs the Lab-only vote fixture. Play Mode ships nothing that depends on a vote context (open decision 1).

## Owner gates

*Status: owner-approved (directive rules) and open (milestone approvals).*
Approval is needed to start each of G1–G5, to decide the open items in README.md, and before any merge. No production deployment, no change to approved attributes or style assignments, and no change to v8 or v9 saves is part of any milestone.

## Handoff to the implementing team

*Status: proposed.*
1. **Read in order:** README.md, AUDIT.md (§2, §6), ARCHITECTURE.md (§1–§3, §11), STYLE_AND_SCENARIOS.md Part 1 §A and §F, ARCHITECTURE.md §21.
2. **Starting points in code (verified in AUDIT.md):** `simulation/conversation_objectives.gd` (profile, candidates, evaluate), `simulation/social_initiative.gd`, `simulation/conversation_flow.gd` (npc_stance, cite evidence), `simulation/conversation_select.gd`, `simulation/conversation_moves.gd`, `simulation/conversation_memory.gd`, `simulation/conversation_slice.gd` (state, `objectives` key), `simulation/conversation_lab*.gd`, `simulation/conversation_slice_save.gd`, `simulation/conversation_island_save.gd`.
3. **Rules:** deterministic, owner-scoped, bounded; no season RNG; one additive v10 slice key; do not touch v8, v9, the snapshot or the size limits; no contestant ids or names in decision code; never put private catalog data, likenesses or credentials in the repository; extend existing systems.
4. **First slice checklist:** neutral profile with all tendencies 0 at all-5; style cap as a fraction of the full range; reason codes stored; Lab fixtures that pass the catalog validator; Play payload allowlist test; Lab import lint.
5. **Evidence discipline:** record exact commands, commit and results; headless or desktop timing is not iPhone acceptance; do not describe planned behavior as implemented.
6. **Known unresolved items:** see README.md risks and ARCHITECTURE.md §20.
