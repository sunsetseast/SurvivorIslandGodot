# Phase 5E — owner iPhone v9 test pathway

v9 (social exchange) stays OFF in normal play. This pathway lets the owner try v9
on an iPhone from a **non-production preview build**. Nothing is deployed by it.

## Two gates, both required
1. **Build flag.** `ci/build-tonsai.sh` writes `survivor_phase5e/v9_test_pathway=true`
   into the staged project only when `SURVIVOR_V9_TEST_PATHWAY=1`. The repository
   `project.godot` never carries it. No push/PR/main workflow sets it, so the
   GitHub Pages build (`ios-safari-web-export.yml` on main) and normal PR builds
   cannot enable it.
2. **URL parameter.** In such a build the page must be opened with `?v9test=1`.
   Without it, the test build plays exactly like normal v8.

`SeasonSimulation.test_pathway_enabled(flag, web, value)` is the single check.

## What changes on the pathway (and only there)
- New openings initialise at ruleset 9; slot loads restore to 9
  (`SeasonSimulation.pathway_ruleset`). Normal play stays at 8.
- Saves use a separate storage namespace (`<prefix>-v9test`), so v9 saves never
  touch the normal guest or account slots, and normal slots are not visible there.
- Cloud sync is unbound on the pathway; v9 saves stay on the device.
  (The server also refuses v9 seasons through `normal_play_admits`.)
- The main menu shows "Phase 5E v9 test build: saves are kept apart from normal
  play and stay on this device."

## How the owner gets a build
1. Actions → **Godot Tonsai Camp** → *Run workflow* on `phase5e-spec`, tick
   **v9_test_pathway**.
2. Download the artifact **survivor-island-tonsai-static-preview-v9test** and host
   it the same way as other private static previews (not GitHub Pages).
3. On the iPhone, open `<preview-url>/?v9test=1`. Start a new marooning.

Local alternative: `SURVIVOR_V9_TEST_PATHWAY=1 bash ci/build-tonsai.sh`.

## Isolation guarantees (tests/exchange_storage_test.gd)
Both gates are needed; the repository flag is off; normal play stays at 8;
the pathway namespace is separate; a pathway v9 save never appears in normal slots;
normal play refuses v9 saves (slot load and server restore).

Desktop Chromium evidence (`tools/webstorage/`) is **not** iPhone acceptance.
Owner iPhone acceptance remains OUTSTANDING.
