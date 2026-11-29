# Phase 5B.3 — The Working Jungle validation

Authoritative gameplay completed through `e65df032039091a832a76c275536996294cd43ff`, followed by the stroke-continuity correction described below on `phase5b3-working-jungle`; final verification/evidence successor retains the same gameplay code. Draft PR: https://github.com/sunsetseast/SurvivorIslandGodot/pull/23 . M1, M2 and M3 are implemented. Normal new games initialize v6; configurable v2–v5 saves migrate through the existing chain once. Technical v1 and cloud fencing remain unchanged. No merge, deployment, production SQL or subsequent phase work.

## Environment and retained evidence
2026-11-29, Linux, Godot `/usr/local/bin/godot`, exact `4.7.2.stable.official.ed1daf0bf`, GL Compatibility. Public technical rig only. The checkout and both previously prepared stages were reused: `/workspace/phase5b3-test` (pure logic), `build/tonsai-project` (public-safe physical/render fixture), and existing `build/server` (code-only host). Changed source files were refreshed exactly; no new source asset downloads or stage reconstruction during resume. Existing pinned navigation/collision inputs were reused.

For commands below, set `XDG_DATA_HOME=/tmp/phase5b3-data XDG_CONFIG_HOME=/tmp/phase5b3-config XDG_CACHE_HOME=/tmp/phase5b3-cache`. The read-only home originally caused editor data-directory errors; these settings corrected it. Sandbox socket access requires the same network permission used for the prepared stage. Rendered fixtures use the retained desktop display, `--audio-driver Dummy --rendering-method gl_compatibility --disable-vsync`, Mesa llvmpipe LLVM 19.1.7. This is not an iPhone benchmark. No private catalogue, likeness or branding was recovered or substituted into production.

Earlier checkpoints and successful results remain in Git history at 1f0b028, 3f09828 and 6a15d14. Results below supersede their incomplete status.

## Implementation and acceptance
- **H1–H5:** Curated mature sources supplement existing loose quotas without granting stock. Complete contacts persist; incomplete fractions cancel. Source-generation/ordinal yields and due dates are deterministic, bounded and independent of iteration/retry RNG. Whole batches preflight the shared 256-item cap, counters, IDs and separated positions. The adapter checks the actual transformed mesh bounds, all footprint corners, slope, water, navigation and collision, refreshing before commits. Resting visuals use bounded supporting terrain height. Settling is authoritative and reload-safe; canonical pickup/basket/deposit logic conserves goods and harvest pickup never reactivates a loose source. Dawn regeneration is oldest-due, one per tribe/type/day.
- **T1–T2:** Canonical starting and marooning-earned machetes have one physical identity/state each. Timed pickup is exclusive, tribe-fenced and shares the resource/basket hands slot. Legacy machete leases bridge to persistent ownership or a safe ground placement; v6 generic machete leases/mutations are forbidden. Cancel keeps the tool; explicit placement/return is physical and clearance-checked; urgent needs/removal/water release uses last validated land. Failed NPC placement reroutes to storage, retaining ownership.
- **U1 / V1:** Frozen-target contextual hold/release, progress, unavailable-tool/depleted/blocked feedback, explicit Place/Return Machete and independent orbit. Native touch down/cancel with a second look finger, both controllers × both steering modes, movement, pause and focus cancellation are exercised. Original in-place chop, low deadwood chop, frond reach and two-handed shake share the existing post-mixer grip/foot correction. Individual culms/stumps, deadwood, designated accessible palm crowns/ripe fruit and attached fronds remain separate from batched decor. Finite output falls/settles follow authoritative state, with no rigid-body forest or per-chop navigation rebuild. Technical rendered hand/foot checks pass; artistic/private-body/device approval remains separate.
- **N1–N3:** Existing GatheringJobs prioritizes ready cargo, compares feasible partial harvesting with loose-pickup trip cost, uses shortfall/ability/remaining work/tool availability, retrieves and frees tools, and keeps bounded route/replan behavior without player priority or permanent roles. Actual physical arrival validates land/LOS/template clearance; offscreen travel uses the baked templates/distances and identical contact/production commits. Moved targets refresh even if the tool ID stays the same. Own-tribe projections retain rival privacy.
- **S1–S3 / R1:** Exact old opening history, stock, clock, RNG, conditions, water, goods, baskets, identities and monotonic counters remain. v5 validates independently. v6 validates source/tool/provenance/contact/settle/route/conservation invariants and adds local monotonic fences. Normal v6 init/load and legacy migration are tested separately from explicit v5 regressions. No existing assertion was weakened.

