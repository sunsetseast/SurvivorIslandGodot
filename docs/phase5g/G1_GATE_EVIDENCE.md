# Phase 5G G1 gate evidence

> **Gap pass (Dec 8, after the owner declined approval).** Resolution of the closeout items so far:
>
> | Item | Status |
> |---|---|
> | 1 style-aware opportunities | done (D-F52): shared pool with approaches, style salience and timing; universal access tested; midpoint A 4, B 2, C 3 distinct of 6 (G1_GAP_REREVIEW.md) |
> | 2 attribute effects | done for aggression, deception, memory under (a) and (d); honesty under (a) only, (d) is a documented G2 dependency |
> | 3 strategic diversity comparisons | done: six styles x four profiles x three situations, plus wide-spread fixture (w): distinct of 6 = A 4, B 2, C 3 (same as midpoint); dominance (w) top 233 per mille, 14 of 17; see G1_GAP_REREVIEW.md §7 |
> | 4 evaluate indexing and perf rerun | done (D-F54): behavior-identical (state, engine and decision-trace hashes equal at days 4/9/14); idle paired perf: day-39 boundary mean 1.95 vs baseline 1.81 ms, p95 5.93 vs 6.29; all-owner evaluate still above baseline at days 4/14 (+60%), see G1_GAP_REREVIEW.md §4; Web timing not run |
> | 5 build stamp and version fence | done (D-F53), tested |
> | Competitive vector | nudges added (initiative, confrontation), useful_partner and direct salience; useful_partner and rivals_circle revived by D-F55 (dedup keyed on approach), see G1_GAP_REREVIEW §8 |
> | SS cool-down, wider autonomy | dropped (optional) |
> | Listener-side detection, vote-intention rows | G2a items by design |
>
> Sections below describe the pre-gap-pass state where they differ.

*Status: implemented, reviewed (authenticity review M1 to M7 resolved) and verified on draft PR #37 (`phase5g-g1`, stacked on `phase5e1-m5` d37febe). G2 is not started (D-OWN11). Calibrated against owner-private aggregates, Dec 8 (principles only; no figure from them appears in code, tests, docs or this report). All fixtures are synthetic.*

