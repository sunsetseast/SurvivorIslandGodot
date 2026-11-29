# Phase 5B.2 implementation and acceptance record

PR #22 remains draft on phase5b2-living-jungle. Preparation: 15d37f6; M1: 762b0a8 + c4e57f6; M2: 9b7b5b3; M3: ccc6347 and follow-ups, including resumed save-race fix 144e91d. Final exact head and remote CI conclusions are in the PR/chat handoff. No merge, deployment, SQL changes, multiplayer expansion, paid download, private recovery or full local export was performed.

## Delivered behavior

Season-owned v5 gathering has versioned sources/generations, bounded detached items, canonical pooled deposits, opening-earned communal baskets, timed reservations, atomic insertion/unload, separate collector/transporter statistics and bounded events. V2/v3/v4 migration preserves original history, water, clock, roster, RNG and transactions. V4 validates independently; fronds are v5-only runtime records. Full fronds and poles cannot enter baskets.

The physical adapter checks terrain, land, reach, LOS and navigation. Pickups require 0.5m hand reach. Carry speed, sprint/water guards and contextual actions preserve both steering modes. Baskets retain contents on placement/interruption; a grounded filled basket at camp exposes explicit unload. Stock renders quantity tiers. Unsafe gravity/water entry releases the same object or loaded basket at the last actually validated land point without stock/credit. Underwater-held save combinations are rejected.

The shared public rig/walk and separate post-mixer crouch/grip/foot correction serve humans and NPCs. World-unit and arm-span corrections, stable hand assignment and planted foot transforms produce measured contact before the authoritative 1.25s action commit. State is independent of animation signals; no root-motion translation is added. Fronds lift upright during carrying. A pole rests along the actual shoulder with one supporting hand. Basket contents keep the same physical size and turn with the container; short wood is .44m and the basket mouth is .56m.

NPCs choose finite sources from stock needs, conditions, distance and .4 strength + .3 endurance + .3 workDrive. Searches evaluate at most eight viable resources; repeated work, water and rest remain important. Held tasks finish before another activity, or the load is safely placed for urgent rest/water. Failed navigation retains goods and releases jobs. Replenishment is globally oldest-due-first with bounded per-tribe/type quotas and deterministic ties even at the active cap.

Offscreen gathering uses 1,444 directed distances baked from the existing Tonsai navigation across 38 source/activity anchors, local approach offsets and the same 1.96m/s/load multipliers. Fixed-activity positions update without changing legacy water service rules. No offscreen physics or rival projections are added. Regenerate the pure path table with tools/tonsai/bake_gathering_paths.gd after an approved manifest/nav change; the tool preserves runtime lookup methods.

## Assets and animation

Selected CC0 3DAssets.dev frond (324 triangles) and decorative bamboo grove (4464 triangles, 3 surfaces). Original project basket (1512/2 surfaces), coconut (504/2), wood (72/1), pole (324/3), using existing public geometry/material foundations. Only selected GLBs are committed; no runtime downloads. Source URLs, hashes and modifications: tonsai/assets/gathering/PROVENANCE.md.

Free Quaternius UAL Standard was acquired at $0 and CC0 verified. Its 43 tracks lack the shortlisted kneeling-pickup and carrying-walk clips, so no unrelated tracks were imported. The documented custom-keyframe/arm-solver fallback is used. Kenney returned 403; original coconut fallback used. The wood candidate was rendered and rejected for its smooth tapered silhouette. No private model was uploaded anywhere.

## Automated evidence

Pinned Godot 4.7.2.stable.official.ed1daf0bf archive checksum matches CI. Linux x86_64, public technical cast only, writable XDG directories in /workspace/runtime; default sandbox home is read-only.

- ci/test-simulation.sh passed foundation, season compatibility, opening, Living Camp (186/0), equipment/water (2351/0) and the evolving gathering suite. Final resumed focused gathering: **13047 checks/0**, including 1100 physical basket cycles, racing/full inserts, failed whole unload, actual JSON continuation, four-basket choice, global active-cap dawn order, safe loaded-basket release, malformed identities and near-limit v4 migration. The last full local pure run before the final codec-headroom edit passed all suites and 12290 gathering checks; final integrated CI covers the pushed head.
- One public stage prepared with TONSAI_STAGE_ONLY=1 ci/build-tonsai.sh. Changed source/tests were copied into that disposable stage for focused runs. No repeated local full exports.
- gathering_ui_test.gd: **0 failures/no script errors**. Actual terrain/navigation clearance, baked-vs-physical route lengths, normal-frame-cadence pre-commit hand contact, both planted feet, carry contact, direct deposit, complete basket pickup/place/fill/recarry/grounded unload, all five resource loads, measured shoulder support/alignment, unchanged item scale and basket-relative rotation, water/sprint/speed guards and recovery at last safe land. Public contact assertions allow 15mm; measured stationary carry errors are below 0.001mm, pickup cues satisfy the tolerance. These are bone-target measurements, not finger/art acceptance. Final resumed fixture observed 4 visible NPC deliveries.
- Existing equipment_water_ui_test.gd, tonsai_test.gd, title_test.gd and session_test.gd passed. Tonsai exercised 668.98m continuous walking, 55 NPC arrivals, two swim cycles, offshore limit, camera orbit and all four controller/steering combinations against corrupted touch deltas. Existing CI repeats relevant regressions for the changed final head.
- Explicit code-only ci/build-server.sh closure with reused baked stage imported and server/main.gd --check-only passed, including the new pure path class. Private staging guards unchanged.
- Remote d089ddc passed all three workflows, including integrated Tonsai/Docker/Web (46215941059), character lab (46215941044) and Phase 0 (46215940954). Resumed 144e91d also passed all three. Closure fdac100 passed all three workflows (Tonsai 46256552274, character lab 46256552267, Phase 0 46256552252). The subsequent presentation correction must use its own checks. No gates weakened; Pages publishing remains skipped on the draft PR.

