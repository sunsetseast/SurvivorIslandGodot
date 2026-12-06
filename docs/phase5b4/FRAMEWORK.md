# Physical interaction and discovery

`IslandInteractionRegistry` owns presentation identity, spatial candidates and
owner-scoped descriptions. `IslandObjectInteraction` adapts existing props and
facilities; `TonsaiGathering` and the existing session commands retain all resource,
equipment, reach, safety, activity and quantity authority. No abstract inventory
entry gains a fictional physical prop. Selection and inspection have no physical
effects. Repeated taps cycle overlapping bounds hits in deterministic depth/ID
order. The focus button is optional assistance, not an automatic physical action.

Public ordinary objects identify within 4m with camera and contestant line of
sight. Up to eight nearby candidates are checked every 250ms; four pooled labels
avoid screen overlap. The selected target stays until removed, occluded, beyond
8m or explicitly replaced. That presentation radius never replaces mechanical
reach (.5m loose pickup, .85m harvest adapter, existing stockpile/facility limits).
The selected target ID survives through descriptor revalidation and authoritative
command dispatch. Harvest buttons retain the established continuous hold path,
movement/pause/conversation interruptions, progress and real outputs.

## Adapter contract

For a physical object with existing state/geometry call
`register_physical(stable_id, node, metadata)` and unregister on removal. Update
registration when it moves; never derive IDs from screen order or Node instance
IDs. Metadata supplies `name`, `category`, `policy`, optional `possessor`, actions
and two callbacks: `guard(owner,id,operation)` returns an unavailable reason (or
empty string); `execute(owner,id,operation)` dispatches to and revalidates in the
existing authority. Actions use `operation`, `target`, `label`. Mesh bounds are
cached for picking. Facilities may use authored anchors/bounds instead.

Future shelter facilities, fishing equipment, torches and challenge objects use
that contract once their physical geometry and authoritative mechanics exist.
Register no unsupported use/build/fish/ignite/challenge commands now. Clues and
idols require a 5H discovery authority, legitimate individual/witness evidence,
owned memory and private possession rules before activation. They must not enter
the ordinary gathering or tribal-supply projections.

## Secret policies

PUBLIC can identify automatically; UNFAMILIAR is deliberately selectable as
“Unfamiliar object” and requires close examination to identify. CONCEALED never
enters candidate, focus, label, ordinary description or locator projections until
individual discovery *and* actual exposure. Knowledge does not make geometry
visible. Personal possession, identity knowledge and visibility remain separate.
A hiding place supplies the same generic search description/actions whether
empty or occupied. Occupancy never alters priority, label, bounds or highlight.
No real secrets, idol spawning, hunt probability, clues or Tribal mechanics ship.

Registry tests use paired empty/occupied metadata and a concealed bundle. Loaded
camp tests exercise the same physical registration, prompt, label/focus, supply
and locator boundaries. This is normal gameplay information hygiene on a trusted
single-player client. It does not protect secrets from modified clients or
developer tools. Authoritative multiplayer must keep undiscovered state off the
client and validate discovery server-side; this phase does not provide that.
NPCs can use the same owner-filtered policies and trusted observation interface;
there is no omniscient NPC hidden-coordinate query or autonomous hunt here.

## Ordinary supply knowledge and saves

Tribal Supplies retains canonical ownership/quantities. Physical location rows
are separate: unknown, observed available/in use/carried, or last-known. Locate
freezes the last legitimate observation for 30 seconds, provides camera-relative
direction/distance and has an explicit dismiss button. No unseen carrier updates.

Only the experimental M5 envelope receives the optional version-1
`physical_observations` extension. It stores bounded owner→stable ordinary
supply/facility ID→position, observation tick, observed carrier and availability.
It contains no strategic beliefs or secret discoveries. Normal v8/v9 snapshots,
RNG, rulesets and save roots are unchanged. Old M5 envelopes migrate to empty
location knowledge. Validation rejects unknown/foreign object IDs, unknown owners,
carriers, future ticks, invalid positions, unknown extension versions and size
excess. Existing checksum/generation/recovery/backup authority remains in use;
backup census includes the optional location records. No silent location eviction.
For non-M5 play the observation cache lasts for the loaded camp only.

## Reference adaptation

Pinned 2025 reference `cf894e578d77fce1e588d793dfc8d14f61ec7628`,
`src/modules/systems/{IdolSystem,NpcIdolHuntAI,CampKnowledge,CampInteractionSystem}.js`:
retain individual possession, owned evidence/provenance and physical co-presence.
CampKnowledge projects existing owned memory, not public global truth. Do not
port IdolSystem incidental/casual/aggressive chance rolls, random hunt locations,
or NpcIdolHuntAI fallback to the hidden idol's location. Existing Godot strategic
memory is not replaced by this narrow physical-observation extension.
