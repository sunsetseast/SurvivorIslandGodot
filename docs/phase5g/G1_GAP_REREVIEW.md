# G1 gap pass: changed behavior only (for a quick authenticity re-review)
Branch `phase5g-g1`, draft PR #37. Synthetic fixtures, seed 42. Partial pass: owner items 1, 2 and 5 done; item 4 (evaluate indexing, perf rerun) not started (budget).

## 1. Style-shaped opportunities (owner item 1; D-F52)
- Before: every style reranked one fixed pool; approach and recipient never varied by style.
- Now: one shared pool, generated from the owner's own knowledge and limited to people the owner can reach now, carries an **approach**: direct (take it up with the person concerned), indirect (ask a trusted ally), rivals_circle (get closer to someone seen with a believed threat), open (wider audience), both_sides (pass news to a believed threat too; vetoed for highly honest owners), useful_partner (someone seen working at camp). Style changes only salience (NOTICE, at most 60) and timing by evidence age (TIMING). Test: **all six styles have the identical set of reachable options** (no style classes).
- Midpoint profile, distinct top choices among six styles (before → after): situation A 4 → 4 (recipients and approach now differ: PP and CO confront the accuser directly, SS and WC go to the source, SG repairs with the accuser, LC leans on the ally); B 2 → 2 (sharing a fresh sighting with the trusted ally stays the rational top choice except for SS, which now asks the ally *indirectly*); new situation C 4 (PP/CO/WC share openly, SG repairs, SS asks the source, **LC approaches the person seen with the accuser [rivals_circle]**). People-reader profile: A 6 of 6, B 5 of 6.
- Trace: `Lethal Charmer, C, midpoint: form_relationship other0 [rivals_circle]: channel rapport …; style_notice rivals_circle 60; timing fresh 20`.
- Lab line now shows `[approach]`; the Play label is unchanged (never says how or why).

## 2. Attribute effects (owner item 2)
- Aggression: confrontation channel on the direct approach (cap 60) and the open approach (30%).
- Deception: ability term on the indirect approach (50%) and on both_sides only when willing; never raises willingness. High deception + high honesty never plays both sides (test).
- Honesty: willingness term on both_sides (cap 60) with a veto at the willingness threshold; stance gate unchanged.
- Memory: evidence 2+ days old gains or loses weight with recall (half weight, cap 60), on top of the existing horizon gate. New diagnostic context "recall" (older experiences, no fresh news).
- Dominance (limit 300): (a) top interrogation 237, 14 of 17 attributes move choices; (d) top interrogation 263, 13 of 17; under (d) deception 13, memory 11, aggression 67 per mille. **Honesty under (d) is 0**: no G1 context offers the least honest member of a high-honesty band a deceptive option it would take; recorded as a G2 dependency (commitments), not forced.

## 3. Save fence (owner item 5; D-F53)
- Slice envelope version 2 carries `strategy: {build, anchor}`. Builds before the fence accept only version 1, so they refuse a new save instead of advancing it; this build reads version-1 saves and refuses a save from a newer strategy build, an unstamped version-2 save and a mismatched cast anchor (tests). Engine snapshot, v8 and v9 unchanged.
- Found and fixed on the way: style opportunities briefly targeted contestants outside the owner's reachable pool, which produced an invalid engine snapshot on reload; opportunities are now limited to the initiative pool.

## 4. Objective-row status index (owner item 4; D-F54)
- `ConversationObjectives.current/open_rows` now use an incremental, unsaved index of the append-only rows (latest row per id, live set), bound to the exact rows array and rebuilt on any other array (load, copy, other session). `evaluate` computes the settled rows once instead of rescanning per candidate.
- **Equivalence (before f3e548f vs after, same seed 42, real session):** slice-state hash, engine-snapshot hash and a hash of every owner's decision trace (type, recipient, score, reasons) at days 4, 9 and 14 are identical (e.g. day 14: slice 1254619686, engine 791916670, decisions 1309116390, 3,569 objective rows, both trees). Tool: `tools/strategy/equivalence_probe.gd`.
- **Perf, sequential runs on an otherwise idle box (desktop headless, P0b tool, seed 42).** Each cell is boundary mean / p95 / max ms, then evaluate-all-18-owners mean / max ms:

