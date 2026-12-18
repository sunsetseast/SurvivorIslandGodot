# Phase 5H.2 validation

Playable source: `eb67d716bef2d99f35396e6087e5b419248865ec`. Branch `development/phase5h2-environmental-hunting`, draft PR #42, stacked on unmerged draft #41. Functional baseline `4e5f045`; compatible base `7f103718ad32ad2b0cfb4aa4fb7f99141fa7c72b` adds review documentation only. Owner iPhone acceptance is pending. Temporary UI aesthetics remain deferred.

## Native evidence

Godot `4.7.2.stable.official.ed1daf0bf`, GL Compatibility. Commands used the isolated authorized Tonsai stage, with XDG data/config/cache under `/tmp/idol-*`:

```sh
godot --headless --path <authorized-stage> --script res://tests/idol_placement_test.gd
godot --headless --path <authorized-stage> --script res://tests/idol_hunting_camp_test.gd
godot --headless --path <authorized-stage> --script res://tests/mobile_discovery_ui_test.gd
```

| Suite | Checks | Failures | Evidence scope |
| --- | ---: | ---: | --- |
| idol_placement_test | 157 | 0 | 64 seeded catalogs; variation/determinism; mandatory visible physical clues; independent examination; controlled NPC transfer; lifecycle; stale writing; personal knowledge; malformed manifest; envelope fence; checksum and explicit recovery |
| idol_hunting_camp_test, originals | 148 | 0 | All ten opportunities and six clue sites; actual capsule/nav/LOS/reach/picking/retrieval; NPC operations; privacy; empty features; six assistance safety checks; final terrain-fitted patch |
| idol_hunting_camp_test, public fallback | 148 | 0 | Same final physical scene/authority coverage without restricted artwork |
| mobile_discovery_ui_test, originals | 135 | 0 | Existing usable landscape UI plus stationary movement-side selection, drag, cancellation and concurrent camera ownership |
| mobile_discovery_ui_test, public fallback | 131 | 0 | Same shared UI/input path without optional original-art view |
| physical_idols_test | 45 | 0 | Preserved v1 ownership/opening/authenticity/destruction/knowledge and generation recovery |
| physical_idols_camp_test | 19 | 0 | Preserved v1 physical scene, secret policy and controlled NPC contact |
| object_interaction_test | 31 | 0 | Shared dispatch, occlusion, stale reach, gestures, locators, supply privacy and save validity |
| interaction_registry_test | 23 | 0 | Reused spatial/owner-policy regressions |
| idol_art_view_test | 134 | 0 | Reused original-art/material/metre-scale/configured-note evidence; artwork/view authority unchanged |

The reused headless art audition still logs the known Dummy-renderer null-material cleanup diagnostics; editor import also logs sandbox socket-listener failures. Assertion passes are not a zero-diagnostic engine claim. No new script errors remain in the focused scene/authority checks.

These are per-suite assertion counts, not a new unique-check total. They do not replace or add to Phase 5H.1's separately reconciled 143 checks. The six historical conversation transcript failures remain documented in the preserved owner-preparation evidence at commit `663d842`; no conversation repair or broad rerun was undertaken.

The shared gesture regression now uses a real joystick drag before checking that release cannot select; a stationary tap is intentionally selectable on either screen half. A new optional examination guard makes the shared unfamiliar-object UI consult the item authority, correcting its earlier 0.5 m resource-reach mismatch without increasing physical reach. Ten scene assertions verify that agreement.

## Export, assets and privacy

Actual private Web release export passed using the pinned no-thread template. The established durable-sync loader patch and authenticated chunk/audio wrapper were applied. Exact reconstruction verified: WASM 39,514,754 bytes; game pack 48,604,512 bytes. The pack is streamed in three compressed parts, with the engine in one. No hosting/infrastructure configuration or previous deployment was modified.

