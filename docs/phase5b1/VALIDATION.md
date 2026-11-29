# Phase 5B.1 validation

Godot 4.7.2.stable.official.ed1daf0bf; Compatibility. Automated evidence is
Linux/headless, not iPhone acceptance. No deployment or database changes.

## Automated evidence
- `GODOT_BIN=/usr/local/bin/godot bash ci/test-simulation.sh`: foundation,
  technical/configurable compatibility, opening, authentic v3 Living Camp,
  and v4 equipment/water. Covers both tribe sizes; fresh/empty cargo; v2/v3
  migration; exact save round trips; seeded continuation; full/partial/empty
  sipping and rounding; wrong owner/site/revision; refill timing/cancel;
  shared capacity; competing service completion; actual other-recipient ml;
  point cap/dawn reset; event ring; historical water compatibility; food needs; purposeful
  exclusive gear; stale save water watermark; 1100 acquire/consume cycles;
  overflow, original history, summary units and malformed stock.
- `TONSAI_STAGE_ONLY=1 GODOT_BIN=/usr/local/bin/godot bash ci/build-tonsai.sh`:
  one disposable public-safe stage, import and navigation bake.
- In that stage, `godot --headless --path build/tonsai-project --fixed-fps 60
  --script res://tests/equipment_water_ui_test.gd`: production HUD/session
  integration, fill/cancel, movement interruption, safe-land drinking, both
  food buttons, compact canteen display, landscape layout. Technical catalog
  is created only when absent and removed afterward; real catalogs preserved.
- Same stage/flags with `res://tests/tonsai_test.gd`: 0 failures, all four
  controller/steering combinations, two-thumb input, swim cycles, touch
  cancellation and corrupted-delta regression; 668.98 m walked, 55 NPC arrivals.
- `opening_application_test.gd` without private assets: blocked at explicit
  private-stage prerequisite. An earlier run saw the temporary technical
  catalog and passed lifecycle checks; that is NOT private-cast acceptance.
- All 11 private brand resources (logo, two buttons, two parchments, font and
  five tribe banners) are absent. Staging guards and asset paths preserved;
  visual/resource acceptance cannot be claimed.

## Decisions and limits
- v4 retains v3's conditions/clock. Old spring activities cancel on migration
  without a refill; other activities keep their remaining work.
- Original opening records remain, including zeros and acquired quantities.
  Generated v3 consumables consolidate by tribe/type/unit/original source,
  retaining quantity and previously recorded acquisition totals. Historical
  generated gear remains. New generic transactions cannot mint equipment,
  rewards, luxury or water. New v4 splits are disabled; authentic v3 transfers
  remain readable. Pooled acquisitions are trusted APIs only, with no new nodes.
- v4 inventory cap is 258 rows to admit two baseline gear records even from
  a full 256-row v3 inventory. Cumulative quantity/provenance is bounded;
  overflow rejects atomically. There is no unbounded history growth.
- Tool reservation currently permits machete/hand tools for existing work
  only, without invented production. No gear borrowing UI for future tasks.
- v4 stays local for guest/account. Existing v1 cloud fence is unchanged;
  server v4 compatibility is deferred. No social effects or witness claims.
- Private-cast application, 11 branding resources, Safari performance and
  actual device touch/layout/resume remain owner acceptance.

## Owner playtest
Use an authorized private staging environment with the existing cast/brand
inputs; keep the PR draft. Run the private opening application test and check
all 11 brand resources before any authorized preview.
On iPhone 17 Pro Max Safari landscape:
1. Start two- and three-tribe seasons, including empty cargo. Confirm baseline
   pot/machete, full 1000 ml canteen, unchanged opening supplies and branding.
2. Drink on land, then try swimming, dialogue and menus. Confirm water drops
   separately from hydration and full hydration wastes nothing.
3. At the well, run personal (4 s) and tribal (12 s for six / 16 s for nine)
   fills. Cancel/move away before completion; save midway and reload both
   still at well and away. Check no instant/free hydration or duplicate credit.
4. At shelter, eat coconut/fruit, try at full nutrition, and verify historical water is absent from usable camp supplies. Check kg/L and zero-quantity supply summaries.
5. Confirm own team contribution changes only for actual water delivered to
   others; private NPC/rival condition and contribution data stay hidden.
6. Test both steering modes with simultaneous move/look, landscape safe areas,
   dialogue close, menu/background pause/resume, day/night and save continuation.

## Final recorded result
Implementation tested/exported: `f1857ee6ebbffdb3163a6d61b33d63884f784027`.
Final simulation: all suites pass, 186 v3 checks and 2349 equipment/water
checks, zero failures. Final HUD integration passes; existing controls pass.
The later checkpoint/report commit changes documentation only.

