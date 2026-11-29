# Phase 5C validation — work in progress

M1 foundation focused run on working tree based on 7a24bb7: pinned `/opt/godot/4.7.2/Godot_v4.7.2-stable_linux.x86_64 --headless --path /workspace/social-stage --script res://social_test.gd`: 68 checks, zero failures. Stage contains copied simulation/persistence/multiplayer, pure opening dependencies, fixture and test. XDG_DATA_HOME/CONFIG_HOME/CACHE_HOME redirected under /workspace/xdg. Initial editor import exposed unwritable default user directories; subsequent test uses writable XDG paths.

No integrated CI or device acceptance claimed. v6 remains default. M1 size bound, strict corruption matrix and monotonic provider continuation need further tests. M2/M3 pending. v7 byte extension currently provisional and must be justified by maximal-shape escaped-size measurement before enablement. Existing regression assertions and private staging protections unchanged.

## M2 focused validation
Pinned Godot 4.7.2, writable XDG paths as above. Commands on updated worktree (next commit):
- `--headless --path /workspace/social-stage --script res://social_test.gd`: 76 checks, 0 failures.
- `--headless --path /workspace/social-stage --script res://social_events_test.gd`: 40 checks, 0 failures. Actual simulation completions cover harvesting, water witness/absent beneficiary, conversation reply/spam, hidden collector vs visible transporter, and equivalent occupied-anchor physical/abstract semantics.
- `--headless --path /workspace/scene-stage --script res://tests/social_physical_test.gd`: 10 checks, 0 failures. Real physics wall occlusion, near occlusion, range, avatar-facing, independent camera yaw, submersion and unbind; no generated terrain loaded. Uses technical v1 catalog without overwriting any private catalog.
- `--headless --path /workspace/social-stage --script res://gathering_test.gd`: 13,052 checks, 0 failures. Existing 13,049 assertions unchanged; three v7 migration/readback assertions added.

Initial focused attempts found fixture deadline/schema errors, corrected before passing runs. A parser error caused a test SceneTree to stay open; stale failed test processes were stopped. No passing claim for those attempts. Conservative escaped v7 overhead: two tribes 782,188, three tribes 664,720; 1MB headroom over unchanged v6 limit supports every previously valid v6 payload plus maximal social extension. Near-limit fixture v4/v5/v6/v7 bytes: 998,153 / 1,025,276 / 1,036,114 / 1,083,575. No history deletion.

M3 six-seed working-tree benchmark (9000 paired ticks per seed, 2/3 tribes): 84 checks pass, exact old-state/RNG/scheduler parity after removing social/version fields, JSON continuation and no immediate saturation. v6/v7 mean microseconds per tick: (502.44/502.95), (498.00/494.55), (500.78/498.54), (473.83/474.89), (492.07/506.31), (494.30/491.69). v6 saves 102,736–119,264 bytes; v7 174,632–204,089. Changed directed edges 9–12; affinity maxima 510–514, trust 508–511, contribution 518–548, familiarity 4–9. Host measurements do not establish mobile performance. Final exact-head CI and remaining acceptance coverage pending.
