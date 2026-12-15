
## Phase 5D M1 (2026-11-30)
Preparation base 5301cb26bfd3d5ed5e14f139a3b608301b57fc59.
Pinned Godot 4.7.2.stable.official.ed1daf0bf. Public code-only reusable stage:
`/workspace/phase5d-stage`, refreshed simulation/persistence and test files.
Command: `XDG_DATA_HOME=/workspace/xdg/data XDG_CONFIG_HOME=/workspace/xdg/config XDG_CACHE_HOME=/workspace/xdg/cache godot --headless --path /workspace/phase5d-stage --script res://tribal_dynamics_test.gd`
Result: 38 checks, zero failures. Covers two/three tribes, migration preserving
v7 snapshot, one-time historical first summary, shared labor/production episode,
owner-specific/fading roles, exact reload, malformed state and local rollback.
Initial failures identified JSON float membership and colon-containing source IDs;
fixed numeric version checks and source-key parsing, then reran focused checks.
No normal v8 activation, integrated CI or owner-device acceptance claimed.

## Phase 5D M2
Same pinned reusable code stage; `--script res://tribal_encounters_test.gd`:
15 checks, zero failures. Covers directed consecutive samples, mutual request
presence, accepted commitment, replay without evidence, codec acceptance/expiry,
missing callback, scene rebind and suspension. Trusted callback fixture verifies
simulation boundary only; authored terrain and touch layout not yet verified.

## Phase 5D M3 implementation gates
Pinned 4.7.2; staged changed production files refreshed, original assertions retained.
Focused code-only commands `godot --headless --path /workspace/phase5d-stage --script
res://tribal_{dynamics,encounters,cooperation,storage}_test.gd`: 38/20/19/12 checks,
zero failures. Controlled production scheduler/water completion, observed vs absent
requester, cursor replay, no-eligible-presence exact v7 state/RNG all pass.
`--script res://nearcap_test.gd` uses the exact existing gathering-test headroom
method with appended v8 assertions: v7 1,246,025 -> v8 1,246,345, zero failures,
exact old fields and local readback. Conservative escaped v8 extension 207,550
(at this M3 point; after the retained-provenance follow-up below the current
`tribal_storage_test.gd` prints 208,846);
combined existing maxima require a separate 2.75M v8 cap, no historical cap changes.
Native six generation writes/reads ~1.05s including repeated strict codec validation.
`godot --headless --path build/tonsai-project --script res://tests/tribal_physical_test.gd`:
15 checks, zero failures. `--fixed-fps 60 --script res://tests/tribal_ui_test.gd`:
real talk controls, accepted water request, actual visible NPC spring arrival/service
fulfilled at tick65; zero failures before final dialogue-pause follow-up.
Initial distant visible fixture expired without service inside test window; moved the
controlled opportunity to the authored spring anchor rather than forcing arrival.
`python tools/tonsai/test_tribal_storage.py <codec-generated 9000-tick fixture>`:
Chromium production localStorage helper six 382,854-character generations (2,297,124
combined), 12.5ms write/read, deliberate quota failure preserved all prior strings.
This is desktop Chromium evidence, not iPhone Safari acceptance.
Original simulation CI command passed on pre-final M3 source: foundation/legacy,
opening/living, water2351, gathering13052 (pre-final source; the merged 5D head
prints 13055), harvesting245, social122/events66/
continuation84/followup18; new integration78, other new focused checks passed.
The staged full Tonsai suite is running; final exact-head GitHub CI is authoritative.
No merge, deployment, private build, owner-device acceptance or independent final
review claimed. Device steps remain ACCEPTANCE.md movement/orbit/both modes,
landscape scroll overlay, consent/refusal, NPC work, save/reopen and suspension.

Follow-up persistence gate: accepted checkpoint -> actual completion -> new helper
agreement before the old deadline is a legal between-save transition. Guard uses
helper-owned durable completion evidence to distinguish it from overwriting a live
request. `tribal_cooperation_test.gd`: 25 checks, zero failures. Final authored UI
fixture including intentional dialogue pause: zero failures, real service at tick65.
At implementation ec0d30953b8c9e5f387996f4ee6b4651f79171ee Web Preview
(run 46389076013) and Character Lab (46389075824) passed. Tonsai (46389075698)
is still running. Earlier M2 Tonsai failure was the unchanged deck-traffic manual
fixture's 9s jam against its existing 8s assertion; assertion/code not weakened.
Final follow-up head CI results will be linked in draft PR #25 (immutable run logs),
so evidence updates need not repeatedly trigger identical suites for documentation.

Retained v7 observation follow-up: earliest known cue/time is retained with explicit
`retained_*` provenance, never asserted as the true first meeting. Migration leaves
all prior social fields byte-equivalent and initializes no historical counters.
`tribal_dynamics_test.gd`: 44 checks, zero failures. Strict validator distinguishes
pre-initialization retained evidence from new v8 cues. Conservative bound includes
the longer retained provenance string. Local staged original Tonsai loop completed
with zero failures/errors; immutable exact-head GitHub logs remain final evidence.

