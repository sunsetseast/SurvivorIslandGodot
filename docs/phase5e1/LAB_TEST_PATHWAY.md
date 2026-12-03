# Phase 5E.1 — owner iPhone Conversation Laboratory pathway

The Conversation Laboratory runs the real Phase 5E conversation engine on a
synthetic cast. It is owner-only, stays OFF in normal play, and is modeled on
`docs/phase5e/V9_TEST_PATHWAY.md`. Nothing is deployed by it.

**Status: the Lab package has NOT yet been built or verified on a device.**

## Two gates, both required
1. **Build flag.** `ci/build-tonsai.sh` writes
   `[survivor_phase5e_lab] conversation_lab=true` into the staged project only
   when `SURVIVOR_CONVERSATION_LAB=1`. The repository `project.godot` never
   carries it; no push/PR/main workflow sets it.
2. **URL parameter.** Open the build with `?convlab=1`. Without it the build
   plays exactly like normal v8.

`ConversationLab.enabled(flag, web, value)` is the single check; the early
branch in `application/game_app.gd` opens `application/lab/conversation_lab_view.gd`
and creates no identity, saves, cloud binding or game session.

## Cast and data
- Synthetic contestants only ("Castaway 01".."Castaway 18", neutral ratings,
  scenario-overridable). **No private assets or private cast are needed**; the
  Lab never reads `res://private_cast/`.
- The only file written is `user://conversation-lab/fixture-catalog.json`.
  No save slot, v9 test namespace or cloud sync is touched.

## How the owner gets a build
1. On a checkout of `phase5e1-lab` (no private stage required):
   `SURVIVOR_CONVERSATION_LAB=1 bash ci/build-tonsai.sh`
2. Package it:
   `python3 tools/tonsai/package_preview.py build/tonsai <dist> <sha>`
3. Upload `<dist>` only to the owner-private Site (`*.peachybeetle18.chatgpt.site`,
   access-controlled), from the owner's account. Never GitHub Pages.
4. On the iPhone (landscape), open `<preview-url>/?convlab=1`.

## Using the debug view
Pick a scenario, then Reset, Play script or Next step. Or talk interactively:
choose a partner, Talk to, then tap the engine's own choice buttons (follow-ups
are marked "> "). Wait 80 ticks / Wait for approach advance the real simulation.
The left pane is the full transcript; the right pane shows each step's result,
intents, new memories, new claims, relationship deltas, metrics and replay hash.

## Headless runner (tests and CI)
`tools/conversation_lab/conversation_lab_run.gd -- [--scenario id|all] [--json file] [--out report.json] [--verify]`;
`tests/conversation_lab_test.gd` runs in `ci/test-simulation.sh`.

## Not done yet (M1 partial)
Scenarios L1-L16 (current scenarios are generic placeholders), the full
metric set with `baseline_cedc8f9.json` and diff mode, and the dedicated UI shell.
Owner iPhone acceptance remains OUTSTANDING.
