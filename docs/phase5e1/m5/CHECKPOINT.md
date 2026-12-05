# M5 live conversation integration

Branch `phase5e1-m5`, based on the published M4 `632fd8c`; draft PR targets
`phase5e1-m4`. In progress; no merge, main push or publication implied.
Physical M4/M5 iPhone acceptance remains outstanding.

The existing `ConversationSlice` attaches to the real local season authority.
Normal v8/v9 sessions do not attach it. The M2 Play Mode renderer is reused by
an island adapter, with organized categories, subjects, current dialogue/history,
portraits, clock modes and a compact dock. No synthetic session is created by
the island entry. Navigation follows legitimate intentions and physical presence;
a nearby available NPC can orient toward an audible approaching speaker without
being forced to disclose or agree. Spatial audience checks include nearby people
who are facing away.

M5 archives wrap the existing validated v9 physical-season snapshot and v10
conversation state. M3 generation storage is reused under the separate
`user://conversation-island-v10` root, per namespace and slot. Active exchange,
walk-away origins, objectives, memory tiers and NPC poses are retained. Actual
IndexedDB synchronization is required before success. Backup export and import
to an empty M5 slot preserve the existing contestant/history while explicitly
rebinding the local guest principal. No normal/v9/Laboratory save is migrated
silently; cloud and multiplayer remain disabled.

Build/entry (private assets stay outside Git and public CI):

```sh
SURVIVOR_CONVERSATION_ISLAND=1 SURVIVOR_REQUIRE_PRIVATE_BRAND=1 bash ci/build-tonsai.sh
python3 tools/tonsai/package_preview.py build/tonsai build/conversation-island-preview FULL_SHA
```

The build flag and `?v10test=1` are both required. Opening without the URL flag
uses the existing normal entry. Private cast/catalog/branding validation remains
required for the owner build. The standalone M1–M4 entries are unchanged.

Targeted evidence so far: private-cast adapter/save/backup 58 checks; loaded
private-cast camp layout, interaction and walk-away 13 checks before added
spatial-audience checks. The short unforced loaded-camp sample recorded one
physical approach at tick 528 (1.65 m). Five other exchanges occurred in the
abstract rival camp; those are not evidence of loaded NPC-to-NPC interaction.
Longer natural runs, actual exported touch/persistence, final full build,
exact-candidate CI and private publication are still required.

Boundaries: M5 integrates the supported conversation slice; it adds no voting,
alliances, idols, jury or new survival mechanics. Existing 16-MiB supported
archive envelope, quota errors and season-memory growth limits remain. Significant
memories are not discarded to fit storage. Chromium/headless timings are not
physical iPhone acceptance or FPS.
