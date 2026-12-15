# Phase 5H.1 owner-review preparation evidence

Gameplay candidate: `ef0b6efcb8fa3a686ff0cf0dbaa0056e9c18b54c`; draft PR #40 and its head remain unchanged. These documentation-only corrections are on `review/phase5h1-owner-preparation`, not a new gameplay candidate. Godot: `4.7.2.stable.official.ed1daf0bf`.

## Focused count reconciliation

| Suite | Passing checks |
| --- | ---: |
| physical_idols_test | 45 |
| physical_idols_camp_test | 19 |
| interaction_registry_test | 23 |
| object_interaction_test | 31 |
| conversation_island_information_test | 11 |
| Subtotal previously enumerated in VALIDATION | 129 |
| physical_object_observations_test (existing save regression) | 14 |
| Correct total reported in the handoff | 143 |

The 14-check log `/tmp/idol-existing-save.log` was already valid and is reused; no new claims are manufactured by recounting it.

## Tonsai continuation

A frozen continuation copied the remaining commands from the unchanged `ci/build-tonsai.sh`, starting at `stalled_approach_test.gd` after the previously completed deck traffic check. All changed production GDScript files in the prepared stage were compared byte-for-byte with ef0b6ef. Earlier deck/marooning/controller source is unchanged by the later idol commits, so that prior passing evidence is reused. No active runner was edited during owner-review preparation.

The continuation completed the scene, movement, raft, harvest, gathering, water, camp, conversation, idol, application and consolidation checks. Selection initially reported 18 missing-portrait failures because the reused stage contained a leftover synthetic `private_cast/catalog.json` from the earlier interrupted test. It had 18 Technical fixture entries, no private staging marker and no portraits. That directory was preserved in a quarantine folder; no real catalog or asset was deleted. A second frozen continuation reran selection successfully, then passed title, credential and 16-scenario benchmark checks and the normal Web export/header/single-threaded checks. The conditional opening-application test requiring an authorized private cast remains inapplicable to this public/synthetic stage.

The first contaminated run remains a failure in the evidence; the clean continuation does not erase it or establish private-cast visual acceptance. This is continuation coverage, not a claim that the original all-in-one fail-fast command exited successfully.

Frozen repository runner hashes before and after the run:

- `ci/build-tonsai.sh`: `9c460a9ee9c2ac73fb35e1c460335ec49aa1cc7102a96e4cdfd90dc14ef0e857`
- `ci/test-simulation.sh`: `9a838f44f799cc30505d1d18a9f9443c5433b7beadec32905951f1bd7d560085`

Local evidence: `/workspace/qa-5h1-ef0b6ef/{resume-tonsai.sh,tonsai-resume.log,complete-tonsai.sh,tonsai-completion.log,runner-hashes.json,tonsai-source-verification.json}`. Exported files: `index.html` 5,447 bytes; loader 279,815; pack 29,627,224; engine 39,514,754. This normal export is a regression artifact, not the separate owner-review fixture delivery.

## Tests skipped after the baseline transcript failure

The original fail-fast suite's six unchanged baseline assertion failures are documented separately in [BASELINE_TRANSCRIPT_FAILURES.md](BASELINE_TRANSCRIPT_FAILURES.md). All subsequent tests are executed individually in a fresh simulation-only stage, retaining every command, prescribed timeout where applicable, exit code, error scan and per-test log. No original assertion is disabled or weakened. Results follow below; this does not relabel the original suite green.


All 22 skipped tests completed with exit status 0 and no error/failure markers. Results are distinct runs, not additional unique assertions added to the 143-count focused total.

| Test | Result |
| --- | --- |
| conversation_lab_test.gd | Pass |
| conversation_lab_layout_test.gd | Pass |
| conversation_memory_test.gd | Pass |
| conversation_persistence_test.gd | Pass |
| conversation_long_memory_test.gd | Pass |
| conversation_authenticity_test.gd | Pass |
| conversation_objectives_test.gd | Pass |
| conversation_m4_test.gd | Pass |
| conversation_p0a_test.gd | Pass |
| strategy_g1_test.gd | Pass |
| conversation_group_test.gd | Pass |
| conversation_island_test.gd | Pass |
| conversation_island_group_test.gd | Pass |
| consolidation_ui_test.gd | Pass |
| conversation_m4_report_test.gd | Pass |
| conversation_slice_test.gd | Pass |
| conversation_slice_layout_test.gd | Pass |
| conversation_slice_flow_test.gd | Pass |
| exchange_initiative_test.gd | Pass |
| exchange_initiative_report_test.gd | Pass |
| physical_object_observations_test.gd | Pass |
| physical_idols_test.gd | Pass |

Reproduction: the fresh stage uses the preparation section of the unchanged simulation runner; run each test with `godot --headless --path <stage> --script res://<test>`, retaining the original explicit test timeouts. Actual commands, exits, durations and complete logs are preserved in `/workspace/qa-5h1-ef0b6ef/skipped-results.json` and its sibling test logs. No source/test repairs or disabled assertions are included.

## Owner-private delivery

A new, separate owner-only Site was created through the existing Sites workflow using the repository's `tools/tonsai/package_preview.py`. No previous Site was republished, replaced or broadened. Native private deployment succeeded; the confirmed audience has one owner, zero other users/editors/groups/external visitors. Private URLs, Site IDs, source credentials and scoped service authorization stay in the task/private evidence rather than public Git.

The earlier artifact's generated `implementation_sha` setting still identified the first checkpoint. A separate copied fixture stage was checked byte-for-byte against ef0b6ef for every changed production source file; only that generated provenance setting was corrected, then the candidate was exported and packaged. Gameplay source remains ef0b6ef. Both the packed setting and served source marker identify the exact candidate revision. Existing artifacts remain preserved.

Authenticated read-back returned 200 for the source marker, manifest and compressed game assets. Served pack chunks, engine and loader match the candidate's SHA-256 manifest exactly. Anonymous GET and Range requests to the page, source marker, manifest, pack and engine were denied in all 10 probes (HTTP 401). The compressor verifies exact reconstruction of the original single-threaded engine and pack.

Authenticated headless Chromium at 956×440 reached the packaged engine's startup-complete state with zero page/console errors. An earlier screenshot attempt timed out under the loaded test environment and is not presented as successful visual evidence. Successful readiness is a separate check, not proof of end-to-end play, physical Safari input, readability or phone performance. Owner acceptance remains pending.

The delivered fixture still uses the approved temporary stand-ins. See [ASSET_ACCESS.md](ASSET_ACCESS.md) for the original-archive access blocker and exact manual attachments. Recovered branding runtime files remain outside public Git and were not integrated into the frozen candidate.
