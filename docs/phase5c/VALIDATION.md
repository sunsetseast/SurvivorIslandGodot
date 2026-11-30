# Phase 5C validation

Implementation source: `3da80ba90af8c01bec3f9f85f68de4d6fcaccaaa`. The handoff successor adds four profile/privacy assertions and documentation, without changing implementation code. M1 `a78141c`; M2 `c6a0638`; preparation `7a24bb7`. One draft PR: https://github.com/sunsetseast/SurvivorIslandGodot/pull/24 .

## Commands and local results
Pinned Godot: `/opt/godot/4.7.2/Godot_v4.7.2-stable_linux.x86_64` (4.7.2.stable.official.ed1daf0bf). Prefix commands with `XDG_DATA_HOME=/workspace/xdg/data XDG_CONFIG_HOME=/workspace/xdg/config XDG_CACHE_HOME=/workspace/xdg/cache` to use writable user directories. Public-safe stages are refreshed copies, not the root project; synthetic catalogs remain in the pure disposable stage.

| Command after pinned binary | Result |
|---|---|
| `--headless --path /workspace/social-stage --script res://social_test.gd` | 122 checks, 0 failures |
| `--headless --path /workspace/social-stage --script res://social_events_test.gd` | 65 checks, 0 failures |
| `--headless --path /workspace/scene-stage --script res://tests/social_physical_test.gd` | 10 checks, 0 failures |
| `--headless --path /workspace/social-stage --script res://harvesting_test.gd` | 245 checks, 0 failures |
| `--headless --path /workspace/social-stage --script res://social_continuation_test.gd` | 84 checks, 0 failures; six paired 9000-tick runs |
| `--headless --path /workspace/social-stage --script res://gathering_test.gd` | 13,052 checks, 0 failures at M2; existing 13,049 assertions retained, three v7 migration assertions added; final CI reruns current source |

Latest local logs: `/tmp/social-final-pure.log` (118 before the four final profile/privacy assertions), `/tmp/social-final-events.log`, `/tmp/social-final-harvest.log`, `/tmp/social-final-localids.log`; final 122-check run also recorded in tool output. Initial fixture/parser/import-directory failures were corrected before passing runs; failed idle SceneTree processes were stopped. No passing claim for failed attempts. The first editor import lacked writable XDG directories; subsequent focused execution used the directories above. Editor listener restrictions are environment-only and do not establish scene test results.

## Acceptance evidence
- D1/C1/M1: 306 directed edges, neutral initialization, no self-edge, distinct work-profile interpretations without strategic trust, identical factual projections despite hidden weighting, signed independent caps, daily reset without decay, source-generation upgrade, bounded FIFO and read-only recency. Receipt rejection survives ring eviction and cannot be rolled back in local saves.
- E1/E2/E3: real authoritative completion paths cover labor/production, full-cap blocked production and retry, transporter-only delivery with unseen collector, two-unit basket unload as one episode, witnessed benefited water vs absent recipient, personal fills advancing cursors without social credit, and existing accepted participant replies/duplicate/topic spam. No new dialogue/scheduler behavior.
- W1/W2/W3: real PhysicsServer scene wall and near-wall LOS, range, facing, independent camera yaw, submerged/unloaded actors; simulation excludes inactive/sleeping/conversation-locked observers. Four catch-up semantic steps retain the existing guard and exact event callback without rendering. Rebind clears the callback; consumed records are never reassigned. Equivalent verified co-occupation has matching physical/abstract interpretation and distinct provenance; scheduled travel grants no witness. Unknown/distinct abstract sites deliberately omit evidence. The local physical fixture does not load authored terrain.
- Privacy: normal projections contain only the controlled owner's copied observed facts and owner-local IDs, no source cursors/keys, incoming scores, hidden profile weighting, witness lists or rival memories. Knowledge-disabled views return no social evidence. Technical v1 projection shape is unchanged.
- S1/S2/S3: neutral migration preserves all old fields exactly and seeds only rejection guards/high-water cursors, not historical memories or scores. Strict owner/subject/self/schema/time/cap/source/filter/cursor corruption tests; owner/global FIFO counters and monotonic save guards; deterministic JSON continuation. Explicit v6 initialization/load assertions remain; normal defaults now v7. Authentic near-limit history survives migration/local readback. Maximum escaped extension: 944,800 bytes (two tribes), 827,332 (three); v7-only 2.5MB cap is unchanged v6 1.5MB plus independent 1MB headroom. Every v1–v6 codec cap remains intact. Receipt-filter false positives conservatively omit social effects; SPEC records the storage tradeoff.

## Final source benchmark
Same fixture/actions per pair, no season RNG or objective/scheduler drift after removing social state/version. Host timings are illustrative, not mobile performance claims. Maxima are affinity/trust/contribution/familiarity after over three semantic days; unchanged edges remain neutral/unknown.

| Tribes / seed | v6 / v7 mean microseconds per tick | v6 / v7 saved bytes | Changed edges | Maxima |
|---|---|---|---|---|
| 2 / 42 | 524.08 / 521.55 | 104567 / 339941 | 11 | 510 / 508 / 518 / 4 |
| 2 / 91 | 505.33 / 503.04 | 103841 / 339409 | 11 | 510 / 508 / 518 / 4 |
| 2 / 177 | 504.66 / 502.96 | 102736 / 336985 | 12 | 514 / 511 / 532 / 7 |
| 3 / 42 | 475.50 / 472.66 | 116247 / 360513 | 10 | 510 / 508 / 518 / 4 |
| 3 / 91 | 528.58 / 515.76 | 119264 / 366349 | 9 | 510 / 508 / 518 / 4 |
| 3 / 177 | 492.10 / 489.72 | 117588 / 362012 | 10 | 512 / 509 / 548 / 9 |

