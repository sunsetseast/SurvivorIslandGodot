# Phase 5E acceptance matrix and regression requirements: contextual conversations and social initiative

Companion to [SPEC.md](SPEC.md) (section references are §n there), [AUDIT.md](AUDIT.md) and [MILESTONES.md](MILESTONES.md). This follows the docs/phase5c and docs/phase5d ACCEPTANCE pattern. Evidence must come from **production paths**, not test-only reimplementations. v1–8 tests and behaviour are preserved, and every v9 difference is intentional and listed. Numbers are proposed tuning. Tests assert *mechanisms and invariants*, plus bounded distributions where stated, not exact old-tuning values.

**Status: approved acceptance set for Phase 5E (owner decisions OD1–OD14 applied). Implemented on `phase5e-spec`. Desktop/headless evidence is in root VALIDATION.md; the performance exceptions there are open, not waived. Owner iPhone acceptance (§ owner-device checklist) is OUTSTANDING, and no criterion here is relaxed.** Criteria cover the approved 5E slice (SPEC §14): reduced privacy-safe scope (sightings and one-hop told claims), the OD5 additions, OD6 cadence with no fixed daily approach cap, and the clock modes **Relaxed (provisional default) / Live / Held** (SPEC §11). Criteria for the required future overhearing/relay/deception extension are kept in Appendix B and are not required for 5E. Passing automated tests alone does not establish that the conversation experience is compelling or authentic (§1.1). **Owner iPhone acceptance for 5A, 5B.1, 5B.2, 5B.3, 5C, 5D and 5E is OUTSTANDING (§6).**

**Status labels (exactly five):** **implemented** (on `main` today), **approved** (required 5E deliverable, not yet built), **reserved extension** (shape or hook reserved, not built), **future required** (owner-required later feature), **unresolved** (open question). §1.2 assigns a label to every criterion ID; Appendix B is *future required*.

Baseline: SurvivorIslandGodot `main` 8568992c1d1d90ea0c67ddda02530bfac0bb38ef. Legacy: SurvivorIsland2025 @ cf894e578d77fce1e588d793dfc8d14f61ec7628.

## 0. Fixtures and determinism conventions

- **Seed matrix (as in 5D B1):** seeds 42 / 91 / 177 × 2 and 3 tribes, 9000 ticks each, v8 vs v9 paired.
- **Controlled fixtures** (scene-free, typed, built from the production `SeasonSimulation` API). Naming is by role, never by contestant name:
  - `FX-PAIR`: two same-tribe contestants A, B at the same anchor, 1.5 m apart, LOS clear, both awake and idle; neutral edges; first impressions = encounter.
  - `FX-TRIO`: FX-PAIR plus bystander C at a configurable distance d ∈ {1.0, 3.5, 5.0, 7.0, 8.0, 9.0} m and facing, with an optional occluder.
  - `FX-HELP`: B has a witnessed 5C water service to A (owned by A).
  - `FX-CHAIN`: A owns a firsthand `work_seen` memory of S. Listeners L1, L2 (independent tellers B and A, configurable trust) are used for one-hop and corroboration cases; the relay listeners L2→L3 exist only for the deferred extension (Appendix B).
  - `FX-HUMAN`: as FX-PAIR with A = human controller (scripted test input, no auto-answers).
  - `FX-NAMESWAP`: any fixture re-run with two contestants' catalog identity (id/name/portrait) swapped while attributes, style, position and evidence stay identical.
  - `FX-OFFSCREEN`: same as FX-PAIR/TRIO in an abstract camp using verified anchors.
- **Determinism:** same seed + same ordered commands/observations ⇒ byte-identical continuation JSON (as 5C/5D). Line variants use a stateless hash of (season seed, receipt id). **No season RNG consumption** by conversation or initiative unless the technical audit documents and tests otherwise.
- **Tick facts used:** 1 tick = 0.25 real s = 30 sim s; `REACH` = 2.65 m.

## 1. Acceptance criteria (numbered)

### Conversation model and catalog (CM)
| ID | Criterion | Evidence |
|---|---|---|
| CM1 | The intent registry validator fails on a missing resolver, a duplicate resolver, an unreachable live row, or a live row whose `requires` names a non-existent system; it passes on the shipped catalog. Rows marked *reserved extension* or *future required* are never offered and their resolver rejects with `unavailable`. | Pure test that mutates a copy of the catalog |
| CM2 | Each beat produces exactly one receipt. Re-submitting the same command ID, re-rendering, Back, closing/reopening, and save→load→resubmit return the stored result with **zero** additional state change (scores, memories, claims, counters byte-equal). | FX-PAIR, FX-HUMAN; JSON diff |
| CM3 | Presence is revalidated at **every** beat: moving B to REACH+0.1 m, behind an occluder, asleep or into water before the beat ⇒ the beat is rejected, the exchange becomes `left`, and nothing changes for either party. | FX-PAIR physical + offscreen |
| CM4 | An exchange has exactly 2 participants. A third command to join is rejected. Concurrent exchanges for one participant are impossible (existing lock). | FX-TRIO |
| CM5 | Beat caps: human exchange ≤ 6 player beats, then the NPC wraps up; NPC↔NPC exchanges 2–4 beats; no exchange persists across dawn. | FX-PAIR; seed matrix |
| CM6 | v1–8 seasons: existing `camp`/`water` topics, the name-keyed reply text, the 5C reply vector [5,0,0,12], the practical request, and the pause behaviour are byte-identical to `main`. | season_compatibility, social_* and tribal_* tests unchanged |
| CM7 | v9 lines contain no contestant-specific text keys. Every template renders with a projection-only context, and an automated scan of v9 template tables finds no roster IDs or names. | Template render test + static scan |
| CM8 | **No dead ends.** Every live row has at least one listener response, a defined consequence (possibly "none"), a follow-up or topic change, and an exit. An automated walk of the catalog (all rows × all bands × representative contexts) finds no state with zero valid actions, an unreachable state, an invalid transition, a missing resolver or a screen without End. Refusals, interruptions and NPC-ended conversations are deliberate and recorded as such. | Catalog walk + FX-PAIR |
| CM9 | **Opportunity relevance.** Options and openers offered to the human derive only from the human's projection and registered opportunities (§2.4 of the spec). Removing the owned evidence removes the contextual option; adding it adds the option. The registry accepts a new opportunity kind and a new row through data only. | Fixture mutation + registry test |
| CM10 | **Follow-ups and previous topics.** After an exchange on a topic, the same pair's next opener and options reference the earlier topic or an unresolved item, and a repeated identical intent is acknowledged rather than replayed. Over 20 repeat conversations across the seed matrix, no identical consecutive line pair appears for the same pair and context beyond a reported tolerance. | Scenario test + repetition report |
| MEM1 | **Significance-based retention.** After overflowing the memory ring and claim bounds with routine small talk, significant items (refusal, secrecy expectation, unresolved request, grounded help/work memory, strong negative incident) are still present and routine items are evicted first. Retention is identical across save/load and migration, and no history is fabricated. | Overflow fixture + JSON replay |

