# Phase 5E.1 M3 packaging handoff (experimental v10 only)

1. Build: `SURVIVOR_CONVERSATION_SLICE=1 bash ci/build-tonsai.sh` on the exact M3 source SHA. The gate and build are the same as for M2; there are no new flags.
2. Package: `tools/tonsai/package_preview.py` with that SHA. This is the same flow as M2 (`M2_VALIDATION.md`). The cast is synthetic, so no private assets are needed.
3. The owner uploads the package to the existing owner-private host as a separate build. Leave the M1 and M2 builds published.
4. Open with `?m2play=1`. Without either gate, the ordinary entry is unchanged.

## Owner long-memory walkthrough (directive §8)

1. Choose the "Why you're here" scene and talk with Theo.
2. Pick "Honestly, I'm out here for my family" (a statement).
3. Choose End.
4. Choose "Come back next week" (or "Return tomorrow" more than once).
5. Talk with someone else from the person picker.
6. Return to Theo. His opener recalls the Day-N statement through the real `ConversationMemory.recall` guaranteed lane.
7. Choose "Keep scene", reload the page, then "Continue". History and options carry on exactly.

## Storage

- "Keep scene" writes the generation-safe store at `user://conversation-m3`, which Godot Web persists in IndexedDB. `docs/phase5e1/M3_PERSISTENCE.md` covers the full design.
- A published M2 `localStorage` slot is read as a fallback by "Continue" and is never rewritten.
- If the store is damaged, the first "Continue" explains the problem, and a second tap restores the earlier verified copy.
- There is no cloud sync.

## Verification

- The tests are `tests/conversation_memory_test.gd` (S1-S9, S15), `conversation_persistence_test.gd` (S10-S14 and storage measurement) and `conversation_long_memory_test.gd` (late season Day 39, O1-O5).
- M2 T1-T18, flow and layout tests are unchanged (S16).
