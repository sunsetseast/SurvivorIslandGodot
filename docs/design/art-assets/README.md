# Art Asset Registry & Private Integration Handoff v1.0

This extends the [project asset registry](../ASSET_REGISTRY.md). It is metadata, not a loader,
not a build dependency, and not authorization to integrate or ship anything. The studio visual
inventory v5 and private Master Asset Library remain the authority for artwork and historical
files; the public registry is a curated seed, not a full manifest or a missing-asset census.

## Register artwork

1. Identify what the object does in gameplay and which existing system owns it.
2. Research authentic American or Australian Survivor references; record reference provenance privately.
3. Present clear visual options for the owner to choose, combine or replace.
4. Agree on the direction together before production.
5. Build and refine the editable asset; show multiple angles and gameplay-distance renders.
6. Record the owner's artistic decision. This is not gameplay, release or distribution approval.
7. Prepare runtime derivatives and record measured specifications and test evidence.
8. Save exact source and runtime versions, evidence and rights notes in the private Master Asset
   Library; update public-safe registry metadata and the separate private retrieval index.

Use a durable dotted ID such as `ceremony.torch.orange-lotus`, with one family and one entry
per independent design. Renaming artwork or re-exporting does not change its ID.
Do not assign separate IDs for simple tribe-color or material overrides. Use `variants` and
`shared_resources`; a visually distinct seasonal design can be a new ID in the same family.
Use `states` and optional ordered `phase_index` and `includes` to express staged construction
or interaction presentations. These are visual contracts, not simulation transitions.
Planned entries need a purpose but no synthetic measurements or preferred artifact.
Record dimensions in meters and anchors in Godot's Y-up local coordinates, naming their basis.
Use null for an unmeasured dimension or unresolved transform; do not submit assumed coordinates.

Record `artwork` and `runtime` revision lists separately, even when they share a package.
Promote at most one preferred revision per stream. Preserve superseded revisions and stable
IDs. Archive the drying rack rather than deleting its record. Keep labels and descriptions
generic for restricted items, or leave them completely in the private index. Provenance
records origin and review status; keep rights to a model, its source photos, third-party
materials, contestant likeness, font, branding and franchise separate. Private preview is not
redistribution clearance. Add real evidence for any tested or promoted status.

`status` separates artwork, optimization, Godot import, gameplay validation, device validation,
integration and production. A headless import or a static prop fit is not an animation,
gameplay or iPhone test. An isolated audition is not production integration. Public
distribution and release require separate approval. The [backlog](BACKLOG.md) is not authorization.

## Resolve a private package

1. Read the registry ID and exact preferred revision. Its package key is only an opaque alias;
   it is not a URL, token, external reference, import path or grant of access.
2. Ask the owner to resolve the alias in the **private** retrieval index and authorize the
   minimum package and recipient/workspace for the task. Resolve immutable version and hash.
3. Where an authorized workspace has a Library file-transfer capability, copy the exact file
   to a fresh scratch directory outside the Git checkout and public export root. If it does
   not, the owner may explicitly attach the minimum necessary files to that authorized
   private workspace or deliver them through a separately approved private channel. Do not use
   public releases, shared-by-link archives, public CI artifacts or copied sign-in credentials.
   A Forge or Codex task is a consumer, not automatically an authorized recipient. Verify
   access with a harmless fixture before transferring a private payload to a new environment.
4. Check archive SHA-256 against the private index, inspect for absolute/traversal paths,
   duplicate paths and symlinks before extraction, and verify per-file hashes from the index
   or package. Do not execute package scripts blindly. Copy only listed runtime dependencies;
   preserve masters and source texture maps in private storage. Keep any testing isolated.
5. Record the exact ID/revision, hash, consumer environment, engine version, scope and result.
   Share only sanitized status in public tickets. If access fails, report it and wait for an
   owner-approved handoff. Never work around the private staging guards.

### Retrieval pilot

The preferred contestant torch collection v3 was retrieved into an authorized **Dot**
workspace. The package was checked locally, and its five GLBs imported in Godot Compatibility
without external buffers or image URIs. Four shared texture families are embedded per GLB.
All five anchors/assembly checks and 25 centered static snuffer pairings were rechecked using
the archived host-snuffer v2 runtime assets. No access test was made in Codex or Forge, and
no files were sent to them. The torch GLBs are candidates pending mobile and gameplay tests.

## Validate locally

From repository root, Python 3.10+; standard library only, no network:
```sh
python3 tools/art_assets/validate_registry.py
python3 tools/art_assets/validate_registry.py --self-test
```

The validator checks this schema's supported keywords, IDs, versioning, cross-references,
state dependencies and approval invariants. Review changes manually for privacy, technical
accuracy and rights. Do not connect this metadata to project import or export. Do not modify
the existing build staging allowlist, private-branding/cast guards or release workflows.