### Choices and consequences (CC)
| ID | Criterion | Evidence |
|---|---|---|
| CC1 | Each live intent applies its §3.1 vector once, through the existing 5C caps and sociability scaling. A second identical intent by the same pair on the same day records memory but gives a Δ of 0. Distinct Connect intents follow 100/50/25 %. | Per-intent table test |
| CC2 | Daily caps hold: 30 consecutive successful Connect beats in one day never exceed [25,15,45,40] positive units per owner/subject/day. Negative deltas never exceed the existing per-dimension daily negative budgets `[25,15,45,40]` of `SocialState.apply` (no new cap). | FX-PAIR stress |
| CC3 | `thank_for_help` and `compliment_work` are offered/valid **only** with the speaker's owned matching memory. Without FX-HELP they are absent from options and rejected by the resolver. | FX-PAIR vs FX-HELP |
| CC4 | Talking does not grant a role: 50 accepted Connect beats ⇒ no new organizer/provider/helper recognition. Only 5D practical acceptance plus witnessed fulfillment does. | FX-PAIR |
| CC5 | Trust from talk is bounded: across a full sim day of maximal Connect, the trust gain stays ≤ the 5C daily trust cap (15 units) and is strictly below a single witnessed-water-benefit trust award over two days. | FX-PAIR + FX-HELP |
| CC6 | Opportunity cost is real (under Relaxed, Live or Held; the cost follows the active policy): both participants' activity is interrupted, their condition advances per the existing rates while talking, and the beat count × time cost matches the chosen policy. | FX-PAIR, clock policy parameterised |
| CC7 | **Later** on an NPC approach, and a lapse, ⇒ Δ = 0 the first time per NPC per day, and `[−1,0,0,0]` only when that NPC's single retry is also put off; a lapse is never worse than Later. **Brush off** ⇒ exactly `[−8,−4,0,0]` (profile-scaled), once per NPC per day, and strictly more than Later. Walking away mid-NPC-request ⇒ `[−2,0,0,0]`, and the NPC need stays unresolved with no phantom refusal. All negatives stay inside the per-dimension negative daily caps. | FX-HUMAN |

| CC8 | The four OD5 intents behave per SPEC §2.4: `read_person:trust` answers only from the speaker's own evidence, coarse, and can be withheld; `ask_source` names the one-hop teller or is withheld, and pushing after a withhold counts as prying; `spend_time` keeps both participants present for a bounded span and creates no production credit; `keep_between_us` yields agree / hedge / decline. Each has responses, a consequence, a follow-up and an exit. | Per-intent fixtures |
| CC9 | Negative consequences are contextual and proportional: declining, leaving or withholding is never penalised beyond the listed bounded vectors, and repeating one intent for score gives no additional gain (NEG-12). | FX-HUMAN |

### NPC initiative (NI)
| ID | Criterion | Evidence |
|---|---|---|
| NI1 | Each motive in the slice is selected only from owned state (§5.1). Removing the triggering owned evidence (not the global fact) removes the motive. | Per-motive fixtures |
| NI2 | Lifecycle transitions are legal and persisted: identified → seeking → travel/wait → invitation → consent → conversation → resolved/deferred/declined/abandoned/expired. One active intention per NPC. Intention state survives save/load at every stage without reroll or duplicate invitation. | State-machine test + JSON replay |
| NI3 | No conversation starts before actual arrival. A destination ≠ presence. A moving target is not tracked through hidden coordinates. Search is ≤ 2 locations / 3 attempts, then abandon or wait for a sighting. | Physical + offscreen |
| NI4 | **No fixed daily approach cap (OD6).** Static and behavioural checks find no daily maximum on NPC→human or NPC↔NPC approaches and no global minimum spacing between invitations. Under stress (a 2-tribe seed-42 run with 9 high-`connections` NPCs) the human is never shown two pending invitations at once and none arrives while another exchange or busy action is active; any approach count above the 3–4 target arises only from distinct motives and is reported, not clipped. | Stress fixture + static scan |
| NI5 | Availability: no invitation to or by anyone who is carrying, mid-harvest, swimming, asleep/resting, in urgent need, in another exchange, or travelling to an unrelated commitment. The human is never hijacked mid-action. | Matrix test |
| NI6 | Candidate pool ≤ 6 with up to 2 nearby-unfamiliar slots. A nearby stranger can win over 6 remote familiar contestants. | Port of legacy FirstDayExperience case |
| NI7 | Human parity: across the seed matrix, the human's share of NPC approach *targets* is not systematically above an equivalent NPC slot. The human slot is compared with the NPC slot occupying the same roster position under FX-NAMESWAP-style swap. Report the distribution; there is no target value. | Seed matrix |
| NI8 | NPC↔NPC exchanges actually resolve beats through the same resolver and produce owned memories for both participants and legitimate bystanders only. | Seed matrix + FX-TRIO |
| NI9 | Natural distribution report for v9: exchanges per day (NPC↔NPC, NPC→human, human→NPC), by motive, by band; accepted/deferred/declined/lapsed; edges changed (all 306 and eligible same-tribe 144/90); claims created; v8 vs v9 objective delivery/needs impact. If sparse, document why; **no inflation to hit a number.** | B-series report in VALIDATION |
| NI10 | **Context-sensitive cooldowns.** Initiation spacing varies per NPC with social drive, motive, relationship and recency; a repeated same-pair same-motive approach without new evidence or unresolved item is suppressed, and the same NPC with fresh credible evidence or an urgent practical need may approach sooner. Two NPCs with different profiles in identical situations show different spacing. | FX-PAIR matrix + FX-NAMESWAP |
| NI11 | **Rejection dampens willingness.** Repeated Later, lapse or Brush off lowers that NPC's willingness to approach that person for that motive, and willingness recovers with elapsed days or new circumstances, faster for high-social-drive profiles. No extra score penalty beyond CC7 is applied for the dampening itself. | FX-HUMAN repeated rejection |
| NI12 | **Target band, not quota.** Across the seed matrix the report shows approaches per ordinary day against the configurable 3–4 target; legitimate low-activity days (shortage, night, everyone busy) are listed with causes. Nothing forces, schedules or fabricates an approach, and no inflation hits the number. | Multi-day distribution in VALIDATION |
| NI13 | **Independent NPC motivation.** With the human removed from the camp, NPC↔NPC exchanges still occur at comparable frequency with the same motives, and removing the human from a fixture changes no NPC's evaluation of NPC↔NPC candidates. | Seed matrix with and without human slot |
| NI14 | **Scramble headroom.** Cadence parameters read a phase-supplied activity profile; a test profile with a higher activity level raises approach frequency in the same fixture with no change to cadence code. | Parameterised profile test |

