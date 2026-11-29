# Phase 5B.3 resumption checkpoint — M1 foundation in progress

Branch `phase5b3-working-jungle`, preparation c0735e4558009b238d9a37b91aa870d159e1fce8. Read AGENTS.md, survivor-implement / survivor-qa skills, SPEC/AUDIT/ASSETS/ACCEPTANCE and VALIDATION.md. Research/preparation is complete; do not restart it.

The first implementation commit adds opt-in v6 authoritative harvesting/tool state and focused tests. **M1 is not complete; M2/M3 not started. Do not enable v6 by default yet.** Normal initialization/restore still preserves v5 behavior. No migration-on-load activation until physical and NPC paths are implemented.

Verified: 177 new harvesting checks and 13,047 existing gathering checks pass under pinned Godot 4.7.2, with unchanged existing assertions. Exact commands and limitations in VALIDATION.md. One reusable public-safe logic test stage is `/workspace/phase5b3-test`; refresh only changed files. Tool at `/usr/local/bin/godot`; set XDG_DATA_HOME=/tmp/phase5b3-data, XDG_CONFIG_HOME=/tmp/phase5b3-config, XDG_CACHE_HOME=/tmp/phase5b3-cache. Source checkout `/workspace/SurvivorIslandGodot`. No full physical stage has been prepared yet.

NEXT: finish M1. Add condition/attribute-adjusted bounded contact cadence, safe full landing-template adapter preflight, stricter malformed provenance/reservation/counter tests and near-cap v5 migration with justified v6 size bound. Reconcile tool ownership on urgent needs/removal and earned units. Review exact v6 gates in LocalGameSession and save monotonic checks. Existing explicit v6 helper is `SeasonSimulation.upgrade_harvesting`; harvest commands use `gather.harvest`, `gather.tool.pickup/place/return`. Completed contacts survive cancellation; each current action represents one contact. Production retry at cap awards no extra labor. Keep tool carry separate from generic water leases.

Then M2: actual terrain/anchors, source/tool meshes, contact animation shared by player/NPCs, contextual hold cancellation/frozen target and place/return alternatives, visual fall/settle, prepare physical public stage once and reuse. Candidate anchors in CampHarvesting are NOT terrain-approved.

Then M3: GatheringJobs routes/needs/contention/offscreen parity and bake paths, paired v5/v6 benchmarks, complete regressions/server closure, final existing integrated CI on exact final implementation SHA. Keep one draft PR to main; commit/push coherent milestones and update this file. No merge/deploy/subsequent phase. Independent final review is separate. No new assets have been acquired; reuse ASSETS.md decisions.
