# Phase 5H.1A owner-review evidence

Playable code candidate: `4e5f04560afda48e138c154ad0a214ef378ad7fc`, branch `development/phase5h1a-mobile-refinement`, based on the preserved original-art revision eeb0afe. Phase 5H.1 is **not accepted**. This document is verification and owner-review preparation, not iPhone acceptance.

## Result and boundaries

The shared world inspection panel now uses the existing touch-aware SurvivorMenuScroll and a compact common action-panel presentation. Close stays outside the scroll area. One or two contextual actions remain pinned, even when an optional detailed description is long. Larger lists scroll. Discrete commands activate on release; continuous harvest retains its established hold/release path. Ordinary movement, independent camera orbit, both A/B controllers and existing settings callbacks remain in use.

Belongings is a compact quick control and dismissible owner-only list/detail view. It starts closed and displays no permanent empty panel. Back navigates within possessions; Close returns to exploration. Retrieve, examine, delayed open, read and give continue through PhysicalIdols. The item viewer hides underlying shortcuts/focus/actions and restores them through visibility events, without pausing authority or locking movement/camera. This is provisional presentation, not a physical bag/stash system.

Testing holds the optional Go to discovery area shortcut and existing settings. Save/Load and their status stay pinned while settings scroll. Save revision checks, provider/root, checksums, recovery generations and restore commands are unchanged. The shortcut affects only the explicit diagnostic scene's controlled actor; it is not a production navigation or idol locator.

The diagnostic scene uses isolated instances of existing Tonsai `hollow-stump-wood-far`, `fallen-giant-wood-far` and fern meshes. A small identical internal support shelf appears in both stumps. Original environment masters remain untouched. Empty/occupied initial prompts, bounds and geometry remain equivalent. Physical contact targets the actual opening for both human and NPC operations. Partial cover is separate from the parcel's pick bounds and remains after retrieval. The preferred original opaque burlap package retains its authored metre scale; all 26 staged original runtime art files remain byte-identical to the verified archive sources.

No ownership, authenticity, opening, knowledge policy, strategy, authoritative anchor placement, RNG, save schema or migration rule changes. The only simulation-file edit updates the diagnostic clue's obsolete log/stone-screen wording to the actual stump/fallen-root presentation. Historical acquired memories are retained. No season cutoff is selected; the note still derives readable rules from configuration and masks unapproved printed example rules per instance.

## Diagnosis and regression evidence

| Issue | Evidence and implementation |
| --- | --- |
| Touch scrolling unusable | Baseline real InputEvent drag reproduced offset 0 on an overflowing plain ScrollContainer with touch-to-mouse emulation disabled. Reused existing menu scroller; UI ownership now matches CampTouch's complete 32-bit ID domain and cancels on hide/focus/resize. |
| Single cavity action clipped | Removed the fixed-height scroll budget/duplicated availability text; compact text, 44-point action targets, pinned short lists and fixed Close. |
| Excess empty space | Rendered captures caught stale wrapped-text minimum heights; deferred content measurement now shrinks short panels. |
| Scroll accidentally activating commands | Release activation for discrete actions; scroll notifications cancel armed buttons. Hold-to-harvest path remains unchanged. |
| Permanent possession/debug obstruction | Replaced by quick controls and closed-by-default menus; item view suppresses overlapping controls. |
| Crude cavity geometry | Replaced with approved authored stump/root mesh instances, equivalent empty counterpart and original package. Visual acceptance remains with owner. |

| Focused suite | Actual result |
| --- | ---: |
| mobile_discovery_ui_test with original private art | 131 checks, 0 failures |
| Same test without private art, generated public cast | 127 checks, 0 failures |
| physical_idols_test | 45 checks, 0 failures |
| physical_idols_camp_test | 19 checks, 0 failures |
| interaction_registry_test | 23 checks, 0 failures |
| object_interaction_test | 31 checks, 0 failures |
| idol_art_view_test with originals | 134 checks, 0 failures |
| credential_test | 0 failures |
| harvesting_ui_test | Exit 0; relevant existing hold/render coverage reused |
| Shell validation | `bash -n ci/build-tonsai.sh` passes; new public-compatible UI test is added to the existing runner |