### Consent and presence (CP)
| ID | Criterion | Evidence |
|---|---|---|
| CP1 | The human is never auto-accepted, auto-answered or auto-committed. Every human response is an explicit command. An invitation left unanswered lapses (80 ticks ≈ 20 s co-present, or on leaving REACH+1 m) as Later with a visible "moved on" note. In Held mode a pending invitation holds the clock and has no lapse. | FX-HUMAN |
| CP2 | Incoming invitations never open a modal over, or close, an existing exchange, action, carry or swim. A second NPC waiting does not overwrite the first invitation. | FX-HUMAN + second NPC |
| CP2b | No NPC approaches a player who is carrying, harvesting or swimming. An approach card can appear only after the action ends. A waiting second NPC is never presented as a second active invitation. | FX-HUMAN busy matrix |
| CP3 | End is available at every state of an open exchange, including an unanswered NPC question. Ending never resolves the pending question. | UI-semantic test (UI section verifies the rendered side) |
| CP4 | Save/suspend during an open exchange ⇒ restore releases the lock and marks it `interrupted`. Resolved beats persist and are not re-resolved. Nobody is teleported. | JSON + scene rebind |

### Bystanders and sightings (BY)
Reduced privacy-safe scope (SPEC §6.3, OD2): bystanders get sightings only. No overheard or fragment content exists in 5E.
| ID | Criterion | Evidence |
|---|---|---|
| BY1 | Deterministic sighting rule for FX-TRIO at d = 1.0 / 3.5 / 5.0 / 7.0 / 8.0 m (LOS clear, in the facing cone or ≤ 1.5 m): a `seen_talking` sighting. At 9.0 m: nothing. Same result for `open` and `aside` (the mode is recorded). Identical across reruns; no RNG. | FX-TRIO |
| BY2 | Occluder, sleeping, submerged, or in another exchange ⇒ nothing, at any distance. Facing cone ±70° applies beyond 1.5 m. Camera yaw is irrelevant; only avatar heading matters. | Physical scene test |
| BY3 | A sighting carries participants, mode, tick and location only, never intent, subject, payload or response. No record anywhere contains beat content for a non-participant. | Record shape test |
| BY4 | Repeated sightings of the same pair on the same day coalesce (count++), and no sighting changes scores (except the optional +1 familiarity under caps if adopted). | FX-TRIO |
| BY5 | Participants receive no notice of who saw them. | Projection test |
| BY6 | The human as bystander gets exactly the same rule as an NPC at the same position, and the human projection contains nothing about the content at any distance. | FX-TRIO with C = human |
| BY7 | Offscreen parity: an abstract camp with verified anchors yields the same sighting classes under equivalent known presence, and a route or last-land position never grants a sighting. | FX-OFFSCREEN |

### Information privacy (IP)
| ID | Criterion | Evidence |
|---|---|---|
| IP1 | `share_observation` gives L1 a one-hop `told` claim with the source chain [A, origin firsthand], confidence = f(trust), and no change to L1's trust in S. | FX-CHAIN |
| IP2 | One hop only: a told claim cannot be re-shared (`share_observation` whose payload is a told claim is rejected), and no claim in any 5E state has hop > 1. | FX-CHAIN |
| IP3 | Corroboration: an independent second chain about the same origin raises confidence (≤ 900). The same chain repeated does not. | FX-CHAIN variant |
| IP4 | The hearsay effect on S is confined to perceived contribution, ≤ 30 % of firsthand and under the hearsay cap, and creates no first impression or familiarity with S. | FX-CHAIN |
| IP5 | `keep_between_us` is available: agree/hedge/decline responses; on agree/hedge an expectation record exists on the listener with no completeness guarantee, no commitment, alliance or loyalty record, and no change to hearsay or relay behaviour in 5E (NEG-9). The record carries the fields reserved for later breach tracking. | FX-CHAIN + secrecy |
| IP6 | Player projection (`include_knowledge=true`) shows own claims with attribution and no confidence numbers. `include_knowledge=false` shows none. No incoming scores, other owners' claims, motives, willingness or bands appear anywhere. Copy mutation is safe. | Projection test |
| IP7 | Option sets depend only on the human's projection. Mutating any *other* owner's state, including the NPC listener's hidden memories, leaves the human's offered options byte-identical. | Differential projection test |

### Relationship context (RC)
| ID | Criterion | Evidence |
|---|---|---|
| RC1 | The same intent from speakers in `stranger` vs `close` bands yields different template families, disclosure depth and response distribution, while semantic meaning and receipt shape stay equal. | Band matrix |
| RC2 | Effect magnitude follows the band (±25 %) while still respecting the caps. | Band matrix |
| RC3 | Every template slot is filled from the speaker's projection. A fuzz test renders all templates with randomly populated *other-owner* state and finds no leaked token. | Template fuzz |

### Phase gating (PG)
| ID | Criterion | Evidence |
|---|---|---|
| PG1 | The 5E phase provider returns only `day1_arrival` or `camp_life`. Every row requiring another phase or `system:*` is unavailable. | Pure test |
| PG2 | The game-talk rows `if_we_lose` and `play_style` are *reserved extensions* and are absent from every 5E option list. A test that force-enables them in a dev build must produce only `hypothetical_game` claims: no commitment record, no ballot, no vote-intent write, no target list, and no upgrade by a later phase change. | Reservation test |
| PG3 | No exchange-related countdown or pressure state exists in `camp_life`. | UI-semantic |