## Exact local verification
Pure commands: `godot --headless --path /workspace/phase5b3-test --script res://NAME.gd`, after refreshing source/test files.

| Test | Actual result |
|---|---|
| foundation_test | 0 failures; 44.05 µs mean technical tick in this run |
| season_compatibility_test | 0 failures |
| opening_test | 0 failures |
| living_camp_test | 186 checks, 0 failures |
| equipment_water_test | 2,351 checks, 0 failures |
| gathering_test | 13,049 checks, 0 failures; original 13,047 assertions retained plus two v6 near-cap assertions |
| harvesting_test | **225 checks, 0 failures** on final gameplay code |

Harvesting coverage includes normal v6 initialization/one-time migration, both tribe sizes, tool lifecycle/races/legacy bridge/urgent drop, each source, fractional cancellation, retained contacts, whole-cap/overflow rejection and retry without extra labor, canonical pickup/deposit, stale/duplicate commands, malformed provenance/coordinates/ordinal/producer/settle/due rejection, local readback/rollback, same-dawn idempotence, failed-placement return route and seeded JSON continuation.

The latest 9,000-tick three-day offscreen fixture produced **63 harvested units**, delivered **133 physical goods**, retained **50 active items**, and encoded **122,610 bytes**. The JSON-restored continuation matched exactly. These are fixture outcomes, not tuning targets.

Physical commands: `godot --headless --path build/tonsai-project --fixed-fps 60 --script res://tests/NAME.gd`.

| Test | Actual result |
|---|---|
| harvesting_terrain_test | 0 clearance/distance failures against actual NavigationServer paths |
| harvesting_ui_test | 0 failures; all maximum-yield footprints, non-overlap, dynamic blocker/retry, actual GUI touch hold/look/cancel, four controller/steering combinations, movement/focus/pause, all four types, tool lifecycle and strict saves |
| harvesting_npc_test | 0 failures; worker 7 actually retrieves, walks, harvests, frees hands, collects and deposits; codec-valid result |
| gathering_ui_test | 0 failures; existing meshes/HUD/grip/carry/basket assertions retained |
| equipment_water_ui_test | 0 failures |
| session_test | 0 failures |
| tonsai_test | 0 failures; 668.98 m continuous walking, 55 NPC arrivals, swim/offshore and all four controller/steering combinations |
| application_test | 0 failures; repeated scene counts stable |
| selection_test / title_test / credential_test | 0 failures each |

The isolated visible-worker test suppresses other visible workers as existing physical fixtures do; pure tests exercise multi-worker contention. No fabricated physical arrival or direct inventory award is used for its work loop. Initial loose quota is delivered through canonical commands to isolate harvesting.

`bake_gathering_paths.gd`, using the retained navigation: **128 anchors / 16,384 directed distances**. Actual path/clearance assertions pass. Source centres, approaches and maximum output templates are included. `godot --headless --path build/server --script res://server/main.gd --check-only` passed after exact final source refresh; harvesting is in the explicit host dependency closure. `git diff --check` passed.

## Save limits and headroom
Legacy cap remains **1,000,000**, v5 **1,250,000**, v6 **1,500,000** bytes, independently enforced before decoding. Authentic stress fixture: v4 **998,153** → v5 **1,025,276** → v6 **1,036,114** bytes, exact history preserved, local write/readback successful. A conservative escaped extension-shape calculation (maximum counter/event structure plus generous per-item provenance/contact allowance) is **91,972 bytes**, below the extra 250,000-byte v6 allowance. The synthetic upper-bound structure is not represented as a playable save. Histories are not deleted for migration.

## Paired performance — final gameplay code
Command: set `GATHERING_BENCHMARK_VERSION=5`, then `6`, and run `godot --path build/tonsai-project --audio-driver Dummy --rendering-method gl_compatibility --disable-vsync --script res://tools/tonsai/benchmark_gathering.gd` sequentially, same Linux hardware/renderer, 956×440, same public 18-actor fixture. Final pair ran without other test workloads. Earlier overlapping measurements are not used for the comparison.