The new 131/127 counts belong to this mobile suite; they do not replace or get added to the earlier 143-check focused reconciliation. Reuse the preserved [owner-preparation evidence](https://github.com/sunsetseast/SurvivorIslandGodot/blob/663d84206ed9bd4f74767353f51d006352218b03/docs/phase5h1/OWNER_REVIEW_EVIDENCE.md) and [six reproduced baseline transcript failures](https://github.com/sunsetseast/SurvivorIslandGodot/blob/663d84206ed9bd4f74767353f51d006352218b03/docs/phase5h1/BASELINE_TRANSCRIPT_FAILURES.md). No conversation repair, broad historical audit or rerun of unrelated completed suites was undertaken.

Headless Dummy renderer material-null diagnostics during overridden-material cleanup remain a recorded limitation of the original art audition; assertion passes are not described as a zero-error headless run. Early failing geometry/input-layout attempts and browser-harness failures are retained in private evidence. The browser harness needed fresh observed frames after actor setup/UI transitions and the provider's actual success contract. These corrections did not weaken game assertions or introduce runtime test hooks into the playable candidate.

## Rendered touch verification and delivery

Browser verification completed on the otherwise-identical visible-UI checkpoint `5074bc4`: all 62 assertions passed, with zero page/console errors. It covers actual touch scrolling, fixed Save/Load, no camera/shortcut activation, dismissal at all three sizes, physical cavity selection/examination/retrieval, walking with a closed package, manual delayed opening, note scrolling, independent transfer, Save and actual new-camp Load with retained ownership/knowledge. Final signed-ID handling is additionally covered by native input assertions; final protected served-artifact verification also passed as described below.

Actual WebGL captures are required at 956×440, 844×390 and 812×375, including scrolling, pinned Save/Load, dismissal, short contextual actions, the original wrapped parcel, opened components and readable note. Test input is native Chromium CDP touch events. Controlled actor positioning is used to establish reach; discovery/item/save operations use the actual interface. Desktop software rendering is not Safari input or hardware performance acceptance.

The final touch-ID normalization changes no rendering or ordinary positive-ID behavior. It is covered natively, while the complete visible interface/journey is exercised in the preceding otherwise-identical rendered checkpoint. A separate final-revision owner-only Site published successfully through the existing workflow. Its audience is exactly one owner, with zero external visitors/editors/groups. All 14 anonymous GET/Range probes to pages, protected render proof, manifest, source marker, pack and engine were denied. Authenticated source/manifest read-back identifies 4e5f045 exactly. All three served pack chunks, engine and loader match the local SHA-256 manifest. Authenticated packaged-engine startup and an actual Testing touch/capture pass with zero page/console errors. Previous Sites/access policies are unchanged; private URLs remain in the task chat/private records.

The 62-assertion rendered journey and three-size UI matrix passed at 5074bc4; the final touch-ID normalization affects signed/high-bit IDs and is additionally covered natively. The exact final source was also rendered for cavity/contents viewing-angle evidence and exercised in the authenticated packaged startup/Testing capture. Original runtime copies match their prior verified hashes; source staging is byte-checked and the QA observer/setup scene is absent from the playable PCK index.

Performance/scope evidence: the final uncompressed pack is 48,586,548 bytes, compressed game 47,450,945 bytes and compressed engine 10,114,291 bytes. Engine/pack reconstruct exactly. No new texture collection or per-frame island-wide search/visibility scan is added; the existing spatial registry/capped visibility updates remain. Inspector rendering is still on demand; shared UI relayout follows content/viewport/visibility events. Hardware frame time, memory, safe-area/two-thumb usability and Safari suspend/resume still require owner testing.

Local private evidence: `/workspace/private-5h1a`, containing baseline reproduction, per-test logs, failed attempts, actual captures, source/runtime hash verification, exports, packaging and separate hosting source. Test observer/setup scenes are in a separate QA project and absent from the playable PCK index. No restricted assets, private URLs, credentials or owner screenshots enter public Git.

## Owner test procedure

Open the task's new owner-only link in iPhone Safari, sign in with the owning account and use landscape. Testing → Go to discovery area is optional. Settings scroll independently of fixed Save/Load; Close dismisses. Try both steering modes, two-thumb movement/camera and Safari suspend/resume.

Explore the existing diagnostic line at z=-45: tied clue x=-6, exposed parcel x=-3, parcel partly obscured by fallen roots x=0, occupied stump x=3 and equivalent empty stump x=6. These are diagnostic instructions, not season locators. Tap a visible object → Inspect → Examine. Compare both stumps before examination; examine the occupied stump without requiring the clue. Orbit/change viewing angle to inspect the actual contents, then retrieve.

Walk elsewhere while carrying the opaque package. Belongings → Wrapped package → Open package produces separate carved stone, note and wrapping entries. Examine them, view the cord detail, read/scroll the note and try Back/Close. Give one component to a physically nearby contestant. Save/Load closed and opened states and check retained note knowledge/independent ownership. Existing camp/session pose restoration behavior remains unchanged.

The fixed diagnostic placements are not final season balance. The existing low-detail landmark meshes and internal shelf remain a provisional discovery presentation. No fire destruction button, bag searches, fake idols, autonomous hunting, witnesses or later milestones were added. Original revisions, draft PR #40, old save origins and private deployments remain preserved. Stop at owner review; do not merge or mark acceptance complete.