An isolated packed-build audit confirms the exact source marker, hunting launcher, original-art availability, no browser observer/setup hooks, no exported tests and no real cast catalog. All 26 retained runtime art files match the previously verified original-master SHA-256 ledger. Private catalog mappings and runtime artwork remain outside public Git; no archive was recreated or master modified. Runtime note masking and configuration-derived text preserve the existing rules safeguard.

Empty and occupied natural locations share generic pre-discovery geometry/actions. Private items have deliberate unfamiliar-object identification. Searchable features have no ambient focus/ring, hidden locator, supply entry or Play projection. Owner knowledge is retained independently of item possession. Only transient active uncover leases are polled every 0.25 s; no global discovery/visibility scan was added. Contents instances persist across unrelated UI updates.

## Rendered touch and delivery

Real Chromium CDP touch events exercised the actual exported game at 956×440, 844×390 and 812×375. Test-only observation and actor approach setup were confined to separate QA packs; physical item operations used the production UI and authority.

| Rendered component | Actual result |
| --- | --- |
| Five-method discovery segment | 11 assertions passed, including all five opaque retrievals, three clue-independent concealed discoveries and reading the stale physical clue. A later harness Back-navigation assumption stopped the combined run; no discovery failure occurred. |
| Possession/transfer continuation | 11 assertions passed, including delayed opening, actual configured note reading and independent wrapping transfer. One later scroll assertion failed because the harness started its swipe in the fixed header rather than the scroll body. |
| Corrected final-source menu/persistence run | 17 assertions passed, zero browser errors: physical retrieval/open/read, actual touch scrolling and pinned controls at all three sizes, camera isolation, save/load of placement/ownership/read knowledge, transient-access reset and unassisted default. |
| Final terrain-only rendered check | 3 assertions passed, zero browser errors: independent digging and retrieval with the fitted patch, plus actual rendered capture. |
| Served release readiness | Protected startup and Testing touch capture passed, zero browser errors, no QA hooks. |

The navigation and swipe-coordinate mistakes were harness errors; corrected focused runs reused completed evidence. A parallel software-GPU screenshot timeout was rerun sequentially. Earlier failed attempts remain in private evidence; assertion counts are not combined into a claim that every historical harness run passed. The final source differs from the completed five-method run only by the separately tested earth presentation and excluded tests/docs. Fifteen actual rendered captures are provided in the protected gallery.

The separate Site was published through the established owner-private workflow, with one owner, no external visitors, groups or editors. All 14 anonymous GET/Range probes returned 401 across the page, gallery, screenshot, source marker, manifest, pack and engine. Authorized readback confirms the exact source SHA; all three served pack chunks, WASM and loader match the local manifest hashes. Native publication succeeded and the actual protected release rendered successfully. Previous Sites and access settings were not modified. Restricted URLs/imagery remain outside public Git; links are in the owner handoff.

## Owner testing

Open the new private Safari candidate while signed in with the owning account. Start unassisted to explore camp, trails and jungle without test destinations. Find and retrieve visible scrolls, then read them through Belongings. Tap a physical feature → Inspect → Examine cavity, Dig loose earth or Lift loose stone. Clue possession is never required. Retrieve a closed package, move elsewhere, then open it privately. Use Back to move within Belongings and Close to dismiss it; components can be examined/read/given separately.

For repeatable diagnostics append `?seed=42`. Testing → Enable assisted diagnostics offers landmark visits; hidden opportunities are labeled occupied/empty only in this opt-in menu. Seed 42 demonstrates shelter/exposed, ancient fig/partial, fallen giant/cavity, fern bowl/buried and limestone fissure/covered. Compare empty counterparts. Save/Load preserves the selected seed, placements, possession and knowledge. New unassisted exploration uses another seed. The gallery contains spoilers.

Review counts are diagnostic, not season balance. Physical bags, reward systems, a tribe flag, autonomous NPC hunting, witnesses, fake idols, rehiding and Tribal validity are not implemented. Software-rendered Chromium evidence cannot establish Safari hardware frame rate, thermal/battery behavior or physical touch comfort. Stop at owner review; no merge or owner acceptance.
