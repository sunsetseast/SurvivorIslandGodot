# Phase 5E — implementation checkpoint

**Status (resume here):** owner-authorized implementation in progress on `phase5e-spec` (draft PR #27). Step 1 (doc reconciliation with the final owner directive) done. M1 done (CI green on 1d6f099). **M2 engine work done (UI_CONTRACT rev 2.1, TEMPLATE_CONTRACT rev 2); evidence in root VALIDATION.md "Phase 5E M2". M3 not started.** Normal local play stays on v8 (OD4).

Base: `main` 8568992c1d1d90ea0c67ddda02530bfac0bb38ef (Phase 5D merged as #25, normal local ruleset v8). One draft PR carries Phase 5E. Not merged, not marked ready, not deployed, no production or service change.

## Package

| File | Contents |
|---|---|
| [SPEC.md](SPEC.md) | Design: conversation model and catalog, consequences, NPC responses, approach motives, consent, privacy, relationship context, phase gating, clock, legacy mapping, minimum slice, deferred extensions |
| [AUDIT.md](AUDIT.md) | Engineering architecture on the v8 systems, v9 `social_exchange` model, determinism, privacy enforcement, v9 save and size budget, migration, performance, clock implementation, test plan, risks |
| [UI_UX.md](UI_UX.md) | UI/UX for the conversation panel and approach card |
| [ACCEPTANCE.md](ACCEPTANCE.md) | Acceptance criteria, authenticity scenarios, negative tests, owner-device checklist, regression counts |
| [MILESTONES.md](MILESTONES.md) | M1 / M2 / M3 scope, exit criteria, acceptance mapping (updated for OD1–OD14) |
| [OWNER_DECISIONS.md](OWNER_DECISIONS.md) | OD1–OD14 as decided by the owner |
| [UI_CONTRACT.md](UI_CONTRACT.md) | What the presentation layer may read and call (engineering → UI) |
| [TEMPLATE_CONTRACT.md](TEMPLATE_CONTRACT.md) | Dialogue content format, keys, slots and validation (engineering → design) |

## Owner decisions applied (Dec 1, 2026)

- OD1: Relaxed (¼) provisional default, plus Live and Held; centralized timing; v1–v8 keep full pause.
- OD3: `V9_MAX_BYTES` 3,250,000 provisionally approved with stricter storage evidence.
- OD4: v9 only through a test pathway until M3 passes and the owner explicitly authorizes activation.
- OD5: minimum slice plus `read_person:trust`, `ask_source`, `spend_time`, `keep_between_us`.
- OD6: no fixed daily approach cap and no global 2-minute cooldown; ~3–4 approaches per camp day as a balancing target with individual cooldowns.
- OD2, OD7–OD14 as recorded in OWNER_DECISIONS.md.

## Milestones

- **M1** (state, resolver, v9 save, migration, recovery, caps, privacy, test pathway): done; evidence in root VALIDATION.md "Phase 5E M1". Next: M2 (starts with UI_CONTRACT.md and TEMPLATE_CONTRACT.md).
- **M2** (player conversation engine, sightings, clock modes; UI and template contracts): engine done. It covers:
  - choices and subject labels, and the opening line (`_recall` or `_greet`);
  - Relaxed, Live and Held clocks, with no v9 dialogue pause or lock;
  - bystanders and `nearby`, CM10 recall, and the CC8 `spend_time` span;
  - the six template gaps, and the OD8 action rule;
  - the camp/HUD hookup for the UI.

  No new saved fields: the v9 bound is unchanged at 3,125,488.
- **M3** (NPC initiative, NPC↔NPC, distribution reports, full regression): not started.

## Regression baseline

Existing suites keep their exact counts (ACCEPTANCE.md §7; root VALIDATION.md "Phase 5E baseline"). Owner iPhone acceptance is **OUTSTANDING for 5A, 5B.1, 5B.2, 5B.3, 5C, 5D and 5E** (OD14).

## M1 engineering notes

- Ids shown to the human (exchange token, history/claim ids, `ask_source` subjects) are opaque owner-scoped tokens, not the global `issued` sequence, which would reveal how much happened elsewhere. Template variants are keyed by pair, open tick and beat, not by global ids.
- Prying uses its own once-per-pair-per-day topic, so a repeated read cannot dodge the bounded penalty. Only person-reads count toward prying; `camp_mood` does not.
- v9 conversation topics are valid only on tribemate edges, and per-day repeat budgets record only subject-less intents; both are codec-enforced and keep the v9 bound tight.
- Codec size gates compare `ruleset_version` with `==`/`!=` because JSON numbers decode as floats (Array membership is type-strict); the storage suite pads real saves to each cap to prove the gates.
- A v9 save in a slot would still load through GameApp's `restore(state, true, 8)` (no downgrade). No normal-play path creates one.

## Activation prerequisites (resolve before the owner authorizes v9)

- All M3 gates pass, plus explicit owner authorization (OD4).
- A v9 save in a slot loads as v9 in normal play: decide whether normal play refuses, quarantines or plays such a save.
- Dedicated-server restore default version: `server/main.gd` calls `SeasonSimulation.restore(saved.season)` with the default target 7; set it explicitly before any v9 server path.
- The v9 worst case is re-measured at each milestone. It must stay at or below 3,250,000, and records are tightened first if not; the cap is never raised without the owner. Last measured: 3,125,488, after M1 and again after M2. M2 adds no saved fields.
- iPhone Safari capacity for six v9 generations (OD14).

## Noted follow-ups

- `docs/phase5d/CHECKPOINT.md` and `SPEC.md` cite the v8 extension bound **207,550**; the suite prints **208,846** after the retained-provenance follow-up. Earlier phase documents are left as historical records; root VALIDATION.md now carries the correction notes (5D bound and gathering 13052 → 13055).
- `docs/design/PHASE_5_ROADMAP.md` still carries an older baseline commit in its header line (design-owned).
- iPhone Safari localStorage capacity for six v9 generations is unverified; it stays OUTSTANDING until the owner's device pass.
