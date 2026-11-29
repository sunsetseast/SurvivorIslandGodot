# Phase 5B.3 validation — implementation in progress

Preparation: c0735e4558009b238d9a37b91aa870d159e1fce8. This is an M1 foundation checkpoint, **not completed Phase 5B.3 or M1 acceptance**. v6 remains explicitly opt-in through `upgrade_harvesting()` / `initialize_opening(packet, 6)`; normal new games and existing save loading still use v5 until the physical adapter and scheduler are ready.

## Actual checks (2026-11-29)
One reusable public-safe logic stage: `/workspace/phase5b3-test`, containing only simulation, persistence, multiplayer, selection classes, opening fixture, and focused tests. Refreshed exact changed source files before each run. Installed binary `/usr/local/bin/godot` reports `4.7.2.stable.official.ed1daf0bf`. Linux headless, no private cast or branding. Godot data/config/cache redirected to `/tmp/phase5b3-{data,config,cache}` because the sandbox's home is read-only.

Commands (from stage):

- `godot --headless --path /workspace/phase5b3-test --editor --import --quit`: class import completed. Initial attempts emitted sandbox socket/data-directory errors; data-directory configuration corrected. Editor socket listen remains sandbox-restricted. Runtime focused tests below had no script/runtime errors.
- `godot --headless --path /workspace/phase5b3-test --script res://harvesting_test.gd`: **177 checks, 0 failures**. Explicit v6 init, exact legacy history/stock/RNG/item preservation, tool pickup/place/retrieve, unified carry, four source types, fractional cancellation, completed contacts, deterministic whole output, settling, exact JSON codec/restore, corruption rejection, second worker continuation, contention, cap retry with no extra labor, canonical physical pickup/deposit, local slot readback and counter rollback rejection. Test added to existing simulation CI script.
- `godot --headless --path /workspace/phase5b3-test --script res://gathering_test.gd`: **13,047 checks, 0 failures**, unchanged existing regression assertions. Rare v4 fixture 998,153 bytes; migrated v5 1,025,276 bytes. Reported v5 pure tick mean 238.97 microseconds, normal save 88,803 bytes. This is headless software timing, not mobile performance or paired v5/v6 evidence.
- `git diff --check`: passed before checkpoint.

Initial focused runs caught strict-schema field-count errors, JSON numeric-type byte-limit handling, and overlapping candidate output templates; corrected and rerun. Existing v5 byte and legacy byte limits remain 1,250,000 / 1,000,000 independently enforced. Proposed v6 1,500,000 outer bound still requires near-cap v5 migration measurement and maximum bounded manifest justification.

## Implemented foundation
Scene-free `CampHarvesting`; deterministic domain-separated source-generation/ordinal output IDs, yield/due selection; completed-contact retention; whole-batch shared-cap/counter/location preflight; bounded settling; oldest-due per-tribe/type dawn regeneration; labor/production totals and bounded event ring. Physical machetes enumerate canonical inventory units and use timed exclusive pickup and the unified carrying slot. Generic acquisition/consume and legacy machete leasing are fenced in v6. Outputs use the existing gathering item pool, basket and delivery paths; harvest pickup does not change loose-source availability. v6 has explicit codec validation and local monotonic fences. Existing v5 behavior is kept independently available.

## Remaining acceptance and limitations
M1 still needs condition/attribute-adjusted fixed-point cadence, complete strict malformed-state and overflow coverage, near-cap migration evidence, route/urgent-needs/removal integration, tool reconciliation for newly earned units, and preflight of the full safe landing template by the trusted physical adapter. Current anchors are candidates, **not approved terrain anchors**. v6 restore currently retains actions; physical cancellation/revalidation is not yet wired. Do not enable v6 by default at this checkpoint.

M2 and M3 are not implemented: actual terrain clearance, individual source meshes, machete mesh/grip and contact animation, hold/release input and alternate place/return UI, fall/settle presentation, NPC tool/harvest jobs, new baked paths and visible/offscreen parity. No physical stage/export, rendered frames, full simulation run, code-only server run or final integrated CI has been claimed. No paired draw/primitive/tick/save benchmark yet. No independent final review requested or performed.

## Assets and device acceptance
No assets downloaded, imported, modified or added in this checkpoint. Existing output meshes remain unchanged. Planned reuse/provenance decisions remain ASSETS.md; there is no new asset provenance to assert. No preview, deployment, merge, private asset recovery, production call, or later-phase work. Owner iPhone Safari acceptance remains pending for both steering modes, tool lifecycle, each harvest type, partial progress, NPC work/transport, baskets, save/reopen, focus/background, audio, and responsiveness.
