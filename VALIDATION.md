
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
