# Phase 5E.1 M3.2 persistence, recovery and migration

Experimental v10 pathway only. v8/v9 slots, formats and `V9_MAX_BYTES` are unchanged; no cloud sync.

## Measurement first (synthetic 18 x 39, `tests/conversation_persistence_test.gd`)

Synthetic events (tagged `source: synthetic`; no voting system exists): per owner per day 12 chatter rows, 4 pair sightings, 2 told assessments, ~0.3 commitments, ~0.3 personal disclosures and a synthetic tally every third day.

| Measure (headless desktop, Godot 4.7.2) | Result |
|---|---|
| Records written | 13,304 |
| T3 ledger / T1 ring / T2 digests (events) | 668 / 4,428 / 306 (8,208) |
| Saved memory JSON | ~2.07 MB (~53 KB per season day) |
| Full v10 envelope (engine + slice + memory) | ~2.91 MB |
| Day-1 commitments still guaranteed on Day 39 | 18 / 18 |

The figures are provisional. T3 is never trimmed to hit a size.

## Decision

- A single `localStorage` item (the M2 slot) cannot hold a full season. WebKit caps an origin at about 5 MB of UTF-16, roughly 2.5 M characters, and two generations double the size.
- IndexedDB spike: Godot Web mounts `user://` on IDBFS, which is persisted to IndexedDB and synced when a file closes. FileAccess readback alone is not a durability acknowledgement. The corrective Web build serializes an explicit Godot IDBFS sync with autosync and awaits its actual completion before reporting success. A rejected or unavailable IndexedDB flush reports failure. The pinned bridge is installed by tools/conversation_m2/patch_durable_sync.py; native saves keep their existing path. This is the simplest reliable option.
- Chunking is not needed at the measured size. Generation safety is (`simulation/conversation_season_store.gd`):
  1. Write `gen-N.json` (the existing checksummed envelope).
  2. Read it back and verify the per-tier record counts.
  3. Switch a checksummed `manifest.json` by rename.
  4. Keep `gen-(N-1)`.
- Load verifies the sha256, size and per-tier counts against the manifest. If the archive is corrupt, missing, incomplete or has a broken manifest, load reports the problem and lists the verified earlier generations. Only an explicit `recover(gen)` loads one; the Play Mode asks the player to tap Continue again. `ConversationMemory.validate` rejects dangling links, duplicate or future ids and misfiled owners, even when the checksum is valid.
- Export and import: `export_text` wraps the complete archive (engine plus T1–T4) with its sha256 and counts. `import_text` verifies the export, fully decodes it, then writes it as a new generation; the previous generation stays recoverable.
- Safari can evict site storage. Adding the site to the Home Screen helps but is not required; export is the backup.

## Migration

- Published M2 envelopes load additively. `digests` and `beliefs` start empty, M2 rows keep their fields, and nothing is fabricated. The M2 slot is read and never rewritten.
- v9 to v10 (`ConversationV9Migration.migrate`) is explicit and builds a new v10 state from:
  - `social_exchange.claims` → T3 rows (`prov` is `claim`, or `rumor` from hop 2 on)
  - `social_exchange.sightings` → T1 firsthand observations
- The v9 save is never modified.
- Exact limitations: v9 holds no conversation content (disclosures, commitments, intros), no place for a sighting, and only a count for repeated sightings. Its claim and sighting lists were already bounded. SocialState and TribalDynamics stay authoritative in the snapshot.

## Independent publication verification

Targeted memory/storage/Day-39 tests pass (24/28/20 checks). Exported Chromium testing delays the real flush, confirms no early success message, closes the entire browser after acknowledgement, relaunches the same disk profile and verifies exact mid-conversation state. An injected rejected flush reports failure. Both requested landscape sizes fit. Physical Safari acceptance remains outstanding. Complete export/import remains available through the existing store API outside Play Mode; adding asynchronous file-management UI is deferred while the durability correction is verified.

The explicit week action advances all 20,160 ticks; intermediate invitation cards can lapse through normal scheduling. The previously approved shorter waits retain their invitation-stop behavior. `verify_m3_week_web.py` exercises this through exported UI input.