Retained fulfillment provenance gate: codec now verifies actor and exact outcome tick
against retained original delivery/water events, and rejects absent references inside
the retained range. Evicted older references remain bounded by original monotonic
source cursors. Forged helper/tick regressions plus existing real completion/reload
checks: `tribal_cooperation_test.gd` 29 checks, zero failures. No outcome journal,
original assertion, runtime event semantics or private staging guard changed.

## Phase 5E baseline (2026-12-01)
Base `main` 8568992c1d1d90ea0c67ddda02530bfac0bb38ef. Pinned simulation command
(`ci/test-simulation.sh`, Godot 4.7.2) exit 0 with: living 186, water 2351,
gathering 13055, harvesting 245, social 122, events 66, continuation 84, followup 18,
tribal dynamics 44, encounters 20, integration 78, cooperation 29, storage 12
(conservative v8 extension bound 208,846). GitHub Actions run 46706916956
(tree-identical head) succeeded with the same counts. These are the counts 5E must
preserve. Desktop/headless evidence only; owner iPhone acceptance OUTSTANDING.

## Phase 5E M1 (2026-12-01, branch `phase5e-spec`)
v9 `social_exchange` state, resolver, catalog/templates, save schema, stepwise
v8→v9 migration and test-only pathway. Normal play stays v8 (OD4): GameApp still
calls `initialize_opening(packet, 8)` and `restore(state, true, 8)`.

Pinned simulation command exit 0. Every baseline count unchanged: living 186,
water 2351, gathering 13055, harvesting 245, social 122, events 66, continuation 84,
followup 18, tribal dynamics 44, encounters 20, integration 78, cooperation 29,
storage 12 (v8 bound 208,846); foundation, compatibility and opening 0 failures.
New suites: exchange state 144, exchange resolver 62, exchange privacy 78,
exchange storage 54, all 0 failures.

Save evidence (OD3, SP6), from `exchange_storage_test`:
- GDScript-built maximum v9 block (every owner list full, widest legal values,
  itself validated): 372,050 escaped bytes; extra v9 topic keys on tribemate
  edges 70,416; v8 conservative total 2,683,022 → v9 bound 3,125,488 vs cap
  3,250,000 (headroom 124,512).
- Measured: v8 fresh 296,029; v9 fresh 296,930 (+901); v9 after three
  conversations 309,130; full save with a maximum-shape exchange block 662,406.
- 3 slots × 2 generations at maximum shape (3,974,478 bytes total) read back
  exactly, plus three further consecutive generations in one slot.
- Failed write, quota exhaustion and a truncated (interrupted) write all keep or
  recover the previous generation; corrupt v9 newest over a v8 previous
  generation recovers the v8 save and upgrades it; v9→v8 downgrade, issued-fence
  and history rollback refused; v9 between the v8 and v9 caps accepted, above
  its cap rejected; non-v9 above the v8 cap rejected; v8 carrying a v9 block
  rejected; ruleset 10 unsupported.
- v8→v9 and v7→v8→v9 migrations change only the version and add an empty
  block; nothing fabricated. v9 with no conversations is objectively identical
  to v8 (including `rng_state`) after 2,880 ticks.
Desktop/headless only. iPhone Safari capacity for six v9 generations OUTSTANDING (OD14).

## Phase 5E M2 (2026-12-01, branch `phase5e-spec`)
Player conversation engine on the v9 test pathway; normal play stays v8 (OD4).

Covered:
- choices and subject labels from the player's own facts;
- the opening line in `transcript` (`_recall`, once a day per pair, or `_greet`);
- Relaxed ¼, Live and Held clocks (`ConversationTuning.CLOCK_MODES`), with the player preference `conversation_clock`;
- no v9 dialogue pause or lock;
- closes: `ended`, `wrapped`, `left` and `interrupted`;
- bystanders, with one sighting per watcher per exchange and open beats only (OD2), and `nearby`;
- CM10 recall and follow-ups;
- the CC8 `spend_time` span: its effect lands only when the span completes, and Held completes it in the act;
- camp and gather actions refused while talking (the OD8 rule);
- the TEMPLATE_CONTRACT rev 2 template gaps: style+band keys, `{source}` and `{condition}`, `_wrap_need` and `_greet`, and per-slot caps with a worst-case filled length of at most 120.

Pinned simulation command exit 0. Every baseline count unchanged: living 186, water 2351, gathering 13055, harvesting 245, social 122, events 66, continuation 84, followup 18, tribal dynamics 44, encounters 20, integration 78, cooperation 29, storage 12; foundation, compatibility and opening 0 failures.

Exchange suites, all 0 failures:
- state: 159, was 144 at M1;
- resolver: 66, was 62;
- privacy: 81, was 78;
- storage: 54;
- new: exchange engine 52, and `conversation_ui_test` PASS.

