# Phase 5B.3 validation — incomplete implementation

Preparation: c0735e4558009b238d9a37b91aa870d159e1fce8. Draft PR: https://github.com/sunsetseast/SurvivorIslandGodot/pull/23. First implementation checkpoint: 1f0b02897ff00c1b02c13d3a96910ecfc8266068. The subsequent checkpoint containing this document extends that foundation. **M1 is not fully accepted; M2 and M3 are not implemented.** Normal initialization/restore remains v5. Explicit v6 initialization/migration is available for tests only until adapters and scheduling are finished.

## Environment and reproducibility
2026-11-29, Linux, `/usr/local/bin/godot`, exact `4.7.2.stable.official.ed1daf0bf`. No private cast or branding. Use `XDG_DATA_HOME=/tmp/phase5b3-data XDG_CONFIG_HOME=/tmp/phase5b3-config XDG_CACHE_HOME=/tmp/phase5b3-cache` because home is read-only. Initial editor invocations without these settings produced data-directory/socket errors; corrected settings plus network permission allowed the normal stage/import checks. Runtime tests below have no script/runtime errors.

Reusable logic stage: `/workspace/phase5b3-test`. Only simulation/persistence/multiplayer/selection/opening pure classes and focused tests. Refresh exact changed files. Reusable physical stage: `build/tonsai-project`, prepared once with `GODOT_BIN=/usr/local/bin/godot TONSAI_STAGE_ONLY=1 bash ci/build-tonsai.sh` (plus the XDG settings). Existing pinned source downloads, public-safe allowlist and navigation bake succeeded. Refresh changed files; do not rebuild or reacquire assets unnecessarily. This is not an export/deployment.

## Actual results
- `godot --headless --path /workspace/phase5b3-test --script res://harvesting_test.gd`: **188 checks, 0 failures**. Two/three tribes; explicit v6 migration preserving history/stock/RNG/loose items; physical tool lifecycle, legacy lease-to-carried bridge, generic double-lease rejection, urgent safe drop; all four types; fractional cancellation, contacts, deterministic batch output/settling, exact codec/restore, labor/due corruption rejection; second actor continuation/contention; whole-cap rejection/retry without extra labor; canonical pickup/deposit and no accidental source reactivation; local readback and counter rollback rejection; bounded attribute/condition cadence.
- `godot --headless --path /workspace/phase5b3-test --script res://gathering_test.gd`: **13,049 checks, 0 failures**. Existing 13,047 assertions unchanged; two new near-cap v6 migration/readback assertions. Fixture v4 998,153 bytes, v5 1,025,276 bytes, v6 **1,036,114 bytes**, preserving exact original history.
- `godot --headless --path build/tonsai-project --script res://tests/harvesting_terrain_test.gd`: **0 candidate terrain clearance failures**. Checks all maximum nine-member source anchors and maximum-yield landing templates against actual baked navigation. Initial candidates intersected blocked fire-area navigation; relocated affected candidate anchors and reran successfully. This is navigation evidence, not physical collider, actual palm association, source mesh/contact or artistic approval.
- `godot --headless --path build/tonsai-project --script res://tools/tonsai/bake_server_collision.gd`: 459 collision bodies baked in existing stage.
- `GODOT_BIN=/usr/local/bin/godot TONSAI_SERVER_BAKE="$PWD/build/tonsai-project" bash ci/build-server.sh`: code-only server import and main check-only passed. Added harvesting to explicit dependency closure. Refreshed final changed simulation files into server stage and repeated `godot --headless --path build/server --script res://server/main.gd --check-only`: passed.
- `git diff --check`: passed before checkpoint.

The new pure and terrain tests are added to existing CI scripts. Final integrated CI is **not claimed**: final implementation readiness has not been reached. No unchanged full simulation baseline or full export was rerun merely to duplicate earlier evidence.

## Changes and save bounds
CampHarvesting is scene-free. Versioned deterministic source/generation/ordinal IDs, fixed integer contact cadence adjusted by conditions and attributes, persistent completed contacts, atomic full-batch shared-cap/counter/location preflight, bounded settling and oldest-due per-type/tribe dawn regeneration. Labor/production counters and event ring remain distinct from canonical collection/transport records. Regeneration deadline is validated against recorded depletion day and deterministic generation roll.

Physical tools enumerate actual canonical starting/marooning machetes; no duplicate generic grants. Legacy machete work leases bridge to persistent carrying ownership at the recorded land position; v6 then rejects generic machete leases/mutations. Tool/resource/basket share one carrying slot. Urgent needs/removal safe-drop logic is implemented. Existing loose source IDs and pickup/delivery/basket semantics remain unchanged. Harvest outputs enter the same physical pool and never create stock before delivery. Local saves enforce monotonic labor, production, contacts/generation and existing counters.

Existing legacy and v5 byte limits stay 1,000,000 and 1,250,000 independently enforced. v6 permits 1,500,000. The authentic near-cap fixture grows by 10,838 bytes, well within that allowance. Maximum-shape v6 size stress and complete bounded headroom justification remain outstanding; do not treat this fixture as that proof.

## Performance
Existing v5 fixture in the last run: 248.28 microseconds per pure tick (two simulations), 88,803-byte normal long save. No paired v5/v6 draw/primitive/tick/save benchmark yet. Headless/software results do not establish iPhone performance.

## Outstanding acceptance
M1: trusted physical adapter must compute and refresh whole-template `landing_clear` (current v6 begin rejects without it); validate physical collision/slope/approach and actual accessible palm associations; extend malformed provenance/overflow/reservation/multi-day tests, max-shape byte proof, reconciliation for future earned units, comprehensive restore/route cancellation coverage. v6 contacts are single actions; hold continuation/frozen target is not wired.

M2: individual source/tool meshes, blade/hand alignment, shared chop/shake poses, fall/settle visuals, contextual hold/release and place/return alternatives, rendered public frames, meaningful foot/contact checks, input/background cancellation and device testing.

M3: NPC tool/harvest routing and contention, stock/needs comparisons and bounded replans, new distance bake and visible/offscreen parity, paired performance and final integrated regressions/CI. Existing GatheringJobs still implements v5 logistics and must be extended before rollout.

## Assets and owner acceptance
No new source assets downloaded, modified or committed. The public physical stage downloaded only existing checksum-pinned build inputs through the existing preparation script. No new machete or animation asset provenance claimed; ASSETS.md decisions remain applicable. Existing output meshes unchanged. No render/device evidence, preview, deployment, merge, production call or later-phase work. Owner iPhone Safari checklist remains both steering modes, tool lifecycle, every source, partial progress, NPC work/transport, baskets, save/reopen, focus/background, audio and responsiveness. Independent final PR review remains separate.