### Clock policy (TM). Mode names Relaxed / Live / Held (SPEC §11); parameterised by OD1.
| ID | Criterion | Evidence |
|---|---|---|
| TM1 | v1–8: the clock pauses exactly as today while the human has a partner (**implemented** behaviour, must stay unchanged). | Existing tests |
| TM2 | **Live** (`{k=1, charge=0}`): the dialogue no longer calls `set_paused` (no global gathering-route wipe). During a human exchange the sim advances, NPCs keep working/moving/approaching others, and bystander checks occur at every beat. | FX-TRIO + live NPCs |
| TM2b | **Relaxed** (provisional default in v9, `{k=¼, charge=0}`): 60 real seconds in an exchange advance exactly 240×k ticks (60 at k = ¼). The `MAX_STEPS` clamp still holds, and app suspension still fully pauses. A fresh v9 season starts in Relaxed. | `LocalGameSession` test |
| TM3 | **Held** (accessible mode, `{k=0, charge=20}`): the world is held between beats, each resolved beat advances exactly 20 ticks, bystander checks still run per beat, a pending invitation holds the clock with no lapse, and the option is unavailable in multiplayer. | Parameterised |
| TM4 | Determinism holds in every mode across save/load mid-exchange, and switching mode between exchanges persists and replays identically. | JSON replay |
| TM5 | Timing parameters (`k`, charge, lapse, per-beat caps) come from one centralised tuning resource, and changing one value changes behaviour without code edits. | Config test |

### Persistence, performance, regression (SP)
| ID | Criterion | Evidence |
|---|---|---|
| SP1 | v8→v9 migration runs once and preserves exact v8 state. It creates no fabricated claims, sightings, intentions or first impressions. Old versions reject v9 state. | Migration test |
| SP2 | Strict validation rejects malformed exchange/receipt/claim/intention/sighting records (owner, subject, hop > 3, confidence range, status transitions, cross-owner refs, self-edges). | Validator fuzz |
| SP3 | The bounded worst-case v9 extension is measured in GDScript at M1 (claims C = 24, H = 24, SG = 24, E = 8, R = 8) against the proposed `V9_MAX_BYTES` 3,250,000, replacing the AUDIT §5.3 estimate. A different cap needs a separate owner decision (OD3), and v1–v8 caps stay exact. | Max-shape storage test |
| SP4 | Paired v8/v9 tick cost. Bounded evaluations: initiative only at semantic boundaries, ≤ 6 candidates, bystander rays only per beat for same-camp actors. No per-frame all-pairs. | Benchmark |
| SP5 | Full existing regression suites and the three CI workflows at the exact head. No weakened assertions or private guards. | CI |
| SP6 | **Multi-generation storage resilience (OD3).** Save-write, rollback and recovery across at least three consecutive generations at maximum bounded shape: a failed or truncated newest generation recovers from the previous valid one, v9 never exceeds `V9_MAX_BYTES`, and the storage evidence names the platform it was measured on (desktop Chromium is not iPhone Safari). | Max-shape generation test |
| ACT1 | **Activation guard (OD4).** Normal local play stays on v8: a new season does not become v9 unless the dev flag or test entry point is used. Using that pathway produces a clearly marked v9 season; there is no silent default switch. | Launch-path test |
| EXT1 | **Extension readiness.** A design-compatibility review plus structural tests show that alliance-aware rows, persistent proposals, independent NPC evaluation and negotiation can be added through data rows and the reserved fields (`participants`, `checkpoint`, `claim_kind`, `truth_mode`, `source_chain` ≥ 3 hops, plan references) without changing the receipt, presence or registry contracts (SPEC §10.1). | Review + schema tests |

### 1.1 Required validation evidence (OD directive: acceptance and validation)

Each item needs reproducible evidence in `docs/phase5e/VALIDATION.md`. Evidence includes **scenario-based tests of conversation continuity and behavioural consistency**, not only isolated dialogue-action tests, and, where practical, repeated conversations across seeds, personalities, relationship states and recent events to detect excessive repetition and generic behaviour.

| # | Required evidence | Criteria |
|---|---|---|
| 1 | Contextually relevant conversation options | CM9, CC3, RC1, IP7 |
| 2 | Meaningful variation across personalities and circumstances | RC1, RC2, CM7, NI10, NEG-1 |
| 3 | Appropriate responses to previously discussed topics | CM10, AS-series continuity scenarios |
| 4 | Relevant memory and information retention | MEM1, IP1–IP3, SP6 |
| 5 | No unintended conversation dead ends | CM8, CP3 |
| 6 | Intentional refusals, interruptions and conversation endings | CM3, CP1, CP3, CP4, CC7, CC8 |
| 7 | Autonomous NPC-to-player approaches | NI1, NI2, NI5, NI9 |
| 8 | Autonomous NPC-to-NPC conversations | NI8, NI13 |
| 9 | NPC motivations independent of the human player | NI13, NI7, NEG-10 |
| 10 | Consent and rejection mechanics | CP1, CP2, CC7, NI11 |
| 11 | Context-sensitive initiative cooldowns | NI10, NI11 |
| 12 | No fixed maximum daily approach count | NI4, NI12 |
| 13 | Appropriate relationship consequences | CC1–CC9, RC2 |
| 14 | Information privacy and provenance | IP1–IP7, BY1–BY7, NEG-5, NEG-13 |
| 15 | Prevention of hidden-information leakage | IP6, IP7, RC3, NEG-4, NEG-5, NEG-6 |
| 16 | Conversation clock modes | TM1–TM5, CC6 |
| 17 | Save migration and recovery | SP1, SP2, CP4, TM4 |
| 18 | Multi-generation storage resilience | SP3, SP6 |
| 19 | Mobile UI functionality | UI_UX acceptance, §6 device checklist (OUTSTANDING) |
| 20 | Multi-day NPC initiative distributions | NI9, NI12 |
| 21 | Performance and regression protection | SP4, SP5, §7 |
| 22 | Architecture accommodates later alliance-aware options, strategic planning, persistent proposals, independent NPC evaluation and negotiation | EXT1 |
| 23 | Honest qualitative limitations | VALIDATION "Known limitations" section; the owner's judgment in §6 |

