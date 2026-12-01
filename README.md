# Survivor Island — Godot

A third-person tropical island survival and social simulation. The merged Phase 5D baseline includes configurable seasons, permanent marooning-to-Day-1 handoff, living camp, water, physical gathering and harvesting, directional social memory and voluntary practical cooperation. Normal local gameplay uses ruleset v8; historical saves and technical laboratories remain supported. Challenges, strategy, voting and the complete season loop remain future phases.

**Start here:** [Project overview, source/test map and current status](docs/PROJECT_OVERVIEW.md) · [Game design bible](docs/design/GAME_DESIGN_BIBLE.md) · [Design roadmap](docs/design/PHASE_5_ROADMAP.md) · [Development workflow](docs/DEVELOPMENT_WORKFLOW.md) · [Repository instructions](AGENTS.md). The [technical design](docs/TECHNICAL_DESIGN.md) covers architecture and earlier milestones. Run `bash ci/build-tonsai.sh` with the pinned Godot toolchain for the game; `ci/build-web.sh` is the separate Phase 0 laboratory. Public Pages serves a public-safe Tonsai build at the root, with Phase 0 and character lab at separate subpaths; verify actual deployment separately.

## Phase 0 laboratory

Phase 0 tests the iPhone-only build and preview workflow on Godot 4.7.2 stable. The scene uses Godot primitives for a short movement and camera test.

## Test the Phase 0 laboratory on iPhone 17 Pro Max

1. Find **Publish GitHub Pages preview** in the latest successful main-branch [Actions run](https://github.com/sunsetseast/SurvivorIslandGodot/actions/workflows/ios-safari-web-export.yml). Open its deployment URL in Safari and append `/phase0/` to the Pages root if testing this laboratory. The root serves the public-safe Tonsai game; for current full-game checks see the project overview and relevant acceptance matrix.
2. Turn off Portrait Orientation Lock and rotate the phone sideways. Wait for the beach, character and FPS display to appear.
3. Drag your left thumb from inside the left half of the screen to walk. Drag your right thumb from inside the right half to orbit the camera. Try both together, then lift each thumb separately to check that its input stops.
4. Rotate back to portrait and then back to landscape. Switch tabs and return. Check that the game resizes, the HUD stays legible, and controls respond again.
5. Note the initial load time and FPS while moving. After two to three minutes of short walks and camera turns, check for hitching, heat, reloads, and crashes. Stay on the sand. The scene has a finite collision plane.

On desktop use **WASD** or the arrow keys to walk, and right-drag to orbit the camera.

## Builds and preview

GitHub Actions imports the project, runs the headless smoke test and builds a single-threaded WebGL 2 export from the official Godot 4.7.2 editor and matching template. Each build uploads an artifact, and successful builds on `main` publish the same files to Pages.

For initial Pages setup, a repository administrator selects **Settings → Pages → Build and deployment → Source → GitHub Actions**. Then run the workflow on `main` from the **Actions** tab. The Pages deployment is a hosted preview. Keep private art and contestant references out of any public build.

To reproduce the build on Linux x86-64, run:

```sh
bash ci/install-godot-web.sh
bash ci/build-web.sh
python3 -m http.server 8000 --directory build/web
```

Open `http://localhost:8000/` in a browser. The smoke test covers scene initialization, player collision with the beach, the active camera, simultaneous movement and orbit, and touch cancellation. The build checks that the HTML, JavaScript, WebAssembly and resource pack were produced. Browser and device checks are recorded separately.

## Reference projects

- `sunsetseast/SurvivorIsland2025`
- `sunsetseast/SurvivorIsland3Dprototype`