| day | baseline d37febe | before index f3e548f | after index |
|---|---|---|---|
| 4 | 0.39 / 1.01 / 4.70; 12.7 / 13.7 | 0.71 / 1.68 / 3.53; 20.4 / 21.1 | 0.61 / 1.38 / 3.34; 20.2 / 21.6 |
| 14 | 0.73 / 2.13 / 4.84; 24.2 / 25.0 | 1.27 / 3.50 / 6.37; 38.5 / 41.2 | 1.06 / 2.69 / 11.64; 37.8 / 41.3 |
| 39 | 1.81 / 6.29 / 19.83; 77.8 / 78.9 | 2.74 / 8.68 / 205.75; 83.8 / 87.5 | 1.95 / 5.93 / 25.49; 87.1 / 93.3 |

- Honest reading: the index removes the late-season row-scan cost (day-39 boundary mean back to within 8% of baseline, p95 below baseline, the 206 ms outlier gone). It does **not** bring the all-owner evaluate cost back to baseline: that cost is now the closeout's opportunity generation and appraisal (a second pool call per owner), +60% at days 4 and 14 and +10% at day 39. Single-boundary maxima remain noise-sensitive. Save sizes are identical before and after the index.
- Web export timing: not run. There is no local Web timing harness, and building or deploying one is out of scope (no deploys or preview changes).

## 5. Validation (head e82aa57)
- Full local `ci/test-simulation.sh` (Godot 4.7.2 headless, run after the index): exit 0. Includes deterministic replay and v8/v9 pinned hashes (`conversation_m4_test` 66/0), persistence (28/0), long memory (20/0), authenticity/privacy (14/0), P0a (21/0), `strategy_g1_test` 100/0 (version fence, universal access, Play private-motive check, dominance), slice flow 888/0, initiative 184/0 + report 26/0.
- CI f3e548f: Character Lab 48176254092, Web Preview 48176254123, Tonsai 48176254307 all success. CI e82aa57: Lab 48189288176, Web 48189288124, Tonsai 48189288123 started ~6:55 PM ET.

## 6. Not done / limitations
- Wide-spread fixture (L5) done (§7). Honesty under the compressed band has no G1 context (G2 commitments).
- All-owner evaluate cost above baseline at days 4–14 (opportunity generation); Web export timing not run.
- Midpoint situation B stays mostly convergent (sharing with a trusted ally is the rational top choice).

## 7. Wide-spread fixture (w) across all six styles (L5)
- Fixture (w): a synthetic cast with every attribute 2..10 in a fixed deterministic pattern (chosen without reference to any population figure); the owner sits at 6. No weight was changed for it; same situations A, B and C and the same pinned seed 42 as the midpoint runs. Tool: `tools/strategy/g1_review_evidence.gd` (REV_WIDE), dominance in `tests/strategy_g1_test.gd` (roster=w).
- Owner at the wide cast's centre (6), so its attribute channels are near 0, like the midpoint owner under the all-5 cast. Consequently the top choices match the midpoint runs:

| situation | (a) midpoint | (w) wide spread | (w) choices |
|---|---|---|---|
| A pressure, no sighting | 4 of 6 | 4 of 6 | PP, CO investigate third [direct]; SS, WC ask fourth [indirect]; SG bonds with third; LC bonds with fourth (ally) |
| B claim from possible stirrer + fresh sighting | 2 of 6 | 2 of 6 | SS asks fourth [indirect]; all others share with fourth |
| C claim yesterday + sighting today + camp work seen | 3 of 6 | 3 of 6 | PP, CO, WC, LC share openly with the player; SG bonds with third; SS asks fourth [indirect] |

- Correction: the earlier gap-pass note said midpoint C had 4 distinct choices; on the current code (after removing the Social Genius open-share salience) it is 3, and Lethal Charmer shares openly in C.
- Different attribute profiles within a style still move choices (people-reader: A 6, B 5, C 3 distinct out of six styles).
- Dominance (limit 300 per mille): (a) top interrogation 237, 14 of 17 move choices; (d) top 263, 13 of 17; **(w) top interrogation 233, 14 of 17** (honesty 196, likeability 160, paranoia 139). Under (w) deception 12, aggression 53, memory 9 and honesty 196 per mille have effects.
- Limitation: fixture (w) tests a wide cast around a mid owner; it does not show wide *within-owner* attribute spread at once (one-at-a-time ±3 levels are what the dominance diagnostic varies).
