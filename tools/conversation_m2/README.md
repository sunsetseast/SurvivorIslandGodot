# M2 verification tools

Use Godot 4.7.2 and the existing staged synthetic project. M1 definitions and
`docs/phase5e1/baseline_cedc8f9.json` are read-only references.

- `tests/conversation_slice_test.gd`: owner-corrected eligibility, actual question
  responses, real elapsed recognition/callbacks, owned evidence, actual audience,
  practical requests, natural scheduling, deterministic/idempotent continuation.
- `tests/conversation_slice_flow_test.gd -- --out FILE`: 90 explicit fixed test
  policies and a repeated-pair sample. The observation watchdog is a test failure
  boundary, never a production conversation limit. The ten benchmark windows
  advance 2400 real ticks each; report the actual calendar days, not ten days.
- `tools/conversation_lab/slice_demo_print.gd -- --out FILE`: full A–D transcripts,
  explicit input IDs, actual ticks and replay hashes. UI Play Mode has no policy.
- `python3 tools/conversation_m2/compare.py BASELINE M1_RAW_CAPTURE M2_FLOW
  --candidate SHA --out FILE`: checks M1 capture hash against the saved baseline,
  separates player-facing repetition from M1's all-NPC aggregate, and reports
  sampled personality divergence descriptively. No numerical target drives NPCs.
- `verify_pack.gd -- --sha SHA --out FILE`: mount the actual exported PCK from
  an empty directory with `--main-pack`; validates synthetic-only resources,
  scoped flags, real engine startup and exact save envelope validation.
- `review_web.py BASE_URL OUTPUT --sha SHA`: real browser touch actions at
  956×440 and 812×375, chrome resize, A–D, subject changes, Back, live browser
  reload, history/response scrolling, normal-entry gate and storage sentinels.
  The optional `--site-auth-stdin` accepts scoped credentials on hidden stdin;
  never save credentials or place them in command arguments.

The review bridge is read-only and exists only with `&review`. Every conversation
choice in export verification is sent through touch controls, not JS state edits.
Screenshots/transcripts verify desktop Chromium touch emulation; physical iPhone
Safari acceptance is exclusively the owner's.