Passing automated tests does not prove the experience is compelling or authentic. Remaining qualitative limitations and authenticity concerns must be documented honestly in VALIDATION.md and reported with the milestone.

### 1.2 Status of every criterion

| Label | Criterion IDs |
|---|---|
| **implemented** | TM1 and the v1–8 clauses of CM6 (existing behaviour that must be preserved); SP5 regression baseline |
| **approved** | CM1–CM5, CM7–CM10, MEM1, CC1–CC9, NI1–NI14, CP1–CP4, BY1–BY7, IP1–IP7, RC1–RC3, PG1, PG3, TM2–TM5, SP1–SP6, ACT1, EXT1, AS1, AS3–AS10, AS12–AS15, NEG-1–NEG-13, the §6 device checklist (evidence OUTSTANDING) |
| **reserved extension** | PG2, AS2, AS11 (they test that reserved rows stay unreachable and, if force-enabled, stay hypothetical) |
| **future required** | Appendix B (X-*) criteria; relay and distortion behaviour of `keep_between_us` |
| **unresolved** | Final numeric tuning targets (NI9/NI12 distributions have no pass number), scramble/Tribal clock policy |

## 2. Authenticity scenarios (Given / When / Then)

**AS1: Chores as cover.** *Given* A and B are fetching water at the well with bystander C working 7 m away at the woodpile, *When* A pulls B `aside` and shares a firsthand observation about S, *Then* B gains a `told` claim, C gains only a `seen_talking(aside)` sighting, S learns nothing, and neither A nor B is told C saw them.

**AS2: Words are not ballots.** *Given* a dev build with the reserved `if_we_lose` row force-enabled, A asks B "if we lose, who'd be vulnerable?" and B names S, *When* any later system reads B's state, *Then* there is no ballot, commitment or vote-intent entry, only a `hypothetical_game` claim owned by A (said by B) and B's own participant memory.

**AS3: You can't thank what you didn't see.** *Given* B delivered wood to the communal pile while A was at the beach, *When* A talks to B, *Then* `thank_for_help`/`compliment_work` are not offered for that delivery. *Given* A later witnesses B's water service, *Then* thanking becomes available once for that memory.

**AS4: Getting to know the stranger nearby.** *Given* an NPC with 6 familiar tribemates elsewhere and 1 unfamiliar tribemate 3 m away, *When* it finishes an activity and evaluates initiative, *Then* the nearby stranger can be chosen via the nearby slot, and the resulting approach waits for actual arrival before any line is spoken.

**AS5: The player is not the sun.** *Given* the seed matrix, *When* initiative runs naturally, *Then* NPC↔NPC exchanges occur and are reported, the human is approached at a rate comparable to an equivalent NPC, and no fixed daily maximum or global spacing exists (NI4); any excess over the 3–4 target is reported with its motives.

**AS6: Turning someone down.** *Given* an NPC invites the human, *When* the human picks **Later**, *Then* the first time there is no score change and the NPC goes back to its work (one retry ≥ 120 ticks later, then it drops the motive for the day). *When* instead the human picks **Brush off**, *Then* a bounded affinity/trust loss applies once (more than any Later), and that NPC does not re-approach for that motive today.

**AS7: One hop, no gossip chain.** *Given* A saw S deliver three bundles of bamboo this morning, *When* A tells L1, *Then* L1 knows "A saw S bring bamboo this morning" as a one-hop told claim, L1 cannot pass it on as a told claim, and no hop added a fact. (Multi-hop degradation is Appendix B.)

**AS8: Trust the teller.** *Given* L trusts A at 800 and B at 300, *When* both independently tell L the same thing about S, *Then* A's version carries higher confidence, the corroborated claim ends higher than either alone (≤ 900), and L's *trust* in S is unchanged.

**AS9: Prying has a price.** *Given* the human asks B about three different tribemates in one exchange, *When* B answers the third, *Then* B's trust in the human drops by a bounded amount (larger if B's `paratend` is high), and B's answers become `brief`/`withhold`.

**AS10: Seen by the player.** *Given* two NPCs talk in the `open` and the human stands 3 m away facing them, *Then* the human sees the two talking and gains a sighting, but no content. *Behind the shelter wall* the human gets nothing.

**AS11: Day 1 restraint.** *Given* `day1_arrival` and a `stranger`/`acquainted` band, *When* the human opens with `play_style` (reserved extension, force-enabled in a dev build), *Then* the listener's trust may dip slightly and the reply is guarded, while Connect intents land normally.

**AS12: Walking away.** *Given* an NPC is mid-request ("Can you help bring water?") with no answer yet, *When* the human ends the exchange, *Then* the request is unresolved (no acceptance, no refusal recorded), a −2 affinity applies once, and the NPC may re-approach under the normal cadence.

**AS13: Close friends talk differently.** *Given* identical intent and context, *When* a `close`-band speaker and a `stranger` speaker each ask "How are you holding up?", *Then* the lines differ in warmth and disclosure, the close listener more often reciprocates with `share_personal`, and both receipts have the same semantic shape.

**AS14: Same person, different eyes.** *Given* owner X witnessed S's work and owner Y did not, *When* each is asked `read_person:helping` about S, *Then* X answers from evidence ("I've seen them hauling wood"), and Y answers with uncertainty ("Haven't really seen"), never "lazy".

**AS15: Continuity.** *Given* A and B talked yesterday and B's water request stayed unresolved, *When* A meets B again and later B approaches A on its own, *Then* the options and opener refer to the earlier topic, the earlier brush-off or refusal is still reflected in B's willingness, a significant memory outlived routine small talk, and nothing about B's behaviour is scripted by identity.

## 3. Legacy scenarios to port (semantics, not JS APIs; at cf894e578d77fce1e588d793dfc8d14f61ec7628)

Port the **scenario semantics** into typed Godot tests. Replace contestant-named fixtures (the legacy files use real cast names) with role-named fixtures, per principle 1.

