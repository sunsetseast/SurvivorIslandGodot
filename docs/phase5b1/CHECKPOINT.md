# Phase 5B.1 checkpoint
Preparation only. Baseline merged #20: a51e89d14d708f33a5faf8eb01fa5e04df7e24e0.
Branch: phase5b1-equipment-water.
Completed by regular ChatGPT: legacy water/needs/contribution review, current code review, roadmap, equipment/survival/aquatic design and initial asset registry, implementation specification and acceptance criteria.
Next: Codex reads SPEC.md, AGENTS.md and existing implementation/QA skills; implements A–E and tests F in coherent commits on this branch. No code, tests or export performed by preparation. No new assets imported; private device and authenticated preview acceptance outstanding from 5A. Do not redo broad research. Record exact head and outstanding work as implementation progresses. Keep draft, no merge/deploy without explicit authorization.

## Milestone 1 — canonical stock primitives and restored duration
Based on preparation 1f02ef3d18d48c8a4d210f1402b3baba01c2f610.
Implemented an independent runtime definition layer, deterministic starting gear IDs,
idempotent grants, sustainable consumable pools and atomic restrictions (opt-in until
v4 integration). Preserved the v3 resource path and authentic v3 tests.
Fixed physical and abstract restored strenuous arrival overwriting remaining ticks.
Validation: Godot 4.7.2, GODOT_BIN=/usr/local/bin/godot bash ci/test-simulation.sh:
foundation, season compatibility, opening, Living Camp (186 checks), pooled stock
(2213 checks, including 1100 cycles) pass. Sandbox-only runs failed user:// access;
successful run used expanded execution access. No assets/export/deployment.
Next: integrate v4 water state, activity modes, reservations, migration and strict
codec; then presentation and focused acceptance. New personal_water.gd under
development is not part of milestone 1. Device acceptance remains outstanding.

## Milestone 2 — v4 simulation and persistence
Milestone 1 pushed: 3ed89263cf612314189889fa51e83661fabdf1fd.
Implemented v4 default fresh initialization and v2->v3->v4 / v3->v4 restore;
one-time full personal canteens, baseline equipment, exact integer sips,
finite reserve refill, shared well personal/tribal modes, arrival-based timing,
interruption, actual-deficit objective contributions, daily cap, 128-event ring,
purposeful unit-level equipment reservation/release and strict v4 validation.
Original v3 suite explicitly uses version 3 and non-upgrading restore; actual
v3->v4 migration is covered separately. Old spring work cancels on migration
without water/credit. Historical generated consumables consolidate by original
source/type; original opening rows and earned gear are retained. v4 bound is
258 inventory rows (v3 256 + two guaranteed gear rows), with atomic overflow.
Validation: GODOT_BIN=/usr/local/bin/godot bash ci/test-simulation.sh on Godot
4.7.2 passes foundation, compatibility, opening, Living Camp 186 checks and
equipment/water 2307 checks. Log: /tmp/phase5b1-v4-all.log (environment-local).
Next: finish/validate HUD, safe-land and restored-presence integration; strengthen
boundary tests; one integrated stage/export. Private cast/branding inputs are
absent from this fresh checkout: opening_application_test requires explicit real
private stage, so cannot substitute fixtures for its private acceptance.
No new ground nodes, assets, SQL, sync or deployment.

## Milestone 3 — presentation and boundary regressions
Milestone 2 pushed: 3248175 (full SHA in Git history).
Completed the safe-land drink observation, restored human presence check,
lightweight per-physics activity projection, personal/tribal well buttons with
progress/cancel, exact own water results, separate canteen/hydration display,
both food choices and finite reserve button. Added watermark rollback protection,
strict malformed-stock handling, kg/L summary correction, and expanded tests.
New v4 transfer creation is disabled (historical v3 splits remain readable);
this avoids inventing acquisition provenance for repeated splits.

Current evidence: simulation suite passed 2347 checks plus 186 authentic v3
checks; final two summary/malformed-row assertions added and final run pending.
Production HUD test passes. Existing Tonsai test passes all four controls/steering
combinations, 0 failures, 668.98 m walked, 55 NPC arrivals.
A pause-guard regression blocking dialogue close was found by that test, fixed,
and the test rerun successfully. Temporary technical catalogs are now removed
by the new HUD test and never replace a real catalog.

Private opening application test is blocked at its explicit private-stage
prerequisite. Its earlier technical-catalog lifecycle pass is not private evidence.
All 11 private brand files absent; no private visual acceptance. Matching web
template installed with repository checksums. See VALIDATION.md for commands,
limits and owner device steps.
Precise next task: one local web export from the already prepared stage after
syncing final scripts; verify artifact headers/allowlist, record final test/export
results and exact implementation commit, update existing draft PR only.

## Final automated handoff
Implementation commit: f1857ee6ebbffdb3163a6d61b33d63884f784027.
Final simulation run: all suites pass, 186 authentic v3 checks and 2349
equipment/water checks, zero failures. Final production HUD integration:
0 failures. Existing Tonsai control regression: 0 failures.
Single local web export succeeded from the same implementation; expected
HTML/JS/PCK/WASM headers, non-threaded web, title and 277-file export allowlist
verified. PCK SHA-256:
b1b77b4d6ef24ea7897f83b2257f6e847739d080abb36664d18d18ea562d8b09.
Required branding probe against exported pack correctly FAILED: all 11 private
resources absent. Opening application test without the technical fixture
correctly stops at missing real private-cast prerequisite. No private acceptance
claimed. Export is local only; no deployment, merge, database or cloud change.