## Save size and performance

A bounded structural fixture fills each v4 tribe inventory to 258 rows through production v3 acquisitions and retains unmergeable nonempty provenance. With bounded stress history, it validates at 998153 bytes, migrates without pruning history/provenance to 1025276 bytes and passes both generations through LocalSaveProvider write/readback. V5 now has 1250000 encoded-record headroom; legacy versions retain their 1000000 cap. This fixture is schema/byte-bound evidence, not a claimed real opening. The normal 6000-tick save is about 89KB.

Abstract v5 simulation measured roughly 0.20-0.26ms/tick for 18 actors here (two simulations, periodic validation). V1 technical reference about 0.045ms is a different workload, not a v4 regression baseline.

Paired current-build v4-compatibility/v5 static camp view, same 956x440 viewport, 30 warm-up plus 60 sample frames per mode:

| Metric | v4 mode | v5 mode |
|---|---:|---:|
| Draw calls/frame | 375 | 445 |
| Rendered primitives/frame | 253007 | 272987 |
| Mesa llvmpipe FPS | 5.46 | 5.22 |
| Engine process monitor, ms | 202.37 | 211.78 |

These are single-view software-renderer observations, not exclusive CPU time, a prior-commit/device benchmark or iPhone evidence. Geometry adds 70 draw calls and 19980 rendered primitives in this view. Reproduce with tools/tonsai/benchmark_gathering.gd and GATHERING_BENCHMARK_VERSION=4/5 in the prepared stage. Mesh triangles/material surfaces were measured independently. Projection refreshes are cached by revision; distant grip correction affects presentation only.

Actual GL Compatibility public-rig frames were captured on a local X dummy display and inspected. This exposed a foliage-obscured wood source and informed the clear forest-edge position, crouch, hand and foot corrections. GATHERING_CAPTURE_DIR on the physical test captures each pickup cue/carry. Screenshot mode skips the long NPC observation and is not NPC acceptance evidence.

## Remaining owner acceptance

Private cast/body proportions and 11 branding inputs remain unavailable and guarded; no restricted assets regenerated. Actual iPhone 17 Pro Max Safari landscape/touch/resume, visual polish, finger articulation and device performance require owner acceptance. Only the public technical body is measured. Full fronds are not folded and remain direct carry.

Navigation-derived template lengths include local approach offsets; exact collision/acceleration timing and every rendered trajectory remain approximate. No offscreen physics runs, and pre-existing abstract timing of non-gathering activities remains unchanged. Physical entry uses saved validated ground positions rather than pretending offscreen travel was rendered.

## Owner playtest

1. Use the final PR build with authorized private inputs when restored. Start 2- and 3-tribe seasons and resume a v4 slot. Verify original opening results, water/canteens and supplies. No earned basket means no basket grant.
2. In both steering modes, move with one thumb and orbit with the other. Walk within hand reach, pick up coconut/wood, carry/place/re-pick and explicitly deposit at camp. Inspect pickup contact, crouch/feet, held props and slowdown. Move away or cancel before completion: no unit should be granted.
3. Carry an earned basket out, place it, fill with short wood/coconuts while another survivor contributes, then transport and unload at camp. Also place it loaded at camp and use grounded unload. Contents must survive placement, conversation, menus and save/load. Check capacity, carrier exclusivity and no insertion into a moving basket. Poles/full fronds travel directly.
4. Observe NPC collection, shared basket use, contested sources, return trips and rest/water. Unsafe entry must stop or leave the same goods at the last safe land point with no credit. Save loaded objects, reopen and continue without duplication/refill. Race two final-slot inserts across a save: outcomes and retained goods must agree.
5. Check stock tiers, minimum depletion delay/dawn quotas, no re-entry/offline refill, safe areas/background resume and sustained device performance. Record exact SHA, device/OS and a short capture for grip/camera failures.
