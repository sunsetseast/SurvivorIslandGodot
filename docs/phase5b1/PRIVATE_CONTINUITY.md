# Private input continuity

Use the existing authorized private staging workflow and guards described in
../phase4d3_2/PRIVATE_BRANDING.md. No private input belongs in this repository
or public Actions artifacts.

Approved external staging inputs are absent in this environment. The authorized
saved private source remains registered, but retrieval failed with
"file could not be authorized or resolved". No inputs were recovered or replaced.
Do not repeatedly retry the same inaccessible route or use synthetic replacements.

Owner action: restore the existing approved inputs through the authorized
private workflow, or make that retained source available through an authorized
local mount/download. Keep source identifiers, file manifests, hashes and
archives in owner-private storage. After recovery, preserve originals and create
a reusable owner-private archive with relative-path, byte-count and SHA-256
manifest so future sessions can verify the same inputs before staging.

Use existing staging scripts and guards. Run private-cast application validation
and the required eleven-resource pack validation only with real approved inputs.
Do not run fixture-writing tests against an approved private catalog. Asset
verification does not establish iPhone Safari acceptance.

No sharing change, regeneration, publication or deployment is authorized here.
