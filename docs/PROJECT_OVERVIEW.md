# Survivor Island — project overview and implementation index

Verified documentation baseline: main merge of [PR #25](https://github.com/sunsetseast/SurvivorIslandGodot/pull/25), `da06bb7a44380c635ca9d1a8ae6baa1be45507a5`, 2026-12-01. This is a compact navigation and status document, not a substitute for requirements or the actual target branch. Refresh affected rows after each phase; check current Git refs/PR metadata before acting.

## Read this first

Read [AGENTS.md](../AGENTS.md), this index, the requested phase's SPEC/ACCEPTANCE and latest CHECKPOINT, then only the relevant sources/tests. Use [DEVELOPMENT_WORKFLOW.md](DEVELOPMENT_WORKFLOW.md) for builds and delivery. Historical plans and preparation headings may describe work that has since merged. A current PR, current source and exact-head evidence take precedence for implementation status; approved design decisions take precedence over older proposals for intended behavior. Stop and flag conflicts rather than silently inventing scope. No broad audit or legacy comparison unless the task actually needs one.

## Product direction

A premium, immersive third-person 3D Survivor simulation: explore a believable tropical island, survive as a contestant, work with an autonomous tribe, form relationships and eventually compete in challenges, make strategic decisions and vote at Tribal Council. Single-player first; private multiplayer is a foundation, not the finished multiplayer game. Native mobile stores are a later release goal. Main playtest target is iPhone 17 Pro Max Safari landscape, independent two-thumb analog movement/camera orbit; preserve both steering modes (B default). Godot 4.7.2, typed GDScript, Compatibility renderer, single-threaded Web export. Stylized realism, not crude primitive/cartoon presentation. Premium tropical wood/parchment/stone/tribal UI, compact readable HUD, preserve approved branding. UI overhaul details are owner-directed visual work, not an instruction to modify existing screens in unrelated tasks. Analog light/firm movement for walk/run is intended UX direction; do not remove existing controls without scoped approval.

Simulation must matter: actual presence, resources, skills, needs, voluntary cooperation and grounded evidence, deterministic outcomes and bounded state. NPCs use equivalent semantic rules; only the loaded camp needs physical presentation, rivals can run abstractly. Do not hardcode outcomes by real contestant identity or leak unseen opinions/knowledge. Prefer completed playable season loop over premature polish, while preserving existing regressions. No new paid dependencies or services without approval.

## Implemented baseline

Merged does not mean deployed, visually approved, independently reviewed or accepted on the actual phone. This table records source status only, unless explicit evidence is linked.

| Milestone | Current implementation at baseline | Primary references |
| --- | --- | --- |
| 0–2 | Web/character labs, Tonsai environment, land/wade/swim, independent camera and two steering modes | [technical design](TECHNICAL_DESIGN.md), [phase 1](phase1/README.md), [phase 2](phase2/README.md), [controllers](phase2/CONTROLLERS.md) |
| 3A–3D | Local session, guest/account/save foundation, cloud compatibility boundaries, private multiplayer prototype, native export readiness | [technical design](TECHNICAL_DESIGN.md) |
| 4A–4C | Live title, selection and configurable season setup; private catalog/branding; two/three-tribe configurable flow | [technical design](TECHNICAL_DESIGN.md), [historical handoff](WORK_HANDOFF.md) |
| 4D.3.2 / [#17](https://github.com/sunsetseast/SurvivorIslandGodot/pull/17) | Physical supplies, 60-second collection, voluntary departure and cutoff, raft boarding/paddle race, shore arrival; current automatic course selection (paddling controls propulsion) | [opening presentation](phase4d3_2/PRESENTATION.md), [design](phase4d3_2/DESIGN.md) |
| 4D.4 / [#19](https://github.com/sunsetseast/SurvivorIslandGodot/pull/19) | Permanent opening handoff, earned stock, retry-safe Day 1 commit, actual tribe, unlit facilities, Continue/Load | [checkpoint](phase4d4/CHECKPOINT.md), [technical design](TECHNICAL_DESIGN.md) |
| 5A / [#20](https://github.com/sunsetseast/SurvivorIslandGodot/pull/20) | Living clock, condition, inventory and activities (v3) | [phase 5A](phase5a/README.md) |
| 5B.1 / [#21](https://github.com/sunsetseast/SurvivorIslandGodot/pull/21) | Equipment and canteens, unlimited well, personal/tribal refill, actual objective contribution (v4) | [spec](phase5b1/SPEC.md) |
| 5B.2 / [#22](https://github.com/sunsetseast/SurvivorIslandGodot/pull/22) | Physical collection/carry/place, shared portable baskets, communal deposit, NPC logistics (v5) | [spec](phase5b2/SPEC.md) |
| 5B.3 / [#23](https://github.com/sunsetseast/SurvivorIslandGodot/pull/23) | Active bamboo/deadwood/palm harvest, real drops and clearance (v6) | [spec](phase5b3/SPEC.md), [acceptance](phase5b3/ACCEPTANCE.md) |
| 5C / [#24](https://github.com/sunsetseast/SurvivorIslandGodot/pull/24) | Directional relationships, trusted event-time observations and owner-private memory (v7) | [spec](phase5c/SPEC.md), [acceptance](phase5c/ACCEPTANCE.md) |
| 5D / [#25](https://github.com/sunsetseast/SurvivorIslandGodot/pull/25) | First impressions, owner-specific reputation/influence, narrow voluntary practical requests, actual fulfillment (v8) | [spec](phase5d/SPEC.md), [checkpoint](phase5d/CHECKPOINT.md), [acceptance](phase5d/ACCEPTANCE.md), [validation](../VALIDATION.md) |

Normal local GameApp initializes/restores v8; historical explicit simulation API defaults remain v7 or earlier as applicable. Ruleset version is not a synonym for save envelope schema. Preserve stepwise migrations, original opening history, exact RNG, two-generation recovery and downgrade fences. Later local rulesets do not imply compatible production cloud sync. Never change live services or private preview authorization as part of ordinary gameplay work.

## Source and test map

Paths below are relative to repository root and are navigation starting points, not a complete file inventory. Read current implementations and existing tests before changing interfaces.

| Domain | Main source entry points | Relevant tests (under tests/) |
| --- | --- | --- |
| App, title, selection, setup, session lifecycle | application/game_app.gd, application/location_manager.gd, application/selection/, application/presentation/ | application_test.gd, title_test.gd, selection_test.gd, phase4c_test.gd, opening_application_test.gd |
| Semantic state and scheduling | simulation/season_simulation.gd, simulation/camp_simulation.gd, simulation/game_session.gd, simulation/local_game_session.gd, simulation/game_state_data.gd | foundation_test.gd, session_test.gd, living_camp_test.gd, season_compatibility_test.gd |
| Save and account boundaries | persistence/save_codec.gd, persistence/local_save_provider.gd, persistence/local_data_store.gd, application/connected/, supabase/ | credential_test.gd, configurable_cloud_test.gd, season_compatibility_test.gd, tribal_storage_test.gd; supabase/tests/ |
| Physical player/camera/touch and Tonsai | controllers/, tonsai/camp.gd, tonsai/npc.gd, tonsai/hud.gd, tonsai/terrain.gd | tonsai_test.gd, phase4c_camp_test.gd, benchmark_test.gd, navigation_recovery_test.gd |
| Opening and marooning | marooning/session.gd, marooning/scramble.gd, marooning/deck_traffic.gd, marooning/ship_access.gd, marooning/race.gd, marooning/raft.gd, simulation/opening_handoff.gd | opening_test.gd, opening_application_test.gd, marooning_test.gd, deck_traffic_test.gd, race_physical_test.gd, race_ui_test.gd, moving_board_test.gd, shallow_exit_test.gd |
| Camp resources / water | simulation/camp_resources.gd, simulation/living_camp_rules.gd, simulation/personal_water.gd, tonsai/hud.gd | living_camp_test.gd, equipment_water_test.gd, equipment_water_ui_test.gd |
| Gathering / harvesting | simulation/gathering.gd, simulation/gathering_jobs.gd, simulation/gathering_paths.gd, simulation/harvesting.gd, tonsai/gathering_scene.gd, tonsai/gathering_visual.gd, tonsai/gathering_grip.gd, tonsai/harvesting_visual.gd | gathering_test.gd, gathering_ui_test.gd, harvesting_test.gd, harvesting_clearance_test.gd, harvesting_npc_test.gd, harvesting_terrain_test.gd, harvesting_render_test.gd, harvesting_ui_test.gd |
| Social / tribal dynamics | simulation/social_state.gd, simulation/social_visibility.gd, simulation/tribal_dynamics.gd, simulation/season_simulation.gd, tonsai/camp.gd, tonsai/hud.gd | social_test.gd, social_events_test.gd, social_continuation_test.gd, social_followup_test.gd, social_physical_test.gd, tribal_dynamics_test.gd, tribal_encounters_test.gd, tribal_cooperation_test.gd, tribal_integration_test.gd, tribal_storage_test.gd, tribal_physical_test.gd, tribal_ui_test.gd |
| Private multiplayer | simulation/remote_game_session.gd, multiplayer/wire.gd, server/ | ci/build-server.sh, server Docker build, applicable session/credential tests |
| Build, staging, exports | ci/install-godot-web.sh, ci/test-simulation.sh, ci/build-tonsai.sh, ci/build-web.sh, ci/build-character-lab.sh, tools/tonsai/, .github/workflows/ | current scripts are executable test inventory; do not assume old commands or stale staged files |

## Design bible and roadmap

Start with the [game design bible and decision register](design/GAME_DESIGN_BIBLE.md) for full product vision, owner direction, open questions and scope. Read only relevant sections; modular design bibles remain canonical for detailed mechanics:
- [UI/UX design](design/UI_UX.md): owner visual direction, compact HUD, controls, modular asset contract and future UI Lab.
- [Challenge research](design/CHALLENGES.md): deferred candidate catalogue and engine principles.
- [2025 migration brief](design/LEGACY_2025_MIGRATION.md): pinned reference, phased coverage/gaps, source/test map, semantic migration rules.
- [Documentation audit](design/DOCUMENTATION_AUDIT.md): reconciliation scope and evidence limits.
- [Phase 5 roadmap](design/PHASE_5_ROADMAP.md): ordered remaining development.
- [Survival activities](design/SURVIVAL_ACTIVITIES.md): physical work, water, shelter, fire, social work, idols.
- [Equipment, supplies, rewards](design/EQUIPMENT_SUPPLIES_REWARDS.md): existing starting gear, unlimited water, proposed future catalog and historical compatibility.
- [Aquatic ecosystem](design/AQUATIC_ECOSYSTEM.md): future fishing, diving, safety and gear.
- [Asset registry](design/ASSET_REGISTRY.md): candidates, licensing/visual/mobile standards; actual acquired assets have local provenance (e.g. marooning/assets/supplies/PROVENANCE.md and tonsai/assets/gathering/PROVENANCE.md).
- [Technical design](TECHNICAL_DESIGN.md): architecture and historical milestones. For 5A–5D use latest relevant phase docs rather than reading the whole long historical document.
- Read-only references: sunsetseast/SurvivorIsland2025 and sunsetseast/SurvivorIsland3Dprototype. Consult only relevant features; compare to current Godot systems and adapt concepts, not wholesale ports.

Next roadmap candidate is 5E (contextual conversations, NPC approaches, consent and shared presence), not authorization to start. A planning/specification package is in draft review under [phase5e](phase5e/CHECKPOINT.md) ([spec](phase5e/SPEC.md), [owner decisions](phase5e/OWNER_DECISIONS.md)); implementation has not started and owner iPhone acceptance for 5A–5E remains outstanding. It must build on existing v7/v8 observation, memory, requests and scheduler; do not build a second social engine. 5F shelter/fire/aquatic, 5G strategy, 5H idols, 5I multi-day integration, 6 challenges, 7 Tribal Council and later season progression (swaps, merge, jury, finale, full loop) remain future work; exact later phase split is open. Deferred 4D.5 catalog/reward presentation and separate UI polish should not silently expand other phases.

## Evidence and outstanding acceptance

PR #25 reports final implementation SHA `23db4de6bba0db7b8fb20c39094bb4f547d0ecf8`, all three exact-head workflow passes ([Web](https://github.com/sunsetseast/SurvivorIslandGodot/actions/runs/46391194942), [Character](https://github.com/sunsetseast/SurvivorIslandGodot/actions/runs/46391195003), [Tonsai](https://github.com/sunsetseast/SurvivorIslandGodot/actions/runs/46391194918)). This records reported evidence, not a new test or deployment. The PR has since merged; historical checkpoint still describes the draft state. Independent final review and actual owner Safari acceptance were not established by the inspected evidence. Verify the actual current deployed build separately. Test end-to-end opening, Day 1 supplies, two-thumb input/both modes, touch overlays, gathering/harvesting, acceptance/refusal and physical fulfillment of requests, save/reopen, orientation and suspend/resume. Public builds deliberately omit restricted catalog/branding; use authorized owner-only staging for private presentation. Never include private URLs/assets/credentials in public docs.

## Maintenance and handoff

At a coherent milestone update the phase CHECKPOINT with target, completed/pending work, exact head or parent evidence reference, commands/results and next smallest task. Add measured evidence to the existing VALIDATION record and link exact-head CI in the PR. When a phase merges, update the status row and next candidate here and in the roadmap; update the relevant design bible only for changed design decisions. Preserve historical evidence, supersede stale status explicitly, distinguish proposed/approved/implemented/merged/automated-verified/owner-device-verified. Avoid copying long logs, duplicating design rules, inventing completion or treating this dated index as live Git status.
