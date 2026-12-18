# Phase 5H.2 checkpoint

Base: PR #41 draft head `7f103718ad32ad2b0cfb4aa4fb7f99141fa7c72b`, compatible documentation-only successor to functional checkpoint `4e5f04560afda48e138c154ad0a214ef378ad7fc`. Separate branch `development/phase5h2-environmental-hunting`.

Scope: distributed authored Tonsai placements, physical clues, cavity/dig/uncover operations using PhysicalIdols, and separate assisted/unassisted review modes. Existing private artwork and temporary usable UI are reused. No later NPC hunting or UI redesign.

Survey: existing generated Tonsai layout contains twelve natural landmarks, trails, surface candidates and camp facilities. Actual terrain/navmesh/capsule survey found reachable clear ground beside all twelve. Existing metadata alone does not prove physical reach: candidate approaches must satisfy the current 0.85 m authority. New authored ground placements will be validated against actual scene contact, collision and paths. Masters remain unchanged. Private survey artifacts stay outside source control.

Compatibility decision: placement state v2 has an immutable, seeded authored catalog manifest. A new envelope version explicitly fences it from historical diagnostic v1 and no-idol saves. Existing saves never gain idols automatically. The review profile demonstrates one of each of five methods; this is not a season count/distribution policy.

Next: implementation, focused native/rendered/touch validation, separate owner-only candidate. Preserve prior evidence and deployments. Owner review pending.

Implementation checkpoint: `985f32a` adds the authored catalog (two choices for each of five methods), local hash-ranked deterministic selection, three required visible clues per default review, shared dig/uncover operations and transient physical access, envelope v4 for placement state v2, and a reusable scene adapter inheriting the accepted Belongings/Testing UI. All 16 authored physical locations passed actual scene approach/nav/LOS/retrieval checks (119 assertions), including controlled NPC operations. Placement/lifecycle suite: 152 passing checks after malformed-type validation fixes. Existing 45 item, 19 camp, 31 object, 23 registry, 131 mobile UI and 134 original-art assertions pass. Rendered/touch review and final exact-head checks remain in progress. No owner-device acceptance claimed.

Rendered testing exposed a shared CampTouch gap: stationary taps in the movement-side region never emitted deliberate object selection. Added the same short-tap gate used by camera-side selection while retaining drag movement, cancellation and concurrent camera ownership. The existing mobile UI suite now has 135 private-art checks, including four new input regressions. Placement/recovery suite expanded to 157; actual scene/picking suite to 132. Rendered verification is being repeated on this corrected input path; earlier screenshots alone are not a passed touch loop.

The actual browser run then exposed a second integration mismatch: universal unfamiliar-object UI used the resource hand-reach limit (0.5 m), disabling Examine at otherwise valid 0.85 m item approaches. The shared registry now accepts an optional authoritative examination guard; both physical item adapters provide it. The scene suite includes ten checks that the actual UI options agree with the item authority (142 total). No physical reach was increased or bypassed.

The prior object-interaction gesture test assumed any movement-side release could never select. It now exercises an actual joystick drag before release, preserving that movement regression, while the new stationary-tap behavior has separate coverage. The 31 object-interaction checks pass. This is an intentional input behavior correction, not a weakened reach/privacy check.