| Metric | Actual v5 | Actual v6 |
|---|---:|---:|
| Initial physical goods | 66 | 66 |
| Authoritative harvest sources / tools | 0 / 0 | 39 / 4 |
| Draws/frame, 60 sampled frames | 445 | 521 |
| Primitives/frame | 272,987 | 282,747 |
| Software FPS | 5.181 | 4.509 |
| Process ms/frame | 196.02 | 232.25 |
| Initial encoded save bytes | 77,971 | 88,809 |
| Pure mean µs/tick, 5,000 steps | 225.04 | 345.13 |
| Active goods after pure run | 1 | 8 |
| Save after pure run, bytes | 81,278 | 110,167 |
| Final codec status | valid | valid |

Overhead: +76 draws (**17.1%**), +9,760 primitives (**3.6%**), about **0.120 ms per pure tick** in this fixture. The larger v6 tick/save includes actual harvesting/contribution work that v5 does not perform. Work is bounded; no per-frame all-pairs search, unbounded physics, runtime downloads or new navigation rebuild. Software FPS is deliberately reported, not extrapolated to Safari or a mobile GPU. Actual device responsiveness remains owner acceptance.

## Rendered evidence and asset provenance
`harvesting_render_test.gd` with `GATHERING_CAPTURE_DIR=/workspace/phase5b3-captures` captured final `bamboo/wood/coconut/palm_frond-{contact,fall}.png` on the prepared public stage: **0 failures**. Sampled hand/foot errors are below 15 mm (reported maxima below one micrometre at those poses). Final frames were inspected: held tool/contact, planted stance, cut/depleted presentation and finite falling pieces are visible; foreground jungle foliage can obscure portions of the work. Bone alignment alone is not artistic approval. The dedicated pose runner advances valid authoritative contacts for bounded capture; the separate full 60 Hz input fixture validates continuity/cancellation.

No new external model/animation was acquired. `tonsai/harvesting_visual.gd` is original procedural geometry, SHA256 **bc83f04c9825a585022cc0ff65740d62c5b7dfb2d67ef7413dff9546220ddedd**. Handle pivot at origin, blade +Z, ~0.545 m overall; original curves follow the 4–12 tick contact cadence, with no root motion or external clip/track. Fall/settle is four ticks. Existing CC0 frond is reused unchanged, SHA256 **9dcf9cdd1a24f52ea8035bbe49b50f1ecc961022dd14e4f2534ae5e7b898703c**; source/license and previous modifications remain in `tonsai/assets/gathering/PROVENANCE.md` / ASSETS.md. Existing wood/pole/coconut/basket meshes retain their dimensions and rotations.

Measured maximum procedural assembly counts: machete **112 triangles / 2 surfaces**; mature three-piece culm + stump **1,068 / 10**; deadwood **72 / 1**; palm + three ripe fruit **3,228 / 12**; attached two-frond source **744 / 3**. Lower deterministic yields show fewer parts. Actual imported output AABBs are used for clearance rather than listing measurements.

## Failures found and corrected
Strict schema counts, JSON numeric byte-limit handling, overlapping candidate landings, omitted source-centre distances, maximum-footprint edge collisions, blade/hand reach, actual pole-axis spacing, terrain support and moved-tool approach refresh were corrected with assertions retained. CI at 6a15d14 specifically failed the two source-centre distance checks; the table was expanded instead of weakening them.

An interrupted long renderer left the known technical catalogue in the disposable physical stage; selection then expected nonexistent private portraits. Its exact 18 technical entries were verified, only that generated fixture file removed, and selection/title/credentials passed again. No private input was altered. Initial renderer attempts needed desktop authority / dummy audio; the successful runs used those settings. The long interactive render runner timed out; its partial frames are not claimed as a passing cadence test. The dedicated final render and complete headless 60 Hz UI test passed.

## Integrated CI and remaining owner checks
Existing workflows are retained: Godot Tonsai Camp (full simulation, scene regressions, web export/exercise and code-only Docker host), Godot Character Lab and Godot Web Preview. Exact final commit/run links and observed conclusions are recorded in draft PR #23. Final completion requires all three green on the final verification head; no gate or regression assertion is disabled.

Remaining limitations are owner acceptance, not an unimplemented milestone: real iPhone 17 Pro Max Safari landscape/two-thumb input, focus/background, both controllers/steering modes, tools/all sources/NPC transport/baskets/save-reopen, actual responsiveness, private-body proportions/finger articulation and artistic approval. No new harvesting sound/particle asset was added; existing audio/settings remain. Source presentation is modest original geometry, not cinematic tree destruction. No preview deployment, merge, production database work or subsequent phase. Independent final PR review remains separate.