| Legacy path @ cf894e57 | Test(s) | Port to | Reason |
|---|---|---|---|
| test/NpcInitiative.test.mjs | "ordinary pre-immunity connection emerges from relationship and lack of contact" | NI1 (`bond`/`get_acquainted`) | Core motive semantics |
| same | "remote live coordinates are not knowledge"; "owned recent sightings guide approach while stale sightings expire"; "moving target is not tracked through hidden coordinates" | NI3 | No omniscience in approach |
| same | "travel completes before invitation and destination presence is not arrival"; "search attempts are bounded and an unavailable target does not create ghost dialogue" | NI3 | Presence and bounded search |
| same | "busy player cannot be hijacked or invited while traveling"; "NPC listener cannot have parallel exclusive conversations" | NI5, CP2, CM4 | Consent/availability |
| same | "reasonable deferral preserves trust and meaningful intention"; "decline and deliberate rude dismissal have distinct social semantics" | CC7, AS6 | Consent consequences |
| same | "selected trivial motive cannot repeatedly bypass anti-spam bounds"; "urgent fresh evidence bypasses routine recency; repeated evidence remains suppressed" | NI4 | Cadence |
| same | "both NPC and human listeners participate in production candidate selection"; "NPC-to-NPC initiative actually resolves semantic dialogue and memory" | NI7, NI8 | Parity |
| same | "witnesses observe an approach but do not inherit a private proposal"; "refusing attention leaves NPC work unresolved and does not create an accepted assignment" | BY3, CC7 | Privacy |
| same | "production JSON save preserves … initiative without reroll or duplicate invitation"; "rendering and replaying a resolved answer cannot duplicate the NPC continuation"; "no legacy wall-time automatic invitation acceptance remains" | NI2, CM2, CP1 | Replay/consent |
| same | "two co-present NPCs seeking each other can reserve a real meeting instead of waiting forever"; "routine unknown-location check-in waits for a sighting rather than sending a blind expedition"; "production character profiles weight privacy, repair and persistence differently" | NI2, NI3, RC1 | Liveness and profile-driven behaviour |
| same | "player lean and refusal communicate uncertainty without manufacturing a promise"; "false agreement stays a spoken cover promise and never a human ballot" | NEG-2/NEG-3 (port now as negative invariants; full behaviour in 5G) | Principles |
| test/NpcInitiativeNaturalSimulation.test.mjs + qa/NpcInitiativeNaturalSimulation.mjs | "natural initiative …: actual exchanges, lawful movement and independent ballots"; "JSON replay preserves actual approach receipts…" | NI9, AS5, TM4 | Natural-run distribution and replay (ballot parts deferred) |
| test/FirstDayExperience.test.mjs | "a nearby unfamiliar NPC remains eligible beyond six remote familiar people" | NI6, AS4 | Candidate-pool fix |
| same | "hearing about a person does not count as having talked to that person" | IP4 | Hearsay ≠ contact |
| same | "historical verification cannot confirm a statement made to a different recipient"; "a truthful secondhand account verifies against the original recipient" | IP1 source chain (verification itself is 5G; keep the chain fields that make it possible) | Source chain correctness |
| same | "social openings have stable distinct voices without changing semantic meaning" | RC1, AS13 | Band/style templates |
| same | "direct warnings distinguish owned evidence from concern and do not reveal a source" | RC3, AS14 (assessment vs evidence phrasing) | Evidence-grounded speech |
| test/CampPhysicalPresence.test.mjs | "one semantic presence contract excludes missing, out, absent, travelers…"; "inbound traveler cannot witness destination conversation, work, departure or hear a claim"; "travelers have no group/Talk/Approach/Help until actually arriving"; "external NPC approach pays arrival before conversation…" | CM3, BY2, BY7, NI3 | Shared presence |
| test/LivingCampSocialIntelligence.test.mjs | "private content stays with participants while a visible meeting can travel as hearsay"; "gossip moves from an actual witness, and each link loses confidence"; "claims are owned, source trust matters, and hidden truth does not discredit a source"; "corroboration improves a known source while contradictory rumors alone do not expose a lie" | BY3, IP1, IP3, AS8 (relay and per-hop loss: Appendix B) | Information spread |
| same | "interrupting a reserved social block releases both people without creating content"; "personality and owned experience tilt choices without fixing a single outcome" | CP4, NEG-1 | Interruption; no scripting |
| test/ConversationSemantics.test.mjs | "catalog has resolver and navigable categories for every capability" | CM1 | Registry validator |
| same | "A bonding is bounded, remembered and offers meaningful continuation"; "B social reads use different owned evidence and never hidden threat" | CC1, AS14 | Connect/Read semantics |
| same | "D hearsay stays secondhand and does not become a direct personal promise"; "travel blocks listening at destination and no private information reaches an absent contestant"; "resolved action replay and production reload never duplicate effects or reroll" | IP1, BY7, CM2 | Core invariants |
| same | "apology is unavailable without an owned actual event" | CC3 (same rule for thank/compliment) | Grounded intents |
| test/ConversationIntegration.test.mjs | "leadership and closeness reads follow owned proposals and witnessed company"; "an NPC asking the player cannot choose or disclose the humans answer"; "a requested source protection prevents casual source disclosure" | IP7, CP1, IP5 | Reads from sightings; human agency; secrecy |
| test/NpcNegotiation.test.mjs | "hesitation is not agreement and no promise or player ballot is manufactured"; "unrelated promise never settles the NPC proposal"; "replayed player action and repeated rendering duplicate no offers, promises or trust"; "nearby work gives lawful conversation opportunity; protected activities do not"; "pre-immunity refusal stays hypothetical and a short camp clock does not imply Tribal pressure"; "spoken reply text states refusal, consideration and nondisclosure explicitly" | NEG-2, CM2, NI5, PG3, §4.2 responses | Invariants valid before 5G |
| test/ConversationRemovalParity.test.mjs | "every removed conversation method has a disposition…" | **Pattern only**: CM6 requires a documented disposition for each changed v1–8 talk path | Change-audit discipline |