The Tonsai build also runs `conversation_camp_test` (UI-owned).

Save evidence: M2 adds no saved fields. Transcript, spans, `closed`, `shared`, `seen` and the recall memo are transient. The bound is re-measured unchanged: v9 3,125,488 vs cap 3,250,000 (headroom 124,512). v9 after three conversations is 311,228 bytes; the maximum-shape save is 662,406.

Desktop/headless only.

## Phase 5E M3 (2026-12-01, branch `phase5e-spec`)
NPC social initiative and NPC↔NPC exchanges on the v9 test pathway; normal play stays v8 (OD4). Owner iPhone acceptance is **OUTSTANDING**.

Covered:
- NI1–NI14 under OD6: motives `get_acquainted`, `bond`, `gratitude`, `share_news` from the initiator's own memories, edges, history and current sight only (NEG-4); six-candidate pool with two nearby-unfamiliar slots (NI6); evaluation only at activity boundaries; individual spacing from social drive × phase activity profile (`ConversationTuning.ACTIVITY_PROFILES`: `day1_arrival`/`camp_life` 100, `quiet` 0, `scramble_test` 250); urgency bypass once per evidence item; rejection memory per pair and motive with daily recovery (NI11); no daily cap, no global cooldown. Ties use keyed hashes; no season-RNG draws (a default-profile v9 day leaves `rng_state` equal to v8). The scorer never reads `controller` (NEG-10, static scan).
- Bounded search (NI3): a seeking NPC biases its next activity toward where it can itself see the target (`social_preference`, derived each tick from the saved intention, so reload cannot change it); at most 3 attempts or 240 ticks, never across dawn.
- Approach card (CP1, CP2, CC7, AS6): one saved invitation per human; exactly three answers; 80-tick lapse in world ticks, held in Held (TM3); separation, a busy action or dawn lapse it; Later is free once, a second put-off costs a little affinity, Brush off costs more and ends that motive for the day. Accept opens through the normal consent path with the NPC's opener as transcript row 0. Stale tokens, wrong targets and invalid answers are refused; replays are idempotent.
- NPC↔NPC (CM5, NI8): 2–4 beats resolved atomically at one tick through the shared resolver, alternating speakers with natural follow-ups from the replying NPC's own options. Nothing is open across ticks or dawn (`exchanges` stays empty). Human bystanders get at most a sighting, never content (BY6).
- CM10 anti-repeat; `familiarity` (`new`/`met`/`familiar` from the player's own facts); `camp.answer_invitation()`, `camp.conversation_distance()` and the approach-card hookup; Held refused in shared/remote sessions (TM3).
- Save/load (NI2, CP4, TM4): a pending invitation survives reload; reload mid-conversation releases the lock without re-resolving beats; continuous vs reloaded runs with initiative on are byte-identical after 1500 ticks.

Pinned simulation command exit 0 (`ci/test-simulation.sh`). Every baseline count unchanged: living 186, water 2351, gathering 13055, harvesting 245, social 122, events 66, continuation 84, followup 18, tribal dynamics 44, encounters 20, integration 78, cooperation 29, storage 12; foundation, compatibility and opening 0 failures.

Exchange suites, all 0 failures: state 159, resolver 66, privacy 81, storage 56 (was 54), engine 52, `conversation_ui_test` PASS; new: exchange initiative 77, initiative report 25. Both new scripts have a watchdog and a `timeout` backstop in CI.

Save evidence: new saved records `intentions` (≤1 per NPC), `recent` (ring of 8 per owner) and `invitations` (≤1 per human), plus topics `_rebuff` and `_deferred`. Re-measured v9 worst case **3,157,696** vs cap 3,250,000 (headroom 92,304; was 3,125,488). The maximum-shape save is 687,324 bytes (3 slots × 2 generations 4,123,986). With the `quiet` profile a v9 day is still objectively identical to v8. Report saves after 9000 ticks: 695,870–747,426 bytes; `save_usec` 36,938–48,494.

Six-seed paired report (`tests/exchange_initiative_report_test.gd`, 9000 abstract ticks, seeds 42/91/177 × 2 and 3 tribes, a human proxy following camp life and answering 70 % accept / 20 % Later / 10 % Brush off with a keyed delay):

| Tribes | Seed | Approaches to the human per full day | NPC↔NPC exchanges | v8 / v9 µs per tick | >5 ms ticks v8 / v9 | Deliveries v8 / v9 |
|---|---|---|---|---|---|---|
| 2 | 42 | 4, 2, 3 | 165 | 710.5 / 738.0 | 52 / 63 | 120 / 121 |
| 2 | 91 | 2, 4, 5 | 152 | 735.5 / 827.4 | 97 / 133 | 119 / 118 |
| 2 | 177 | 2, 2, 5 | 166 | 675.3 / 785.7 | 63 / 79 | 120 / 117 |
| 3 | 42 | 1, 3, 4 | 146 | 529.1 / 604.1 | 20 / 26 | 127 / 122 |
| 3 | 91 | 3, 1, 4 | 151 | 546.3 / 656.8 | 23 / 27 | 125 / 124 |
| 3 | 177 | 1, 3, 5 | 148 | 574.5 / 622.5 | 29 / 38 | 123 / 120 |

- Approaches per full camp day: mean **3.00** against the 3–4 target band (8 of 18 days inside, 7 below, 3 above). Nothing forces or schedules an approach (NI12). Outcomes across seeds: accept 39, lapse 16, later 4, brush_off 4 (the policy's answers plus real lapses from separation and busy actions).
- Motives: almost all `get_acquainted` (about 150 NPC↔NPC and 9–12 human approaches per run); `gratitude` 3–6 per run; `share_news` and `bond` did not fire in three days (trust and familiarity thresholds are not reached that early). This is a tuning question for design, not inflated here.
- NI13: with the human removed from camp life, NPC↔NPC exchanges 172 vs 165 with the human present (seed 42, 2 tribes).
- CM10: 38 of 301 consecutive same-pair same-intent lines are identical after the anti-repeat rule (single-line lists repeat by construction).
- Performance: mean tick +12.3 % over v8 in the report runs, which include the proxy's own conversations; an alternating controlled profile of initiative alone measured +7 %. v9 has more >5 ms ticks than v8 on this shared machine (worst ticks 19–33 ms vs 14–24 ms). **The ≤ +10 % and "no new spikes" exit targets are not yet met in the report harness;** see the open items.
- Objective drift v8 vs v9 is expected (accepted approaches interrupt activities and steering changes choices); deliveries stay within −5..+1 per run.

Open items:
- Cadence is measured in the abstract simulation only. In physical play, seeking relies on activity steering and the scene observer; it is unverified on device.
- The practical NPC→human approach (an NPC asking the player for help, and CC7 walking away mid-request at −2) is not built in M3; it needs player response intents.
- An accepted invitation opens with the motive's opener, not a `_recall` line, so AS15 continuity is carried by rejection memory, edge costs and the NPC's own memories rather than by an opener that names yesterday's topic.
- The social-need variant of `bond` (social ≥ 0.6 and familiarity ≥ 150) is a provisional engineering default awaiting design.
- Six-generation desktop Chromium storage evidence and iPhone Safari capacity stay OUTSTANDING.

Desktop/headless only. Not deployed; v9 not activated.

## Phase 5E gap close-out (2026-12-02, branch `phase5e-spec`)
Owner-approved close-out of the M3 gaps on the v9 test pathway. Normal play stays v8 (OD4). **The phase is not complete; owner iPhone acceptance is OUTSTANDING.**

| Item | Outcome |
|---|---|
| AS15 continuity | Built. An NPC may come back to a question the player asked it on an earlier day (`_invite_callback`, opener = the recalled intent). The row is chosen only from that NPC's own history, by keyed signature. The invitation saves `c` and is validated on load. |
| `bond` / `share_news` | Design findings (a)–(e) were checked. (d), the CM10 repeat bug, was real and is fixed. Adopted in ConversationTuning: BOND_AFFINITY 520, NEWS_TRUST 503, a social-need floor (aff ≥ 500, trust ≥ 401), loneliness 50/day (cap 150), and yesterday's notable news (kind ≥ 2). The report fixture is now varied (keyed ±0..3 attribute pairs). |
| Practical requests | `practical` motive, using the three-answer card (`_invite_practical`, `live.request`). If a request is left unanswered, CC7 applies a walk-out of [-2,0,0,0]. No new answer options, because the SPEC defines none. |
| Unavailable players | A swimming or diving player is never approached and pending cards lapse (`busy`). The transient signal comes from camp `_physics_process` through `LocalGameSession.observe_player_unavailable`. |
| Storage | No code change was needed. The v9 worst case is **3,160,305** against the 3,250,000 cap (headroom 89,695). The max-shape save is 687,341 bytes; 3 slots × 2 generations = 4,124,088. Integrity checks pass. No significant memories were dropped. |
| Performance | One memory pass per evaluation, a per-tick memo, an early out, 16-tick presence checks, and one NPC↔NPC exchange per tick. **The targets are missed** (see below). |
| UI contract gaps | `session.clock_modes()`, `invitation_closed.reason` (`answered`/`timeout`/`separated`/`busy`/`dawn`), `sim.offer_invitation_for_test()`, and a UI_CONTRACT note that Held freezes in host ticking, not in `advance()`. |

Six-seed report (same harness as M3):
- **Approaches to the human per full day:** 3,2,5,3,3,4,4,2,3,5,1,7,3,3,4,4,4,8. The mean is **3.78**; 11 of 18 days are inside 3–4, 3 below and 4 above.
- **Human-directed motives:** get_acquainted 61, practical 12, bond 2.
- **NPC↔NPC motives:** get_acquainted 379, bond 209, practical 102, share_news 77, gratitude 38. `share_news` never targeted the human in these runs.
- **CM10:** repeats **0 of 207** (was 38 of 301).
- **NI13:** 154 exchanges with the human present vs 146 with the human absent.
- **Performance:**
  - Mean tick in the report harness: v8 3773.5 vs v9 4040.4 µs (summed over six runs), **+7.1 %**.
  - Paired idle-human profile (same method as M3): **+13–20 %** (noise about ±5 %).
  - >5 ms ticks: v8 142 vs v9 **303** (about 2× in the paired profile too). The worst tick is up to 33 ms; spikes come mostly from boundary initiative work.
  - **The ≤ +10 % and no-new-spikes targets are not met.**
- Deliveries stay roughly equal between v8 and v9.

Full pinned simulation command:
- Every baseline count is unchanged: living 186, water 2351, gathering 13055, harvesting 245, social 122, events 66, continuation 84, followup 18, tribal dynamics 44, encounters 20, integration 78, cooperation 29, storage 12. Foundation, compatibility and opening: 0 failures.
- Exchange suites, all 0 failures: state 165, resolver 66, privacy 81, storage 56, engine 52, initiative 105, report 26. `conversation_ui_test` prints PASS.
- **The command exits 1.** The UI-owned `conversation_ui_test` leaks a Control (`ERROR: 1 resources still in use at exit`), and the CI log grep catches it. The same failure appears in CI since 55aa047. It is left for the UI owner.

Open issues:
- Performance and spike targets are missed (above).
- Cadence in physical play is unverified.
- Practical requests have no explicit yes/no intents (none in the SPEC). Helping creates no 5D agreement, because 5D agreements require an AI helper.
- A "left" close can't tell who walked away, so the walk-out cost is applied only when the request had no answer.
- The swim signal is a transient host input, like the observer. It is not saved.
- The `_invite_callback` and `_invite_practical` lines are PROVISIONAL and await design.
- The `conversation_ui_test` leak fails CI.
- Six-generation desktop Chromium storage evidence was not run (no browser here). iPhone Safari capacity stays OUTSTANDING.

Desktop/headless only. Not deployed; v9 not activated.

## Phase 5E final close-out (2026-12-02, branch `phase5e-spec`)
v9 stays on the test pathway; normal play stays v8 (OD4). **The phase is not complete; owner iPhone acceptance is OUTSTANDING.**

| Item | Outcome |
|---|---|
| Request answers | `talk.request` agree/decline/defer. Agree goes through the 5D gates to `TribalDynamics.accept` (one path, no duplicate consequences); decline records the 5D declined attempt; defer records nothing; "unable" when 5D refuses. Follow-ups `thank_request` / `check_request` come from the requester's own agreement/memory. A human helper may hold an agreement with an AI requester. Request families are final (design f4d8de8); no PROVISIONAL fallbacks remain. |
| (a) Who walked away | `closed`, `invitation_closed` and events carry `by` (`player`/`npc`/`none`). The walk-out cost applies only when `by == "player"`; an NPC ending or a lapse it caused costs the player nothing. |
| (b) Ruleset isolation | `normal_play_admits`: slot load and server restore refuse v9 saves (left untouched); v1–v8 load as before. Targets explicit: slot 8, server 7. |
| (c) share_news → human | Root cause: in abstract camps a live player talk lost its occupied anchors after the interrupt and closed on the next tick before any beat, so NPC→human trust never passed 502 (gate 503). Fixed with a transient `_talk_anchor`. No preference for the player was added. |
| (d) Performance | Lazy steering, exact-bound deferred practical feasibility, one per-tick 5D feasibility memo. Numbers below. No intelligence or memory cut. |
| (e) Browser storage | `tools/webstorage/` (headless Chromium 159 via Playwright, local, free). Results below. |
| (f) iPhone pathway | `docs/phase5e/V9_TEST_PATHWAY.md`: preview-only build flag (manual Tonsai dispatch input) **and** `?v9test=1`; separate `-v9test` namespace; no cloud sync; normal v8 unchanged; nothing deployed. |
| UI contract 4.1 | Additive: `request.exchange` token and `agreement {with, category, status}` on the view during a talk (§5.3). |

**Performance, paired method** (six configs, tribes 2/3 × seeds 42/91/177, 9000 ticks, talking proxy both sides, interleaved ticks):

| Stage | Mean v8→v9 | >5 ms ticks v8/v9 | Worst tick v8/v9 |
|---|---|---|---|
| Before | +9.7 % | 144 / 290 | 28.9 / 33.4 ms (v9 day 1, boundary) |
| Final | **+4.4 %** | 148 / **207** | 37.1 / 30.6 ms (tick 0 startup, both) |

Per config: +2.0, **+13.2 (2 tribes, seed 91)**, +2.1, +1.2, −0.7, +8.3 %. Spikes come from 5D route-search feasibility (shared with v8) and initiative evaluation at activity boundaries. The mean target is met; **v9 still has about 1.4× the v8 spikes.** Report harness: v8 3873.7 vs v9 4096.8 µs summed (+5.8 %), spikes 177 / 263, worst 28.9 / 27.1 ms.

**Browser storage (desktop headless Chromium 159; not iPhone acceptance):** 19 checks, 0 failures. Six max-shape v9 generations (687,341 bytes each, 4,124,190 chars) across 3 slots with exact readback (1.9 s); a torn newest generation recovers the previous save after a reload and the slot is writable again; slots 1–2 survive the reload; at quota (5,242,655 chars) a write needing new space returns `write_failed` with the newest save intact, and succeeds once space is freed. A same-size overwrite still lands on a full origin. Capacity: 7 max-shape saves fit, but **only 1 cap-size (3,250,000) save fits**; six cap-size generations would need 19.5 M chars.

Six-seed report:
- **Approaches to the human per full day:** 3,4,5,3,2,7,4,4,3,3,3,2,3,2,2,5,5,2. The mean is **3.44**; 9 of 18 days are inside 3–4, 5 below and 4 above.
- **Human-directed motives:** get_acquainted 54, practical 9, share_news **8** (was 0), bond 3.
- **NPC↔NPC motives:** get_acquainted 403, bond 231, share_news 93, practical 90, gratitude 43, check_request 13.
- **Request outcomes:** agreed 2, declined 2, deferred 1, unable 1.
- **CM10:** repeats **0 of 209**. **NI13:** 166 with the human present vs 147 absent.
- v9 worst-case save **3,160,305** (cap 3,250,000, headroom 89,695), unchanged.

Full pinned simulation command (**exit 0**): living 186, water 2351, gathering 13055, harvesting 245, social 122, events 66, continuation 84, followup 18, tribal dynamics 44, encounters 20, integration 78, cooperation 29, storage 12; foundation, compatibility and opening 0 failures. Exchange: state 173, resolver 66, privacy 81, storage 67, engine 52, initiative 146, report 26, all 0 failures; `conversation_ui_test` PASS. `conversation_camp_test` runs in `ci/build-tonsai.sh` (CI).

**Final integrated CI** on 3bccc3b (the tree for all code, tests and workflows; later commits change only these CI-id lines), all green: Web Preview 46834604228, Character Lab 46834604268, Tonsai 46834604718. The Tonsai run needed attempt 2: attempt 1 failed only `deck_traffic_test` scenario [2,"Manual",42,4] (carrier jam 9.0 s vs ≤ 8 s). That is marooning physics untouched since 19eedb1, where the same scenario measured 3.0 s, and per-run values vary, so the job was re-run once. The CI ids for the docs-only head are in the PR #27 body.
- Flaky: `deck_traffic_test` [2,"Manual",42,4] jam limit (CI attempt 1 above).

Open issues:
- 2-tribe seed 91 is +13.2 %; v9 >5 ms ticks are about 1.4× v8.
- Cadence in physical play is unverified.
- On Chromium only one cap-size save fits the ~5 M-char origin quota; real max-shape saves fit six generations with ~1.1 M chars spare. iPhone Safari capacity is unmeasured.
- Owner iPhone acceptance is OUTSTANDING.

Desktop/headless only. Not deployed; v9 not activated in normal play.

## Phase 5E review fixes (2026-12-02, branch `phase5e-spec`)
Static-review findings. Each one was first reproduced on 15ea623 with a new test in `tests/exchange_initiative_test.gd`, then fixed in 852a914. Initiative checks went from 146 to 184.

| Finding | Reproduced on 15ea623 | Fix | Regression test |
|---|---|---|---|
| 1. `talk.request` skipped presence | Yes: a separated, obstructed or swimming player still agreed | Revalidates availability and direct presence like `talk.act`. A stale answer closes the talk as `left`; 5D and opinions are untouched | 5 cases: separated, obstructed, swimming, diving, NPC unavailable |
| 2. Accept skipped 5D feasibility | Yes: an infeasible accept created an agreement | `_feasible_now(helper, category)` gates accept; an obsolete or infeasible ask resolves as `unable` with no agreement | Infeasible accept → `unable`, 5D unchanged, agreements valid |
| 3. Walk-away defaulted to the player | Yes: NPC moved, obstruction and both moved were all recorded as `player` and cost the player | Needs evidence: exactly one side moved or changed activity since the live talk opened (transient origin). Otherwise `unknown`, never a cost. Card separations with both sides eligible are `unknown`, which stays deterministic across save/load | npc_moved → partner, obstruction and both_moved → unknown, no cost; player moved → player plus CC7 cost |
| 4. Held clock | Yes: a request answer charged nothing, and a replayed `talk.act` charged twice | Held charges one beat for a fresh, accepted `talk.request`. A replayed receipt, an invalid command or a view never charges | Invalid answer and views → 0; answer → 20 ticks; replay → 0; `talk.act` replay → 0 |

Full pinned command on 852a914: **exit 0**. Every baseline count is unchanged. Exchange: state 173, resolver 66, privacy 81, storage 67, engine 52, initiative **184**, report 26. `conversation_ui_test` PASS. The v9 worst-case save is still 3,160,305.

Six-seed report after the fixes:
- **Approaches to the human per day:** mean 3.67; 11 of 18 days are inside 3–4, 2 below and 5 above.
- **Motives toward the human:** get_acquainted 50, practical 16, share_news 6.
- **Request outcomes:** declined 3, deferred 1, unable 4 (feasibility now revalidated), agreed 1.
- **CM10:** 0 of 206. **NI13:** 151 vs 147.
- **Report-harness timing** (noisy): +6.3 %; >5 ms ticks 276 / 398 (1.44×).

**Performance exceptions stay open, not waived.** In the paired method, the 2-tribe seed 91 config is +13.2 %, and v9 has about 1.4× the v8 >5 ms ticks.

**Storage.** The localStorage limit on desktop Chromium is about 5.24 M chars per origin, and only one save at the 3,250,000 cap fits. A future scalable persistence layer (for example IndexedDB, with two-generation recovery) is required. Significant memories stay permanent; history is never traded for storage.

**v9 test-pathway artifact.** Dispatch 46905616589 on 8e2510e produced `survivor-island-tonsai-static-preview-v9test`. Served locally under /workspace and checked in headless Chromium 159:
- With `?v9test=1`: the pathway banner is shown, and a new save is written to `survivor-3a-v9test-slot-1-0` (normal slots untouched).
- Without the flag: no banner, and saves go to `survivor-3a-slot-1-0`.
- Both runs made zero non-local requests (no sync) and raised zero page errors.
- `private-brand-validation.json`: required=false, resources={}, so no private assets.
- **Limitation:** a v9 season starts only through the marooning opening, which needs the private cast catalog. CI never includes it, so this artifact cannot start a v9 season; the only season reachable in it is the legacy technical one. An owner v9 build must be made from the private stage.

**Private preview host.** The owner-private Site (`*.peachybeetle18.chatgpt.site`) is access-controlled: anonymous requests return 401 (Cloudflare). Its recorded policy is sole owner, with no editors, groups or external visitors. GitHub Actions artifacts are not owner-only, because the repository is public. Nothing was published.

## Phase 5E: private-cast `tribal_ui_test` expiry (2026-12-02, branch `phase5e-spec`)
**Classification: invalid test assumption.** The trigger is a personality edge case, and it is **not a 5E regression**.

- **What fails:** in a private-cast validation, `tests/tribal_ui_test.gd` (v8) twice saw the helper's water agreement expire before it completed. The helper is whichever partner is nearest, so who it is depends on the cast.
- **Why:** the chooser gives an accepted agreement only a soft +0.20 bias (5D SPEC: no forced route; expiry is legitimate and costs nothing). The test forces work = 1.0 and hydration 60. The automatic canteen drink then lifts hydration to 72, which puts spring at about 1.14 + U(0, .3). A top firemaker scores fire at about 1.16 + U(0, .3), picks fire first (80+ ticks), and misses the 240-tick deadline.
- **Reproduction:** run with synthetic ratings and no private assets (`notes/tools/tribal_ui_repro.gd`). The sweep covered firemaking/focus/dexterity × connections/likeability ∈ {1, 5, 10}, seeds 42/7/99 and two roster positions. **18 of 162 cases expired**, all with firemaking 10. The 5D baseline 8568992 gives the same 18 of 162, so this is not 5E; 5E changes to steering, feasibility, request answers and Held are all gated to v9.
- **Correction (tests only):** the test now applies a worst-case chooser personality (`OpeningFixture.CHOOSER_EDGE`) to the helper. It then gives the helper neutral fire, social and ability (`OpeningFixture.neutral_choice_profile`), just as it already sets work and conditions. Assertions, timeouts, deadlines and simulation code are unchanged.
- **After the fix:** the sweep gives 0 of 162 unfulfilled. `tribal_cooperation_test` goes from 29 to 32 checks: an edge helper picks fire and its agreement expires with no social penalty, while a neutralized helper fulfils it by the deadline.
- **Remaining uncertainty:** with the real cast, three other NPCs could fill spring capacity (3) during the window. That was not observed with synthetic ratings. Only a private-cast run can settle it, using these sanitized diagnostics:
  - each tick from talk end to the deadline: helper activity, stage, deadline and `last_activity`;
  - spring reservation count;
  - the helper's numeric fire, social, work and ability profile, hydration, energy and canteen;
  - agreement `deadline` and `status`;
  - helper position, navigation target and distance to the spring.

## Phase 5E private integration corrections (2026-12-02)
The private conversation crash was a presentation resource invalidation loop: the glyph draw path fetched the shared branded font, whose fallback setter emitted `changed` on every lookup and scheduled redraw again. Fallback configuration is now idempotent; the integration test asserts repeated speaker-font lookups retain identity without emitting changes. No font bytes or private resources are committed.

The private-cast request UI failures were uncontrolled fixture state: interrupting a camp activity and teleporting a requester left its gathering route active, correctly making it unavailable. The fixture cancels only an empty-handed route before positioning its idle requester, asserting the natural busy-worker exclusion first. Existing request-answer, duplicate/stale answer, approach, memory, close and clock assertions remain intact. No authoritative gameplay rules or timeouts changed.

A separate branded HUD boundary failure is addressed by wrapping full action labels within the existing compact regions; the title regression now checks height as well as width. Targeted private conversation and remaining application/opening/save/selection/title/credential checks pass. Final full build, CI and exported/hosted acceptance will be recorded after execution. Physical iPhone acceptance remains outstanding; prior v9 performance and six-generation storage limitations are not waived.

## Phase 5B.4 interaction (draft, 2026-12-06)

Isolated from exact M5 `d37febe3d09b7c78c3e5b9683d867a467242474e`.
Recoverable registry/action/location checkpoints and current evidence are recorded
in [phase checkpoint](docs/phase5b4/CHECKPOINT.md). Pinned Godot 4.7.2 focused
checks: registry 23, loaded camp 27, experimental observation save extension 14;
zero failures. Includes paired hiding-place policy/adapter fixtures, exact-target
commands, physical occlusion/reach, gesture ownership, both landscape logical
sizes, migration, exact continuation and explicit corrupted-generation recovery.
Existing gathering physical/HUD suite also passed. Broad suites and final CI are
pending; this entry does not claim private publication or iPhone acceptance.

## Phase 5H.1 physical idol diagnostic (unmerged owner review)

Base `a2f638ecc510d75f30fdbf8d72b7a99ef9d6b5c5`, branch `development/phase5h1-physical-idols`. Pinned engine `4.7.2.stable.official.ed1daf0bf`. See `docs/phase5h1/OWNER_TESTING.md` and `ARCHITECTURE.md`. No deployment or owner-device acceptance.

Focused headless results: physical_idols_test 45 checks, physical_idols_camp_test 19, interaction_registry_test 23, object_interaction_test 31, conversation_island_information_test 11, physical_object_observations_test 14; zero failures. The first five total 129; the existing 14-check physical-observation persistence suite brings the reported total to 143. The missing enumeration was a documentation omission, not 14 additional idol assertions. Tests exercise production ownership/contact/save paths. Expanded idol test includes generation corruption and explicit prior-generation recovery, malformed top-level/ownership/container/authenticity/lifecycle rejection, no duplicate opening and retained private memory. Lit-fire success uses injected trusted evidence only; real campfire destruction is deferred.

`ci/test-simulation.sh` ran through existing exchange state/resolver/privacy/storage/engine suites, then stopped at six `conversation_ui_test` failures. Those same six failures were reproduced in a detached checkout of the exact baseline; affected UI/test sources are unchanged by this branch. Remaining tests after that stop are not implied passing. The initial run without writable XDG data directories failed on sandbox user-data permissions; rerun used temporary writable XDG directories.

Tonsai stage preparation/import/navigation baking and targeted loaded-camp tests succeeded. Full Tonsai pipeline passed deck traffic, then was invalidated by editing the runner while it was active (shell read-offset error); this is not a game regression and no completed all-green build is claimed. Targeted scene checks were subsequently run independently. Separate diagnostic Web export succeeded with the checksum-verified matching single-threaded template. Headless Chromium at 956×440 launched the diagnostic camp, rendered the possession/save controls, and reported no page or console errors after 20 seconds. This is launch evidence, not end-to-end browser/mobile gameplay acceptance or a performance benchmark. No preview was published. Godot editor's denied debug TCP listener in the restricted sandbox is an environment diagnostic, not a game parse failure.

Owner-review preparation preserves gameplay and draft PR #40 at ef0b6ef. Documentation corrections are isolated on review/phase5h1-owner-preparation. See docs/phase5h1/BASELINE_TRANSCRIPT_FAILURES.md for the six unchanged baseline assertions and OWNER_REVIEW_EVIDENCE.md for resumed-run evidence and delivery limits.

Preparation closeout: all 22 previously skipped simulation checks pass independently. Remaining applicable Tonsai checks and Web export pass through immutable continuations, with the preserved synthetic-catalog contamination failure and clean selection rerun explicitly recorded. Owner-private candidate provenance/readback/access checks succeed; physical iPhone acceptance remains pending. See OWNER_REVIEW_EVIDENCE.md for the full bounded claim; the original transcript-failing full suite is not relabelled green.
