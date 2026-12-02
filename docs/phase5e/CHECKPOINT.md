# Phase 5E — implementation checkpoint

**Status (resume here, Dec 2, 2026):** M1–M3, the gap close-out, the final close-out and the review-fix pass are implemented on `phase5e-spec` (draft PR #27). Evidence is in root VALIDATION.md ("Phase 5E final close-out", "Phase 5E review fixes"). UI and design lines have landed. **Not complete: owner iPhone acceptance is OUTSTANDING, and the owner's v9 activation decision (OD4) is pending.** Normal local play stays on v8; v9 runs only on the test pathway ([V9_TEST_PATHWAY.md](V9_TEST_PATHWAY.md)).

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
- **M3** (NPC initiative, NPC↔NPC, distribution reports, full regression): engine done. It covers:
  - NPC social initiative (NI1–NI14): four motives (`get_acquainted`, `bond`, `gratitude`, `share_news`) from the NPC's own memories, edges, history and current sight only; a six-candidate pool with two nearby-unfamiliar slots; evaluation only at activity boundaries; individual spacing scaled by social drive and a phase activity profile; per-pair/motive rejection memory with daily recovery; no daily cap and no global cooldown (OD6). Ties use keyed hashes: no season-RNG draws.
  - Approach card (CP1, CC7, AS6): one saved invitation per human, exactly three answers, 80-tick lapse in world ticks (Held holds it), Later free once then a small cost, Brush off costs more and ends that motive for the day.
  - NPC↔NPC exchanges (CM5, NI8): 2–4 beats resolved atomically at one tick through the same resolver; nothing open across ticks or dawn; human bystanders see only that it happened (BY6).
  - CM10 anti-repeat, `familiarity`, `conversation_distance()`, the card hookup, Held refused in shared/remote play (TM3), save mid-invitation/mid-conversation determinism (NI2, CP4, TM4).

  New saved records (`intentions`, `recent`, `invitations`) and two topics (`_rebuff`, `_deferred`) raise the v9 bound to 3,157,696 (headroom 92,304 under 3,250,000).

- **Gap close-out** (owner-approved, Dec 2, 2026): engine work done; **the phase is not complete**. It covers:
  - AS15 continuity: an NPC may come back to a question the player asked on an earlier day (`_invite_callback`), chosen only from that NPC's own history rows; keyed and deterministic. The invitation saves a `c` id that is checked on load.
  - `bond`/`share_news`: design findings (a)–(e) were checked. Adopted:
    - in ConversationTuning: BOND_AFFINITY 520, NEWS_TRUST 503, a social-need floor (aff ≥ 500, trust ≥ 401), loneliness (50/day, cap 150), and yesterday's notable news;
    - the CM10 repeat fix (repeats 207 → 0);
    - a varied report fixture.
  - NPC→human practical requests (`practical` motive, `_invite_practical`): these use the same three-answer card. Ignoring a request costs a small walk-out (-2 affinity). No new answer options, because the SPEC defines none.
  - No approaches to a swimming or diving player: a transient `unavailable` signal comes from camp `_physics_process` through `LocalGameSession.observe_player_unavailable`.
  - Performance: one memory pass per evaluation, a per-tick memo, an early out, 16-tick presence checks, and one NPC↔NPC exchange per tick.
  - UI contract gaps: `session.clock_modes()`, `invitation_closed.reason`, `offer_invitation_for_test`, and the note that Held is host-side.

  The saved invitation gains `c`. The v9 worst case is **3,160,305** (headroom 89,695). Evidence is in root VALIDATION.md, "Phase 5E gap close-out".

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
- ~~A v9 save in a slot loads as v9 in normal play~~ — resolved: normal play refuses it (`normal_play_admits`).
- ~~Dedicated-server restore default~~ — resolved: explicit `SERVER_RESTORE_TARGET` 7; v9 seasons refused.
- The v9 worst case is re-measured at each milestone. It must stay at or below 3,250,000, and records are tightened first if not; the cap is never raised without the owner. Measured: 3,125,488 after M1 and M2; 3,157,696 after M3; **3,160,305 after the close-out** (invitation `c`).
- iPhone Safari capacity for six v9 generations (OD14).
- **localStorage capacity limit:** desktop Chromium allows about **5.24 M chars** per origin. That fits six max-shape v9 generations (4.12 M) but only **one** save at the 3,250,000 cap. Growing seasons need a future scalable persistence layer (for example IndexedDB, with the same two-generation recovery). Permanent significant memories stay mandatory: history is never traded for storage, and records are tightened before anything else.
- Final close-out (VALIDATION.md "Phase 5E final close-out"): request answers wired to 5D; (a) `by` on closes, no player penalty for NPC endings; (b) normal play refuses v9 saves; (c) share_news→human fixed (abstract talk anchors); (d) paired mean +4.4 %, >5 ms 148/207; (e) Chromium storage probe 19/19; (f) owner pathway `docs/phase5e/V9_TEST_PATHWAY.md`. Still open: seed 2/91 +13.2 %, v9 spikes ~1.4× v8, physical cadence, one cap-size save per Chromium origin, iPhone Safari capacity, **owner iPhone acceptance OUTSTANDING**.
- Final integrated CI on 3bccc3b, all green: Web Preview 46834604228, Character Lab 46834604268, Tonsai 46834604718. Tonsai attempt 2; attempt 1 hit the flaky `deck_traffic_test` jam limit (9.0 s vs 8 s, marooning untouched).
- Review fixes (852a914): request presence, stale feasibility, evidence-based walk-away attribution (`unknown` never costs), Held charge and replay guard. Each was reproduced first; initiative checks 184. The v9 CI artifact verifies the pathway but cannot start a v9 season (no private cast). A playable owner build must come from the private stage and go to the owner-private Site only. See VALIDATION.md "Phase 5E review fixes".
- Private-cast `tribal_ui_test` expiry: an invalid test assumption, triggered by a personality edge case and identical on the 5D baseline (not 5E). The test helper now gets neutral chooser inputs and covers the edge with the public fixture; tribal cooperation checks 29 → 32. See VALIDATION.md.
- Superseded open list from the gap close-out:
  - Mean tick and spikes miss the +10% budget in the paired idle-human profile: +13–20%, and about 2× the >5 ms spikes. The report harness shows +7.1%.
  - Cadence in physical play is unverified.
  - Practical requests have no explicit yes/no answers and create no 5D agreement for a human helper.
  - A "left" walk-out can't tell who walked away.
  - The `_invite_callback` and `_invite_practical` lines are PROVISIONAL (design).
  - Six-generation browser storage on desktop Chromium and iPhone Safari is unmeasured.

## Noted follow-ups

- `docs/phase5d/CHECKPOINT.md` and `SPEC.md` cite the v8 extension bound **207,550**; the suite prints **208,846** after the retained-provenance follow-up. Earlier phase documents are left as historical records; root VALIDATION.md now carries the correction notes (5D bound and gathering 13052 → 13055).
- `docs/design/PHASE_5_ROADMAP.md` still carries an older baseline commit in its header line (design-owned).
- iPhone Safari localStorage capacity for six v9 generations is unverified; it stays OUTSTANDING until the owner's device pass.

## Private integration correction (2026-12-02)
- Idempotent branding font fallback setup prevents redraw-triggered resource invalidation in conversation glyphs on Godot 4.7.2; Survivant remains primary.
- Conversation UI fixtures explicitly release empty-handed gathering routes before positioning an idle requester. Natural routed-worker unavailability remains asserted; production autonomy and memories are unchanged.
- Compact HUD action labels wrap within their existing touch regions with branded typography.
- Targeted private conversation, application lifecycle, permanent opening/Day 1/save/reload, selection, title-boundary and credential checks pass. Full corrected-candidate build, exported Web flow and private publication are pending. Owner iPhone acceptance remains outstanding. Existing storage/performance limitations above remain in force.
