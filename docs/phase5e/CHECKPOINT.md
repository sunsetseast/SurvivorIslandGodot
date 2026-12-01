# Phase 5E — specification package ready for owner review; implementation NOT started

Planning/specification only, on branch `phase5e-spec` from `main` 8568992c1d1d90ea0c67ddda02530bfac0bb38ef (merged PR #26 documentation refresh; Phase 5D merged as #25, normal local ruleset v8). **Docs only: no runtime code, assets, tests or CI configuration are changed.** One draft PR carries this package; it stays a draft until the owner reviews it. Not merged, not deployed, no production or service change. Owner approved Phase 5E *planning*; implementation is **not** authorized by this document.

## Package

| File | Contents |
|---|---|
| [SPEC.md](SPEC.md) | Design: conversation model and catalog, choices and consequences, NPC responses, NPC approach motives and cadence, consent, privacy, relationship context, phase gating, clock, legacy mapping, reconciliation of analyses, minimum slice, deferred-extension appendix |
| [AUDIT.md](AUDIT.md) | Engineering: architecture on the existing v8 systems, v9 `social_exchange` data model, determinism, privacy enforcement, v9 save schema and size budget, migration, performance, legacy mapping, clock implementation, test plan, risks |
| [UI_UX.md](UI_UX.md) | UI/UX: geometry, right-docked conversation panel and approach card, components and states, theme fit, public-placeholder assets and provenance, performance budget, clock accessibility, no-display preview plan, open items |
| [ACCEPTANCE.md](ACCEPTANCE.md) | Numbered acceptance criteria, authenticity scenarios, legacy scenarios to port, negative tests, owner-device checklist, and the regression requirements with exact existing check counts |
| [MILESTONES.md](MILESTONES.md) | M1 (state, resolver, v9 persistence, privacy), M2 (player conversation, sightings, clock policy), M3 (NPC initiative, integration, evidence); acceptance mapping |
| [OWNER_DECISIONS.md](OWNER_DECISIONS.md) | OD1–OD14 with recommendations and rationale |

## Status

- **Planning: complete, awaiting owner review.** Implementation: **not started.** First task after approval is M1 on a new implementation branch/PR from the latest `main`.
- Existing suites keep their exact counts (ACCEPTANCE.md §7); no 5E test exists yet and none has been run for 5E. Baseline regression evidence cited here is from GitHub Actions run 46706916956 (success) and an independent local run of the pinned simulation suite on `main` 8568992.
- **Owner iPhone acceptance is OUTSTANDING for 5A, 5B.1, 5B.2, 5B.3, 5C, 5D and 5E.** Nothing in this package is device evidence or an acceptance claim.
- Studio recommendations the owner should confirm first: OD1 (clock modes and default), OD2 (reduced privacy scope), OD3 (v9 cap `V9_MAX_BYTES` 3,250,000), OD4 (when to switch to v9).

## Noted follow-ups (not fixed here; unrelated stale documentation)

- `docs/phase5d/CHECKPOINT.md` and `SPEC.md` cite a conservative v8 extension bound of **207,550**; `tribal_storage_test.gd` prints **208,846**.
- Root `VALIDATION.md` 5D M3 entry cites gathering **13052**; the current head prints **13055**.
- `docs/design/PHASE_5_ROADMAP.md` still carries an older "status baseline" commit in its header line.
- Noto Serif Display is tracked under `application/presentation/fonts/` but nothing in the repository references it (UI_UX.md §5).
- Safari/iPhone localStorage capacity for six v9 generations is unverified (AUDIT §5.3); M3 must measure it and the owner device pass must confirm it.

## For the independent review

Use `.agents/skills/survivor-review`. Check that the package is internally consistent (mode names Live / Held / Relaxed; claims bound C = 24; negative deltas through the existing per-dimension caps; approach card Talk now / Later / Brush off; initiative in M3; local play stays on v8 until M3), that every privacy rule has a negative test, and that no owner or device acceptance is implied.
