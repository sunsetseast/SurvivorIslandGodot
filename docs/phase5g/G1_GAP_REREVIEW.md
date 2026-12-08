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
- Web export timing: not run (no local Web timing harness; deploys and preview changes are out of scope).
