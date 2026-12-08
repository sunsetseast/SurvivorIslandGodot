# Phase 5G G1 gate evidence

*Status: implemented and verified on draft PR #37 (`phase5g-g1`, stacked on `phase5e1-m5` d37febe). G2 is not started (D-OWN11). Calibrated against owner-private aggregates, Dec 8 (principles only; no figure from them appears in code, tests, docs or this report).*

## 1. Summary, commit and PR
- **PR:** https://github.com/sunsetseast/SurvivorIslandGodot/pull/37 (draft, base `phase5e1-m5`). Commits: P0 `9574df1`, G1 code `7c7621f`, G1 docs on top (the final head is reported with the CI run IDs).
- **G1a (profile):** `simulation/strategy_profile.gd`. One channel per attribute (17 strategic channels; 10 task-specific attributes deliberately unused). Each channel is the deviation from the *loaded roster's* own median scaled by the roster's own spread, computed at runtime, plus a bounded absolute part only for honesty, deception and awareness (D-F37). One style layer: channel nudges (at most 40 points, 20% of range) and objective preferences (starting hypotheses).
- **G1b (decision core):** `strategy_appraisal.gd` (the owner's own edges, memory and beliefs only; threats with reasons; suspicion kept apart from proof; possible-stirrer handling; a hypothetical target that is never acted on) and `strategy_decision.gd` (one channel term per decision, situational terms, style preference, per-style response to pressure damped by resilience, mistake reason codes, speaker-side sharing motive, and the speaker-belief-only disclosure stance with willingness and ability kept separate). `ConversationObjectives` scoring and `ConversationFlow.npc_stance` now use them; candidate generation is unchanged. Evaluation stays per owner at the existing boundary (no 18-owner batch).
- **G1c (evidence):** `tests/strategy_g1_test.gd` (73 checks) in `ci/test-simulation.sh`; `tools/strategy/g1_evidence.gd` (readable traces), `tools/strategy/g1_savecompat.gd` (cross-build save probe), the P0b tool for performance. Reason traces are a bounded, unsaved in-memory log (D-F42); Lab view has numbers, Play view is plain words and tested number-free.
- **Decisions added:** D-F37 to D-F43 (`docs/phase5g/G1_DECISIONS.md`; also in DECISIONS.md on PR #36, where ARCHITECTURE §5.3's summed persuasion formula and the §2.2 tendency table are corrected).

## 2. Controlled comparisons (synthetic fixtures, seed 42)
Fixtures: (a) all attributes 5 across six styles; (b) one attribute at a time low/high; (c) conflicting tendencies; (d) a compressed synthetic band (every attribute 7 to 9 in a fixed pattern, chosen without reference to any population figure). Contexts run separately: relationship (Day 1, two acquaintances, others barely known), information (an owned sighting), game stage (Day 6, a trusted contact said someone distrusts the owner, an older remark, an ally).

| Comparison | Result |
|---|---|
| C1 identical situation, different styles | (a) and (d): 2, 3 and 3 distinct top choices in the three contexts; across the three contexts 4 of 6 styles follow distinct strategies. Competitive, Wildcard and Lethal Charmer pick the same top action in these contexts, for different reasons (pressure response, payoff appetite, style preference). |
| C2 same style, different attributes | Competitive, band roster, four attribute profiles: relationship context gives three different choices (bond, learn trust, meet someone new); information context gives the same choice (share) for all four. |
| C3 preferred approach not viable | A Shadow Strategist with no owned evidence does not investigate; the trace records `preferred_not_viable investigate` and the adapted choice. |
| C4 legitimate information only | Another contestant's private memory, edges and host truth leave the owner's scores unchanged; the same fact heard by the owner changes them. The stance ignores the listener's actual awareness and private evidence. |
| C5 autonomy without the player | Two-day run: 320 decisions, 314 NPC-to-NPC. NPC sharing on the P0a seeds stays at the P0a level (seed 42 day 4: 4 formed, 2 resolved). |
| C6 reasons | Every decision carries known reason codes; every evidence id is the owner's own memory row; every Play view is number-free and free of channel names. |
| C7 determinism | Same seed, identical reason-trace hash; no RNG in profile, appraisal, utility or stance. |

## 3. Style and attribute evidence
- **(a) style-only control:** with every attribute at 5, every attribute channel is 0 and each style's profile equals its nudges.
- **(b) one at a time (low 2 / high 8, all-5 roster):** likeability raises bonding, connections raises meeting someone new, interrogation raises learning trust, leader raises sharing with a trusted partner, awareness raises checking conflicting stories, alliances raises deepening a trusted tie. Memory extends the recall horizon (a four-day-old remark counts only with a long horizon). Paranoia raises the weight of the same told claim but leaves the evidence set and memory unchanged. Big move changes nothing without an opportunity and scales the value of one when a believed rival is in owned evidence.
- **(c) conflicting tendencies:** high deception with high honesty never lies; low honesty with high deception can protect an ally with a false cover; low honesty with low deception does not try. High risk with low aggression is tolerant but not confrontational; the risk group is capped.
- **Double-counting audit (test):** each of the 27 attributes feeds at most one channel; no decision sums two channels of a correlated group at full weight (bonding and sharing *switch* between two social channels); willingness to be honest only gates; idol channels feed nothing; campcraft and firemaking stay task-specific.
- **Attribute-dominance diagnostic** (share of decision movement, per mille, over four contexts, three disclosure set-ups and three owner styles; limit 300):

| Fixture | Top attribute | Attributes with an effect | Largest shares |
|---|---|---|---|
| (a) all-5 | interrogation 226 | 12 of 17 | interrogation 226, likeability 206, paratend 162, connections 131, honesty 126 |
| (d) compressed band | interrogation 247 | 11 of 17 | interrogation 247, paratend 240, likeability 227, connections 141 |

  **Passes under (d).** Zero-effect attributes: focus, idolhunt, idolshare (reserved for G2+ decisions), deception (matters only together with low willingness, shown in (c)), memory (no diagnostic context hinged on old evidence; its horizon effect is tested separately), and honesty under (d) (in a narrow band nobody crosses the low-willingness gate).

## 4. Representative traces
- **Power Player** (same situation): *has news to pass on, sees a chance to weaken a rival*  
  `day 6 Theo -> share_information Lena (score 586): channel rapport 0; discredit_rival Dana 80; style_pref Power Player 70`
- **Social Genius** (same situation): *wants to build a closer bond, feeling pressure*  
  `day 6 Theo -> form_relationship Sam (score 611): channel rapport 36; pressure_response 60; style_pref Social Genius 140`
- **Shadow Strategist** (same situation): *wants to look into something they noticed, worried about a threat*  
  `day 6 Theo -> investigate Sam (score 570): channel inquiry 40; threat_related 100; style_pref Shadow Strategist 90`
- **Competitive** (same situation): *has news to pass on, sees a chance to weaken a rival, feeling pressure*  
  `day 6 Theo -> share_information Lena (score 591): channel rapport 0; discredit_rival Dana 80; pressure_response 40; style_pref Competitive 35`
- **Wildcard** (same situation): *has news to pass on, sees a chance to weaken a rival*  
  `day 6 Theo -> share_information Lena (score 594): channel rapport 0; discredit_rival Dana 88; style_pref Wildcard 70`
- **Lethal Charmer** (same situation): *has news to pass on, sees a chance to weaken a rival*  
  `day 6 Theo -> share_information Lena (score 646): channel rapport 30; discredit_rival Dana 80; style_pref Lethal Charmer 100`

More traces, autonomous NPC decisions and the unchanged P0a transcripts are in the separate G1 review package prepared for the owner review.

## 5. Performance against the P0b baseline
Same tool, both trees run at the same time on the same desktop box (headless; not iPhone or Web):

| day | boundary mean ms (base / G1) | p95 ms | max ms | NPC exchange mean ms | slice save bytes | encode / decode ms |
|---|---|---|---|---|---|---|
| 4 | 0.37 / 0.51 | 1.02 / 1.27 | 2.03 / 3.74 | 0.11 / 0.11 | 1,565,154 / 1,590,270 | 119/137 vs 121/138 |
| 14 | 0.73 / 0.92 | 2.19 / 2.64 | 6.07 / 5.42 | 0.16 / 0.16 | 3,163,421 / 3,230,405 | 320/292 vs 311/278 |
| 39 | 1.79 / 2.13 | 6.07 / 6.93 | 20.00 / 54.83 | 0.32 / 0.34 | 6,468,397 / 6,929,959 | 1075/637 vs 993/750 |

- G1 adds about 0.14 to 0.34 ms to the mean boundary (19 to 37%) and 14 to 24% to the p95. The added cost is the per-owner appraisal (about 0.1 to 0.3 ms); the profile is cached by roster content (about 0.02 ms).
- Worst single boundary: a solo instrumented run to day 38 peaked at 17.5 ms (P0b baseline 15.7 ms); the concurrent run above shows larger maxima for both trees, so the maxima are noise-sensitive. Most of the worst-case cost is the existing objective-row scans in `evaluate`, which grow to about 1,000 rows per owner by day 38.
- Save size rises 1.6 to 7% because NPC behavior differs (more ledger rows), not because of a new field.

## 6. Save compatibility
- No saved field, key or format number is added (trace unsaved, D-F42). Top-level slice keys are the same in both builds.
- Cross-build probe (`g1_savecompat.gd`): a day-4 save from the baseline build loads in G1, plays a further day and round-trips; a G1 save loads in the baseline build the same way. Neither contains the trace.
- The v8/v9 pinned state, RNG and tick hashes (60 checkpoints) pass unchanged in `conversation_m4_test`; the full `ci/test-simulation.sh` run passes locally (exit 0).

## 7. Limitations
- Synthetic fixtures only; real-cast validation on the 18 contestants is still outstanding (owner requirement).
- G1 decisions are the existing objective types plus stance, sharing motive and threat appraisal. Agreements, plans, votes and the new objective types are G2+, so several channels (focus, idol channels, most of confrontation) have little or nothing to act on yet.
- Style differentiation is partial: Competitive, Wildcard and Lethal Charmer converge on the same top action in the three test contexts, and in the three-day autonomy run Power Player only learns trust and Competitive only bonds. All weights are starting hypotheses (D-OWN16).
- The legacy profile remains for confidentiality acceptance and Wildcard source naming (D-F43).
- The Lab trace is a text view (`StrategyDecision.lab_line`, the evidence tool); no in-app Lab panel yet.
- Timings are desktop headless, not iPhone or Web export.

## 8. Integration risks
- `ci/build-server.sh` (not touched here) stages an explicit list of simulation files; the three new `strategy_*.gd` files would need adding there before a server build that includes the conversation layer.
- `conversation_objectives.gd`, `conversation_flow.gd` and `conversation_slice.gd` are shared with M5 and PR #35; the edits are small and call-site only (documented in IMPL_BASELINE §6).
- NPC behavior differs from M4/M5 (scores, stance), so any future rebase must re-run the P0a evidence tool and the full suite; the player-facing P0a transcripts are currently identical.
- Boundary cost up to about a third higher on average; the existing `evaluate` row scans are the main worst-case risk on Web.

## 9. Recommended next step
Owner authenticity review of the G1 review package, then G2a approval. Before G2, two small engineering items: index objective rows by status to cut the `evaluate` worst case, and a Web-export timing run of the P0b tool.
