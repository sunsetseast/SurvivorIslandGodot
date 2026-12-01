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

## Owner-supplied visual reference boards (2026-12-01)
Seven concept images supplied for this documentation review. Original JPEGs are preserved in a separate reference archive; the binaries are not present in this commit. Suggested archive extraction path: `docs/design/ui-references/` at repository root, only after public-distribution review. These are concept references, not shipped assets or authority to implement behavior. The filenames below identify the archive contents, not live repository links.

| Reference | What to carry forward | Limits / decisions |
| --- | --- | --- |
| 01-camp-hud-carved-expedition.jpg | Compact day/phase portrait plaque, condition meters, small centered countdown, circular Bag/Tasks/Menu controls, left analog stick, right context action, bottom held-item status; critical hydration text and red timer state | Remove teeth/fangs and excessive frame ornament; no separate Run button. Do not infer camp duration or warning thresholds. |
| 02-inventory.jpg | Left personal belongings, right selected-item detail; canteen quantity and quick Drink Water; private idol/clue; currently carrying section | Shared tribal gear stays in tribe supplies; bamboo remains physically held; clue/idol actions are future. Inventory shows time continuing in mockup; confirm actual phase timing policy. |
| 03-objectives.jpg | Today / Personal plans; announced next event, public tribal needs and private self-directed reminders; optional pin and mark complete | No mandatory quests, forced rewards or hidden NPC intentions. Example challenge/material values fictional; pinning/complete not shipped. |
| 04-conversations.jpg | Cinematic casual, private and group layouts; visible participants/speaker, contextual response choices, explicit exit; countdown stays visible; dev-only score feedback | Real presence/earshot and consent govern privacy. No fake NPC intent, no forced votes, no final score deltas; visible countdown does not specify pause/advance policy. |
| 05-player-character.jpg | HUD portrait opens self-only My Character: Overview / Attributes / History / Relationships; own condition, days survived, tribal/individual wins, votes received, private advantages and timeline | Illustrative stats/character, not current data. Relationship tab respects information mode and owned evidence; health recovery and pause policy remain open. |
| 06-timer-plaque-variants.jpg | Greenish normal, amber/brown warning, red critical carved plaques; same silhouette; empty digit area | Label is baked in reference; use runtime countdown text and readable non-color state cues. White JPEG background is not verified alpha. |
| 07-status-plaque.jpg | Shallow empty hardwood panel with subtle bronze/gold trim, corner rope lashings, geometric end carvings and unobstructed center | No portrait opening, text, bars, teeth or ornamental attachments. Reference JPEG is not a transparent or validated nine-slice runtime asset. |

Use the supplied references alongside the existing UI direction above. Never paste full concept boards as game UI. Extract or create appropriately licensed, isolated assets in a separate approved asset workflow, verify alpha, dimensions, nine-slice margins, readability and mobile behavior. No private likenesses, logos or restricted assets in public exports. Do not assume reference timing behavior, fictitious sample values, or displayed features are approved simulation requirements.
