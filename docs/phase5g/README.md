# Phase 5G preparation: strategic intelligence, alliances and gameplay styles (design only)

*Status: proposed. Design and documentation only; no code, tests, workflows or saves are changed by this package.*

Status tags used in every document: **verified** (existing implementation, cited to file and function), **owner-approved** (directive or recorded owner decision), **proposed** (this package), **future dependency** (needs a later phase), **experimental** (v10 pathway or Lab evidence), **open** (needs an owner decision).

## Baselines (exact)

*Status: verified.*
| Item | Value |
|---|---|
| `main` (docs branch base) | `8568992c1d1d90ea0c67ddda02530bfac0bb38ef` |
| Godot social and conversation baseline (read-only) | `phase5e1-m5` @ `d37febe3d09b7c78c3e5b9683d867a467242474e` (not merged; experimental pathway) |
| Related, untouched | M4 `phase5e1-m4` @ `632fd8c` (PR #32); PR #33 (M5); PR #35 (5B.4); art registry PR #34 |
| Legacy reference (read-only) | `sunsetseast/SurvivorIsland2025` @ `cf894e578d77fce1e588d793dfc8d14f61ec7628` |
| Private catalog | Not available to this work; every staged catalog is a uniform technical fixture. Aggregate-only figures are authorized through the established private-asset workflow and have not yet been received. No private contestant data appears in this package. |

## Files

*Status: proposed.*
| File | Contents |
|---|---|
| [AUDIT.md](AUDIT.md) | Verified baseline audit, legacy audit, migration matrix, current attribute utilization |
| [STYLE_AND_SCENARIOS.md](STYLE_AND_SCENARIOS.md) | Gameplay Style behavior, alliance/planning authenticity, exploits, mistakes, scenario catalog, review of the architecture |
| [PLAYER_EXPERIENCE.md](PLAYER_EXPERIENCE.md) | Conversation capabilities, alliance interactions, player-facing information, mobile presentation |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Decision architecture, data, alliances, plans, delegation, privacy, persistence, Lab, testing, acceptance, performance, integration contracts, proposed attribute utilization |
| [DECISIONS.md](DECISIONS.md) | Decision register (owner-approved, proposed, open) |
| [MILESTONES.md](MILESTONES.md) | Dependency-ordered implementation sequence and handoff |
| IMPL_BASELINE.md | Verified implementation baseline, branch dependencies, shared files, expected conflicts, reconciliation (lives on the implementation branch `phase5g-g1`, not in this docs-only PR) |

Section references: `A§n` = AUDIT.md section n; `S§x` = STYLE_AND_SCENARIOS.md Part 1 section x; `PX§n` = PLAYER_EXPERIENCE.md section n; ARCHITECTURE.md refers to itself as `§n`. Review items `R1`–`R14` are in STYLE_AND_SCENARIOS.md Part 2 and resolved in ARCHITECTURE.md §21.

## Findings (verified)

*Status: verified.*
1. The baseline has a strong social substrate (directed opinions, owner-scoped claims and memory with four tiers, deterministic initiative, six objective types, v10 persistence) but **no alliance, plan, negotiation, delegation, vote, idol, immunity or Tribal Council system** (A§1, A§2.3, A§2.7).
2. **Gameplay Styles are read in four places** and only bias objective ranking and a few disclosure choices. Of the 20 directive style areas, 2 are present, 3 are weak inputs, 15 have no implementation (A§2.4, A§8).
3. **Attribute use today:** 10 behavioral in the social layer, 10 behavioral only in camp or physical code, 1 cosmetic (Aggression), 6 never read (Memory, Puzzles, Fortitude, Idol hunting, Idol sharing, Fishing). Leadership has no social reader (A§6).
4. A memory weighting function exists but is not wired (A§2.4, A§6).
5. The Conversation Laboratory and its fixtures use uniform ratings, so no automated test can show style or attribute differences (A§2.8, A§7.1 G9).
6. Legacy SurvivorIsland2025 contains substantial strategic work. It migrates by rules and scenarios, not structure (A§4, A§5).

## Architecture in brief (proposed)

*Status: proposed.*
- **Extend, do not duplicate:** objectives stay the single strategic scheduler feeding the existing initiative; memory stays the single knowledge store; opinions stay in the social state.
- **One decision pipeline** per contestant (knowledge view, appraisal, candidates, utility, choice, reason) over a single neutral-centred StrategyProfile that combines the 27 attributes with a bounded Gameplay Style layer. No gates, no random flips.
- **One additive v10 slice key, `strategy`:** per-owner agreements, vote intentions, plans, delegated tasks. v8, v9 and the snapshot are untouched.
- **Intentions, never ballots.** A vote-context provider is empty in Play Mode; a Lab-only fixture and season driver supply votes for validation until challenge and Tribal authority exist.
- **Privacy:** truth modes (sincere, withheld, vague, cover, false), evidence-gated lie detection, knowledge-gated breach consequences, an allowlist number-free Play payload separated from the Lab payload.
- **Lab:** differentiated synthetic fixtures, paired counterfactuals, scenario catalog S1–S50, a natural-season batch, reason traces, controlled comparisons.
- **Owner-directed features:** alliances form in Play Mode from arrival with hypothetical vote talk (D-OWN4); group conversations with 2–3 NPCs on the existing exchange (D-OWN2); a limited strategic time window with no conversation counter (D-OWN5); mistakes without quotas, classified and measured as diagnostics (D-OWN6); a lightweight "What I Know" journal on existing memory (D-OWN7); "Make a Move" stays primary (D-OWN8); no forced balance (D-OWN9).

## Major decisions

*Status: proposed.*
See [DECISIONS.md](DECISIONS.md). Highlights: single style layer neutral at all-5 ratings (D-F1); additive `strategy` store (D-F2); provider-based vote context with Lab-only fixture (D-F3); lie frequency driven by honesty, detection resistance by deception (D-F5); player-owned agreement rows use a separate schema (D-F20); prerequisite fixes before any 5G code (D-F13); group conversations extend the existing exchange (D-F22–D-F24); the journal is a derived projection (D-F25); no slot counter (D-F26); no mistake quota (D-F27); diagnostics instead of forced balance (D-F28). Owner decisions are D-OWN1–D-OWN10.

## Owner decisions

*Status: owner-approved.*
**Open owner decisions: 0.** The owner answered all seven earlier questions in a written directive on Dec 8, 2026 (records D-OWN1–D-OWN10 in DECISIONS.md; summary in ARCHITECTURE.md §20):
1. Alliances ship in Play Mode before votes exist: yes, from arrival; vote talk stays hypothetical; real vote commitments, eligibility and deadlines wait; Lab first, then Play (D-OWN4).
2. Scramble: a limited strategic time window, no slot or conversation counter (D-OWN5).
3. Mistakes: no quota; classify and measure as diagnostics (D-OWN6).
4. Journal: yes, lightweight, six sections, on existing memory (D-OWN1, D-OWN7).
5. Terminology: keep "Make a Move"; Plan only as a contextual subcategory (D-OWN8).
6. Balance: no forced balance; six controlled comparisons; the anti-stereotype ceiling becomes a diagnostic (D-OWN9).
7. Catalog: aggregate-only access authorized through the established private-asset workflow; synthetic profiles until then (D-OWN10).
Also owner-approved: group conversations are required (D-OWN2) and italic tone notes are accepted for now (D-OWN3).

**Outstanding (not decisions):** real-cast calibration and the final validation on the actual 18 contestants inside the private environment; the Lab pacing study that precedes any timing system.

**Approval status:** the owner approved this architecture at commit `57a8729` with six clarifications (D-OWN11–D-OWN17, ARCHITECTURE.md §22) and authorized only P0a, P0b and G1. G2 and later need separate approval; nothing is merged or deployed. Implementation baseline: IMPL_BASELINE.md.

## Milestone sequence

*Status: proposed.*
P0 (M4 residual fixes, M4 performance pass) → G1 (profile, fixtures, trace, calibration intake) → G2 (G2a group conversations, G2b alliances from arrival with Lab acceptance then a Play flag, G2c journal) → G3 (plans, Lab vote context and driver, time-window pacing study) → G4 (delegation, NPC agendas) → G5 (validation, comparisons, diagnostics) → private-environment final validation → future phases. Details and exit evidence are in [MILESTONES.md](MILESTONES.md).

## Risks and limitations

*Status: proposed.*
- The real contestant catalog was unavailable: real-cast calibration is outstanding, and per-contestant behavior is unverified until the final validation inside the private environment; all validation until then uses synthetic profiles.
- The target systems depend on the unmerged M3–M5 stack; contracts may shift if that stack changes.
- Performance and save-size figures are design targets, not measurements; the deferred M4 performance pass must run first. Headless and desktop timings are not iPhone evidence.
- Several mechanics only become fully meaningful with Phase 6/7 authority (votes, immunity, Tribal); Play-only substitutes are proposed and partly speculative.
- Legacy test counts cited in the audit come from legacy documentation and were not re-run.
- Nothing in this package has been built or tested; every behavior is a proposal until implemented.

## Directive §25 deliverables index

*Status: proposed.*
| # | Deliverable | Location |
|---|---|---|
| 1 | Verified current implementation audit | AUDIT.md §2 |
| 2 | Exact repository and branch references | README.md (baselines), AUDIT.md §0 |
| 3 | Legacy strategic migration matrix | AUDIT.md §4–§5 |
| 4 | Attribute Utilization Matrix | AUDIT.md §6 (current), ARCHITECTURE.md §17 (proposed) |
| 5 | Gameplay Style behavioral specification | STYLE_AND_SCENARIOS.md Part 1 §A |
| 6 | Individual contestant decision architecture | ARCHITECTURE.md §2, §9 |
| 7 | Alliance and commitment specification | ARCHITECTURE.md §4; STYLE_AND_SCENARIOS.md §B |
| 8 | Strategic planning and negotiation specification | ARCHITECTURE.md §5; STYLE_AND_SCENARIOS.md §C |
| 9 | Strategic delegation specification | ARCHITECTURE.md §6 |
| 10 | Information privacy and deception contracts | ARCHITECTURE.md §7 |
| 11 | NPC initiative and objective integration | ARCHITECTURE.md §8 |
| 12 | Conversation capabilities and player experience | PLAYER_EXPERIENCE.md; ARCHITECTURE.md §10 |
| 13 | Proposed data structures and state ownership | ARCHITECTURE.md §3 |
| 14 | Persistence and save migration strategy | ARCHITECTURE.md §11 |
| 15 | Strategic Intelligence Laboratory proposal | ARCHITECTURE.md §12 |
| 16 | Scenario catalog | STYLE_AND_SCENARIOS.md §F |
| 17 | Behavioral testing methodology | ARCHITECTURE.md §13 |
| 18 | Measurable acceptance criteria | ARCHITECTURE.md §14 |
| 19 | Performance risk assessment | ARCHITECTURE.md §15 |
| 20 | Future gameplay integration contracts | ARCHITECTURE.md §16 |
| 21 | Dependency-ordered implementation milestones | MILESTONES.md |
| 22 | Owner decisions (all answered; 0 open) | README.md, ARCHITECTURE.md §20, DECISIONS.md |
| 23 | Known risks, limitations and unresolved questions | README.md, AUDIT.md §7 and §9 |
| 24 | Implementation handoff | MILESTONES.md (Handoff) |
