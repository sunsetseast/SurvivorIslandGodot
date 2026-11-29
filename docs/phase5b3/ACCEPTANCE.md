# Acceptance matrix — Phase 5B.3
Use actual production paths. All automated checks pending; preparation performs no builds. Prior baseline PR22 13,047 checks/0 failures and three final workflows green; do not rerun unchanged baseline simply to duplicate evidence.
| ID | Required result |
|---|---|
| H1 | Fresh 2/3 tribe seasons: curated source counts/positions; loose sources preserved; no new communal materials granted on initialization. |
| H2 | All four harvest types: visible physical interaction, valid finite output, deterministic ID/source/generation/ordinal, canonical pickup/deposit. No inventory before actual delivery. |
| H3 | Release/move/LOS loss/cancel mid-contact, another actor continues completed partial progress; incomplete contact awards nothing. Two actors contest same source, stale command/duplicate tick cannot duplicate. |
| H4 | Atomic whole output at cap/blocked/unsafe/duplicate location/counter overflow: no partial creation, no lost progress or repeated credit. Old loose-source depletion unaffected; harvest pickup never respawns source. |
| H5 | Timed regeneration, deterministic oldest-due/tie order and caps, no re-entry/load/offline refill. Stress conservation including settling, carried, basket and delivered; bounded histories. |
| T1 | Exactly canonical starting + earned machete units. One-tool race, two-tool parallel work, no cross-tribe pickup, no legacy double reservation. |
| T2 | Tool pickup/carry/place/retrieve/return physically valid; blocked return no teleport; cancel retains tool; unsafe water/urgent rest safe drop; one held object across all categories. |
| N1 | Visible NPC retrieves tool, reaches source, harvests, places/returns, picks up and delivers; inspect real terrain and route clearance, not just abstract test. |
| N2 | NPC contention/failed nav/empty tool/stock sufficient/partially harvested/urgent needs lead to bounded replans, no idle deadlock, no lost objects, no fabricated arrival. |
| N3 | Offscreen equivalent actions and baked route distances, own tribe visibility only, seeded multi-day repeat and JSON continuation. No offscreen physics. |
| S1 | v5 roundtrip migration retains exact original history, RNG/clock, supplies, water, conditions, items, baskets, ownership and contribution totals. Old versions validate independently; technical v1/cloud fence intact. |
| S2 | Save/reload with tool held/dropped, partial harvest, settling outputs, loaded baskets and in-flight NPC job; deterministic resolution, no resource/tool duplication. |
| S3 | Near-cap v5 fixture migration within justified bounded v6 limit, local write/readback/rollback/monotonic rejection; corrupt coordinates/IDs/ordinal/yield/reservations/provenance and impossible states rejected. |
| U1 | Actual contextual hold and release, competing actions, move/look multitouch, both steering modes, menus/background/resume; no stuck action or unwanted camera lock. |
| V1 | Rendered public-safe frames of all types and tool grip, actual falling/settle, stance/contact/foot checks, no obvious clipping/hover. No claim of private body or device acceptance. |
| P1 | Same hardware paired v5/v6 draw/primitives/tick/save/active counts, report actual limits and regressions; software FPS not mobile FPS. |
| R1 | Existing opening, water, gathering, title/account, controllers/swim, session and compatibility regressions preserved; full simulation and code-only server check; final existing CI green on exact final implementation SHA. |

## Verification cadence
M1 focused pure logic and save tests, M2 real terrain and input/pose tests (prepare public-safe stage once; refresh exact files), M3 NPC/abstract parity, full simulation and relevant existing regressions, explicit server dependency closure/import/check-only, existing integrated CI final head. Never weaken gates. Avoid repeated local exports and unrelated full deck stress sweeps unless evidence of regression. Preserve private packaging guards. Document exact SHA, commands, failures and fixes, environment, results and not-run reasons in VALIDATION.md. Owner iPhone acceptance: both steering modes, tool lifecycle, each source, partial progress, NPC harvesting/transport, baskets, save/reopen, focus/background, audio, actual responsiveness/visuals. No unauthorized deploy; missing private cast and branding are known blockers, do not repeat failed recovery.