## Integrated CI and remaining owner acceptance
Final integration uses the existing unmodified workflows and original assertions: Phase 0, character lab, `bash ci/test-simulation.sh`, `bash ci/build-tonsai.sh`, dedicated Docker/code-only host and browser verification. New focused tests are added to existing staging entrypoints; no private asset/staging/export guard was weakened. The authoritative head-specific result is [PR #24 Checks](https://github.com/sunsetseast/SurvivorIslandGodot/pull/24/checks); final delivery must verify the current SHA there, not reuse an earlier workflow result. No merge or deploy is part of this task.

Owner iPhone Safari landscape, simultaneous movement/camera, resume/readability/performance and existing private art acceptance remain unverified. Check existing harvesting/equipment/water/NPC work/talk/save/load naturally; normal UI must have no hidden social score or witness alerts. No artistic/device acceptance is inferred from headless/CI results. Independent final PR review remains separate.

## Narrow PR #24 follow-up: visibility and categories

Baseline `8b1a26f`: coincident-anchor witnessing excluded nearby harvesting, and material categories were omitted from owned records. Runtime now requires a prevalidated directed visibility relation for both the actual committed worker position and the action point, within 8m. Observer presence must be verified occupied, with matching live action/route positions. Beyond 1.5m, only ongoing harvesting supplies a known facing direction toward its own source (the same direction set in `TonsaiGathering`); the ±70 degree cone still applies. Traveling, unknown/untrusted elevations/anchors, obstructed relations and missing loaded-camp callbacks grant no witness.

`tools/tonsai/bake_social_visibility.gd` validates 2,512 directed relations against pinned terrain and environment eye rays at both .8m/action and 1.35m/subject heights, including inside-obstacle rejection. Existing integrated CI recomputes and compares the manifest; runtime does no abstract physics or every-frame all-pairs work. The previous public CI artifact (run 46321867729, head 8b1a26f) was reused through a mounted PCK with the prepared scene stage; no new art/assets/dependencies or private data were added. Local pack UID remap warnings occurred, with no ERROR/SCRIPT ERROR.

New harvesting/delivery records retain `resources`, a bit mask in fixed coconut/wood/bamboo/palm_frond order (1/2/4/8). Mixed unloads union visible categories but remain one reward episode, retaining total observed amount rather than inventing per-category quantities. No collector/hidden producer/source-key/witness data is added to projections. Old v7 records without the optional field remain unknown, without historical inference. v1–v6 formats, replay guards, vectors/caps and gameplay are unchanged.

Focused commands use the same pinned binary, prepared stages and writable XDG prefixes above: `res://social_followup_test.gd` 18/0, `res://social_events_test.gd` 66/0, `res://social_test.gd` 122/0. Follow-up drives actual tool/work arrival/completion paths at distinct six-metre bamboo anchors, checks physical/abstract interpretation parity, travel/mismatched/unknown/obstructed visibility denial, category privacy, old-v7 loading, corrupt masks and deterministic continuation. Mixed basket delivery is now explicitly wood+coconut, still one episode. Max escaped extension with categories: 974,176 bytes (two tribes), 856,708 (three), within existing v7 headroom; no byte cap increased. Logs: /tmp/followup-focused.log, /tmp/followup-events.log, /tmp/followup-state.log, /tmp/followup-bake.log.

Before/after: the same six seeds and two/three-tribe fixtures ran 9,000 ticks (>3 semantic days), each paired with v6. The baseline used a copy of the prepared pure stage with the two original runtime files from `git show 8b1a26f`; the corrected run used current source. Both passed all 84 continuation/objective/RNG parity assertions. Every reported distribution statistic below is identical **before and after**; no coefficient, cap, scheduler or encounter frequency was increased to raise changed-edge counts. The targeted nearby co-work fixture now legitimately gains labor evidence; these routine seeds did not produce additional qualifying encounters.

Each row covers 306 directed edges; vectors are affinity/trust/contribution/familiarity. P50 and P90 remain 500/500/500/0 throughout. “Neutral” is the neutral count in each dimension for these fixtures.

| Tribes/seed | Neutral, before = after | Mean, before = after | P99, before = after | Maximum, before = after |
|---|---|---|---|---|
| 2/42 | 295 | 500.2026 / 500.1569 / 500.5098 / 0.1176 | 504 / 503 / 514 / 3 | 510 / 508 / 518 / 4 |
| 2/91 | 295 | 500.2614 / 500.2059 / 500.5294 / 0.1275 | 510 / 508 / 514 / 4 | 510 / 508 / 518 / 4 |
| 2/177 | 294 | 500.2876 / 500.2255 / 500.6275 / 0.1471 | 510 / 508 / 518 / 4 | 514 / 511 / 532 / 7 |
| 3/42 | 296 | 500.2092 / 500.1634 / 500.4967 / 0.1111 | 510 / 508 / 518 / 4 | 510 / 508 / 518 / 4 |
| 3/91 | 297 | 500.2353 / 500.1863 / 500.4118 / 0.1078 | 510 / 508 / 514 / 4 | 510 / 508 / 518 / 4 |
| 3/177 | 296 | 500.1961 / 500.1503 / 500.5817 / 0.1242 | 504 / 503 / 518 / 3 | 512 / 509 / 548 / 9 |

Logs: /tmp/followup-distribution-0.log (before), /tmp/followup-distribution-1.log (after). Timings from concurrent host runs are not mobile performance evidence. Final integrated validation remains head-specific at PR #24 Checks, including terrain manifest verification, original regressions, host and Web checks. Owner device/art acceptance is still separate.
