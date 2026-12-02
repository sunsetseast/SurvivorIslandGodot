# Phase 5 — Living Camp roadmap
Status baseline: merged PR #25, main da06bb7a44380c635ca9d1a8ae6baa1be45507a5 (2026-12-01). See [project overview](../PROJECT_OVERVIEW.md) for source/test map and evidence. Merged does not establish deployment or owner-device acceptance. Approved creative direction and proposed implementation defaults are distinguished below. Single-player first; deep simulation, light presentation; $0; Godot 4.7.2 Compatibility, iPhone landscape. Preserve private branding/likeness boundaries.

| Phase | Scope |
| --- | --- |
| 5A | Merged: clock, condition, canonical inventory, activities; physical iPhone acceptance still outstanding |
| 5B.1 | Merged: Equipment, sustainable stock, personal canteens, tribal water service, objective contributions. See ../phase5b1/SPEC.md |
| 5B.2 | Merged (#22): Physical ground resources, animated pickup/carry/place, portable fillable baskets, communal stockpile, NPC delivery; see ../phase5b2/SPEC.md |
| 5B.3 | Merged (#23): Individual bamboo stalk felling, deadwood chopping, palm shaking, machete bonuses; climbing deferred until feasible; see ../phase5b3/SPEC.md |
| 5C | Merged (#24): directional affinity/trust, firsthand observation, owner-specific memory; see ../phase5c/SPEC.md |
| 5D | Merged (#25): first impressions, owner-specific roles/influence, bounded practical consent and actual fulfillment; normal local v8; see ../phase5d/SPEC.md |
| 5E | Approved for implementation (milestones M1–M3, owner decisions OD1–OD14); local play stays on v8 until all M3 gates pass and the owner authorises v9; owner iPhone acceptance outstanding. Contextual conversations, NPC approaches, consent, actual shared presence; extends existing v7/v8 systems. See ../phase5e/SPEC.md, ACCEPTANCE.md, MILESTONES.md, OWNER_DECISIONS.md, CHECKPOINT.md |
| 5F.1 | Cooperative shelter project and visual stages, social conflict/quality |
| 5F.2 | Firemaking, cooking, fuel, weather/sleep integration as appropriate |
| 5F.3A | Aquatic populations, habitats, schools, crabs, visible life |
| 5F.3B | Cast nets and shore foraging |
| 5F.3C | Diving safety, breath, snorkeling, rescue before sling gameplay |
| 5F.3D | Hawaiian sling aim/release, retrieve/deliver, NPC parity |
| 5G | Alliances, negotiation, commitments and strategy |
| 5H | Physical idol hunting, clues, private knowledge and surveillance |
| 5I | Multi-day integrated balancing and certification |
| 6 | Challenges, rewards and schedule |
| 7 | Tribal Council, votes and elimination; later season progression (swaps, merge, jury, finalists/winner) required for complete loop; exact phase split open |

Deferred opening refinement (4D.5): revised catalog, offshore reward labeling and prominent availability/claimed/expired announcement, physical reward removal, clear automatic steering instructions. Preserve 60-second collection, voluntary launches, existing collision/paddle/handoff. No redesign now. Future course proposals could be social crew decisions, not individual steering. Keep old catalog definitions and histories valid. Do not treat later roadmap items as implementation requirements for 5B.1.

Decision references: EQUIPMENT_SUPPLIES_REWARDS.md, SURVIVAL_ACTIVITIES.md, AQUATIC_ECOSYSTEM.md, ASSET_REGISTRY.md. These supersede conflicting earlier planning proposals, not historical save semantics. Exact future values are tuning proposals, not canon. Prefer focused PRs and finish gameplay loop before perfection. Start draft PR early and update committed checkpoint at coherent milestones; continue same branch after usage reset. No new paid services, public/private deployment or database permissions without owner authorization.

## Proposed future subdivisions (conversation, strategy and information)

**Proposed, not approved.** These break up the permanent requirements in the [design bible](GAME_DESIGN_BIBLE.md) so none is lost. Names, order, sizing and the exact split with 5G, 5H, 6 and 7 are open, and each needs its own specification and owner approval.

| Proposed subdivision | Scope (proposed) | Builds on |
| --- | --- | --- |
| Conversation refinement | More intents and opportunity producers from real events (arguments, challenge performance, camp disputes), richer follow-ups and topic memory, the reserved `walk` privacy mode and hypothetical game-talk rows, individual flavor data, group conversations, tuning from device playtests and a knowledge-review surface in the character interface redesign | 5E registry, receipts, opportunity records |
| Alliances | Alliance membership as personal knowledge; friendship, trust, loyalty, alignment and commitment kept distinct; ally-only options; final-two/three deals, blocs, secret, sub- and overlapping alliances; per-commitment loyalty | 5E extension points; owner-private records |
| Strategic planning | Persistent strategic entities (split vote as the model case), proposals with negotiation (conditions, counterproposals, assurance requests, withdrawal), delegation, contingencies, leaks and abandonment; independent NPC evaluation of every proposal | Exchange checkpoint, plan references |
| Autonomous NPC strategy | NPCs originate, revise and abandon plans without the human; recruit, withhold, warn, compete and betray from their own circumstances; vote-intent model separate from ballots; post-immunity scramble activity profile | Cadence profile, vote-intent model |
| Information propagation | Required features (owner decision OD2): overhearing, partial fragments, multi-hop rumours, information distortion, secrecy agreements and breaches, deliberate deception, provenance and credibility evaluation. Proposed staging: earshot and fragments, relay and distortion, secrecy breach, provenance and credibility, deception | One-hop told claims, `keep_between_us` record, `source_chain` |
| Tribal integration | Tribal questioning from owned claims and public events, the day-of-Tribal clock policy, reconsideration before ballots, ballots written only by Tribal | Phases 6 and 7; vote-intent model |

Dependencies: strategic planning, autonomous strategy and Tribal integration need a real post-immunity phase from challenges (6) and council (7); idol and advantage conversation rows wait on 5H. Pre-immunity talk stays hypothetical.

Planning references: [game design bible](GAME_DESIGN_BIBLE.md), [legacy migration](LEGACY_2025_MIGRATION.md), [UI/UX](UI_UX.md), [deferred challenge catalogue](CHALLENGES.md). Preserve existing 5C/5D authority; 5E context and initiative should not implement all legacy strategic actions before 5G or backing challenge/idol/council systems. UI and opening refinements remain separate scoped tasks. No future phase is approved simply by appearing here.
