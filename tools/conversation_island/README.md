# M5 exported acceptance

These tools require a local/private packaged M5 export and a disposable browser
profile containing an actual earned island checkpoint. They never construct a
Laboratory, move actors through telemetry, seed conversation memories or alter
NPC traits. Decisions and movement use the exported touch controls. Reports,
backups, screenshots and profiles from private cast runs must remain private.

- `review_web.py URL OUT --profile PROFILE --sha SHA`: actual movement to an
  available NPC, conversation choices, organized navigation/history, both target
  viewports, simultaneous movement/camera touch and manual save.
- `verify_durable_web.py URL OUT --profile PROFILE --sha SHA`: requires the
  genuine mid-conversation Held-mode save; barriers the real completion bridge,
  closes/reopens Chromium, compares continuation, downloads the complete backup,
  rejects a flush and captures native-resolution landscape screenshots.
- `verify_recovery_web.py URL OUT --profile PROFILE --backup BACKUP --sha SHA`:
  **deliberately corrupts the disposable profile's persisted active M5 generation**
  while the game is closed, verifies explicit previous-generation recovery, then
  imports the backup through the file chooser into empty slot 2. Do not use an
  owner's browser profile. It never writes to v8/v9/Laboratory paths.

The route-restricted local review driver does not contain hosting credentials.
Hosted verification uses the same origin with scoped owner access supplied in
session memory; never put a bearer token in a URL or report.

Bulk software-WebGL checks use a 0.25 device-pixel ratio to avoid conflating a
container's rasterization cost with storage behavior. Screenshot captures switch
to DPR 1. No Chromium result represents physical iPhone Safari acceptance.

`verify_pack.gd` mounts the exported pack and verifies the exact source marker,
18 valid cast entries, every portrait, gameplay-style metadata and the exclusive
M5 build gate. The established branding validator separately loads all 11 assets
and the Survivant font. Neither check accepts loose staging files as evidence.

`verify_opening_web.py URL OUT --sha SHA` creates a fresh profile, selects the
real staged roster, configures the season, uses actual touch movement/boarding/
paddling, waits for the real raft/shore transition and starts Day 1. Its camera
review calls only change the view. The earned profile can then be passed to the
camp and persistence drivers; no camp-start fixture is needed.
