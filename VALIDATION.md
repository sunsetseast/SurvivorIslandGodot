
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