**Skip in 5E (defer, with reason):**
| Legacy path | Reason |
|---|---|
| test/ConversationSemantics.test.mjs: C, E, F, J, K, L, M, N, O, "threats…", "idol truth…", "all six gameplay styles have distinct strategy profiles", "Tribal uses individual actual intentions…" | Commitments, bluffs, verification, decoys, leak tests, backups/splits, threats, idols, Tribal: 5G/5H/7 |
| test/ConversationIntegration.test.mjs: delegation, idol protection, backup activation, Tribal memories, challenge outcomes, blindside reactions, "every catalog capability resolves once…" (74-row form) | Needs 5G/5H/6/7 systems. CM1 covers the 5E registry instead. |
| test/ConversationParityCompatibility.test.mjs | JS #355 save-format parity; Godot promises no legacy save compatibility |
| test/NpcNegotiation.test.mjs: counteroffers, alternates, conditional prerequisites, private relocation rollback, protection deals, assignments | 5G (relocation rollback only if the reserved `walk` extension is later built, then port "failed private route preserves invitation…" and "failed private movement rolls back exactly…") |
| test/NpcInitiative.test.mjs: owned danger warnings, formal alliance opportunity, fulfilled-condition follow-up, conditional answers, NPC proposal continuation | 5G motives |
| test/PreImmunityCampContracts.test.mjs | Camp/fire/shelter economy (5F) and idol suspicion (5H), not conversation |
| qa/ConversationStrategyHarness.mjs | Strategy-heavy harness; mine for 5G. For 5E reuse only its fixture shapes for FX-CHAIN. |
| All Alliance*, Strategic*, Scramble*, Vote*, Convergence*, Tribal* tests | 5G–7 per migration brief |

## 4. Negative tests for the principles

| ID | Principle | Test |
|---|---|---|
| NEG-1 | No name-based scripting | FX-NAMESWAP across CM/CC/NI/RC fixtures and one full seed-42 run: swapping two contestants' identity (id/name/portrait) while keeping attributes, style, positions and evidence ⇒ outcomes identical up to the identity permutation (scores, receipts, motives, line template IDs). Plus a static scan: v9 conversation/initiative code and data contain no roster IDs or names. |
| NEG-2 | A proposal is not a ballot | After every 5E intent (including the force-enabled reserved hypotheticals), assert there is no vote/ballot/commitment/target structure anywhere in state, and the save JSON has no such keys. An NPC "asking" the human never writes a human answer. |
| NEG-3 | Pre-immunity talk is hypothetical | `if_we_lose` claims are typed `hypothetical_game`. Forcing a fake phase value into the provider in a test build is rejected by validation. No claim upgrades on a later phase change. |
| NEG-4 | No omniscience (planning) | Mutate global truth that no owner observed (for example, S delivers wood unseen). Initiative choices, options and lines for every owner are byte-identical to the unmutated run. |
| NEG-5 | No omniscience (projection) | Human projection contains no other-owner claims, scores, bands, motives, willingness, witness lists or intention IDs (key-and-value scan). |
| NEG-6 | No unseen credit | Thanks, compliments, reads and gossip about S can only originate from an owned firsthand memory. Synthetic attempts to `share_observation` a non-owned event are rejected. |
| NEG-7 | Absence ≠ evidence | `read_person:helping` with no owned evidence returns an uncertainty response, never a negative assessment, and applies no negative delta to S. |
| NEG-8 | Told claims never invent | No 5E claim has hop > 1. Each told claim's fields ⊆ the speaker's own owned memory (plus attribution). The multi-hop property test is Appendix B. |
| NEG-9 | Loyalty ≠ trust | No 5E state named or behaving as loyalty. Trust changes from talk stay within CC5 bounds. A `keep_between_us` agreement is not a commitment record. |
| NEG-10 | Player not privileged | The initiative scorer has no code branch on `controller == "human"` except the explicit-consent UI path (static check plus NI7 distribution). |
| NEG-11 | No hidden legacy scalars | 5E code never reads catalog `defaults.threat/suspicion/teamPlayer/roles` (static check). |
| NEG-12 | No click farming | Open/close ×100, repeated identical intent, and replayed receipts ⇒ zero additional score after the first legitimate award. |
| NEG-13 | No witness leak | No actor-facing result or projection identifies who saw them. |

## 5. Milestone evidence mapping

The authoritative mapping of acceptance IDs to M1/M2/M3 is in [MILESTONES.md](MILESTONES.md). New IDs added by the owner decisions (CM8–CM10, MEM1, CC8–CC9, NI10–NI14, SP6, ACT1, EXT1, TM5) need a milestone assignment there. Record commands, exact SHA, failures and limitations in `docs/phase5e/VALIDATION.md` (to be created by the implementing phase).

## 6. Owner acceptance: OUTSTANDING

**Owner acceptance on a physical iPhone (landscape Safari) is OUTSTANDING for 5E and must not be assumed or claimed.** Owner-device acceptance for **5A, 5B.1, 5B.2, 5B.3, 5C and 5D is also still OUTSTANDING.** Desktop screenshots, headless runs, Xvfb/Playwright captures and CI are not a substitute. Per OD14, device acceptance is not assumed or claimed anywhere in this package; every checklist item below stays OUTSTANDING until the owner records it on device.

The owner device checklist, to be run once 5E is implemented:
- [ ] OUTSTANDING: An NPC walks up with a visible opener; Talk now / Later / Brush off are reachable with 44-pt-equivalent targets in the safe area at 956×440, 844×390 and 812×375.
- [ ] OUTSTANDING: The conversation overlay doesn't block movement/orbit thumbs, End is always visible, the transcript scrolls without capturing the camera finger, and multitouch cancel works.
- [ ] OUTSTANDING: Clock behaviour matches the approved mode set (Relaxed default; Live; Held) and is legible. Pause/resume (app switch) during an exchange recovers cleanly.
- [ ] OUTSTANDING: NPC↔NPC conversations are visible and read naturally at close range, and no score popups, numbers, bands, content or hidden state are visible.
- [ ] OUTSTANDING: Save/reopen mid-exchange and mid-approach behaves per CP4/NI2.
- [ ] OUTSTANDING: The frame-rate target (60 FPS) holds with NPC↔NPC talk active in camp, and autosave hitch (`save_usec`) and Safari storage capacity are recorded.
- [ ] OUTSTANDING: The owner's subjective authenticity judgment ("feels like Survivor camp") is recorded in the owner's own words.

No owner approval or device acceptance is claimed anywhere in this package.

## 7. Regression requirements (must stay green, exact counts)

