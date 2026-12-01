# UI/UX design bible — premium island interface

Reconciled from owner feedback Nov 29–30 2026 and earlier opening QA. Scope is future UI lab/review, not a gameplay implementation request. Preserve approved private branding and working public fallback, existing action semantics and landscape input.

## Owner direction
- Premium Survivor aesthetic: dark weathered tropical hardwood, parchment, subtle carved tribal patterns, stone, muted antique bronze, restrained natural rope lashings. Real materials and refined craftsmanship. Avoid glossy gold, cheap bright cartoon bars, heavy ornaments, leaves/teeth/fangs/bones/skulls, bloated frames or plain crude rectangles. Consistency across home, setup, HUD, menus and conversation.
- Compact top-left character status plaque; portrait as independently rendered element opens character information overlay. No permanent oversized portrait or baked-in stats. Smaller countdown timer, not a wall clock; visible throughout relevant timed phases. Time format mm:ss, stage-specific behavior. Greenish top timer plaque variant desired; brown and yellow states need visible contrast. Color is not sole state indicator.
- Quick-access inventory, tasks (if retained) and menu. Character overlay includes condition, attributes according to information mode, season stats (challenge wins), own idols/advantages, history, relationship information only as legitimately known. Never show NPC secret inventories/opinions/hidden loyalty. No extra top title "Survivor Island" while playing. "Camp Journal" name rejected; final menu labels open.
- Condition display: Energy replenished by rest/sleep, Hydration by water, Nutrition/Hunger by food, Health recovery rules open. Canteen amount separate from hydration when necessary. Use independently rendered icons/text/bars, no permanent dev relationship deltas in final.
- Movement left analog walk/run by displacement, right orbit independently, no separate final Run button. Existing A/B comparison and accessible control alternatives preserved until approved migration. Touch actions must not capture camera finger or leave stale touches; focus/orientation handling.

## State-aware HUD and flow
| State | Required presentation / decision |
| --- | --- |
| Home | Live Tonsai backdrop, approved logo and Survivor-style buttons; do not obscure limestone scenery or substitute generic screen when branded assets exist. Continue, saves, settings/account and multiplayer entry preserved. |
| Setup | Browse/select actual 3D characters, visible selected status, tribe setup/random/themed/manual, detailed/immersive info, clear confirmation, readable landscape scroll. Preserve slot/setup boundaries. |
| Ship | mm:ss cutoff, own tribe, own supply count, held item, highlighted target and basket color/name/distance; context actions Pick Up/Steal, Drop, Jump/Board only when valid. |
| Moored raft | Crew readiness, board/Let's Go/Disembark when eligible. |
| Underway | Paddle interaction/meter, momentum/crew synchronization, relevant objective, Jump Off/Rest. Keep existing race authority. |
| Swimming | Objective, Board/Claim only valid, later breath warning where appropriate. |
| Arrival | Hide stale paddle/speed/crew elements; earned supplies, clear Day 1 transition/retry, own tribe. |
| Camp | Compact status, independent contextual actions, unobtrusive inventory/tasks/menu, work progress and cancel. Character overlay and contextual conversations should not flood screen. |
| Conversation | Existing safe-area overlay; future contextual suggestions/categories, subject selection, transcript, consent/refusal/close and clearly bounded time behavior; not an omniscient relationship dashboard. |
| Challenges/council | Candidate phase-specific timer/objective/controls, result presentation and readable vote reveal; specify later. |

Target layouts at 956×440, 844×390, 812×375 logical landscape sizes; 44-point-equivalent touch targets where practical, respect safe areas, readable text/glyphs, no competing instructions or debug strings. Avoid arbitrary desktop layouts. Verify real two-thumb input, scroll then tap, multitouch cancellation, pause/resume, both modes, independent overlays and performance.

## Reusable asset contract
Current status plaque design request: one isolated wide shallow rectangle approx 3.8:1, orthographic straight-on front view, dark weathered hardwood, thin carved wooden border, restrained antique bronze, small corner hemp rope lashings. Empty uninterrupted dark wood interior; compact silhouette suitable for nine-slice resizing; generous transparent padding, clean alpha. No text/numbers/portraits/portrait cutouts/icons/meters/teeth/foliage/hanging decorations/perspective. Match timer material quality while simpler. This is a direction for generating assets, not a claim that a final production asset exists. Timer plaque states should share silhouette and materials; distinguish green/brown/yellow with actual legibility. Prefer modular portrait frame, backgrounds, buttons, icons and bars, runtime text. Store source/license/size/provenance and actual import verification; never publicize private assets.

## Acceptance and scope
Design mockups are not imported assets or owner-approved implementation. UI Lab should allow isolated previews, safe-area variants and state comparisons before modifying gameplay. Use existing theme/scene components and separate presentation from state. No runtime asset swaps, new menu features, controls rewrite, or social metric disclosure without scoped approval. Owner must review rendered iPhone output; desktop screenshots alone insufficient. See [design bible](GAME_DESIGN_BIBLE.md), [existing opening presentation](../phase4d3_2/PRESENTATION.md), [project overview](../PROJECT_OVERVIEW.md).