### Final motion regression
A temporal 60 Hz check found a real 1.501 m single-frame tool reset between repeated bamboo/wood strokes. The regression failed before correction. The swing now returns through a continuous recovery/lift phase and ends at the next cycle's starting strike pose; canceled tool carry and v6 stance transitions blend rather than reset. Bind/load relocations attach immediately instead of interpolating from an unrelated world origin. The unchanged <0.15 m per-frame continuity assertion passes for repeated work, alongside the full native/physical fixture. Static contact capture waits for the stance transition to settle; hand/foot tolerances remain 15 mm. This is a presentation correction only: authoritative contacts, yields, save schema, mesh counts and navigation remain unchanged. Paired performance above was measured on e65df03 before this curve-only correction; it is not claimed as a new benchmark of the successor.

Final save-clock corruption regression: a genuinely depleted/regenerated fixture was rewound to an earlier day while retaining otherwise conserved state; the decoder previously accepted it. It now rejects source generations earlier than their minimum biological interval, active generations whose last due date is still future, and a dawn marker older than the current/previous simulation day. The new production codec regression failed before the fix and the 225-check suite passes afterward. Normal v6 gameplay and legacy validation remain unchanged. Final recovery/cancellation capture also passes all four public-rig hand/foot checks. Observe final current-head CI, not superseded milestone runs.

### Integrated fixture isolation correction
The a509605 integrated run passed the pure suite, new terrain/native/work/NPC fixtures, existing gathering/water/controller checks and application lifecycle, then failed the unchanged 18 private-portrait assertions in selection. CI established that this was not solely the earlier interrupted local renderer: the new terrain test itself unconditionally called OpeningFixture.catalog and left a synthetic catalogue in the shared stage. It now constructs only the scene-free two-tribe/nine-member manifest it needs, without creating a catalogue. Assertions enforce maximum source counts and unchanged catalogue presence/contents. In the retained stage, terrain → harvesting UI → harvesting NPC → gathering UI → water UI → selection passes sequentially with all original portrait assertions intact. No private guard or assertion was relaxed. This successor changes only the test fixture and evidence, not gameplay, mesh, schema or tuning. Final integrated checks are linked in PR #23 for the current head.

## Narrow final review corrections — clearance (2026-11-29)
Base: f6fdbf50e34c701f3b9a3bca834666182bec0f16, same draft PR #23. Both reported defects confirmed, with no asset/schema/tuning redesign.

- **Clearance-1 (confirmed, corrected, focused automated verification):** placement/return accepted a new obstacle after action start. The original physical regression failed both operations. The trusted scene adapter now refreshes canonical action presence before every LocalGameSession authoritative step, including catch-up; tool placement rechecks its captured destination and return rechecks storage. The same path covers human/NPC actors. New regression disables presentation physics updates and inserts a distal blade obstruction before stepping through completion: cancellation retains tool ownership. No clearance depends on a later rendering frame.
- **Clearance-2 (confirmed, corrected, focused automated verification):** full bamboo/frond meshes overlapped goods with centres .8m apart, despite passing the old .45m rule. Physical grounded/settling checks failed four assertions; actual authoritative contact/production fixtures failed four assertions before correction. Shared conservative XZ ground footprints now reject mesh intersection for grounded/settling goods and within whole output batches, retaining the existing minimum-centre separation. Bounds include existing pole ground rotation and are checked against actual meshes in the physical test. The physical adapter and scene-free production use the same guard, preserving offscreen parity. No save fields or item identities changed.

Reused prepared stages, Godot 4.7.2 and previous XDG settings. Commands: `godot --headless --path build/tonsai-project --fixed-fps 60 --script res://tests/harvesting_clearance_test.gd` (0 failures); existing harvesting UI and visible NPC fixtures pass. `godot --headless --path /workspace/phase5b3-test --script res://harvesting_test.gd`: **245 checks, 0 failures**. A focused invocation of its actual overlap production fixtures: **20 checks, 4 failures before / 0 after**. Canonical pickup/place creates the obstruction, and rejection preserves completed progress, tool ownership, item count, conservation and codec-valid state. Existing gathering UI/session regressions are also run for the pre-step observation change. The new physical regression is included in the existing integrated Tonsai script; no assertions or private staging guards weakened.

Final-head existing CI is required for this runtime correction; exact run links/results are recorded in PR #23. Prior full-phase results remain attributed to their original heads. No unrelated optimization, assets, cosmetic changes, merge or deployment.
