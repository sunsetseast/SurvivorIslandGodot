# Phase 5C validation — work in progress

M1 foundation focused run on working tree based on 7a24bb7: pinned `/opt/godot/4.7.2/Godot_v4.7.2-stable_linux.x86_64 --headless --path /workspace/social-stage --script res://social_test.gd`: 68 checks, zero failures. Stage contains copied simulation/persistence/multiplayer, pure opening dependencies, fixture and test. XDG_DATA_HOME/CONFIG_HOME/CACHE_HOME redirected under /workspace/xdg. Initial editor import exposed unwritable default user directories; subsequent test uses writable XDG paths.

No integrated CI or device acceptance claimed. v6 remains default. M1 size bound, strict corruption matrix and monotonic provider continuation need further tests. M2/M3 pending. v7 byte extension currently provisional and must be justified by maximal-shape escaped-size measurement before enablement. Existing regression assertions and private staging protections unchanged.
