# Phase 5E.1 M1 — Conversation Laboratory

M1 implementation, exported Web verification and owner-private publication are
complete at runtime candidate `99013c1ee59b0cffa7a8e8ca8665729dd487f8ac`.
All three required candidate CI workflows passed. The later validation/QA-only
follow-up does not replace that published runtime candidate. Continues PR #29 on `phase5e1-lab`, targeting
`fix/phase5e-private-integration`; no merge. Engine baseline:
`cedc8f96e25514c905f2e447b2ddd4712733cfd9`.

Implemented: L1–L16, full command/option/event/transcript capture, owner-scoped
state probes, 34 explicitly classified specification measurements, saved baseline
and comparison, synthetic player/partner selection, Play/Analysis shell, isolated
entry, and frame-yielding deterministic replay. The isolated shell supports touch
menus, transcript dragging, request-first choices and replay input locking. No M2 conversation overhaul.

Production changes are optional catalog injection in `SeasonSimulation.restore`
and `SaveCodec` validation for synthetic fixture restoration. Defaults remain the
private catalog. No resolver, dialogue content, initiative scores, NPC autonomy,
relationship effects, retention limits, normal saves or cloud behavior changed.
Observer overrides delegate exactly once. Parity tests compare actual commands,
snapshots, RNG and normal scheduling with an uninstrumented simulation.

The canonical hash normalizes integral JSON number representations; it does not
normalize simulation behavior. Real SaveCodec validation remains mandatory in
reload probes. Frames yielded between ticks preserve the synchronous report hash.

See [LAB_TEST_PATHWAY.md](LAB_TEST_PATHWAY.md),
[VALIDATION.md](VALIDATION.md), [SCENARIOS.md](SCENARIOS.md), and the generated
[definitions](scenario_definitions.json). Owner physical iPhone acceptance remains
outstanding. Publication/CI evidence belongs in VALIDATION, not an inferred pass.

## M2 continuation

M2 is developed separately on `phase5e1-m2` from `82fb50b`, targeting this
M1 branch. See [M2_VALIDATION.md](M2_VALIDATION.md) for the owner-corrected
acceptance slice and evidence. This does not replace the M1 baseline or release.

## M4 continuation

Draft PR #32 continues the approved M3 candidate without merging. The M4 owner
corrections, controlled deck-traffic investigation and targeted evidence are in
[M4_VALIDATION.md](M4_VALIDATION.md). Existing M1–M3 publication and baseline
records remain historical evidence; M4 requires its own exact-head CI and
exported/private-host verification.
