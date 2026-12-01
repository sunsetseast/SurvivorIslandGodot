# Development efficiency and verification

This guide supports the root AGENTS.md and three repository-local development skills. It is intentionally independent of any active gameplay PR.

## Start a task
Start with [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md), then use the current target branch/PR, not an assumed historical head. Load only the requested phase spec, acceptance, checkpoint and relevant source/tests. On a client supporting skill mentions, use $survivor-implement, $survivor-qa or $survivor-review; otherwise explicitly ask the agent to read the corresponding .agents/skills/<name>/SKILL.md. No separate package or paid service is required for these files. Skill discovery depends on the client.

Minimal phase prompt:
- Target: branch or PR, approved phase and scope.
- Requirements: new behavior and non-goals.
- Acceptance: observable outcomes and important edge cases.
- Evidence: relevant screenshots, QA IDs or design-doc paths.
- Delivery: requested PR/amendment and any explicitly authorized preview.

Example: "Use $survivor-implement. Amend PR #17 only. Implement the approved marooning changes listed below; preserve existing behavior outside scope. Run targeted and relevant regression checks, report exact head SHA and remaining iPhone tests." Append the actual requirements, not just the example.

## Reuse existing verification
Read the target branch's scripts first; commands and test inventory evolve. At the merged Phase 5D baseline, the README and CI identify:
- `bash ci/install-godot-web.sh`: pinned Godot and matching template.
- `bash ci/build-web.sh`: Phase 0 smoke test and web export.
- `bash ci/test-simulation.sh`: presentation-free simulation/save regression suite.
- `bash ci/build-character-lab.sh`: separate rig/character lab validation/export.
- `bash ci/build-tonsai.sh`: prepare public-safe stage, import, bake navigation, execute staged tests and export. This is more expensive than a focused test; use once for relevant integrated changes rather than repeatedly rebuilding.
- For a prepared stage, the current build script invokes tests such as `godot --headless --path build/tonsai-project --fixed-fps 60 --script res://tests/marooning_test.gd` with the pinned binary. Ensure the stage contains the exact target revision and required assets; a stale stage invalidates evidence. Inspect the current script for flags and all test names.
- `.github/workflows/ios-safari-web-export.yml` runs Phase 0 on PRs and assembles/deploys public-safe Pages on main. Separate `character-lab.yml` and `tonsai.yml` run on pull requests and manual dispatch. Tonsai includes simulation, assembled game, dedicated Docker image and Chromium exercise. Verify current workflow definitions, event/ref and actual tested SHA; do not confuse a PR merge-ref check with an exact-head check. A green smoke check alone does not prove integrated regressions passed.

Merged marooning, living camp, water, gathering, harvesting and social phases already provide focused regression suites. Use the source/test map in PROJECT_OVERVIEW.md; inspect current staging scripts and run the smallest relevant production-path tests first. Run broader integrated checks at coherent readiness gates, not repeatedly for unchanged work. Current PR workflows already cancel superseded runs. Do not enable paid review or change workflow permissions automatically.

## Test evidence and owner acceptance
Record test command, commit SHA, environment, status (pass/fail/not run), and reason for any missing evidence. Keep automated logic tests, desktop browser checks and actual iPhone Safari acceptance separate. Check touch movement/orbit, landscape/resume, camera readability, performance and any phase-specific acceptance criteria on device. Only an owner-confirmed test is owner-device-verified.

Suggested PR handoff:
- Scope and exclusions
- Acceptance criteria and status
- Regression tests added/reused and actual results
- Risks, blockers and remaining manual checks
- Exact head SHA; verified authorized preview if applicable
- Recommendation (not a merge action)

## Review and cost discipline
Use review-only skill after implementation if meaningful risk warrants it. Repository-specific review guidance is in AGENTS.md; enabling automatic external reviews is an owner-controlled account/repository setting, not part of this PR. Avoid duplicate reviews for trivial docs-only changes. Do not use a full repository audit when a targeted diff is enough. Start with these three skills and add more only after repeated need is demonstrated.

## Resume after interruption
Before expensive checks and at coherent milestones, commit approved scoped changes to the same task branch, update the existing phase CHECKPOINT with completed and remaining steps, known failures, exact evidence references and the next small task. Resume by checking branch/head and dirty work, then read that checkpoint and only changed/relevant files. Reuse a prepared stage only after validating its source and toolchain; never assume a prior workspace persists. Do not create duplicate PRs or rerun unchanged research. Keep compact handoffs in repository/PR records, not in duplicated chat transcripts. Refresh project overview and relevant design documents when merged status or approved design changes; keep test evidence tied to the tested commit.

## Design and legacy parity
Use the product-level [decision register](design/GAME_DESIGN_BIBLE.md), relevant modular bible and [2025 migration map](design/LEGACY_2025_MIGRATION.md). For each legacy-dependent feature, record pinned reference commit/path, active semantic behavior, current Godot equivalent/gap, adaptation and non-goals, focused regression scenarios and acceptance. Do not copy obsolete DOM/JS infrastructure, hidden timers or private assets. Preserve canonical authority and current save compatibility. Treat candidate items as planning only; resolve conflicting requirements with the owner. Do not repeat reference-wide inventory or research when a relevant pinned map exists.
