# Phase 5E — implementation milestones (M1 / M2 / M3)

**Status (Dec 2, 2026): M1–M3 implemented; owner iPhone acceptance OUTSTANDING; v9 off in normal play.** Implementation is **authorized** by the final owner directive (Dec 1, 2026) and the decisions in [OWNER_DECISIONS.md](OWNER_DECISIONS.md). Part of the Phase 5E package: [SPEC.md](SPEC.md) (design), [AUDIT.md](AUDIT.md) (engineering), [UI_UX.md](UI_UX.md), [ACCEPTANCE.md](ACCEPTANCE.md), [CHECKPOINT.md](CHECKPOINT.md).

Rules for every milestone:
- **Normal local GameApp stays on v8 until all M3 gates pass and the owner explicitly authorizes v9 (OD4).** v9 is reachable only through the test pathway: explicit simulation APIs (`ruleset_version := 9`) used by the suites, plus an opt-in developer entry point. Historical explicit APIs keep their defaults.
- One draft PR (#27) for Phase 5E, coherent commits per milestone, CHECKPOINT and VALIDATION updated at each milestone. No merge, ready-for-review, deploy or production change without explicit owner authorization.
- Existing suites keep their exact counts (ACCEPTANCE.md §7); counts may only grow.
- Every implemented capability has responses, consequences, follow-ups and an intentional exit (OD5); the catalog is validated automatically for unreachable options, invalid transitions and missing resolvers.
- Owner iPhone acceptance for 5A–5D and 5E is **OUTSTANDING** and is never inferred from CI or desktop evidence (OD14).

## Acceptance mapping

IDs refer to [ACCEPTANCE.md](ACCEPTANCE.md). OD5 makes `read_person:trust`, `ask_source`, `spend_time` and `keep_between_us` in-scope (no longer stretch); OD6 replaces the fixed approach caps of SPEC §5.4 with a balancing target and individual cooldowns.

| Milestone | Acceptance IDs |
|---|---|
| M1 | CM1, CM2, CM4, CM5 (human beat cap), CM6, CM7, **CM8** (catalog walk, no dead ends), **CM9** (opportunity registry), **MEM1** (significance retention), CC1–CC5, **CC8** (resolver level: `read_person:trust`, `ask_source`, `keep_between_us`; `spend_time` response and consequence), **CC9**, IP1–IP5, RC1–RC3, PG1–PG3, SP1–SP3, **SP6** (multi-generation resilience at max shape), **ACT1** (activation guard and test pathway), **EXT1** (schema and registry structural tests), **TM5** (central tuning resource; constants and config test), NEG-1/2/3/6/7/8/9/11/12 |
| M2 | CM3, **CM10** (follow-ups and previous topics in player conversations), CC6, CC7 (walking away mid-request), **CC8** (`spend_time` bounded shared-presence span), CP3, CP4, BY1–BY5, BY7, IP6–IP7, TM1–TM4 (Relaxed default, Live, Held), **TM5** (behaviour follows the tuning values), NEG-5/13 |
| M3 | CM5 (NPC↔NPC 2–4 beats), **CM10** (repetition report across the seed matrix), CC7 (Later and Brush off), NI1–NI9 and **NI10–NI14** under OD6 (context cooldowns, rejection dampening, target band, independent NPC motivation, scramble headroom), CP1, CP2, CP2b, BY6, SP3 (re-verified), SP4–SP5, AS1–AS14 and **AS15** (continuity) end to end, NEG-4/10, multi-seed distribution reports, the full regression |

## M1 — pure state, resolver, v9 persistence, privacy, test pathway

**Scope**
- `simulation/social_exchange.gd` (state: `initial`, `valid`, `monotonic`, `projection`, record and eviction helpers) and a data-driven intent catalog with resolver keys, `enabled_in`, `requires`, responses, follow-ups and exits, plus its validator (no dead ends).
- Central tuning constants (clock, cadence, budgets) in one file.
- Resolver for the minimum slice plus the OD5 additions, from the speaker's owned knowledge view only; personality/context templates (no identity keys).
- One-hop claims (C = 24) with corroboration, sightings, secrecy expectations; hearsay cap on perceived contribution (OD9); significance-aware retention.
- `SeasonSimulation`: `upgrade_exchange` (8→9), snapshot/restore gates, opt-in `talk.act`-style commands with a durable id fence and `_direct_presence`, and an owner-scoped `conversation_view`.
- `SocialState`: topic allowlist parameter on `valid`; v9-only `delta_override` on `remember`.
- Codec: v9 gate, `V9_MAX_BYTES` 3,250,000, foreign guard and validator. Local provider: v9 monotonic guard. LocalDataStore: largest-cap read gate.
- Test pathway (OD4): v9 only through explicit APIs; normal GameApp unchanged.

**Exit criteria**
- New focused suites pass; every existing simulation suite is unchanged in counts and green.
- GDScript max-shape v9 bound measured against `V9_MAX_BYTES`.
- OD3 evidence: measured sizes; three slots × two generations; quota exhaustion; interrupted and failed writes; no loss of the previous valid save; v8 generation recovery; retention of significant memories under eviction.
- v8→v9 migration preserves every v8 block exactly and fabricates nothing.
- Differential-privacy and projection-allowlist tests pass; with no acts, v9 continuation equals v8 (objective state and `rng_state`).

## M2 — player conversation, sightings and clock modes

**Scope**
- Engine side of the player conversation; `UI_CONTRACT.md` and `TEMPLATE_CONTRACT.md` written early in M2 for the UI and design owners.
- `LocalGameSession` conversation policy `{k, charge_per_beat}`: **Relaxed default, Live, Held** (OD1); pace preference in the player profile.
- Decouple dialogue from `set_paused` (no global route wipe); per-exchange token fence.
- No hard movement lock (OD8): separation ends the exchange as `left` without duplicate effects; NPC urgent-need end path.
- Sightings for bystanders of the player's conversations, physical and abstract; privacy modes `open`/`aside`.
- The conversation overlay itself is implemented by the UI owner against UI_CONTRACT.md.

**Exit criteria**
- Authored-camp fixture: open, act, reply, close; practical request still works; v≤8 topics unchanged; no hidden values rendered.
- The clock follows the selected mode while talking (Relaxed k=¼, Live k=1, Held: held between beats with the per-beat charge); v1–v8 keep full pause.
- Autosave mid-conversation then reload: no duplicate effects.
- Steering, safe-area, application and benchmark tests unchanged.

## M3 — NPC initiative, NPC↔NPC, evidence

**Status (Dec 1, 2026):** engine done on `phase5e-spec`; evidence and the open items (spike count, physical-play cadence, practical NPC→human approach, Chromium storage pass, iPhone OUTSTANDING) are in root VALIDATION.md "Phase 5E M3". v9 stays off in normal play.

**Scope**
- NPC intentions at semantic boundaries; multi-beat NPC↔NPC exchanges.
- NPC→player approach with consent: **Talk now / Later / Brush off**.
- OD6 cadence: configurable ~3–4 approaches per ordinary camp day as a target, no daily maximum, individual context-sensitive cooldowns, urgency bypass, rejection memory, one active player invitation; designed to scale for future post-immunity scrambles.
- Scheduler soft bias for accepted follow-ups (existing `practical_preference` mechanism).
- Multi-seed distribution reports (approach frequency, motives, repetition, NPC↔NPC activity, variability, legitimate low-activity days), performance and save evidence.

**Exit criteria**
- Six-seed 9000-tick paired v8/v9 reports (seeds 42/91/177 × 2 and 3 tribes).
- Mean tick ≤ +10 % of v8 [est target]; no new > 5 ms single-tick spikes; `save_usec` recorded.
- Six-generation browser storage evidence (desktop Chromium); Safari capacity stays OUTSTANDING.
- Full regression green on the exact final head in all three workflows.
- v9 activation for normal play **only after explicit owner authorization** (OD4). Owner iPhone acceptance **OUTSTANDING**.
