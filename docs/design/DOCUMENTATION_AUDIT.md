# Documentation reconciliation — 2026-12-01

Baseline Godot main merge PR #25 da06bb7a44380c635ca9d1a8ae6baa1be45507a5; initial docs PR #26 head 82d9918ae9130a658e6c80a796cc4430b0ae5b5c; read-only 2025 baseline cf894e578d77fce1e588d793dfc8d14f61ec7628. Compared eight initial documentation files, modular bibles, phase 5C/5D specs/checkpoint, prior planning summaries and selected legacy architecture/source/test inventory. This is a documentation/design migration audit, not exhaustive changed-code review or executed game validation.

| Initial document | Finding / resolution |
| --- | --- |
| AGENTS | Good safety/phase rules; require short overview + relevant bible/migration slice, not entire project. |
| README | Earlier phase framing corrected; link canonical design index. |
| PROJECT_OVERVIEW | Good implementation/source map; missing product-level design decisions, UI Lab, challenge backlog, legacy migration brief. Keep overview fast, link details. |
| DEVELOPMENT_WORKFLOW | Old CI baseline corrected previously; clarify legacy parity task and decision status, avoid repeated context loading. |
| TECHNICAL_DESIGN | Historical long-form architectural record, not current status. Keep as-is except index/reference links; later phase contracts remain in specs. |
| WORK_HANDOFF | Historical context retained; latest evidence in overview/phase checkpoint, not duplicated. |
| PHASE_5_ROADMAP | Merged through 5D; 5E next candidate, not approval. Link migration, later challenges/tribal/season progression and unresolved timing. |
| SURVIVAL_ACTIVITIES | Updated well/owned evidence/consent; preserve existing detailed design. Add product-level links rather than duplicate mechanics. |

Related EQUIPMENT_SUPPLIES_REWARDS already has approved permanent canteens, baseline gear, unlimited well, future catalog vs old immutable history. No new catalog counts approved. AQUATIC_ECOSYSTEM already captures gear, habitats, catch opportunity, breath/rescue and sequence. ASSET_REGISTRY is candidate research not proof of imported assets; add pointers to acquired provenance. 5C/5D specs preserve exact implementation targets and acceptance; PR #25 confirms final-head CI and merge, not owner acceptance. Historical "all pending" spec headings are not present-day status; retain them as authored matrices, consult evidence.

Added product-level bible and UI/challenge/legacy references from recent planning. Marked steering request vs retained automatic steering as unresolved; no unilateral gameplay decision. Challenge list is preserved brainstorming, not verified definitive launch lineup. Legacy migration map anchored to actual source and test files, not a promise of all legacy features or byte-identical saves. Exact latest code paths and every legacy test must be reviewed for each implementation phase. No runtime, artwork, service, release, permissions or deployment changes. No Godot/JS tests executed in this documentation audit. Owner iPhone, likeness, deployment and independent code review remain distinct evidence gaps.

Maintenance: after owner decisions, update the relevant bible, then link from overview only if necessary. After merge update current baseline and roadmap. Do not create another monolithic spec or duplicate historical evidence. Use statuses Direction / Implemented / Candidate / Open and exact commit evidence, not implied approval. 