Single local export:
`godot --headless --path build/tonsai-project --export-release Web ../tonsai/index.html`
passes; HTML/JS/PCK/WASM are nonempty with expected headers, non-threaded web
and Survivor Island title. Export log lists 277 packed files with no tests,
tools, temporary fixture catalog or private assets. PCK: 28,717,876 bytes;
WASM: 39,514,754 bytes. PCK SHA-256:
`b1b77b4d6ef24ea7897f83b2257f6e847739d080abb36664d18d18ea562d8b09`.

Existing `tools/tonsai/verify_private_brand.gd --required` against that PCK
returns failure with all 11 resources missing, source marker matching the
implementation SHA. This export is public-safe technical evidence, not an
approved private/device build, and has not been deployed.

## Final corrections (supersedes reserve-related evidence above)
Freshwater well supply is unlimited. Personal canteens, sips, timed personal/
tribal service, NPC decisions and actual-delivery contributions are unchanged.
Removed the reserve HUD button and refill function. Historical water rows remain
unchanged in snapshots/migration; v4 hides them from camp supplies and rejects
their generic mutation. Old marooning definitions remain untouched.

Focused corrections: simulation/save suites, equipment/water HUD, unchanged
title boundary (including every Button's <=147 minimum width) run on Godot 4.7.2.
HUD and title pass. No assertion threshold, styling or remaining button position
was changed. Existing stage reused; no repeated export.

Private-input investigation: earlier checkpoints identify an external assets
directory and external hosting checkout; neither exists in this environment.
Private staging variables were not supplied. Public Actions intentionally reject
private staging inputs. Connected Sites confirms the established owner-private
publication still exists with no external visitors, and its latest saved source
archive remains registered. Attempted authorized archive download failed:
"file could not be authorized or resolved". Thus missing local inputs do not
establish loss of the approved assets. Recovery through the existing saved
private publication remains the route, but is not completed in this session.
No private asset regenerated, replaced, committed, or published; no sharing change.
Private build/11-resource and actual iPhone acceptance remain outstanding.

Correction code commit: 5a9a940b6a943377ab2fc623aadebfa4a41e1123.
Focused local suites PASS: 186 v3 checks, 2351 equipment/water checks,
water HUD 0 failures, unchanged title boundary 0 failures. Later documentation
commit only records this evidence; GitHub Actions status is checked separately
at handoff against the final pushed head.

## Foundation stabilization
Starting source: eb453992db9ef30a592fd54bdded981c46a54382.

Server staging diagnosis reproduced by removing the omitted code from an isolated
copy: undefined LivingCampRules, CampResources, SurvivorOpeningHandoff and
PersonalWater caused parse failures. The repaired explicit allowlist includes
those four simulation classes and their four pure marooning dependencies.
Existing editor import/server --check-only pass using the already baked geometry;
459 public collision bodies were baked without a new web export. No host UI,
private catalog, branding, account/security or production configuration changed.
Docker is accessible with expanded execution permissions. The existing Actions
Docker step will verify packaging; no duplicate local image bake was started.

Navigation: original move_raft used one lifetime three-attempt backwater counter
even after switching to the distinct resolved-reward dock route. The focused
observed-position fixture with that counter exhausted moved only 0.021 m in
120 seconds and failed arrival; an unspent-budget control reached shore.
The correction gives the one-time dock detour its own three-attempt budget.
Counters never reset; at most three contested and three dock recoveries are
possible. Existing stroke forces, actual reverse travel, hull queries, waypoints,
ownership and arrival conditions are unchanged. No timeout or assertion weakened.

Both-format physical fixtures with prior budget spent now traverse about 58.6 m
and reach shore in 33.1/35.8 active seconds using one dock backwater. Permanent
denied-clearance checks verify exactly three dock attempts, zero displacement
and no fabricated arrival. Crew/cargo assertions accompany this fixture.
Existing vessel_progress_test passes all three loaded-hull dock cases.
Simulation/save compatibility suites pass (186 v3, 2351 equipment/water checks).

The complete original two-tribe flow passed locally at 139.75 seconds; its trace
showed recovery before dock-route creation. This does not reconstruct the failed
CI run's exact counter history, which was not logged. The focused test establishes
the exhausted-budget failure mechanism; existing concurrent 2/3-format tests
remain unchanged except added recovery-counter diagnostics. Full Actions arrival
and Docker results must be checked on the final pushed head.

Private continuity remains blocked by authorized source retrieval; see
PRIVATE_CONTINUITY.md. No private build, deployment or device acceptance claimed.

Final implementation 280ac10e41a8ec72c9e6be0d348661da49ffa81a, Actions run
46208492053: stalled-approach and full concurrent 2/3 arrival checks PASS;
simulation/save PASS. Later existing collection acceptance fails for NPC 16
("Each NPC collects or chooses a seeded early swim"), blocking Docker. This
collection gate runs before the altered raft navigation phase; neither collection
code nor its assertion was changed. It is a separate blocker, not evidence of a
server compilation failure. A documentation-only evidence push provides one
controlled existing-workflow retry; retain all assertions and timeouts.
