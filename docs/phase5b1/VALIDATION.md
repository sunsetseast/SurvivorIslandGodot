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