Counts below are the values the existing suites print on the baseline `main` 8568992 (tree-identical to head `d33c8c3` of the merged documentation PR). Evidence: GitHub Actions run 46706916956 "Godot Tonsai Camp" (conclusion success, created 2026-12-01 12:45 PM America/New_York) and an independent local run of `ci/test-simulation.sh` with the exact pinned command from DEVELOPMENT_WORKFLOW.md (exit 0, identical counts) on 2026-12-01. Every one of these is a **floor**: a milestone PR may only *add* checks, and any count change must be an intentional, documented addition, never a removal.

### 7.1 Simulation suite (`ci/test-simulation.sh`)

| Script | Required result |
| --- | --- |
| foundation_test.gd | "Foundation: 0 failures" (no check count printed) |
| season_compatibility_test.gd | "Season compatibility hotfix: 0 failures" |
| opening_test.gd | "Permanent opening: 0 failures" |
| living_camp_test.gd | **186 checks**, 0 failures |
| equipment_water_test.gd | **2351 checks**, 0 failures |
| gathering_test.gd | **13055 checks**, 0 failures (see stale-count note below) |
| harvesting_test.gd | **245 checks**, 0 failures |
| social_test.gd | **122 checks**, 0 failures |
| social_events_test.gd | **66 checks**, 0 failures |
| social_continuation_test.gd | **84 checks**, 0 failures |
| social_followup_test.gd | **18 checks**, 0 failures |
| tribal_dynamics_test.gd | **44 checks**, 0 failures |
| tribal_encounters_test.gd | **20 checks**, 0 failures |
| tribal_integration_test.gd | **78 checks**, 0 failures |
| tribal_cooperation_test.gd | **29 checks**, 0 failures |
| tribal_storage_test.gd | **12 checks**, 0 failures |
| Script tail | No `ERROR:` or `SCRIPT ERROR:` in any log |

**Stale counts in existing docs (noted follow-up, not fixed by this package):** `docs/phase5d/CHECKPOINT.md` and `SPEC.md` cite a conservative v8 extension bound of 207,550 characters while `tribal_storage_test.gd` prints **208,846** after the retained-provenance follow-up; the root `VALIDATION.md` 5D M3 entry cites gathering **13052** (recorded on pre-final M3 source) while the current head prints **13055**. 5E documents cite the measured values.

### 7.2 Tonsai workflow (`ci/build-tonsai.sh`, "Godot Tonsai Camp")

Source: run 46706916956, all "0 failures":
- scramble, deck layout, supply visual, deposit, deck traffic, stalled approach, vessel progress, shallow exit, marooning poses;
- navigation recovery, concurrent session, stroke impulses, moving boarding, ship access, race authority, race UI, balance, concurrent physical, marooning 2/3-tribe acceptance;
- **social physical 10 checks**, **tribal physical 15 checks**, tribal UI/visible cooperation;
- harvest terrain, clearance, physical landing, visible NPC;
- gathering physical/HUD, equipment/water HUD;
- Tonsai (668.98 m walked, 55 NPC arrivals), application lifecycle, 4B selection, title, credential mock, **benchmark 16 scenarios**;
- `review_web.py`, including `conversation_and_two_thumb_controls: passed` and `walk_wade_swim_dive_surface_and_shore_return: passed`.

### 7.3 Other workflows

"Godot Web Preview — Tonsai Beach" and "Godot Character Lab" must pass on the exact final head. On `8568992` the Web Preview run 46754991828 succeeded (created 4:59 PM America/New_York); the Character Lab run 46706916942 succeeded on tree-identical `d33c8c3` (12:45 PM America/New_York). A documentation-only PR such as the one carrying this package runs only the workflows whose path filters match.

### 7.4 Rules

- No weakened assertions, no changed historical caps (v1–v8 byte caps stay exact) and no changed private-staging guards (AGENTS.md, survivor-implement step 4).
- v1–v8 behaviour (including the clock pause, the 5D practical flow and the name-keyed replies) is byte-identical for v≤8 seasons; every v9 difference is an intentional, listed change (CM6, TM1).
- Record commands, exact SHA, failures and limitations in `docs/phase5e/VALIDATION.md` (to be created by the implementing phase).

## Appendix B. Criteria for the required future overhearing, relay, breach and deception extension (status: future required; SPEC Appendix A; not required for 5E)

Adopt these when the roadmap's information-propagation subdivision is built. Additional criteria for secrecy breach, deliberate deception and provenance/credibility are to be written when that subdivision is specified (OD2).

| ID | Criterion | Evidence |
|---|---|---|
| X-BY1 | Deterministic earshot tiers for FX-TRIO at d = 1.0/3.5/5.0/7.0/9.0 m (open): overheard / overheard / fragment / sighting / nothing. Aside: d ≤ 2 overheard, 3.5 fragment, 5.0 and 7.0 sighting, 9.0 nothing. No RNG. | FX-TRIO |
| X-BY3 | A fragment carries participants and the subject name only, never intent, payload or response. | Record shape test |
| X-BY6 | The human as bystander gets exactly the same tier as an NPC at the same position, through ordinary speech presentation, with no banner. | FX-TRIO with C = human |
| X-IP2 | Hop limit 3: L3 cannot share onward. At hop 2 the quantity is dropped; at hop 2+ the time is coarsened; at hop 3 the origin may collapse to "someone". No field ever gains information it lacked at the previous hop. | FX-CHAIN, field-by-field |
| X-IP5 | `keep_between_us` has a behavioural effect: willingness to share covered claims drops per profile, a later share is a private breach-of-expectation record on the leaker, and the speaker learns only through owned evidence (hearing the story back), as suspicion, never proof. | FX-CHAIN + secrecy |
| X-AS7 | *Given* A saw S deliver three bundles of bamboo this morning, *When* A tells L1, L1 tells L2 and L2 tells L3, *Then* L1 knows "A saw S bring bamboo this morning", L2 knows "L1 says S brought bamboo earlier", L3 knows "someone said S brought bamboo", L3 cannot pass it on, and no hop added a fact. | FX-CHAIN |
| X-AS10 | *Given* two NPCs talk in the `open` and the human stands 3 m away facing them, *Then* the human sees the full exchange as ordinary speech and gains `overheard` claims. At 5 m the human gets only "A and B were talking about S". Behind the shelter wall the human gets nothing. | FX-TRIO |
| X-NEG8 | Distortion never invents: property test over random chains, each hop's claim fields ⊆ the previous hop's information (except attribution of the new teller). | Property test |
