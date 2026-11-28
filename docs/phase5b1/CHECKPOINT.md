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