Implementation and automated verification complete within available inputs.
Precise next task: owner supplies the existing authorized private stage to run
opening_application_test and required 11-resource branding validation, then
performs iPhone 17 Pro Max Safari landscape acceptance using VALIDATION.md.
Keep draft PR #21; do not rerun completed research or broad deck stress.
The final report/checkpoint commit is documentation only; tested code remains
the exact implementation SHA above.

## Final corrections — unlimited well, no reserve
Supersedes prior reserve-related implementation/evidence: removed reserve HUD
button and refill logic; retained historical water rows for save compatibility,
hidden from usable v4 camp supplies. Unlimited well, canteens, timed modes, NPC
behavior and contributions preserved. Catalog unchanged. Specification and
equipment bible updated; title assertions and remaining styles/positions intact.
HUD and title-boundary focused tests pass. Simulation/save suite rerun underway.
No repeated export or deployment.

Private recovery investigation: prior external asset/hosting directories absent,
private staging inputs unset; public Actions deliberately exclude them. Existing
owner-private saved Site version/archive confirmed through authorized connector.
Archive retrieval failed authorization/resolution, so recovery is not complete.
This corrects the earlier implication that no recovery source was available.
Next: finish focused simulation, push corrections to draft #21, verify Actions;
owner/private input recovery and iPhone acceptance remain outstanding.

Correction implementation pushed: 5a9a940b6a943377ab2fc623aadebfa4a41e1123.
Final focused local evidence: simulation/save suites PASS, 186 authentic v3 and
2351 equipment/water checks, zero failures; equipment_water_ui_test PASS;
unchanged title_test PASS (all HUD Buttons <=147 minimum width). Existing baked
stage reused, no new export. Actions triggered on correction push; verify final
head's three workflows before handoff. No private staging recovery yet: saved
private archive exists but download authorization/resolution fails.

## Foundation stabilization — server staging
Starting point eb453992db9ef30a592fd54bdded981c46a54382.
Server root cause: ci/build-server.sh retained a four-file simulation allowlist,
omitting LivingCampRules, CampResources, SurvivorOpeningHandoff and PersonalWater.
Opening validation also requires pure MarooningSession/Race/Scramble/SupplyCatalog.
Added only those code dependencies; no UI/private art/catalog bytes added.
Reused existing Tonsai stage, baked 459 public collision bodies (no export).
TONSAI_SERVER_BAKE=$PWD/build/tonsai-project GODOT_BIN=/usr/local/bin/godot
bash ci/build-server.sh: PASS editor import + server/main.gd --check-only.
Next: verify Docker through existing workflow after navigation fix. Raft fixture
and correction under development separately; no camp gameplay changes.

## Foundation stabilization — private continuity
Server correction cb642d2 compiles successfully; Docker verification remains for
existing Actions. Private staging inputs are absent in this environment.
Authorized private source is registered, but a single refreshed retrieval failed
"file could not be authorized or resolved". No assets recovered or replaced.
See PRIVATE_CONTINUITY.md for owner action and private manifest/archive procedure.
Private metadata and paths are intentionally omitted from this public record.
Original two-tribe navigation trace is running to check recovery allocation
before finalizing the bounded navigation correction.

## Foundation stabilization — navigation evidence
Private continuity note committed as 75e78f5, without sensitive source metadata.
Original observed-position/exhausted-budget fixture: 0.021 m in 120 s, arrival
FAIL. Unspent control reaches shore. Small correction splits the finite recovery
budget between contested approach and one-time resolved-reward dock detour:
three attempts each, no resetting counters or unlimited loops. No change to hull
queries, strokes, physical displacement, cargo or arrival/timeout rules.
Both-format fixtures pass (~58.6 m, 33.1/35.8 s, one dock recovery); denied-clearance
case proves the finite cap and no ghost movement. Existing vessel-progress cases
and simulation/save compatibility pass. Final explicit cargo ownership/crew assertions PASS in both formats.
Original full two-tribe trace passed locally at 139.75 s and showed pre-dock
recovery. Exact allocation in the failed CI run was not recorded; do not claim
that complete CI failure was reproduced locally. Fixture establishes the counter
failure mechanism. Next: push navigation correction, verify existing concurrent
2/3-format tests and Docker build in Actions on final head; no local web re-export.

Final focused navigation fixture (including cargo conservation and denied-clearance
cap): PASS in 2/3 formats; existing vessel_progress_test: PASS, three cases.
Final server stage import/check-only with corrected navigation dependency: PASS.
No local web export. Remaining task is final-head Actions: concurrent arrival
at unchanged 360-second limit, code-only Docker image, and remaining integrated
regressions. Do not repeat completed local tests/research while waiting.

## Integrated stabilization evidence / controlled retry
Implementation 280ac10e41a8ec72c9e6be0d348661da49ffa81a:
Actions run 46208492053 passes new stalled-approach regression and existing full
2/3 concurrent arrival tests (Concurrent physical: 0 failures). Simulation/save
gate also passes. It then fails existing marooning collection acceptance:
"Each NPC collects or chooses a seeded early swim: 16", before the modified
raft-recovery path, and Docker is skipped. No collection code/test changed.
Record this as a separate integrated blocker, not an arrival regression or green
pipeline. This documentation-only push provides one controlled repeat of the
existing workflow to reach the required Docker verification. Do not weaken or
expand into collection gameplay; if repeated, report blocker and verify exact
Docker command separately. No local re-export.
