# Baseline transcript assertion failures (separate from idol acceptance)

Status: reproduced, deferred; no conversation implementation or test repair authorized in owner-review preparation.

The same six assertions fail at baseline `a2f638ecc510d75f30fdbf8d72b7a99ef9d6b5c5` and candidate `ef0b6efcb8fa3a686ff0cf0dbaa0056e9c18b54c`, with Godot `4.7.2.stable.official.ed1daf0bf`. The candidate has no diff from baseline in `tests/conversation_ui_test.gd` or `tonsai/conversation/group_panel.gd`. Baseline reproduction used a detached checkout and the same simulation-stage assembly. The baseline's original result remains a failed test, not an idol-phase pass.

| Assertion in conversation_ui_test.gd | Observed mismatch |
| --- | --- |
| 241: events render in sequence order | Searches for `Rae → you` and `Jo → Dana` return -1; observed indices `[0,29,73,88,108,-1,190,-1,264]`. |
| 242: consecutive lines by one speaker share one label | Counts the old `● Dana` string; current header uses `• Dana`. |
| 243: player lines labelled You → Everyone | Current supported-font separator is `› Everyone`, while the test expects `→ Everyone`. |
| 244: speaker label uses participant accent | Exact expected BBCode contains the old `●` glyph; the implementation uses `•`. This failure alone does not establish wrong color. |
| 245: NPC-to-NPC lines read Jo → Dana | Exact expected text contains both old glyphs; current text is `• Jo › Dana`. |
| 312: engine without additions still renders | The fallback assertion repeats the old `● Jo → Dana` expectation. |

The baseline commit explicitly changed transcript glyphs for the approved font. This evidence supports stale literal expectations; it does not prove all conversation behavior correct. Do not infer an actual event-order, grouping, accent or fallback defect solely from these six string checks. No assertions were weakened, skipped inside the original runner, or edited.

The original fail-fast simulation runner stopped at this test. Owner-review preparation executes the subsequent tests individually using unchanged production sources, preserving each exit status and script-error result. Results are tracked in OWNER_REVIEW_EVIDENCE.md. These separate runs do not turn the original full suite green.

Retained local evidence from implementation: `/tmp/idol-baseline.log` and `/tmp/idol-regression2.log`. Current preparation logs and immutable continuation runners are under `/workspace/qa-5h1-ef0b6ef`. No private URLs, asset bytes or credentials belong in this public report.
