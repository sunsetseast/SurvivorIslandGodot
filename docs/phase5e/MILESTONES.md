# Phase 5E — implementation milestones (M1 / M2 / M3)

Planning only; implementation has **not** started and needs separate owner approval after review of this package. Part of the Phase 5E package: [SPEC.md](SPEC.md) (design), [AUDIT.md](AUDIT.md) (engineering), [UI_UX.md](UI_UX.md), [ACCEPTANCE.md](ACCEPTANCE.md), [OWNER_DECISIONS.md](OWNER_DECISIONS.md), [CHECKPOINT.md](CHECKPOINT.md).

Rules for every milestone (5D precedent):
- **Normal local GameApp stays on v8 until the M3 gates pass.** v9 is opt-in through explicit simulation APIs until then (OD4). Historical explicit APIs keep their defaults.
- One draft PR for the implementation, a coherent commit per milestone, CHECKPOINT and VALIDATION updated at each milestone. No merge, deploy or production change without explicit owner authorization.
- Existing suites keep their exact counts (ACCEPTANCE.md §7); counts may only grow.
- Owner iPhone acceptance for 5A–5D and 5E is **OUTSTANDING** and is never inferred from CI or desktop evidence.

## Acceptance mapping

IDs refer to [ACCEPTANCE.md](ACCEPTANCE.md). Initiative depends on sightings and claims (BY, IP) and on the clock policy (TM) landing first, and it needs the paired seed matrix for cadence tuning, so all invitation and initiative criteria sit in M3.

| Milestone | Acceptance IDs |
|---|---|
| M1 | CM1, CM2, CM4, CM5 (human beat cap), CM6, CM7, CC1–CC5, IP1–IP4, IP5 (if the stretch is approved), RC1–RC3, PG1–PG2, SP1–SP3, NEG-1/2/3/6/7/8/9/11/12 |
| M2 | CM3, CC6, CC7 (walking away mid-request), CP3, CP4, BY1–BY5, BY7 (sightings of the human's conversations), IP6–IP7, TM1–TM4, NEG-5/13 |
| M3 | CM5 (NPC↔NPC 2–4 beats), CC7 (Later and Brush off), NI1–NI9, CP1, CP2, CP2b, BY6 (human as bystander of NPC↔NPC), SP3 (re-verified), SP4–SP5, AS1–AS14 end to end, NEG-4/10, the full regression |

## M1 — pure state, resolver, v9 persistence, privacy

**Scope**
- `simulation/social_exchange.gd`: `initial`, `valid`, `monotonic`, `projection`, `resolve`, `record`, `expire`.
- Data-driven intent registry with `enabled_in`, `requires` and a resolver key (SPEC §2.3), plus its validator.
- Templates by band × style × context (no identity keys); v9 replies replace the name-keyed `REPLIES` flavour lines (v1–v8 unchanged).
- One-hop claims (C = 24) with corroboration; sightings; the hearsay cap on perceived contribution.
- `SeasonSimulation`: `upgrade_exchange`, snapshot/restore gates, opt-in `talk.act` with token fence and `_direct_presence`, and `conversation_view`.
- `SocialState.valid`: topic allowlist parameter. `SocialState.remember`: optional v9-only `delta_override` (AUDIT §2.3).
- Codec: v9 gates, `V9_MAX_BYTES` (proposed 3,250,000), foreign guard and validator. Local provider: v9 monotonic guard. LocalDataStore: max-cap read gate.

**Exit criteria**
- New focused suites pass (AUDIT §10).
- Every existing simulation suite is unchanged in counts and green (ACCEPTANCE.md §7).
- The GDScript max-shape v9 bound is measured and replaces the AUDIT §5.3 estimate.
- v8→v9 migration is byte-preserving for the v8 blocks.
- Differential-privacy and projection-allowlist tests pass.
- With no acts issued, the v9 continuation is identical to v8 (objective state and `rng_state`).

## M2 — player conversation, sightings and clock policy in the existing overlay

**Scope**
- `tonsai/hud.gd` overlay extension: transcript pool, contextual acts, Back to camp kept, new size tokens and the right-docked dock (UI_UX.md).
- `tonsai/camp.gd` `talk.act` submission and result application; no hard player lock (OD8).
- `LocalGameSession` conversation policy `{k, charge_per_beat}` (default **Live**, accessible **Held**, **Relaxed** only if the owner offers it) and the pace preference.
- Decouple dialogue from `set_paused` (no global route wipe); per-exchange token fence.
- NPC urgent-need end path.
- Physical presence through `_dynamics_witness(..,"direct")`.
- Sightings (`seen_talking`) for bystanders of the player's conversations, physical and abstract.
- Privacy modes `open`/`aside` (`walk` deferred, OD5).

**Exit criteria**
- Authored-camp UI fixture (the `tribal_ui_test` pattern) shows: open, act, reply, close; practical request still works; old camp and water topics unchanged on v≤8; no hidden values rendered.
- The clock follows the selected mode while talking: Live (k=1), Relaxed (k=¼) if offered, or Held (held between beats, 20 ticks charged per beat).
- Autosave mid-conversation then reload: no duplicate effects.
- Both steering modes and the touch safe-area overlay are unchanged in tonsai, application and benchmark tests.
- UI preview tiers T0 (headless asserts) and T1 (Xvfb screenshots) recorded as desktop evidence only (UI_UX.md §8).

## M3 — NPC initiative, integration and evidence

**Scope**
- NPC intentions at the semantic boundary.
- Multi-beat NPC↔NPC exchanges.
- NPC→player approach and invitation with consent: **Talk now / Later / Brush off** (`talk.invite_reply`, SPEC §5.5).
- Cadence limits from SPEC §5.4.
- Scheduler soft bias for an accepted follow-up (the existing `practical_preference` mechanism, no new scheduler).
- Multi-day distribution, performance, save and iPhone-readiness evidence.
- Switch normal local GameApp to v9 only after all of this passes and the owner agrees (OD4).

**Exit criteria**
- Six-seed 9000-tick paired v8/v9 report on seeds 42/91/177 × 2 and 3 tribes. Report: intentions by stage, acts by type, invitations accepted/Later/brushed off/lapsed, changed edges for all 306 and for eligible 144/90, mean and worst tick, and save size.
- Mean tick ≤ +10 % of v8 [est target]. No new > 5 ms single-tick spikes.
- `save_usec` recorded.
- Six-generation browser storage evidence (Chromium); Safari capacity is owner-device evidence and stays OUTSTANDING.
- Visible NPC→NPC talk and an NPC→player invitation in an authored fixture.
- UI preview tier T2 (Web export UI Lab + Playwright) recorded as desktop evidence only.
- Full regression (ACCEPTANCE.md §7) green on the exact final head in all three workflows.
- Owner iPhone acceptance listed as **OUTSTANDING**.