## 1. Summary, commit and PR
- **PR:** https://github.com/sunsetseast/SurvivorIslandGodot/pull/37 (draft, base `phase5e1-m5`, not merged). Commits: P0 `9574df1`, G1 code `7c7621f`, G1 docs `deda741`, review fixes `6831d08` (code, tests, evidence tools), then one docs commit with this report (the final head). CI on deda741 was green (Character Lab 48150593097, Web Preview 48150593490, Tonsai Camp 48150593223); CI on the final head is listed on the PR.
- **G1a (profile):** `simulation/strategy_profile.gd`. One channel per attribute (17 strategic channels; 10 task-specific attributes deliberately unused). Each channel is the deviation from the season's **frozen** cast anchor (median and spread of the full loaded cast, computed once when the conversation layer attaches to the season; D-F44), plus a bounded absolute part only for honesty, deception and awareness (D-F37). One style layer with a single cap: every style component is at most 60 points (D-F46).
- **G1b (decision core):** `strategy_appraisal.gd` (owner's own edges, memory and beliefs only; threats with reasons; suspicion kept apart from proof; possible-stirrer discount; a contradicted claim clears; hypothetical target never acted on) and `strategy_decision.gd` (one channel term per decision, situational terms, capped style preference, targeted pressure responses damped by resilience, mistake reason codes, speaker-side sharing motive, speaker-belief-only disclosure stance with willingness and ability separate). Candidate generation is unchanged (L1).
- **G1c (evidence):** `tests/strategy_g1_test.gd` (83 checks, registered in `ci/test-simulation.sh`), `tools/strategy/g1_evidence.gd`, `tools/strategy/g1_review_evidence.gd` (M1 to M7 traces), `tools/strategy/g1_savecompat.gd`, `tools/strategy/p0a_evidence.gd` (speaker labels fixed), `tools/strategy/p0b_baseline.gd` (performance).
- **Decisions:** D-F37 to D-F51 (`docs/phase5g/G1_DECISIONS.md`; also in DECISIONS.md on PR #36).

## 2. Review resolution (M1 to M7)
| Item | Fix | Evidence |
|---|---|---|
| M1 anchor uses other contestants' live ratings | Anchor frozen once per season (full cast, status ignored), hash kept on the season object and shown in every trace; Lab fixtures re-anchor explicitly (D-F44) | Test: every other contestant's ratings set to 1 and one eliminated, the unchanged contestant's channels are identical; an explicit re-anchor does change them. Two casts, same ratings (§3.4) |
| M2 traces show no inputs | Input manifest on every trace: memory rows (id, channel, source, day), own edges read, anchor hash, "all inputs owner==speaker: yes" (D-F45) | Tests: claim true vs false in host state gives identical decision, reasons and Play text; same host truth with the claim not heard changes the decision; every manifest is owner-only. Paired traces §4.2 |
| M3 stance unevidenced, Part D contradiction | Root cause: the P0a evidence tool read the history's NPC flag inverted, so "Honestly? Dana." was the *player's* scripted answer labelled as the NPC (D-F50). Tool fixed; transcripts regenerated post-G1 and match the corrected doc. Seven stance traces added | §4.3; `P0A_TRANSCRIPTS.md` §3 |
| M4 within-style flatness; style prefs uncapped | One cap (60) for nudges, preferences and pressure responses; D-O8 retune applied (no PP/CO risk nudge; LC has no share preference and leans to learning trust); share base 340 (D-F46) | One style, four attribute profiles, seven days, four situations (§3.2) |
| M5 distinctness overstated; discredit at clamp | Discredit payoff scales with believed threat (min(threat, 400) / 6, then payoff appetite), no longer at a clamp; second and third situations added; claim reworded (§3.1) | Test: in situation A the four styles that converged in Part B choose four different actions (people-reader profile). §3.3 |
| M6 Play text exposes motives | Play view is a generic label of the open activity; motives Lab-only; no Play surface shows it in G1 (D-F47) | CI test in `strategy_g1_test` (registered in `ci/test-simulation.sh`): the Play vocabulary and every Play view from the two-day autonomy run contain none of rival, threat, pressure, wary, weaken, protect, friend, distrust, suspect, target, ally, stir |
| M7 adaptation not demonstrated | Pressure is a state that clears on a contradicting report; targeted SG/LC pressure responses (D-F48) | Test: all six styles change choice on Day 4; at least five resume on Day 6. Sequences §3.5 |

## 3. Controlled comparisons and style/attribute evidence
Fixtures: (a) all attributes 5 across six styles; (b) one attribute at a time low/high; (c) conflicting tendencies; (d) a compressed synthetic band (every attribute 7 to 9 in a fixed pattern, chosen without reference to any population figure). Seed 42 pinned; relationship, information and game-stage contexts run separately.

| Comparison | Result |
|---|---|
| C1 identical situation, different styles | Mixed, stated honestly. In the original Day-6 situation (Part B) two of six styles diverge (Social Genius bonds, Shadow Strategist investigates) and the other four pass the sighting on. In situation A (pressure, no shareable sighting) all four of those diverge with a people-reader profile, but Power Player, Competitive and Wildcard converge on investigating at the midpoint profile. In situation B (claim from a possible stirrer plus a fresh sighting) 11 of 12 runs share; style changes the reason and the weight, not the action |
| C2 same style, different attributes | §3.2: within one style, attribute profiles change the seven-day mix (strongest for Social Genius and Shadow Strategist); for some styles the people-reader and paranoid-schemer profiles leave the sequence unchanged |
| C3 preferred approach not viable | Shadow Strategist with no owned evidence does not investigate; the trace records `preferred_not_viable investigate` and the chosen alternative. Adaptation over time is §3.5 |
| C4 legitimate information only | Another contestant's private memory, edges and host truth leave the owner's scores unchanged; the same fact heard by the owner changes them; paired traces §4.2 |
| C5 autonomy without the player | Two-day run: NPC-to-NPC objectives formed with no player action; NPC sharing on the P0a seeds stays at the P0a level |
| C6 reasons | Every decision carries known reason codes and an owner-only input manifest; every Play view is number-free, channel-free and motive-free |
| C7 determinism | Same seed, identical reason-trace hash; no RNG in profile, appraisal, utility or stance |

### 3.1 Distinctness claim (reworded, M5)
Styles change *how much* a contestant values an option and *why*; with a fixed candidate pool (L1) they often agree on the top action. The evidence shows that styles, attributes and situation all move choices; it does not show six always-distinct strategies, and the owner did not ask for forced separation (clause 5).

### 3.2 One style, four attribute profiles, seven days (M4)
Day 2 a sighting, Day 4 a claim that the third role distrusts the owner, Day 5 a new sighting, Day 6 the claim is contradicted; a minimal consequence is applied after each day. Profiles: midpoint; people-reader (likeability 9, connections 9, alliances 8); interrogator (interrogation 9, awareness 9, likeability 3); paranoid schemer (paranoia 9, honesty 2, deception 9, big move 9). Social Genius:

| Profile | d1 | d2 | d3 | d4 | d5 | d6 | d7 |
|---|---|---|---|---|---|---|---|
| midpoint | bond player | share | bond third | bond third | share | bond player | bond player |
| people-reader | bond player | bond third | bond player | bond third | bond third | share | bond player |
| interrogator | bond fourth | share | bond fourth | investigate player | share | investigate third | investigate third |
| paranoid schemer | bond player | share | bond third | bond third | share | bond player | bond player |

Shadow Strategist: midpoint, interrogator and paranoid schemer mix learn-trust, investigate and share; the people-reader bonds on Days 1, 3 and 7 instead. Power Player: the interrogator learns trust on four days where the other three profiles bond. The paranoid-schemer profile matches the midpoint in every style: paranoia, deception and big move act on interpretation, stance and opportunity value, not on which of these objective types wins (honest limitation; L5).

### 3.3 Second and third situations (M5)
Situation A (Day 6, the claim, no shareable sighting):

| Style | midpoint | people-reader | interrogator |
|---|---|---|---|
| Power Player | investigate third | investigate third | investigate third |
| Competitive | investigate third | bond player | investigate third |
| Wildcard | investigate third | get to know other | investigate third |
| Lethal Charmer | bond fourth (ally) | bond fourth (ally) | investigate third |

Situation B (claim relayed by a source who names two people, plus a fresh sighting): every run shares with the trusted fourth role except Lethal Charmer / people-reader, which bonds with that ally.

### 3.4 Attributes, cast anchor and double counting
- **(a) style-only control:** with every attribute at 5 in an all-5 cast, every attribute channel is 0 and each style's profile equals its nudges.
- **(b) one at a time:** likeability raises bonding, connections raises meeting someone new, interrogation raises learning trust, leader raises sharing with a trusted partner, awareness raises checking conflicting stories, alliances raises deepening a trusted tie, memory extends the recall horizon, paranoia raises the weight of a told claim without changing the evidence set, big move scales the value of an opportunity only when one exists.
- **(c) conflicting tendencies:** high deception with high honesty never lies; low honesty with high deception can protect a trusted subject with a false cover; low honesty with average deception withholds. High risk with low aggression is tolerant but not confrontational; the risk group is capped.
- **Two casts (M1 d):** the same ratings (all 7) read +60 on most channels in an all-5 cast and −30 in the compressed band. This is intended: the anchor is a calibration device, not something NPCs know (D-F44).
- **Double counting:** each attribute feeds at most one channel; no decision sums two channels of a correlated group at full weight; honesty only gates; idol channels feed nothing; campcraft and firemaking stay task-specific.

### 3.5 Adaptation and return, Day 3 → 4 → 6 (M7)
Day 4: a trusted contact (fourth) says the third role distrusts the owner. Day 6: the same contact reports the third role trusts the owner after all.

| Style | Day 3 | Day 4 (claim) | Day 6 (contradicted) |
|---|---|---|---|
| Power Player | bond player | investigate third (threat, pressure) | bond player (resumed) |
| Social Genius | bond player | bond third (repair with the named person) | bond player (resumed) |
| Shadow Strategist | learn trust player | investigate third (threat) | investigate third (does **not** resume) |
| Competitive | bond player | investigate third | bond player (resumed) |
| Wildcard | bond player | investigate third | bond player (resumed) |
| Lethal Charmer | bond player | bond fourth (lean on the ally) | bond player (resumed) |

**Shadow Strategist does not return, by design:** after the contradiction the threat and pressure terms are gone, but its memory now holds two conflicting reports about the same person. Its strong inquiry channel plus its style preference make looking into a conflicting story its top option (trace: inquiry 60, style 60, no threat term). Checking conflicting stories is that style's normal behavior, not residual pressure; whether it should cool down after one look needs an executed-objective loop, which arrives in G2.

### 3.6 Attribute-dominance diagnostic (share of decision movement, per mille; limit 300)
| Fixture | Top attribute | Attributes with an effect | Largest shares |
|---|---|---|---|
| (a) all-5 | interrogation 220 | 12 of 17 | interrogation 220, likeability 209, paranoia 167, connections 133, honesty 128 |
| (d) compressed band | interrogation 247 | 11 of 17 | interrogation 247, paranoia 246, likeability 228, connections 141 |

**Passes under (d).** Zero-effect attributes under (d): focus, idol hunting and idol sharing (reserved for G2+), deception (matters only with low willingness, shown in (c)), memory (horizon tested separately), honesty (nobody in the narrow band crosses the low-willingness gate).

## 4. Traces
### 4.1 Style traces (Lab view; Play view in italics)
- *wants to spend time with someone* — `Social Genius d4: form_relationship third: channel rapport 36; pressure_response 60; style_pref Social Genius 60`
- *wants a private word with someone* — `Power Player d4: investigate third: channel inquiry 20; threat_related 95; pressure_response 60`
- *wants to spend time with someone* — `Lethal Charmer d4: form_relationship fourth: channel commitment 0; pressure_response 60; style_pref Lethal Charmer 60`

### 4.2 Paired traces (M2; Power Player, Day 6, sighting plus claim)
- Claim **true** in host state: `share_information Kip (score 671): channel initiative 40; discredit_rival Dana 41; inform_ally Kip; style_pref Power Player 40 | inputs: #1 firsthand d6, #2 told via Kip d6 | own edges: Kip aff 640 trust 680 | anchor … | all inputs owner==speaker: yes` — Play: *wants to pass on some news*
- Claim **false** in host state: identical line, score and Play text.
- Claim **not heard**: score 630, no discredit term, inputs #1 only.
- Same claim from a **possible stirrer** (the source names two people): score 580, `discredit_rival Dana 10; source_caution Kip possible_stirring`, believed threat 61 instead of 247.
- Without a sighting: not heard → bonds with the player; heard → `investigate Dana: inquiry 20; threat_related 100; pressure_response 60`.

### 4.3 Stance traces (M3; post-G1, speaker beliefs only)
| Case | Stance | Reasons | Line |
|---|---|---|---|
| all 5, trusts subject and listener | sincere | trust in listener | "For what it's worth, I think Dana is solid." |
| listener truly aware of the subject (host truth only) | sincere (unchanged) | trust in listener | same |
| listener suspected by the speaker | withheld | suspects listener raises the bar | "I'm keeping my own read quiet for now." |
| low honesty, high deception, speaker distrusts subject | withheld | low willingness | withheld line |
| low honesty, high deception, trusted subject, wary of listener | false | cover weighed | a plausible low-cost cover |
| low honesty, average deception | withheld | low willingness | withheld line |
| average honesty, high deception | withheld | trust in listener below the bar | withheld line |

No internal lie marker reaches the listener: the false line uses the same family as a sincere one. Regenerated P0a transcripts: in each the NPC asks, the player answers "Honestly? Dana.", and the NPC reacts; the reserved profile's table entry `withheld` is consistent (it never names anyone itself).

## 5. Performance against the P0b baseline
Same tool (`tools/strategy/p0b_baseline.gd`, seed 42), rerun after the review fixes. The baseline tree (`phase5e1-m5` d37febe) and this branch ran at the same time on the same desktop box (headless; not iPhone or Web), so both carry the same contention.

| day | boundary mean ms (base / G1) | p95 ms | max ms | NPC exchange mean ms | evaluate all 18 owners, mean ms | slice save bytes | encode / decode ms (base vs G1) |
|---|---|---|---|---|---|---|---|
| 4 | 0.41 / 0.51 | 1.08 / 1.28 | 2.83 / 2.51 | 0.13 / 0.14 | 13.6 / 17.3 | 1,565,154 / 1,499,791 | 163/157 vs 122/155 |
| 14 | 0.84 / 0.97 | 2.42 / 2.81 | 12.35 / 15.16 | 0.18 / 0.21 | 25.7 / 30.2 | 3,163,421 / 2,919,111 | 379/322 vs 387/298 |
| 39 | 1.95 / 2.05 | 6.61 / 6.99 | 24.45 / 19.66 | 0.35 / 0.40 | 85.8 / 74.4 | 6,468,397 / 5,871,950 | 1046/686 vs 973/646 |

- G1 adds about 0.1 ms to the mean boundary (+25%, +16%, +5% at days 4, 14, 39; earlier pre-fix run +19 to 37%) and 6 to 19% to the p95. The added cost is the per-owner appraisal; the profile is read from the frozen anchor.
- The worst single boundary is noise-sensitive under concurrency (G1 lower than base at days 4 and 39, higher at day 14); earlier solo runs peaked at 17.5 ms (G1) vs 15.7 ms (baseline). Most of the worst case is the existing objective-row scans in `evaluate`.
- Save size is now 4 to 9% *smaller* than baseline (fewer ledger rows because NPC behavior differs), not because of a new field; all round-trips pass and stay under the 16 MiB cap.

## 6. Save compatibility
- No saved field, key or format number is added; the reason trace and the frozen anchor are in-memory (D-F42, D-F44). Top-level slice keys are the same in both builds.
- Cross-build probe (`g1_savecompat.gd`): a day-4 save from the baseline build loads in G1, plays a further day and round-trips; a G1 save loads in the baseline build the same way. Because G1 changes NPC decisions, an advance in a different build diverges in behavior (not in format); a build stamp and the version fence come before G2 adds state (L7, D-F49).
- The v8/v9 pinned state, RNG and tick hashes pass unchanged in `conversation_m4_test`; the full `ci/test-simulation.sh` passes locally.

## 7. Limitations
- Synthetic fixtures only; real-cast validation on the 18 contestants inside the private environment is outstanding (owner requirement).
- **L1 (G2 entry criterion):** styles only rerank a fixed candidate pool, so they cannot yet choose *who*, *how* or *when* (a Lethal Charmer approaching a rival's friend, a Shadow Strategist working through an intermediary). Style-aware candidate generation and a framing chooser must exist before G2a starts (D-F49). This is the main cause of the convergence in §3.1.
- **L2:** Competitive has no working style vector beyond its capped preference (persistence is reserved); the legacy style bias still runs for confidentiality and Wildcard naming (D-F43) and retires at G2a.
- **L3:** autonomy evidence is mostly bonding with few shares and few sentence templates; per-seed repetition, churn and idle metrics are G2 work.
- **L4:** the stance's false cover protects only a trusted third party; no self-protective or loyalty lies, no speaker belief about listener–subject closeness; memory should become a required argument.
- **L5:** honesty, deception, memory and aggression show no objective-choice effect under the compressed band; a wide-spread fixture with paired ±3 runs is still to add. The paranoid-schemer profile matches the midpoint in §3.2.
- **L6:** no listener-side graded detection, vote-intention rows, per-style minority/failure/long-term hooks or mistake-frequency check; all are G2 entry criteria.
- **L7:** no build stamp yet; mixed-build advance diverges behaviorally.
- Shadow Strategist does not resume after a contradicted claim (§3.5). Pure evaluation has no executed-objective loop; the seven-day runs use a minimal stand-in consequence.
- All weights are starting hypotheses (D-OWN16). Timings are desktop headless, not iPhone or Web export. The Lab trace is a text view only.

## 8. Integration risks
- `ci/build-server.sh` (untouched) stages an explicit list of simulation files; the three `strategy_*.gd` files must be added before a server build that includes the conversation layer.
- `conversation_objectives.gd`, `conversation_flow.gd` and `conversation_slice.gd` are shared with M5 and PR #35; edits are call-site only (IMPL_BASELINE §6). The slice now freezes the anchor at attach.
- NPC behavior differs from M4/M5, so any rebase must re-run the P0a evidence tool and the full suite. Player-facing P0a transcripts are unchanged.
- Boundary cost is higher on average (§5); the existing `evaluate` row scans are the main worst-case risk on Web.

## 9. Recommended next step
Owner review of this gate report and approval of G1. Then, before G2a: (1) L1 style-aware candidate generation and framing as the first G2a item (entry criterion); (2) the L7 build stamp and version fence; (3) index objective rows by status to cut the `evaluate` worst case and run the P0b tool on a Web export; (4) a wide-spread fixture (L5). G2 is not started.

## 10. Local verification (6831d08)
Full `ci/test-simulation.sh` with Godot 4.7.2 headless: exit 0. Includes `conversation_m4_test` 66/0 (v8/v9 pinned hashes), `conversation_p0a_test` 21/0, `strategy_g1_test` 83/0, objectives, island 70/0, slice 78/0, slice flow 888/0, exchange initiative 184/0 and its report 26/0. Review evidence: `tools/strategy/stage_and_run.sh . tools/strategy/g1_review_evidence.gd` (REV_M1 to REV_M7 lines), `tools/strategy/p0a_evidence.gd` (post-G1 transcripts).

## 11. Performance certification (outstanding)
- All timings in this report are **desktop headless Godot 4.7.2 on a Linux box**. They are **not** Web export or mobile certification.
- **Outstanding requirements for a future integrated checkpoint:** (1) Web export performance certification; (2) physical iPhone performance certification. Neither has been run; both are required before any milestone claims Web or mobile readiness.
