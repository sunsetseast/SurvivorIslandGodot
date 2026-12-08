# Phase 5G decision register

*Status: proposed unless marked owner-approved or open. Owner fields name roles. `D-O*` entries come from authenticity review, `D-F*` from engineering, `D1`–`D3` from integration and the owner.*

| id | decision | by | status |
|---|---|---|---|
| D1 | Design-only package on docs/phase5g-strategic-intelligence off main 8568992, draft PR into main | Integration | proposed |
| D2 | Audit baseline for Godot social systems = phase5e1-m5 d37febe (not merged; experimental) | Integration | proposed |
| D3 | Approved Gameplay Style assignments and 27 attributes are fixed inputs | Owner | owner-approved |
| D-O1 | Style behavior spec = STYLE_AND_SCENARIOS Part 1 §A: tendency table over all 20 directive §4 areas + per-style narratives; styles bias, never gate; names/assignments/27 attributes unchanged | Authenticity review | proposed |
| D-O2 | Lying frequency driven by honesty/deception, not style; neutral profile sincere by default; Lethal Charmer biases to withholding/vague promises, not false statements (fixes candor<0 at all-5s) | Authenticity review | conceded in part (step 5): effect claim withdrawn (all-5 is sincere); fix adopted via D-F5 |
| D-O3 | Distinct agreement kinds (pair, pact, vote_agreement, pledge, final_n, inferred coalition) with per-member private expressed/accepted/actual/perceived commitment; objective history Lab-only | Authenticity review | amended (step 5): inferred coalition = T4 belief, not an agreement row (D-F15) |
| D-O4 | Pre-immunity plans are hypothetical; failed conditions -> moot, never broken; plans hold intentions only, no ballots | Authenticity review | proposed |
| D-O5 | Lab-only VoteContext fixture (eligible targets, immunity holder, injected tally) required to validate 19 of 31 sec-19 scenarios; replaced later by Phase 6/7 authority | Authenticity review | agreed (D-F3); amended: needs Lab SeasonDriver and vote-intention store (D-O12, D-O13) |
| D-O6 | Mistakes are belief/weight errors with logged reasons, never random flips; Wildcard unpredictability = wider option set, no RNG; legacy random style weights do not migrate | Authenticity review | proposed |
| D-O7 | memory, fortitude, focus get light strategic meanings in 5G; leader and aggression become distinct strategic inputs (STYLE_AND_SCENARIOS Part 1 A.4) | Authenticity review | amended (step 5): memory = comparison horizon, not storage (D-F8) |
| D-O8 | STYLE_BIAS retune: Power Player no risk bias, Competitive risk 0 + contribution weight, Lethal Charmer share_information down / learn_trust up | Authenticity review | proposed |
| D-O9 | Exploit countermeasures X1-X16 are required architecture constraints (STYLE_AND_SCENARIOS Part 1 §D) | Authenticity review | proposed |
| D-O10 | Scramble clock: bounded window of private-conversation slots between immunity and Tribal; Held may pause but never adds slots | Authenticity review | open (owner, AUDIT Q3) |
| D-O11 | Mistake frequency targets (e.g. 30-60% of eliminated unaware they were targeted) as Lab calibration goals | Authenticity review | open (owner) |
| D-F1 | Single StrategyProfile layer replaces profile/STYLE_BIAS/OBJECTIVE_BIAS; all tendencies 0 at all-5 attributes; style contribution bounded (<=40% of the full tendency range); no gates; Wildcard = wider option set, no RNG (ARCH §2.2) | Engineering | proposed |
| D-F2 | New v10 slice key `strategy` {agreements, plans, tasks} beside `objectives`; append-only, owner-scoped, compacted at day close; no SocialExchange keys; no v8/v9 change (ARCH §3, §11) | Engineering | proposed |
| D-F3 | VoteContextProvider interface: Play returns {} (all plans hypothetical); Lab-only LabVoteContext with optional injected tally delivered as objective_event rows to attendees; no ballot engine; Phase 6/7 replace provider (accepts D-O5) | Engineering | proposed |
| D-F4 | Objectives stay the only strategic scheduler; 8 new objective types feed existing initiative; MAX_OPEN 4 only during live vote context (ARCH §8) | Engineering | proposed |
| D-F5 | Truth modes additive (false, cover, vague); lie frequency = incentive vs honesty_cost; deception = detection resistance only; neutral sincere; LC biases vague/withheld (accepts D-O2 fix; corrects its stated effect: all-5 returns sincere today) | Engineering | proposed |
| D-F6 | Determinism: no season RNG in 5G; keyed-hash near-tie breaks only; every decision stores compact reason codes + evidence ids, full breakdown Lab-only | Engineering | proposed |
| D-F7 | PlayView allowlist payload with no numeric fields except `step` (CI-enforced); separate LabView behind the Lab gate, import-linted | Engineering | proposed |
| D-F8 | memory/fortitude/focus = light strategic inputs; memory modulates comparison horizon, not storage (accepts D-O7 with this change) | Engineering | proposed |
| D-F9 | leader = proposal acceptance + visible-leadership threat input; aggression = pressure tactics + resentment cost; kept separate | Engineering | proposed |
| D-F10 | Strategic player moves extend existing ConversationMoves categories (move/read/relationships/person); no new "Plan" chip (label change is an owner choice) | Engineering | proposed |
| D-F11 | Differentiated synthetic Lab fixtures (varied per-style templates, 3 per style, paired one-attribute counterfactuals); uniform fixture kept for M1-M4 baselines | Engineering | proposed |
| D-F12 | Held unchanged (k=0, 20-tick charge per fresh beat, not in shared worlds); scramble slot window per D-O10 is implementable, owner-open | Engineering | proposed |
| D-F13 | P0 before 5G code: M4 residual fixes (Day-1 bonding priority, conflicting_claims, stance) and the deferred M4 perf pass | Engineering | proposed |
| D-F14 | Breach/betrayal consequences and source-burning damage apply only to owners with firsthand/told evidence | Engineering | proposed |
| D-F15 | Inferred coalitions are T4 beliefs, not agreement rows; journal is a derived player-only projection, never stored | Engineering | proposed |
| D-O12 | Add owner-private vote-intention rows strategy.intents[owner] {vote_ctx,target,firmness,told[],status,why}; supporter intention independent of planner's guess (STYLE_AND_SCENARIOS Part 2 R1) | Authenticity review | proposed |
| D-O13 | Lab-only SeasonDriver (seeded immunity, tally from intentions, elimination, memory rows) is the only vote-resolution code; per-outcome predicates + diversity bounds for O1-O13 (R2) | Authenticity review | proposed |
| D-O14 | Style cap = absolute fraction of full tendency range (style must show at all-5); style coverage test adds pairwise distinctness, blind classification with ceiling, per-style hooks for the 5 uncovered areas (R3-R5) | Authenticity review | proposed |
| D-O15 | Lie/lie-detection graded by evidence, never a deterministic attribute threshold; Play-only substitutes for vote-dependent dynamics; "before first Tribal" from day window (R6-R7) | Authenticity review | proposed |
| D-F16 | Added owner-private `strategy.intents` (per vote context: target, firmness, told) as the only source for Lab tallies and Phase 7 final intentions (accepts R1) | Engineering | proposed |
| D-F17 | Lab-only `SeasonDriver` is the only 5G vote-resolution code; per-outcome predicates, upper bounds, seed diversity (accepts R2) | Engineering | proposed |
| D-F18 | Play-only substitutes for vote-dependent mechanics; "early season" = day window, not vote-context presence; owner question on alliances in Play Mode before votes (accepts R7) | Engineering | proposed |
| D-F19 | Lie detection requires own contradicting evidence; graded suspicion confidence; never guaranteed either way (accepts R6) | Engineering | proposed |
| D-F20 | Player agreement rows use a separate schema without NPC-only fields; `ref` token lint-contained (accepts R9) | Engineering | proposed |
| D-F21 | Review items R1-R14 all accepted; none rejected as technically wrong (ARCH §21) | Engineering | proposed |
