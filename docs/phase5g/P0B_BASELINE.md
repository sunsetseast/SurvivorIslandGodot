# P0b: performance and persistence baseline

*Status: measured. Synthetic fixtures only (the lab's built-in synthetic 18-contestant island, seed 42); one run per tree; two trees measured at the same time on an 8-core desktop box, so each figure carries a few percent of timing noise.*

**Tool:** `tools/strategy/p0b_baseline.gd`, run through `tools/strategy/stage_and_run.sh <source-root> tools/strategy/p0b_baseline.gd` (env `P0B_SEED`, `P0B_DAYS`, `P0B_OUT`). It advances the real session with the real NPC-initiative stack, wraps `objective_boundary` and `npc_exchange` with timers, and at days 4, 14 and 39 evaluates all 18 owners, encodes and decodes the conversation-slice save, and times a memory reindex and a one-day compaction pass. No production file is changed by this milestone.

**Limits:** Godot 4.7.2 headless on a Linux desktop. These are not iPhone or Web-export figures. The Web/iPhone budget is a separate measurement and is the number that decides G2 and later storage and evaluation costs. One seed; the three-seed day-4 spread was measured in M4 (boundary p95 0.89 ms).

## Results (baseline `phase5e1-m5` d37febe, then this branch after P0a)

**Baseline d37febe (before P0a)**

| day | engine ms per tick (cumulative mean) | boundary mean / p95 / max ms | NPC exchange mean / p95 / max ms | evaluate 18 owners ms | slice save bytes | encode ms | decode ms | engine snapshot bytes | reindex ms | compact-day (18 owners) ms | ledger rows |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 4 | 0.82 | 0.30 / 0.78 / 1.32 | 0.09 / 0.37 / 0.68 | 10.0 | 1,565,154 | 96.7 | 131.8 | 650,771 | 2.4 | 0.07 | 187 |
| 14 | 1.05 | 0.65 / 1.99 / 4.72 | 0.14 / 0.52 / 1.43 | 23.3 | 3,163,421 | 293.0 | 286.2 | 866,333 | 12.4 | 0.11 | 958 |
| 39 | 1.24 | 1.59 / 5.36 / 15.67 | 0.29 / 0.67 / 8.64 | 69.6 | 6,468,397 | 856.5 | 589.8 | 897,602 | 41.2 | 0.17 | 3,268 |

**phase5g-g1 after P0a**

| day | engine ms per tick (cumulative mean) | boundary mean / p95 / max ms | NPC exchange mean / p95 / max ms | evaluate 18 owners ms | slice save bytes | encode ms | decode ms | engine snapshot bytes | reindex ms | compact-day (18 owners) ms | ledger rows |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 4 | 0.83 | 0.31 / 0.81 / 1.40 | 0.10 / 0.41 / 0.69 | 11.5 | 1,565,154 | 99.5 | 121.4 | 650,771 | 2.3 | 0.07 | 187 |
| 14 | 1.06 | 0.68 / 2.09 / 4.41 | 0.15 / 0.56 / 1.54 | 23.0 | 3,163,421 | 291.4 | 271.4 | 866,333 | 11.5 | 0.07 | 958 |
| 39 | 1.23 | 1.57 / 5.26 / 15.48 | 0.28 / 0.66 / 8.19 | 70.1 | 6,468,397 | 856.2 | 602.9 | 897,602 | 39.7 | 0.19 | 3,268 |

**Persistence is byte-identical across the two trees** (slice save size, engine snapshot size, ledger rows at days 4, 14 and 39), which is an independent confirmation that P0a did not change behavior. Timing differences between the trees are within run-to-run noise.

## What the numbers say for G1 and later

- **Per-boundary cost** is small on average (0.31 ms at day 4, 1.57 ms at day 39) but grows with the memory ledger; the worst boundary at day 39 is 15.5 ms, close to one 60 fps frame (16.7 ms) on this desktop. Evaluating all 18 owners at once costs about 11 ms at day 4 and 70 ms at day 39. Anything G1 adds to the per-owner evaluation multiplies by 18 and must not run as a single synchronous batch on the main thread late in the season; G1 should therefore keep strategic evaluation per owner at the existing boundary rather than as one batch.
- **Save size** grows roughly linearly with days: 1.57 MB at day 4, 3.16 MB at day 14, 6.47 MB at day 39, against the 16.8 MB (16 MiB) supported-slice cap, so day 39 uses about 39% of the cap before any strategic state. G2's strategic slice must budget well inside the remaining headroom.
- **Encode and decode** at day 39 are about 856 ms and 603 ms; a memory reindex is about 40 ms; a one-day compaction for all owners is a fraction of a millisecond to a few hundred microseconds. Saves are infrequent, so these are acceptable on desktop; the Web figure still needs measuring.
- **Engine tick cost** (about 0.8 to 1.2 ms per tick cumulative mean, including the whole NPC-initiative stack) is the dominant cost and is outside the 5G scope; it is recorded so a G1 regression would be visible.
- The M3 storage figures recorded earlier (synthetic 18 x 39: 52,959 bytes per day, envelope 2,911,685 bytes) used a heavier synthetic generator and are not directly comparable with the table above, which uses the real session play; both are retained.

## v8 and v9 compatibility

Re-verified on this branch with the full `ci/test-simulation.sh` run (exit 0; every suite reports 0 failures):

- `conversation_m4_test` (66 checks, 0 failures) includes the pinned state, RNG and tick hashes: "normal v8 matches M3 3581695 at all 30 state/RNG/tick checkpoints" and the same for v9, 60 checkpoints in total. These hashes are unchanged; no v8 or v9 file is modified by this branch.
- `season_compatibility_test` ("Season compatibility hotfix: 0 failures").
- `conversation_persistence_test` (28 checks, 0 failures) for the slice save; the format number is unchanged and no new save field exists in P0.

## Reproduce

```
GODOT_BIN=<godot 4.7.2> P0B_OUT=/tmp/p0b.json bash tools/strategy/stage_and_run.sh . tools/strategy/p0b_baseline.gd
```
Run once with the baseline checkout as the source root and once with this branch; compare the two JSON files. Re-run at each rebase and before G2 (D-OWN11).
