# Phase 5H.2 environmental hunting

Phase 5H.1A has provisional functional acceptance only. The shared temporary UI remains aesthetically unapproved. This milestone does not redesign it.

## Placement and landmarks

`IdolPlacement` is an authored catalog, not a locator or search probability system. It ranks eligible IDs by SHA-256 of the independent playthrough seed and ID. It never consumes the season RNG. Selection, profile, catalog version and immutable anchors are saved. Recreating the template validates the complete manifest; changing a seed, position, clue association or unsupported catalog rejects the state. A catalog/environment change affecting these placements requires an explicit version/migration decision.

The isolated review profile selects one location for each method, out of two authored alternatives. These five review packages are representative coverage, not approved season counts, distributions or respawn policy. Counts support zero through the authored capacity. Normal sessions and historical saves do not enable this review profile.

| Method | Authored alternatives | Natural purpose when empty |
| --- | --- | --- |
| Exposed | Shelter edge; water-well approach | Existing camp facilities |
| Partial | Ancient buttress fig; root bridge | Existing landmark roots plus isolated fallen-root/fern screening |
| Cavity | Beside hollow storm stump; beside fallen giant/root plate | Small broken stumps using approved Tonsai geometry |
| Buried | Beside leaning tamarind; fern bowl | Loose-earth patches, unchanged by occupancy or previous digging |
| Covered | Limestone fissure approach; limestone roof | Small movable stones using existing limestone geometry/material |

The existing layout's twelve natural landmarks, trails and candidate metadata were surveyed against actual terrain, navmesh, actor capsule and physical contact. Metadata approaches several metres away were not treated as sufficient: the existing 0.85 m authority remains decisive. All ten opportunities and six authored visible clue positions have collision-clear, navigable, reachable approaches in the real scene. Masters and navigation resources are unchanged. No flag is fabricated: a future flag placement must register a real structure and authored validated anchors before becoming eligible. Reward acquisition can later deliver the same physical clue items, without implementing a reward system now.

## Physical operations and privacy

`PhysicalIdols` remains the sole item/ownership/authenticity authority. New `dig` and `uncover` operations have the same safe-ground, reach and LOS requirements as cavity examination/retrieval, for humans and controlled NPCs. Digging is one contextual action. Lifting temporarily moves the actual stone; no repeated minigame or chance is involved.

Digging/lifting grants transient actor-scoped physical access. Moving out of reach, dismissing the local interaction, retrieval, or load ends that access. Actor knowledge is independently retained. Soil and stones return to their original appearance without prior-search traces. Examination of a cavity continues to use the accepted private examination policy. Contested retrieval and opening remain synchronous authority transactions with stable preallocated component IDs.

Every selected cavity, buried or covered package receives an associated physical, visible scroll elsewhere on a named trail/camp route. Clues use authored landmark notes, riddles and route instructions. Their text is immutable and describes the actual hiding method. Clues do not grant examination access, coordinates or an occupancy oracle. A stale clue keeps its wording after retrieval. Reading and transfer use the existing item and owner-memory operations; `known_clues(actor)` returns only personally read text, with no catalog, destinations, coordinates or current occupancy. Autonomous NPC hunting is not implemented.

Natural searchable features have identical generic initial actions when empty or occupied. They and private objects have no ambient focus, highlight ring, locator or supply projection. Deliberate physical selection still uses the existing spatial registry and repeated-tap disambiguation. All current item and clue content is excluded from normal Play projections. Assisted diagnostics intentionally disclose test destinations only after explicit opt-in.

## Compatibility and performance

Historical physical state v1 remains byte-schema compatible in envelope v3. Environmental placement state v2 uses envelope v4; mismatched envelopes are rejected. No-idol envelopes remain unchanged. Checksums, strategy fences, generation writes and explicit recovery use the existing provider. Old saves are never populated or silently migrated. The review launcher has a separate save root/storage prefix.

The scene adapter inherits Phase 5H.1A Belongings, Testing, touch scrolling and art inspection. Default mode is unassisted. Optional assistance offers direct visits; New unassisted exploration creates another seed, and Save/Load preserves its selection. Private runtime models/catalogs remain outside public Git; original masters are unmodified. The note text remains configuration-driven with season expiration unset.

World registration and rendering updates are event-driven. Existing spatial candidate caps remain unchanged. Only active dig/cover access leases receive a bounded 0.25-second distance check; there is no island-wide per-frame discovery or visibility scan. Contents instances are retained across unrelated knowledge/ownership UI updates. Static art inspection continues to render on demand.
