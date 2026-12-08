# Phase 5G architecture: strategic intelligence, alliances and gameplay styles

Status tags: verified, owner-approved, proposed, future dependency, experimental, open (see README.md). Inline labels `[E]` verified, `[P]` proposed, `[F]` future, `[O]` opinion, `[U]` unverified/limitation, `[open]` needs an owner decision.


Status: design proposal (deliverables 4, 6–11, 13–15, 17–20). No code. Baseline `phase5e1-m5` @ `d37febe`, as audited in AUDIT.md (cited as `A§n`). Other inputs: the authenticity spec (`S§x`, sections A–H), the player-experience spec (`PX§n`), and the decision register (`D-*`).
Owner decisions D-OWN1–D-OWN10 (Dec 8, 2026; DECISIONS.md) are incorporated: alliances from arrival, group conversations, a limited strategic time window, mistakes without quotas, a lightweight journal, "Make a Move", diagnostics instead of forced balance, and aggregate-only catalog calibration. All seven earlier open questions are answered (§20). The owner approved this architecture at commit `57a8729` and authorized only P0a, P0b and G1 (D-OWN11); six clarifications (D-OWN12–D-OWN17) are folded in below and listed in §22.
Labels: **[E]** a fact about current code, always with an AUDIT citation · **[P]** proposed here · **[F]** future phase · **[open]** owner decision.
Fixed inputs (D3): style names and assignments and the 27 attribute keys and ratings stay unchanged. Tuning tables (`STYLE_BIAS`, `OBJECTIVE_BIAS`) are implementation values and may change.

## 0. Directive coverage map

*Status: verified (map of directive sections).*
| Directive § | Where |
|---|---|
| 4 Gameplay Styles | §2.2, §2.3, §17 |
| 6 Personality and decision architecture | §2 |
| 7 Alliances | §4 |
| 8 Friendship, trust, loyalty | §4.4, §7.4 |
| 9 Independent strategic intelligence | §2, §9 |
| 10 Planning and vote negotiation | §5 |
| 11 Delegation | §6 |
| 13 Conversation integration | §10 |
| 14 Natural initiative | §8 |
| 15 Threat and reputation | §9 |
| 17 Future integration | §16 |
| 18–20 Lab, scenarios, validation | §12–§14 |
| Owner: group conversations (D-OWN2) | §10.6 |
| Owner approval clarifications C1–C6 (D-OWN12–D-OWN17) | §22 |
| Owner: strategic time window (D-OWN5) | §5.6 |
| Owner: journal (D-OWN1, D-OWN7) | §10.4 |
| Owner: controlled comparisons, diagnostics (D-OWN6, D-OWN9, D-OWN10) | §2.4, §13.3, §13.4, §13.5 |

## 1. Engineering principles [P]

*Status: proposed.*
E1 **Extend, don't duplicate.** Objectives remain the only strategic scheduler and feed the existing initiative (A§2.3: "not a second initiative engine"). Memory remains the only knowledge store (A§2.2). `SocialState` remains the only opinion store (A§2.1).
E2 **Owner-scoped inputs only.** Every decision function takes `(sim, owner)` and reads only that owner's edges, memory, beliefs, agreements and plans. This is the same pattern as `knowledge_view` and `ConversationObjectives.candidates` (A§2.3, A§2.5).
E3 **Deterministic.** There is no season RNG anywhere in 5G. Near-ties break only by keyed hash (`SocialExchange.roll`, A§2.4).
E4 **Bounded.** Candidate pools stay at ≤6 people, as `SocialInitiative.pool` does today (A§2.3), with ≤4 live plans per owner and ≤8 live agreements per owner.
E5 **Additive v10 state.** New 5G state is one new slice key, `strategy`, beside `objectives` (A§2.6). There are no new `SocialExchange` keys and no change to snapshot or ruleset 8/9.
E6 **Intentions, never ballots.** Votes come only from an external provider (§5.4).
E7 **Every decision carries a reason.** The saved row stores compact reason codes plus evidence ids. The full factor breakdown goes only to the Lab event stream.

## 2. Decision architecture (§6, §9)

*Status: proposed.*
### 2.1 Pipeline (per owner, at semantic boundaries)
`knowledge view → appraisal → candidate actions → utility → choice + reason → objective/intention`
1. **Knowledge view.** The owner's edges (`SocialState`), recall (`ConversationMemory.recall`), beliefs (T4), and own `strategy` rows (§3). Its fields are the provenance-checked input to every step (X3).
2. **Appraisal** (new `StrategyAppraisal`, derived, not saved). Holds the believed position (bloc membership as believed, number of believed supporters, "bottom" signals, S§B5), perceived threats per person (§9), believed vote leanings (only when a vote context exists, §5.4), and its own perceived threat level. It is cached per owner per day and invalidated by new memory rows about the owner, agreement changes, and vote-context changes.
3. **Candidates.** The existing objective types plus strategic types (§8.1), each with a recipient, evidence ids and a purpose.
4. **Utility.** `score = base(type) + Σ tendency·weight(type) + situational(appraisal, edges)`. Tendencies come from `StrategyProfile` (§2.2). Situational terms come from the appraisal and edges only.
5. **Choice.** The top N go into `ConversationObjectives.evaluate`, which keeps its current lifecycle and `MAX_OPEN` (A§2.3). Ties break by keyed hash.
6. **Reason.** `why: [code, evidence_id…]`, for example `["own_name_heard", 412]`, is stored on the objective, plan or agreement row.

Triggers. The existing boundaries stay: `_initiative_boundary`, after close, and dawn (A§2.3). New triggers:
- a vote context opens or changes;
- a told or firsthand row arrives about the owner being targeted;
- an agreement the owner holds changes status;
- a plan deadline approaches.
None of these triggers runs per frame.

### 2.2 StrategyProfile: one layer, neutral-centred [P] (answers S§G1, G5, G6; D-F1)
- **What it replaces.** `ConversationObjectives.profile`, `STYLE_BIAS` and `OBJECTIVE_BIAS`, which form a two-layer bias today (A§7.2 R4). `ConversationObjectives.profile` becomes a thin adapter so M4 callers keep working.
- **Tendencies.** Integers centred on the loaded roster's own median and spread (D-F37); with an all-5 roster **every tendency = 0** (the style-only control). Today `candor` = −4 at all 5s (A§2.4; `conversation_objectives.gd: profile`). Every other current tendency is already 0 at neutral.
- **Single style layer.** Style adds one declarative per-area vector, the S§A.1 rows mapped onto tendency weights. It is bounded: |style contribution| ≤ 40% of the **full possible range of that tendency** (an absolute fraction, not a fraction of the owner's own value, so style is still present at all-5; R3). An extreme attribute can outweigh style (a Power Player with low `risk` stays risk-averse), and two contestants with the same style and different attributes diverge (S§A.3). Test: at all-5, every style row yields its predicted direction.
- **No gates.** No style removes an option. Off-style actions stay reachable when the situational terms are large (S26, directive §4 examples).
- **Wildcard.** It considers more options: candidate cap 6 instead of 4 for strategic types, and a cross-group candidate is always considered. It also weights disruption upside (`risk`, `bigmove`). It uses no RNG, and the legacy "random 0–2" does not migrate (S§G6, agreed).

| Tendency (0 = neutral) | Primary attributes (see §17) | Used by |
|---|---|---|
| access / rapport (separate, D-F39) | connections / likeability | reach new contacts / form new bonds; never summed |
| inquiry | interrogation | gather/verify objectives, quality of extracted answers |
| accuracy | awareness (primary), memory (comparison horizon only) | misread and contradiction detection |
| suspicion | paratend (primary; also feeds the viability margin as the one named secondary use, capped) | weight on threat evidence (no new information) |
| guard (superseded in G1, D-F39/D-F43) | none: withholding follows the speaker's trust in the listener read through suspicion | withholding, source protection, information-circle size |
| honesty_cost | honesty | cost of lying or breaking a commitment |
| deceit_skill | deception | listener's difficulty in detecting a lie (speaker side only) |
| tolerance | risk | split votes, gambles, early moves (combined cap with payoff and confrontation, D-F39) |
| payoff appetite | bigmove | scales the value of a real opportunity only; never a trigger (D-F38) |
| coalition | alliances | formation and holding skill (never guarantees loyalty) |
| lead | leader | listener acceptance of the owner's proposals; visibility (threat input) |
| pressure | aggression | ultimatum and confrontation choice; listener resentment cost |
| resilience | fortitude | minority/betrayal response; damps emotional decisions |
| persistence | focus | threshold for switching plans late |

Style vectors (S§A.1, S§G5 retune, D-O8). Expressed as tendency nudges plus objective preferences:
*(C5, D-OWN16: every weight, threshold, cap and limit in this section and in §2.3 is a **starting hypothesis**, not a balance rule. Nothing restricts a behavior arbitrarily. Two checks are required in G1: a **double-counting audit** that no attribute and no correlated pair of attributes feeds more than one layer of the same decision at full weight (a table of attribute → layers, reviewed in the Lab), and an **attribute-dominance diagnostic** that no single attribute explains a disproportionate share of decision variance across layers. Natural-season coverage is evidence, not a target, and no statistical distinctness is forced.)*
- **PP:** lead, inquiry (direct), pitch/recruit objectives; **no risk nudge**.
- **SG:** sociability, repair, consensus; low pressure.
- **SS:** inquiry (indirect), guard, small circles; delegation used for cover.
- **CO:** contribution weight on threat and usefulness; **risk 0**.
- **WC:** risk, ambition, wider options.
- **LC:** sociability (targeted), elicitation (`learn_trust` up, `share_information` down to SG level), vague commitments; **no lying nudge** (§7.2).

### 2.3 Style influence over the 20 directive areas
Each S§A.1 row maps to one engine hook, so every area has a hook and a test (§13.3).
- **Objectives:** the §8.1 preferences.
- **Alliance formation, position and structure:** the §4.2 thresholds and the preferred kind and size (§4.1).
- **Leadership vs indirect:** lead × the delegation-for-cover preference.
- **Social investment:** sociability × bonding objectives.
- **Information gathering:** inquiry, direct or indirect.
- **Negotiation and persuasion:** pitch framing chooser (§5.3).
- **Secrecy:** guard × circle size (§5.5).
- **Risk:** risk in viability margins (§5.2).
- **Threat:** the per-style threat weights (§9.1).
- **Delegation:** the §6 self-vs-delegate weight.
- **Target selection:** §9.2.
- **Commitments:** the §4.3 accept threshold and how many are held.
- **Uncertainty, minority, losing influence, failure, long-term:** the per-style table in §9.3 (R5).

### 2.4 Mistakes (S§E) [P]
A mistake is a decision made on a belief or weight that is wrong. Its reason codes are stored: misread (single-source belief accepted below the accuracy threshold), overconfidence (weak commitments counted as support), paranoia (suspicion weight > accuracy), leaking (§5.5), over-playing, emotional decision (resilience low, recent betrayal row), under-playing. **No random flips and no quota (D-O6, D-OWN6).** Mistakes emerge only through the inputs of the normal decision pipeline (beliefs, weights, emotion, incomplete information); no code path may degrade, randomise or sabotage a decision to produce a mistake, a drama beat or a benefit to the player.
- **Classification (D-OWN6, D-F27).** Each stored mistake gets one class, assigned by Lab-side analysis of the reason log joined to Lab truth: `reasonable_incomplete_info` (best or near-best given the owner's own beliefs, wrong only through missing information), `calculated_risk` (the owner's own estimate was favourable, with explicit risk reason codes, and it failed), or `poor_decision` (contradicted the owner's own evidence, or a bias term dominated). Play stores only reason codes.
- **Measurement is diagnostic.** Frequency and severity are reported per style and attribute group. The authenticity review flags unrealistic patterns (an NPC that is mistake-free all season, mistake rates independent of attributes, mistakes clustered only on the player, strong strategists never erring, weak ones never succeeding). Flags prompt investigation of the inputs. They are never converted to targets or enforced rates. The S§E frequency guidance is reference observation only.
- **Coverage of the owner's examples.** Trusting the wrong person (talk-trust halo), overconfidence, misreading, underestimating an opponent (threat model, §9.1), overestimating loyalty, unnecessary risk, missing a blindside (`false_safe`), leaking to the wrong person (§5.5), loyal when betrayal would pay, over-playing early, paranoia damaging a legitimate alliance, and over-caution missing an opportunity (under-playing).
- **Added mechanisms (R11).** *Trusting the wrong person*: talk-sourced trust (capped, §7.4) with a charm halo from a speaker whose `deceit_skill` exceeds the owner's `accuracy`. *Loyal to a sinking ship*: commitment cost outweighs updated arithmetic when `honesty_cost` is high and `actual = core`.
- **False-safe derivation.** A `false_safe` belief forms when the owner has no own-name rows, is excluded from a plan's circle (no told/seen evidence of the plan) and holds a high-trust belief about the planner. Targets of S11/O5/O6 rest on it.
- **Lab predicate.** "Materially wrong belief" = an owner's belief about a vote-relevant fact (target, supporters, own safety) that disagrees with Lab truth (agreement `ref` join, intents). Mistake frequency and severity reports (diagnostic only, D-OWN6) are computed from it.

## 3. Data structures and ownership [P] (D-F2)

*Status: proposed.*
New v10 slice key `strategy` sits beside `objectives` (A§2.6, `ConversationSlice._init`). It is created by `ensure()` the way `ConversationObjectives.ensure` works, so older v10 saves load with it empty. All rows are append-only, and a status change appends a row with the same id, as objectives do today (A§2.3).

| Store | Row (key fields) | Owner | Who may read |
|---|---|---|---|
| `strategy.agreements[owner]` | `id, ref` (shared agreement token, opaque), `kind ∈ {pair, pact, vote_agreement, pledge, final_n}`, `members_believed[]`, `said` (memory id of the owner's spoken commitment), `accepted` (bool, heard yes), `actual ∈ {core, numbers, convenience, false}`, `perceived{member: label}`, `rank`, `condition`, `vote_ctx` (for vote_agreement), `status ∈ {proposed, open, kept, broken, moot, left, excluded, dissolved, repaired, superseded}`, `evidence[]` (what moved the status), `why`, `day, tick` | each **NPC** member separately | owner only; Lab |
| `strategy.player_agreements[player]` (R9) | player schema only: `id, kind, statement_id` (the player's own words), `heard_by[]`, `status_as_known`, `day` | the player | player; **no** `actual`, `perceived`, `why` or `ref` |
| `strategy.intents[owner]` (R1) | `id, vote_ctx, target, firmness ∈ {firm, leaning, open}, told[{to, target}], status ∈ {open, final, changed, moot}, why, tick` — append-only; a supporter's row is independent of the planner's `supporters` estimate | owner | owner only; Lab (this is the only thing a Lab tally copies and a Phase 7 Tribal reads) |
| `strategy.plans[owner]` | `id, purpose, target, backup, needed, supporters{id: {conf, source_id}}, condition, deadline, circle[], cover, status ∈ {hypothetical, live, executed, failed, abandoned, moot}, vote_ctx, why` | planner | owner only; Lab |
| `strategy.tasks[owner]` | `id, purpose (§6), requester, delegate, subject, evidence[], disclosed[]` (what the delegate was told)`, deadline, follow_up_tick, status ∈ {asked, accepted, refused, done, reported, verified, contradicted, expired}, report_id, why` | the requester and the delegate each hold their own row | owner only |
| `strategy.seq`, `strategy.seen_day` | counters, as in objectives | — | — |
| Coalition (inferred) | **not a row**: a T4 belief `pred: "coalition", args:[members…]` with support ids (D-F15) | believer | owner only |
| Journal | **not stored**: a derived projection of the player's own memory and agreement rows (§10.4) | player | player |
| Objective truth | Lab event stream only (`lab_events`, as `conversation_lab_simulation.gd: _resolve_beat` appends today, A§6/A§2.8) | Lab | Lab only |

- **`ref` containment (R9).** The `ref` token may appear only in `strategy.agreements`, and a lint fails if it appears in memory text, claims or any PlayView.
- **No global alliance object.** Agreement `ref` lets the Lab join the per-member rows. NPC code never joins across owners (P1, X3).
- **Spoken vs intended vs done** (S§P8) are three different records:
  - spoken: memory `own_statement`/`told` rows (A§2.2);
  - intended: `actual` and plans;
  - done: `objective_event` rows from the vote provider (§5.4).
- **Bounded retention.** At the `compact_day` boundary (A§2.2), superseded intermediate rows of closed agreements, plans and tasks older than 3 days collapse to their first and last rows. Memory keeps the significant facts in T3.

## 4. Alliances and commitments (§7, §8)

*Status: proposed.*
### 4.1 Kinds
Agreement kinds follow S§B1 (agreed, D-O3), with one engineering change: `coalition` is a belief, not an agreement row (D-F15), because nobody agreed to it. Sizes and overlap follow S§B3–B4. A pact larger than the needed majority + 2 gets an "unstable" appraisal flag that raises members' bottom checks.

### 4.2 Formation
Formation runs through objectives:
- **Objective.** The new objective `propose_agreement` (motive `bond`, agenda `propose_agreement`) becomes a candidate only if familiarity ≥ `ACQUAINTED_FAMILIARITY` and trust and affinity are above thresholds. A shared threat or shared outsider belief also qualifies it (S§B2).
- **Style.** Style shifts the timing (PP early, SS late) through the threshold weights only.
- **Consent.** It comes from the listener's own evaluation (§4.3). There is no consent by proximity.
- **From arrival (D-OWN4).** Contestants begin playing at camp arrival: pairs, bonds, threat reads, position-building and **hypothetical** vote talk ("if we lose, I'm thinking X") run in Play Mode from Day 1 with no vote context. Formation never waits for immunity. What waits for Phase 6/7: actual upcoming-vote commitments, binding eligibility and post-immunity deadlines (§5.4, §16). Delivery order is Lab first, then Play: the G2 behavior must pass its Lab acceptance before the Play flag is enabled (MILESTONES.md).

### 4.3 Accepting a commitment (the listener side, same function for NPC and player-target)
`accept_value = expected_position_gain + bond(affinity, trust) + coalition − honesty_cost×(conflict with stronger existing commitments) − risk_of_exposure`

Outcomes: agree, hedge, counter, delay, decline, or **false yes**.
- **False yes** stores `actual: false` and requires `honesty_cost` < incentive (§7.2).
- **Hedge** never stores `accepted: true` (S§P3).
- **Vague yes** (an LC/SG tendency) stores `accepted: false` and is heard as a weak commitment.

### 4.4 Loyalty, trust, defection
- **Loyalty attaches to the agreement**, through its `rank` and `actual`, not to the person (S§B10). Trust and affinity stay in `SocialState` (A§2.1).
- **Defection triggers.** The S§B7 a–g triggers are reason codes. Each one raises a re-evaluation, never an automatic flip.
- **Cost of breaking** = `honesty_cost` + witness count + age + (`core` ? high : low) + jury flag [F].
- **Breach consequences are knowledge-gated** (S§G8, agreed, D-F14). A `betrayal` memory row (class exists, A§2.2) and trust deltas apply only to owners who hold firsthand or told evidence of the breach.
- **Flips** need a destination plan (S§B8).
- **Instability is a reason, not an event (C2, D-OWN13, D-F31).** An unstable pact (§4.1), a lost number, a broken promise or a bottom belief raises **reasons to reconsider, negotiate, defect or split**; it never auto-dissolves an agreement and never auto-spawns new ones. Dissolving or fracturing is always an owner's own chosen action (leave, propose a split). A member may **leave with no alternative arranged** (independence, uncertainty or a temporary minority). New agreements need each member's individual consent (§4.3). No relationship is created because it would be convenient for the simulation.
- **Lifecycle (R10).** Beyond leave: `excluded` (others stop including the owner, as the owner perceives), `dissolved` (recorded by an owner when they conclude, from their own belief, that fewer than 2 members remain; never automatic), and a **split** that members themselves choose, where each new `pair` still needs both members' consent (C2; S§B3), and `repaired` (after a repair exchange clears the incident). Evidence rules for `pledge`/`pact` outside votes: kept = the promised protection or information observably happened (the owner's own rows); broken = the owner learns of an act contrary to it (firsthand or told). Each status row stores `evidence[]`.

### 4.5 Exclusion and bottom detection
Being left out is detected from one's own memory: no plan talk with members for 2+ days while sightings show members talking privately (sightings, A§2.1). It produces a `bottom` belief and a defection-risk reason code.

## 5. Plans and negotiation (§10)

*Status: proposed.*
### 5.1 Plan lifecycle
- **Before a vote context:** every plan is `hypothetical` (S§P4, D-O4 agreed). Hypothetical talk uses the existing disabled intent `if_we_lose` (A§2.3), enabled additively.
- **When a context opens (C4, D-OWN15):** hypothetical plans **never auto-become live commitments**. The contestant re-assesses the result, eligibility, relationships and information, and the plan may stay hypothetical, be revised, become irrelevant (`moot`) or be abandoned. A plan is `live` only when its owner re-evaluates and chooses it; a context opening is a prompt to re-evaluate, not a transition.
- **When a condition fails:** the plan is `moot`, never `broken`.
- **Content:** plans hold intentions only.

### 5.2 Viability
Viability uses S§C2 arithmetic over believed supporters' confidence (from the owner's own evidence: firsthand > told, P10).
- **Margin.** `margin = base + suspicion − risk + count(numbers/unknown supporters)`.
- **Splits.** S§C2 split rules apply, and splits are considered only when believed idol risk is above low. Before 5H that risk is a scenario flag.
- **Unviable plans** are declined or restructured, with an arithmetic reason code (S15).

### 5.3 Pitching and responses
A pitch is a move whose payload is a plan proposal. The listener evaluates it with §4.3 logic plus "does the target match my own threat model". The response set is S§C4 (all nine, including privately disagree and lie about agreement).
- **Persuasion (corrected, D-F39).** Never a single summed score. The listener weighs separate channels: the speaker's *access* (connections: whether the pitch reaches them at all), *rapport* (likeability: how warmly it lands), *commitment* (alliances: whether an existing tie backs it) and *initiative* (leader: who proposes), plus the listener's own trust in the speaker and threat-model match. Each decision term uses at most one of the four at full weight; a combination is a switch, not a sum. Confrontation (aggression) raises the short-term yes-rate for low-resilience listeners but adds a resentment memory row. This gives leadership and aggression their separate meanings (S§G4).
- **Counteroffers** must name an eligible, actually preferred target (S§C5).
- **Promises never decide the vote.** At decision time the NPC re-evaluates, and the promise adds breaking cost only (X7).

### 5.4 VoteContext provider [P] (answers S§G2 / D-O5: **agreed**; D-F3)
Interface: `VoteContextProvider.current(sim, tribe) -> Dictionary`, which returns `{}` or `{id, tribe, phase: pre_immunity|post_immunity, eligible_voters[], eligible_targets[], immunity[], deadline_tick}`.
- **Play Mode implementation:** always `{}`, because no challenge authority exists. `phase_context()` returns only `day1_arrival`/`camp_life` (A§2.7). In Play Mode every plan therefore stays hypothetical and no vote-dependent behavior ships.
- **Lab-only `LabVoteContext`:** set by scenario steps. It can also inject a **tally** `{voter: target}` for scenarios that need an outcome (S11–S17, S23, S30). The injected tally is delivered as `objective_event` memory rows only to owners present at the fixture "council" (provenance `objective_event`, A§2.2). That is where discovery and betrayal knowledge comes from. **It is not a ballot engine:** NPC "votes" in the Lab are their final intentions read by the scenario, and the tally is either injected or copied from those intentions by scenario code.
- **`SeasonDriver` (R2).** A Lab-only driver, import-linted out of Play and named as the **only** vote-resolution code in 5G. For the natural-season batch it runs seeded immunity, copies the tally from each owner's final `strategy.intents` row (R1), applies elimination and eligibility, sets merge and jury flags, and writes `objective_event` memory rows to attendees. Each §28 outcome has one machine-checkable predicate (e.g. O5: the planner counted ≥N `numbers`/unknown commitments as support and lost the vote). The batch also asserts upper bounds and diversity: no outcome in more than a stated share of seasons, and outcome sets differ across seeds (directive §28, never predictable).
- **Phase 6/7** replace the provider with real authority. 5G code does not change.
- **Count check:** I agree with "19 of 31". The S§F.1 rows marked 5G+VF are S3–S6, S8, S9, S11–S19, S23, S25, S26 and S30, which is 19.

### 5.5 Information circles and leaks (S§C7)
- **Circle size:** chosen by guard and style (SS 1–2, PP the bloc).
- **Leak decision:** each circle member decides to leak through the existing `share_information` objective path (A§2.3), with leak propensity from low guard, high affinity to the target, and low commitment.
- **What a leak carries:** a `told` claim with `chain` (A§2.3/A§2.2). Hops count as one source (X6).
- **Decoys** are plans with a `cover` target told to suspected leakers.
- **`protect_source` (R13)** is a circle rule, not a task: a told claim a contestant wants to pass on is relayed vague (source not named) unless the style is Wildcard/Power Player or the guard value is low (the existing M4 behavior, A§2.4); naming a source that asked for confidence damages that source's trust in the teller when they learn of it (X10).

### 5.6 Strategic time window (the scramble) [P, experimental] (D-OWN5, D-F26; replaces the D-O10 slot proposal)
*Status: experimental. Pacing is tested in the Lab before any permanent timing system is built; no timing behavior changes without owner approval.*
- **No counter.** There is no slot, quota or per-person limit on conversations. Nothing in code may cap how many conversations a contestant has in the window (a lint and a test check this). A legitimate opportunity to speak to someone is never refused by a counter.
- **Limits are emergent**, from the factors the owner named, using mechanisms that exist or are proposed elsewhere:

| Factor | Mechanism |
|---|---|
| Remaining time | `deadline_tick − now` of the vote context (Lab-only until Phase 6/7; no window exists in Play) |
| Travel | physical position and walking time in the camp (A§2.3 presence) |
| Conversation duration | beats advance time through the fixed per-beat charge (Held: 20 ticks per fresh accepted beat) or the clock rate (Relaxed ¼, Live) (A§2.6) |
| Availability | an NPC in another conversation, working, resting or away is not available (existing status and location) |
| Privacy | §7.1 physical privacy and the group rules of §10.6 |
| Competing objectives | initiative picks one objective at a time (§8) |
| Willingness | the listener's own evaluation (§4.3) and the speaker's objective score |
| Urgency | `urgency = g(remaining/total)`, a bounded additive term on strategic objective scores that falls on idle bonding and camp-work; it also shortens NPC small talk (fewer pleasantry beats). It never forbids an action |

- **Same rules for NPCs.** NPCs and the player use one cost function; no NPC-only teleport, free conversation or hidden extra time.
- **Fair time cost.** Meaningful actions (a pitch, a negotiation, a search, observing) consume semantic time; reading, scrolling, tapping Back and navigating the interface never cost the player time. The existing clock preferences (Relaxed default, Live, Held; Held never in shared worlds) are kept. Today Relaxed advances at ¼ rate while a conversation is open, so reading costs a little; the Lab compares two options and the owner decides from data: (A) the existing clocks only; (B) a semantic cost per accepted move (a small table by move kind), with the clock frozen while the player is reading. Both use the same function for NPCs.
- **Increasing urgency without frustration.** The window feels tighter as Tribal approaches through NPC behavior (shorter, more pointed talks, more approaches), the ambient time-of-day cue and objective pressure; never through a hard cutoff of the player's options and never with a visible number.
- **Lab pacing study.** Measured and reported, not enforced: the distribution of conversations per contestant per window; the share of intended contacts reached; idle time; the effect of urgency on conversation length; and a frustration proxy ("player could not do a plausible action for a reason that is not time, travel or availability" must be 0). No permanent timing change ships from 5G; the study outputs a recommendation.


## 6. Delegation (§11) [P]

*Status: proposed.*
- **Purposes.** A 5G subset of the legacy 15 (A§4): gather, verify_vote, verify_rumor, warn, reassure, recruit, bring, pass_info, check_loyalty, decoy. Backup, split and leak are plan actions, not tasks. `protect_source` is a circle rule (§5.5); `repair` stays an objective (§8.1). Task reports can be verified by the requester: `verified` when an own firsthand row confirms them, `contradicted` when one conflicts (legacy `verifyReport` semantics).
- **Need comes first** (legacy need-before-messenger). A strategic objective is generated first. Then **self vs delegate vs wait** is chosen by trust in the delegate, coalition, delegate reliability (own memory of past reports), secrecy risk, and style (PP and SS delegate; SG, CO and WC rarely; LC delegates warmth).
- **Execution is real.** The delegate gets a `task` row and an objective with the target as recipient, so it uses the existing initiative and physical presence (A§2.3). The task evaluation can be accept, refuse or mislead (X15).
- **Reports** are conversations producing `told` rows. They can be false, with no truth marker (S20).
- **Player as requester:** an "ask for a favor" move. **Player as delegate:** an NPC request card, reusing the practical-request path (`_answer_request`, A§2.7/§10.2) with strategic content.

## 7. Privacy and deception contracts (§12)

*Status: proposed.*
### 7.1 Visibility rules
- **Owner-only:** `actual`, plans, the appraisal and the reason log are never in any projection. `SocialExchange.projection` stays number-free (A§2.1).
- **Listener-visible:** spoken lines, plus memory rows created from what was heard or seen.
- **Physical privacy:** existing audience and privacy checks (`private_enough`, `_audience`; A§2.3) gate every strategic move. A plan pitch with an audience present downgrades to hypothetical or is refused.
- **Groups (D-F22–D-F24).** Participants of a group conversation hear everything said in it; people nearby who are not participants either only see it, or overhear when the existing hearing check passes. §10.6 defines who learns what.

### 7.2 Truth modes (answers S§G1 / D-O2; D-F5)
- **Catalog change:** `ConversationCatalog.TRUTH_MODES` gains `false`, `cover` and `vague` additively. The catalog reserves fabricated/bluff/cover for 5G (A§2.3).
- **Lie frequency:** `npc_stance` (A§2.4) is replaced by `StrategyProfile`-driven `stance(owner, topic, listener)`. The owner lies (`false`/`cover`) only when `incentive − honesty_cost > cover_cost`, where `cover_cost` rises early in the season and with the listener's accuracy. "Early" is a **day window** set by the season-phase hint (default: days 1–3), **not** the presence of a vote context (R7), so NPCs can lie and keep covers in Play Mode.
- **Deception** sets only how convincing the lie is (listener detection), never how often (S§A.4, agreed).
- **Neutral contestants are sincere** or `withheld` on sensitive topics (guard > 0).
- **Several listeners (D-F23).** A line has one truth mode for the whole audience. The honesty cost uses the most trusting addressed listener, and the cover cost uses the sharpest listener and the number of hearers who hold contradicting evidence. Details in §10.6.3.
- **LC** biases to `vague`/`withheld`, not `false`.

**Correction to S§G1 (disagreement on the stated effect, agreement on the fix).** The claim that an all-5 contestant "lies by default" is not what the code does. At all 5s, `candor` = −4, so `npc_stance` skips the sincere early return. The `false` branch then needs `deception ≥ 7`, and `guard` = 5+5−5−5 = 0 < 2, so the function returns **`sincere`** (`conversation_flow.gd: npc_stance`, A§2.4). The real defects are:
- (a) the miscentred `candor` subtracts 24 from every neutral `share_information` score (`candidates`, `p.candor*6`);
- (b) LC (candor −7, guard 2) and SS (guard 3) reach `withheld` through guard, not honesty;
- (c) lie frequency hangs off deception (the `deception ≥ 7` gate) rather than honesty.

Neutral-centring (§2.2) and the honesty-driven rule above fix all three. That is consistent with the M4 residual "false trust claims not rare enough".

### 7.3 Detection
- **Who checks and when (R6).** Detection needs the listener's **own contradicting evidence** (a memory row, sighting or told claim that conflicts with the statement). With none, there is no detection regardless of awareness. When evidence exists, the strength is graded: `strength = evidence_weight + (accuracy − deceit_skill)×k`, capped, so high deception never guarantees a successful lie (directive §6) and high awareness never guarantees detection.
- **Result:** a T4 suspicion belief `possible_lie` with a **confidence** (the graded strength) and support ids. There is never a truth marker (X11, S10). A keyed hash breaks near-ties only.
- **Later evidence:** a tally or a witness raises the belief to a `contradiction` and a `betrayal` row (knowledge-gated).
- **Several listeners (D-F23).** Each hearer runs this test independently on their own evidence; there is no shared detection result. A hearer may interject (public call-out) or keep a private suspicion; others who hear a call-out receive it as a claim, not a truth. See §10.6.3.

### 7.3a Owner-specific intelligence (C1, D-OWN12, D-F30) [P]
- **Speaker side.** Every lie, conceal and disclose decision (`stance`, circle choice, leak choice, cover choice, group truth mode) reads **only what the speaker knows, believes or suspects** about the listener. It never reads the listener's actual awareness, private evidence, hidden intentions or true loyalty. A speaker's estimate of a listener comes from the speaker's own memory rows and beliefs (`SocialState` edges, T4 beliefs, sightings).
- **Listener side.** Interpretation and detection use the **listener's own attributes and owned evidence** (§7.3). The speaker's `deceit_skill` affects only how convincing the line is to the listener.
- **Suspicion is not proof.** A `possible_lie` belief carries a graded confidence and is never a truth marker; no code path may promote it to "known false" without a contradicting evidence row the believer owns. No NPC "just knows" that a statement is false.
- **Whole pipeline.** The rule applies to appraisal, candidate generation, utility, choice, leak and circle decisions, and group conversations (§10.6.3). Enforcement: the knowledge view (§2.1) is the only input type the decision code accepts; a lint and a Lab test fail if decision code reads another owner's rows, listener `actual` or `perceived`, or Lab truth; paired tests change the listener's hidden state while holding the speaker's knowledge fixed and require the speaker's decision to be identical.


### 7.4 Friendship ≠ trust ≠ loyalty (§8)
- **Separate stores.** Affinity and trust are separate edge dimensions (A§2.1). Loyalty is per agreement (§4.4).
- **Trust from talk is capped.** Trust gained through talk alone is capped below trust from verified actions (X2). Talk-sourced trust deltas carry `prov: claim` and are capped per edge per agreement, and a discovered lie removes recent talk-sourced trust.

## 8. Initiative and objectives (§14)

*Status: proposed.*
### 8.1 New objective types (added to `ConversationObjectives.TYPES`, A§2.3)
| Type | Motive → opener | Agenda | Notes |
|---|---|---|---|
| propose_agreement | bond → check_in | propose_agreement | §4.2 |
| recruit | share_news → share_observation | pitch_plan | needs a live or hypothetical plan |
| pitch_target | share_news | pitch_plan | `if_we_lose` framing when hypothetical |
| verify_support | bond | check_vote | replaces the "check-in before vote" ritual (S§B6) |
| warn / reassure | share_news / bond | warn / reassure | evidence ids required |
| repair | bond | repair | after a conflict or betrayal row |
| delegate | bond | ask_favor | creates a task (§6) |
| report | share_news | report_task | delegate → requester |

- **Motives:** existing `ConversationTuning.MOTIVES` cover the openers (A§2.3). No new motive engine.
- **Open objectives:** `MAX_OPEN` rises from 3 to 4 only while a live vote context exists. This is bounded, because a live window needs more parallel aims.
- **Prerequisite fix P0** (S§G9, agreed): the Day-1/2 bonding priority (S§P12). Investigation candidates are suppressed until owned evidence exists, beyond today's −35 (`candidates`, A§2.3). This lands before any 5G type.
- **No objective may need player input to resolve** (X12). Every type can target NPCs.

### 8.2 NPC↔NPC strategy
`_npc_exchange` / `ConversationSlice.npc_exchange` already resolves objectives between NPCs (A§2.3, G11). 5G adds agenda resolvers for the new types, so agreements, pitches, leaks and reports happen without the player (S28, O12). The rate is bounded by existing intention stepping (`INTENTION_STEP_TICKS`) and daily budgets.

## 9. Threat, reputation, adaptation (§15, §16)

*Status: proposed.*
### 9.1 Perceived threat
Perceived threat per owner→subject is computed in the appraisal from owned evidence only:
- believed coalition size and centrality (beliefs and sightings);
- visible leadership (observed proposals, the subject's `lead` as observed behavior, not the rating);
- contribution and challenge usefulness (5D contribution dimension, A§2.1; challenges [F]);
- the subject's believed threat to the owner (own-name rows);
- deception exposure.
Style weights follow S§A.1 "threat assessment". Reputation is the aggregate of these per-owner beliefs. It is never global.

### 9.2 Target selection
`target = argmax(threat_to_me × eligibility × plan viability − loyalty/affinity protection + grudge×(1 − resilience damping))`, where `grudge` comes from recent betrayal or conflict rows (the emotional-decision mistake, §2.4). Style weights apply (SG: least connected; PP: rival for control; CO: weakest pre-merge → biggest competitor post-merge [F merge flag]).

### 9.3 Adaptation
- **Re-evaluated at dawn and on trigger events.** A failed plan, minority status (believed support < needed), or loss of a hidden partner raises a "strategy failing" state.
- **What changes:** situational terms change, never the style itself. Off-style actions then outrank style preferences (S26, O13).
- **Logging:** the state change is logged with reason codes.
- **Return to style:** tendencies resume when the triggers clear.
- **Per-style response when failing (R5):** PP escalates, then lies low; SG repairs relationships; SS goes invisible and seeks a new partner; CO leans on contribution and challenge value; WC changes side; LC intensifies one-to-one bonds. Merge/swap shifts (S§A.2) are [F] flags.
- **Persuasion framing (R5, S§A.1 persuasion row):** a pitch chooser picks a frame by style: numbers+pressure (PP), relationship value (SG), plant-an-idea via intermediary (SS), merit/tribe strength (CO), novelty (WC), warmth/reassurance (LC). The frame changes wording and which listener evaluation terms it appeals to, not the listener's decision.
- **Wildcard objectives (R5):** two additional objective types, `challenge_plan` (question an established plan) and `cross_group_proposal`, as WC-weighted candidates (the cap-of-6 widening alone does not suffice). They remain candidates, never forced outcomes (R14b).

## 10. Conversation integration and presentation (§13; answers PX§7 engineering questions)

*Status: proposed.*
### 10.1 Moves
- **Where moves go.** New player moves extend `ConversationMoves.ROWS` in the **existing** categories `move` ("Make a Move"), `read`, `relationships` and `person` (A§2.3). Example moves (which sit in `move` unless noted): propose, pitch target, float split, suggest backup, invite in, ask where they stand, ask for secrecy, reassure, warn, repair, ask a favor.
- **Menu terminology (D-OWN8, D-F10).** "Make a Move" (the existing `move` category) stays the primary strategic category. It covers proposing an alliance, recruiting, suggesting a target, negotiating, a backup plan, coordinating a split vote, spreading misinformation, asking for strategic help and influencing someone. "Plan" appears only as a **contextual subcategory** inside Make a Move (for example after a target or plan topic is open, with rows such as suggest a target, a backup, a split). It is a presentation grouping on the same rows (an additive `sub` field), never a new top-level chip.
- **Catalog rows.** v9 catalog rows `pitch`, `if_we_lose` and `play_style` flip `enabled_in` additively for the v10 path only. v9 rules are unchanged (A§2.6).
- **Deceptive twins** (false proposal, cover story) sit beside their honest twins in the same category, with no badge (agreeing with PX§1). They are generated from the same row with a `truth` field.
- **Selection.** The 5-layer `ConversationSelect` (A§2.3) stays the selector. Strategic rows enter at "appropriate" (P1–P9) only when the owner has the needed knowledge.

### 10.2 Play Mode presentation payload (D-F7)
`PlayView` is built by an allowlist serializer. Keys:
- `speaker{name, descriptor_band}`
- `participants[{id_token, name, descriptor_band}]` for group conversations (2–3 NPCs; absent in 1:1), and each beat carries its own `speaker` token (§10.6)
- `targets[{token, label}]` for the current menu: an "everyone" entry plus one entry per participant; the request carries `to` as one of these opaque tokens
- `beats[{text, tone}]`, where `tone` is a short italic tone note (accepted for now, D-OWN3) built from template text, as PX prefers
- `suggestions[{key, label}]`
- `chips[{id, label, nonempty, sub?}]`, where `sub` holds contextual subcategories such as Plan (D-OWN8) only when relevant
- `subjects[{id_token, label, tribe}]`, ordered by recency with no recency number
- `threads[{token, label}]`
- `pending{badge:bool}`
- `clock{mode, modes}`
- `closed{with, status, by}`
- `invitation{from, label}` where `label` is one generic text per motive family ("wants a word" for every strategic type; existing social labels unchanged; R8)
- `invitation_closed{from, status, by}`
- `request{need_label, outcome}`
- `exchange` (opaque string) and `step`

**No numeric fields except `step`.** A CI test also asserts that no strategic objective type name is derivable from any PlayView text (R8). A CI test walks the payload and fails on any int or float outside the allowlist (`step`) and on any key outside it. Ids are opaque strings. Style, attribute, intent and objective names are never present.

`LabView` is a separate builder. It is reachable only when the Lab gate is on (`?convlab=1` + build flag, A§2.8). It adds numbers, styles, objectives, plans, agreements with truth, reason codes and counterfactual hooks. Play code never imports it (CI lint).

### 10.3 5E leftovers [E → P]
| Item | Today [E] | Contract [P] |
|---|---|---|
| `clock_modes()` | exists: `LocalGameSession.clock_modes()` filters Held when `shared_world`; `ConversationTuning.CLOCK_ORDER` | expose as `PlayView.clock.modes` |
| Who closed | `_closed{with,status,by}` → `conversation_view.closed` (`season_simulation.gd: _close_exchange`, `conversation_view`); `by ∈ player/partner/unknown`; only `player` carries the walk-out cost | keep; reason codes limited to the existing social enums; no strategic reason code is exposed (R8) |
| Who closed an invitation | `_invite_closed{from,status,reason,by}` (`_answer_invitation`) | expose `invitation_closed` as is |
| Invitation test seam | `SeasonSimulation.offer_invitation_for_test` (test-only, used by `exchange_initiative_test`) | **stays test-only**. The Lab uses a scenario op (`offer_invitation`) through the same function behind the Lab gate. No public Play seam (disagreeing with "public seam" if that means Play-reachable). |
| Unable cue | `_answer_request` sets `outcome="unable"`; lines `practical_unable`, `_request_unable` | `request.outcome="unable"` plus the line. No icon; the wording carries it. |
| Exchange token | `event.exchange = _ref(...)` (`season_simulation.gd:293`); UI returns `exchange`+`step` (`tonsai/camp.gd`); stale requests rejected (`ConversationSlice.command`) | all strategic requests carry `exchange`+`step` and receipt ids (replay-safe, A§2.7) |

### 10.4 Journal ("What I Know") and commitment rows (D-OWN1, D-OWN7, D-F25)
*Status: owner-approved (lightweight, optional); design proposed.*
- **Commitments** live in `strategy.agreements[player]`/`player_agreements` (owner-scoped, §3).
- **No duplicate store.** The journal is a derived projection (D-F15): `Journal.project(slice, player, section, limit)` reads the player's own memory (`firsthand|told|own_statement|inferred`, plus `heard_as` from §10.6; A§2.2) through the indexed `recall`, and the player's own agreement and plan rows. Nothing is written back and nothing is saved.
- **Six sections** (filters over the one projection): *My alliances* (agreements the player is in, as the player knows them); *Agreements and commitments* (the player's own promises and what was promised to them); *Strategic plans* (plans the player proposed or was told of); *Information and rumors* (told, overheard and inferred claims, each with source chain); *Unresolved questions* (open threads, pending NPC questions, unanswered asks, unresolved contradictions); *Important conversations* (significant T2/T3 digests, with who was present).
- **Row shape:** `{statement, source_label, how_known: saw|told|overheard|think, when_label, context (place, who was present), contradictions[{statement_id, source_label}], status_as_known}`. A row records what a person *said*, never an alleged plan as fact: if someone tells the player that three contestants are targeting them, the row is "X told me …" with X as the source and `how_known: told`. A later conflicting claim is attached as a contradiction (the existing conflicting-claims logic, A§2.4); it never replaces the first.
- **Never revealed:** hidden NPC loyalty, secret alliances, undiscovered plans, other people's private conversations or actual intentions. This is structural (the projection reads only `owner == player` rows), and a Lab test diffs journal text against Lab truth and fails if any row is derivable from another owner's rows, `actual`, `perceived` or an intent.
- **Optional, compact, premium aesthetic.** One sheet, collapsed by default, sections as tabs, recency-ordered with a hard row cap per section. Presentation follows PX§3.1 and §4.
- **Never delays the core simulation.** Built on demand when the sheet opens, off the simulation step; the simulation never waits on it. Budget target ≤5 ms per open (desktop Chromium; a target to be measured). Over budget it returns the most recent rows rather than stalling. It is feature-flagged and the last slice of G2, so it can slip without blocking alliances or G3.
- **Milestone: G2 (step G2c).** The journal's distinctive rows (the player's promises, agreements, told plans, who heard what) only exist once the `strategy.player_agreements` store and the §10.6 `heard_as` field exist, and the owner wants a recall surface for alliances that now ship in Play Mode (D-OWN4). A G1 journal would show only existing M3 memory and be reworked; G5 would be too late for a Play-visible alliance system.
- **Cost.** Suggestions build from the same ≤6-person pool. Target ≤2 ms per refresh on desktop Chromium, verified in the perf pass.

### 10.5 Held during host ticking (PX§7 Q3)
- **Today [E].** `CLOCK_MODES.held.k = 0`. `LocalGameSession.step` multiplies elapsed by `k` while `in_conversation()` or `invitation_pending()`, so host ticks stop entirely. Time advances only through the fixed charge of 20 ticks per fresh accepted beat. Held is not offered in shared worlds (A§2.6/§10.3).
- **Consequence:** NPC↔NPC strategy progresses only during those charge ticks. That is fair: holding does not freeze NPCs relative to beats spent.
- **Scramble.** Superseded by D-OWN5: no slot window and no conversation counter (§5.6). Held keeps its present behavior (k=0, 20-tick charge per fresh beat), and Play Mode has no scramble until Phase 6.

### 10.6 Group conversations (D-OWN2; D-F22–D-F24) [P]
*Status: owner-approved requirement; design proposed. Extends the existing exchange; there is no second conversation system.*

**10.6.1 Model.**
- A group conversation is the **same live exchange** (`state.live`, same exchange id, step, receipts, clock and Held charge). `live.npc` stays as the **primary** addressee; an additive `live.others[]` lists 0–2 further NPCs, so 2–3 NPCs are present at most. Absent `others` means today's 1:1 path unchanged (the 1:1 fallback).
- **Joining and leaving.** Participants arrive by invitation either way: the player picks "bring someone in" (person category), or an NPC walks over and sends a join request, shown as the existing approach card (accept, later, brush off). A participant leaves by walking beyond conversation distance or by closing; if the primary leaves, the next participant becomes primary. Join and leave append events and a short narration beat.
- **Three tiers of presence**, using only existing observers (`dynamics_observer` modes `nearby` and `hearing`; A§2.3, `_bystanders`, `_audience`): *participant* (hears content, may speak); *sees* (today's M5 sighting, no content); *overhears* (a non-participant who passes the existing hearing check).
- **Existing privacy flag.** `private_enough()` today means no audience around the pair. For a group it counts only non-participants, so the 1:1 meaning is unchanged.
- **NPC-only groups (C3, D-OWN14, D-F32).** Autonomous NPC-only group conversations in the physical world are **required for final 5G acceptance**; the player-facing group milestone (G2a) may come first, but a 1:1 fallback is not a substitute. They use the same `participants` mechanism and the same observer/overhearer rules as player groups, run by initiative with no player involvement, and arrive as the NPC group step before final acceptance (MILESTONES.md).
- **Group size (explicit).** A group has **2–3 NPCs**. **The player counts separately**: with the player present, a group is the player plus 2–3 NPCs (up to 4 participants); without the player, an NPC-only group is 2–3 NPCs. A conversation of exactly 2 people remains the 1:1 path.
- **Player approaches a group in progress.** The NPCs decide, from their own knowledge and objectives (§7.3a): continue as they were, stop or change the subject, invite the player in, exclude the player, grow suspicious, conceal the topic, or move to a more private place. None of these is scripted, and all use existing approach, initiative and physical-privacy mechanics.
- **Observers and overhearers.** A non-participant who only *sees* a conversation learns **no contents** (a sighting only). An *overhearer* learns **only the statements actually heard** (those passing the hearing check, in whole lines), never earlier or later lines, intentions or the topic of what was not heard.

**10.6.2 Who learns what.**
- **Participants** each get a `told` memory row for every line they hear (addressed or not), with `witnesses` = all participants and a new additive field `heard_as ∈ {addressed, present, overheard}` (a missing value reads as `addressed`, so older saves load). They know who else heard.
- **Overhearers** get a row with `heard_as: overheard`, confidence capped like an inference, no trust credit to the speaker (the speaker does not know), and no obligation. Observers who only see get a sighting, as today.
- **The player** learns exactly what was said in their hearing, labelled by speaker; silence from a participant is shown as silence and is not read as agreement.
- **Confidentiality.** A request for confidence is made to everyone present. Each NPC decides independently (existing confidential agreed/declined lines); a refusal is heard by all.
- **Leaks and corroboration.** Any hearer can later relay it like any `told` claim. Hearers of the **same statement** (`statement_id`) are one source for a third party (extends X6); co-hearers cannot corroborate each other.

**10.6.3 Truth modes and detection with several listeners.**
- One line has **one truth mode** for the whole audience (it is one set of words). Different stories to different people arise across separate conversations (S33).
- `stance(owner, topic, audience[])`: `honesty_cost` uses the most trusting addressed listener (lying to a friend costs most); `cover_cost` uses the sharpest hearer's `accuracy` plus the number of hearers holding contradicting evidence; sensitive topics tilt to `withheld`/`vague` when any hearer is outside the intended circle (§5.5). A pitch with a non-circle person present downgrades to hypothetical, vague or refused (§7.1).
- **Detection is per hearer** (§7.3): each hearer checks the line against their own evidence, producing independent `possible_lie` beliefs with graded confidence. A hearer with evidence may **interject** (public call-out) or stay quiet and suspect, by style, guard and relationship. Others hearing a call-out receive it as a claim weighted by their trust in the caller, never as a truth. The player gets no marker (X11).

**10.6.4 Turn-taking and initiative.**
- The menu (PX§1.1) targets everyone (`to = all`) or one participant. Per player move: the addressed NPC (or the most relevant for "everyone") always replies; **at most one** other participant may interject (deterministic score: the topic is about them, they hold contradicting evidence, they have an open objective on it, relationship strength, and style pacing, with a keyed-hash tie-break); the addressee or target may then respond **once**. So at most three NPC beats per player move, never a loop between NPCs.
- **Time.** The beat group counts as one fresh beat for the Held charge, so a group is neither cheaper nor dearer per player move (§5.6).
- **Initiative.** NPCs with an objective toward someone in a group wait for privacy (`wait_privacy`, bounded retries) unless the agenda is group-safe. An NPC joins only through the join request above, never by teleporting into the conversation.

**10.6.5 Group pitches and forming alliances.**
- A pitch to the group is evaluated **by each listener separately** with §4.3, producing divergent outcomes (one agrees, one hedges, one stays silent).
- A later responder gets a **bounded peer-signal** from an earlier public yes or no (capped like talk-trust), never enough to override their own threat model.
- A public yes has a higher breaking cost for the speaker (witness count, §4.4), and only witnesses learn of a breach (knowledge-gated).
- **Agreements:** a `pact` is formed only from explicit yes answers; each member's `members_believed` contains those who said yes in the room. A silent or hedging participant is not a member (hesitation is not agreement). The player's row records `heard_by[]`.

**10.6.6 Effects.**
- **Objectives.** An objective is resolved when its agenda is spoken to its recipient while that recipient is a participant. At most one objective per recipient resolves per beat, so a group beat cannot clear many objectives at once. `MAX_OPEN` is unchanged.
- **Memory and save size.** Rows are written per participant, so a group exchange writes up to ~2× the rows of a 1:1 exchange (≤3 NPC hearers plus the player's own). Growth stays bounded by the existing T1 ring and T2/T3 compaction. The `strategy` store is unaffected. This is a design bound, to be measured in the performance pass against the 16 MiB cap.
- **Exploits (extends §13.2).** X17: group pitching to farm acceptances (each listener evaluates alone; one pitch is one statement). X18: privacy laundering (one refusal of confidence is public). X19: co-hearer corroboration (one source). X20: interjection loops or trust farming in one beat (≤3 NPC beats, per-edge talk-trust cap and a per-exchange cap, §7.4).

**10.6.7 Placement and fallback.** Milestone **G2**, step **G2a**, ahead of alliances, because group pitches and pacts depend on it and because `heard_as` is needed by the journal. **1:1 fallback:** if G2a is not ready, G2b ships with 1:1 pitches, groups remain today's see-only bystanders, and the owner is told the requirement is unmet. Group exchanges are never required for the core simulation to run.


## 11. Persistence and migration (v8, v9, v10 untouched) [P]

*Status: experimental (v10 pathway; v8/v9 unchanged).*
- **Unchanged:** `SeasonSimulation.snapshot/restore`, `NORMAL_PLAY_MAX_RULESET = 8`, `RULESET_VERSION = 9`, the server target 7, and v9 `SocialExchange` (A§2.6). `V9_MAX_BYTES` is not touched.
- **v10 slice and version fence (C6, D-OWN17, D-F33):** the slice gains the `strategy` key additively, but an additive key alone is **not** protection: today an older v10 build keeps an unknown key and then silently advances the season (A§2.6). Both loaders already reject any slice whose `format` is not 1 (`conversation_slice_save.gd`, `conversation_island_save.gd` `[E]`). Therefore: (1) a 5G build writes `format: 2` and a `strategy.format` only when strategic state exists, and keeps `format: 1` while `strategy` is empty, so earlier preview saves and untouched seasons stay loadable by older builds; (2) older builds then **refuse** a format-2 save with the existing `wrong_format`/schema reason and cannot advance it; (3) 5G builds load format 1 (migrating in memory to an empty `strategy`) and format 2, validate with `StrategyStore.validate` and refuse on failure with a reason; (4) a 5G build never writes format 1 over a save that holds strategic rows (no silent downgrade); an explicit export to format 1 is refused with a message while rows exist; (5) the migration, the fence and the refusal paths each have tests, including a mid-season save carried across an older build's refusal; (6) v8/v9 behavior, `NORMAL_PLAY_MAX_RULESET = 8`, `RULESET_VERSION = 9` and `V9_MAX_BYTES` are untouched and their suites stay green. `ConversationSlice.FORMAT` as a constant therefore becomes `FORMAT_V1`/`FORMAT_V2` in the implementation; the island and season-store envelopes keep `version: 1`.
- **Validation:** a `StrategyStore.validate(state, roster)` runs on load, the same as `ConversationMemory.validate`. On failure the load is rejected with a reason, and nothing is silently dropped.
- **Size:** at bounds, 18 owners × (8 agreements + 4 plans + 6 tasks) live rows ≈ 18 × ~8 KB ≈ 150 KB live. Compaction (§3) keeps growth linear in significant events. This is well under the 16 MiB cap (`ConversationSliceSave.MAX_BYTES`). The Lab measures it at Day 39 on a synthetic natural season.
- **Group conversations (§10.6)** add a `heard_as` field per memory row and `live.others[]`; both are additive and optional, so v8/v9 and older v10 saves are unaffected.
- **Migration:** none needed from v9, because v9 has no strategy data (`conversation_v9_migration.gd` unchanged). M4 objective rows keep their ids. New types append.

## 12. Laboratory proposal (§18–20) [P] (D-F11)

*Status: experimental.*
1. **Differentiated synthetic fixtures.** `ConversationLabFixture.varied(seed, profile_set)` generates 18 "Castaway NN" entries that pass `_valid_entry` (A§0): ratings 1–10, totals recomputed, one of the six style strings each (3 per style).
   - **Attributes:** drawn from per-style synthetic templates plus a seeded spread (explicitly synthetic, no contestant data).
   - **Paired-counterfactual mode:** clone a contestant and change exactly one attribute by ±3, or change only the style.
   - The uniform all-5 fixture stays for M1–M4 baselines (A§2.8).
2. **LabVoteContext** (§5.4). Scenario ops: `open_vote(tribe, eligible, immunity, deadline)`, `inject_tally`, `merge_flag`, `swap_flag` (hypothetical phase flags only).
3. **Scenarios.** S1–S50 become `ConversationLabScenarios` definitions (the existing format, L1–L16 retained). Each runs × 6 styles × {neutral, variant} × ≥3 seeds.
4. **Analysis mode additions:**
   - **Reason trace:** per decision, the factors with their values.
   - **Truth vs belief:** agreements joined by `ref` against each member's `perceived` and `members_believed`.
   - **Counterfactual button:** rerun from the same snapshot with one attribute or the style changed, then diff the decisions.
   - **Style action-mix chart.**
   - **Provenance audit (X3):** every decision input row must have a memory id or own-row id.
5. **Batch runner.** `tools/conversation_lab/` gets a headless natural-season batch (≥20 seeds) for the §28 outcomes (S§F.2) and the S§E frequency metrics.

## 13. Testing method [P]

*Status: proposed.*
### 13.1 Layers
1. **Unit:** each module (profile, appraisal, agreements, plans, tasks, stance, journal, PlayView serializer) in headless Godot through `ci/test-simulation.sh` (A§2.9).
2. **Contract tests:** owner-scoping (X3 provenance); no-number PlayView; Lab-gate import lint; X5 lint (no contestant id or name literals and no `SurvivorContestantCatalog.get_by_id` in `simulation/strategy_*`); determinism (same seed ⇒ byte-identical `strategy` and objectives); save/reload continuity mid-scramble (S31); v8/v9 regression (`season_compatibility_test`, `exchange_storage_test` untouched and passing).
3. **Scenario tests:** S1–S50 assert the *direction* the scenario catalog predicts, not exact numbers (§20 "identical outcomes allowed when rational").
4. **Counterfactual tests:** paired fixtures. Each §17 "required test" asserts that the changed attribute moves the named behavior in the stated direction across ≥3 seeds.
5. **Batch statistics (diagnostic, D-OWN9):** §28 outcomes occur in ≥1 of 20 seasons. Reason coverage is 100%. Style comparison metrics (longevity, threat, position, alliance count by style) are reported to investigate unintended systematic advantages; they are 5G behavior measurements and never win-rate analysis. Nothing is enforced, no equal outcomes are targeted and no ratings or style assignments change without owner approval.

### 13.2 Exploit placement (S§D, D-O9 agreed)
| Exploit | Countermeasure location |
|---|---|
| X1 approach spam | SocialState caps + a "clingy" memory pattern in appraisal |
| X2 trust farming | talk-trust cap and lie wipe (§7.4) |
| X3 omniscience leak | E2 + provenance audit test |
| X4 predictable votes | hidden plans, keyed tie-breaks, Lab predictability metric |
| X5 name scripting | lint |
| X6 laundering | `chain` root dedupe (§5.5) |
| X7 promise inflation | re-evaluation at decision time |
| X8 pre-immunity lock-in | hypothetical/moot (§5.1) |
| X9 dominant move | listener-side evaluation + a Lab diagnostic flag when one move succeeds above 60% for a given listener state (measured per state, not averaged; R14a). A flag triggers investigation, not an enforced cap |
| X10 source burning | knowledge-gated source damage |
| X11 bluff loops | detection beliefs (§7.3) |
| X12 passive player | §8.2 |
| X13 hiding in the middle | comparing-notes belief (S33) |
| X14 save-scumming | no intention surfaces in the PlayView |
| X15 remote control | §6 task evaluation |
| X16 looking weak | contribution evidence in the threat model (§9.1) |
| X17–X20 group exploits | §10.6.6 |

### 13.3 Style coverage test
For each of the 20 areas (§2.3), a scenario measures the hooked behavior per style. Pass requires: (a) the predicted direction for ≥4 of 6 styles on each area **and** pairwise distinctness, with each style the outlier on ≥3 areas, as a measurable difference, not forced separation in every scenario; (b) designated cases where styles must decide the same way; (c) no style gated out of any plausible action (each action observed for every style in ≥1 seed under forcing conditions); (d) **anti-stereotype checks (D-OWN9)**: for each of the owner's six "should not always" statements (Power Player not always seeking control; Shadow Strategist not always avoiding leadership; Social Genius not always putting relationships above self-interest; Competitive not relying only on challenges; Wildcard not irrational for show; Lethal Charmer not manipulating everyone), a paired-circumstance scenario shows the behavior is conditional on attributes, relationships and circumstances, not global. A blind classification of anonymised logs is **reported as a diagnostic**: high accuracy flags stereotype risk for review. The former ~85% ceiling is dropped as a pass/fail quota. §20 metrics added to §14: tribe compositions, passive vs active player, player-centric bias, repetition, inactivity and over-activity (R4).

### 13.4 Controlled comparisons (D-OWN9) [P]
Each is a paired or matrix Lab run on synthetic fixtures, over ≥3 deterministic seeds, reported as effect sizes with the reasons logged. None forces separation.
| # | Comparison | Held fixed | Varied | Reads |
|---|---|---|---|---|
| C1 | Identical attributes, different style | all 27 attributes, circumstances | style | style-driven differences (§13.3) |
| C2 | Identical style, different attributes | style, circumstances | attributes (one at a time, then in sets) | attribute-driven differences (§17, S27) |
| C3 | Identical contestant, different circumstances | contestant | tribe standing, alliance status, recent betrayal, window pressure | circumstance effects |
| C4 | Identical circumstances, different information | circumstances | what the contestant knows (told, saw, nothing) | information effects (S11, S25) |
| C5 | Different tribe compositions and seeds | rules | composition, seed | stability and diversity |
| C6 | Contestants adapting outside their preferred approach | contestant | forced circumstances (S26) | adaptation, not stereotype |
Style-advantage investigation: aggregate per-style behavior metrics from C1–C6 and the batch are reviewed for unintended systematic advantage; findings go to the owner as diagnostics. **Season win rates and placement distributions** are a later analysis once complete seasons exist (Phase 7); 5G reports must label every figure as a behavior measurement, not a winning-performance measurement.

### 13.5 Catalog calibration and final validation (D-OWN10) [P]
- **Now:** development and testing use representative **synthetic** profiles (differentiated fixtures, §12). **Real-cast calibration is outstanding** and is listed as such in every report.
- **Aggregate-only calibration** is authorized through the established private-asset workflow: counts per style, attribute distributions (min, max, mean, median), per-style aggregates that expose no identifiable record, correlations between attributes, and concentrations or overlaps of tendencies. Individual contestant data and private catalog files are never published or committed.
- **Final validation** exercises the actual approved 18-contestant catalog inside the authorized private environment. Aggregate statistics cannot show that each individual behaves appropriately, so per-contestant behavior review is part of that run. Lack of access blocks neither design nor initial development.


## 14. Acceptance criteria (for the implementation phase) [P]

*Status: proposed.*
1. All S§F.1 scenarios pass on the Lab (19 with LabVoteContext). S§F.3 passes, except S34 and S37 [F]; S32–S33 run without a vote fixture. S§F.4 (S38–S50: group conversations, alliances from arrival, journal, time window, mistake classification) passes.
2. The §13.3 style coverage passes for all 20 areas, and the S27 same-style divergence holds.
3. All 27 attributes have their §17 status, with counterfactual tests passing for every "yes" row. Unused-by-design rows are documented.
4. Determinism, save/reload (S31), owner-scoping and PlayView no-number tests are green, and v8/v9 suites are unchanged and green.
5. §28: each outcome O1–O13 appears in ≥1 of 20 batch seasons, with logged reasons and no scenario forcing. Style comparison and mistake reports (§13.4, §2.4) are produced as diagnostics; no rate, quota or equal-outcome target is a pass condition.
6. Performance (§15) is within budget on the Web export.
7. The authenticity review signs off on transcripts for S1, S3, S10, S11, S12, S20, S25 and S26 (qualitative).
8. Alliances, relationships, hypothetical vote talk, commitments (as agreements between contestants) and group conversations work in Play Mode from arrival (D-OWN4) behind a Play flag that is enabled only after their Lab acceptance. Nothing ships to Play Mode that depends on a vote context (the provider is empty), and the Play-only substitutes below work without one. No real vote commitment, voting eligibility or post-immunity deadline exists in Play.
9. Play/Lab matrix: each of S1–S50 is labelled meaningful-in-Play or Lab-only (R7). S32–S33 need no vote fixture, so they are not skipped (R14c). The §20 validation metrics are measured: tribe compositions, passive vs active player, player-centric bias, repetition, inactivity/over-activity (R4). Qualitative sign-off also covers S5, S8, S9, S19, S24 and two §28 narratives (R4).
10. **Group conversations (D-OWN2):** S38–S46 pass; 1:1 exchanges are byte-identical to the baseline when no `others` exist (existing conversation suites unchanged and green); labelled speakers and an everyone/one-person menu appear in the Play payload with no numeric field; per-move NPC beats ≤3; the 1:1 fallback is documented.
11. **Journal (D-OWN7):** six sections; every row has a source, context and contradictions; no row derivable from hidden state (Lab truth diff test); no new store (save size unchanged apart from §10.6); the journal never runs inside the simulation step, and the core simulation tests do not depend on it.
12. **Time window (D-OWN5):** no conversation counter exists (lint); NPCs and the player use the same cost function; reading, scrolling and navigating cost the player no time; the Lab pacing report is produced and the frustration proxy is 0; no permanent timing change ships without owner approval.
13. **Mistakes (D-OWN6):** every stored mistake carries a class; the Lab report shows frequency and severity by style and attribute group with authenticity-review flags; no code path degrades a decision to create a mistake (code review and a test that decisions are a pure function of the inputs).
14. **Balance (D-OWN9):** C1–C6 reports exist; anti-stereotype scenarios pass; blind classification is reported, not thresholded; behavior metrics are labelled separately from season win rates; no ratings or style assignments changed.
15. **Calibration (D-OWN10):** the report lists real-cast calibration as outstanding until aggregate figures are received through the established private-asset workflow; no individual contestant data or private file appears in the repository.
16. **Final 5G acceptance requires NPC-only group conversations (C3, D-OWN14):** autonomous NPC-only groups of 2–3 NPCs in the physical world; player-approach reactions (continue, change subject, invite, exclude, suspicion, conceal, move); observers learn no contents; overhearers learn only heard statements; group size stated as 2–3 NPCs with the player counted separately; the 1:1 fallback does not satisfy this item.
17. **Owner-specific intelligence (C1):** speaker decisions are identical when only the listener's hidden state changes; suspicion never becomes proof.
18. **Emergent alliances and plans (C2, C4):** no agreement auto-dissolves or auto-spawns; leaving with no alternative occurs in Lab runs; hypothetical plans never auto-activate.
19. **Style weights (C5):** the double-counting audit and attribute-dominance diagnostic are reported; no weight is treated as a balance rule.
20. **Save fence (C6):** older builds refuse format-2 saves; 5G builds validate on load; no silent downgrade; v8/v9 and earlier preview saves unchanged.

**Play-only substitutes without votes (R7).** Agreement staleness and expiry (no contact for N days downgrades `open` to a doubt reason), check-in decay of trust-maintenance, leak-driven discovery (a told row names the plan), exclusion detection (§4.5), pledge evidence by observable help (§4.4), and "before first Tribal" = a day window from the season-phase hint (§7.2). Defection triggers (a), (c), (d), (f) fire from these signals; vote-based ones wait for Phase 6/7.

## 15. Performance risk [P]

*Status: proposed.*
| Risk | Bound / mitigation |
|---|---|
| Per-boundary evaluation × 18 NPCs | pool ≤6, ≤4 plans; target ≤1 ms per NPC evaluation (desktop Chromium), staggered by existing intention stepping |
| Appraisal recompute | cached per owner per day; invalidated by events |
| Recall cost | indexed `recall` (A§2.2); strategic queries use `prop`/`subject` keys, never full scans |
| Save size and load time | §11 bounds; reindex timing measured in the perf pass |
| Suggestion building | ≤2 ms per refresh; reuse the selection pool |
| Lab batch | headless only; not in normal CI time budgets |

**Prerequisite:** the deferred M4 performance pass (A§7.1 residuals) must run first, to get a baseline per-tick cost on the Web export. Today's figures are headless and desktop, not iPhone (A§2.9).

## 16. Future integration contracts (§17) [F]

*Status: future dependency.*
- **5F survival:** contribution evidence already flows through `TribalDynamics` and `SocialState` (A§2.1). 5G reads it as threat and usefulness evidence only.
- **5H idols:** add claim kinds `idol_seen`/`idol_claimed` and beliefs `has_idol` (owner-scoped). `idolhunt`/`idolshare` are consumed there. The plan `idol_risk` becomes a real belief. The `idols` move category is enabled then.
- **Phase 6 challenges:** the `VoteContextProvider` real implementation (immunity, eligible targets). Challenge outcomes arrive as `objective_event` rows to witnesses. Physical attributes reach strategy only through those observed outcomes.
- **Phase 7 Tribal:** reads each NPC's final plan intention at the deadline. Ballots are cast by Tribal authority (5G never writes ballots). The tally produces `vote`/`outcome` memory rows (classes exist, A§2.2). Jury flag enables `jury_moment` weighting and reputation cost.
- **Swap/merge:** `on_tribe_change(sim)` invalidates appraisals, re-scopes `SocialInitiative.pool`, and keeps agreements (old-tribe loyalty bonus). Phase flags enable catalog `PHASES` (A§2.3).

## 17. Attribute Utilization (proposed 5G) [P]

*Status: proposed.*
These columns complete A§6 (current state). Directive §5: nothing is forced. "Test" = the counterfactual direction (+3 on the attribute, all else equal).

| Attribute | 5G application | Style interaction | Double-count guard | Future | Required test |
|---|---|---|---|---|---|
| strength, speed, endurance, dexterity, balance | none directly | CO weighs observed challenge value [F] | — | Phase 6 challenge outcomes → observed threat | none in 5G (assert unused by strategy modules) |
| puzzles | none directly | — | — | Phase 6 | same |
| memory | accuracy: contradiction-check horizon (days of own rows compared), recall of exact claims | SS, PP verify more | not storage capacity (T3 is never evicted; save size must not depend on ratings); disagree with S§A.4 "how much detail kept" | — | +memory ⇒ detects a contradiction from an older row (S§X11) |
| fortitude | resilience: damps emotional decisions, sustains minority outreach after betrayal | SG repair, CO pressure | not a trust modifier | Phase 6 endurance under hunger [F] | +fortitude ⇒ fewer emotional decisions after a betrayal row |
| awareness | accuracy (primary only): misread threshold, spotting competing plans and exclusion | SS core | not an inquiry input (R12) | — | +awareness ⇒ fewer wrong beliefs in S24 |
| focus | persistence: late plan-switch threshold | SS follow-through | — | Phase 6 | +focus ⇒ fewer late switches without a new trigger |
| connections | sociability (reach), familiarity speed, leak paths | SG, LC | drop it from style *labels*; keep `LivingCampRules.social` unchanged (5C approved) | — | +connections ⇒ larger believed network by Day 5 |
| likeability | listener affinity gain, forgiveness after breach | SG, LC, WC damage control | same as above | jury [F] | +likeability ⇒ smaller trust loss after a discovered breach |
| interrogation | inquiry: quality/completeness of answers extracted; elicitation | SS, LC | — | — | +interrogation ⇒ more verify_support answers with firm info |
| deception | deceit_skill (detection resistance) only | LC, PP (high-deception PP) | not lie frequency (§7.2) | — | +deception ⇒ lower listener detection of a fixed lie |
| alliances | coalition: formation threshold, holding (lower member defection risk perception) | PP, SG | not loyalty | — | +alliances ⇒ earlier pact formation in S1 |
| bigmove | ambition: blindside and flip appetite | PP, WC | separate from risk in viability | jury resume [F] | +bigmove ⇒ more off-default targets |
| idolhunt, idolshare | none | — | — | 5H | assert unused in 5G |
| honesty | honesty_cost: lie and break frequency | all; LC not shifted | sole driver of frequency | — | +honesty ⇒ fewer false yes, more S9 loyalty |
| risk | risk: viability margin, split willingness | WC; PP no nudge, CO 0 (D-O8) | ambition separate | — | +risk ⇒ accepts thinner margins |
| aggression | pressure: ultimatums and confrontation; listener resentment | PP, WC | separate from lead | — | +aggression ⇒ more confrontations, more resentment rows |
| paratend | suspicion weight (no info), margin up, guard | SS | accuracy separate (S§A.3) | — | +paratend ⇒ more suspicion beliefs incl. false positives in S24 |
| leader | lead: listener acceptance of the owner's pitches; visibility as observed threat | PP, CO (work) | not aggression | — | +leader ⇒ higher pitch acceptance at equal trust |
| fishing, campcraft, firemaking, laziness | indirect only: contribution evidence (implemented path, A§6) | CO weighs contribution | no direct strategy read | 5F | assert no direct read |

**Double-counting rule (R12).** Each attribute has one primary tendency; any secondary use is named and capped (paratend → suspicion primary, viability margin secondary; connections/likeability → sociability primary, label use dropped). Each counterfactual test above isolates one path. Optional rider (accepted): `memory` may also set the fidelity of recalled terms (exact wording vs gist) at read time, with no storage change.

**Resolution of S§G3 / D-O7: agreed, with one change.**
- `memory`, `fortitude` and `focus` become light strategic inputs.
- `memory` modulates *comparison*, not storage. The reason: a rating-dependent storage size would make saves and performance cast-dependent, and T3 retention is a fixed contract (A§2.2).
- `leader` (acceptance and visibility) and `aggression` (pressure) are separate (D-F9).

Counts after 5G: **15 strategic** (12 core: awareness, connections, likeability, interrogation, deception, alliances, bigmove, honesty, risk, aggression, paratend, leader; 3 light: memory, fortitude, focus) · **4 indirect** via the implemented contribution path (fishing, campcraft, firemaking, laziness) · **6 deferred to Phase 6** observed outcomes (strength, speed, endurance, dexterity, balance, puzzles) · **2 deferred to 5H** (idolhunt, idolshare) = 27. Today (A§6) it is 10 social-behavioral, 10 physical-only, 1 cosmetic, 6 unused.

## 18. Positions on input specs

*Status: proposed.*
**Authenticity spec, agreed:** S§0 principles; S§A (adopted as the style vectors); B (with coalition-as-belief); C; D (all placed, §13.2); E; F; G2; G4–G9; H Q2/Q3.

**Authenticity spec, disagreed:**
- **G1 effect:** a neutral contestant does not lie. It returns `sincere` (§7.2). The fix is still adopted.
- **A.4 `memory` as storage:** `memory` changes comparison, not storage (§17).
- **B1 `coalition`:** it is a belief, not an agreement row.
- **D X9 threshold:** I set it at ≤60% success.

**Player-experience spec, agreed:** principles; no numbers; journal derived; tone text from the view; Lab split; groups are required (owner decision D-OWN2, designed in §10.6).

**Player-experience spec, disagreed:**
- **New "Plan" chip:** resolved by the owner (D-OWN8): "Make a Move" stays primary and Plan is a contextual subcategory (§10.1, D-F10).
- **"Public" invitation seam:** it stays test- and Lab-only.
- **Recency on subject rows:** recency is an order, not a field.

## 19. Suggested implementation slicing (input to milestones; final order with the integrating lead)

*Status: proposed.*
| Step | Content |
|---|---|
| P0 | M4 residual fixes (G9, `conflicting_claims`, stance) and the M4 perf pass |
| G1 | StrategyProfile (neutral-centred, single layer), varied synthetic fixtures, appraisal, reason log with mistake reason codes, LabView, aggregate-calibration intake (when available) |
| G2a | Group conversation core (§10.6): participants, presence tiers, `heard_as`, per-listener truth and detection, turn-taking, labelled speakers and menu targets; 1:1 fallback |
| G2b | Agreements (formation from arrival, acceptance, loyalty, knowledge-gated breach), hypothetical vote talk, "Make a Move" rows with the Plan subcategory, truth modes, group pitches; Lab acceptance first, then the Play flag |
| G2c | Journal (feature-flagged, last, may slip without blocking) |
| G3 | Plans, pitches, LabVoteContext and SeasonDriver, viability, leaks and decoys; strategic time-window pacing study (§5.6) |
| G4 | Delegation tasks and reports; NPC↔NPC agendas (including trios) |
| G5 | Threat/adaptation; full scenario and batch validation; controlled comparisons and diagnostics; PlayView contract; final validation plan for the private environment |

## 20. Owner decisions (all answered; 0 open) [owner-approved]

*Status: owner-approved. The owner answered all seven questions in a written directive on Dec 8, 2026; the records are D-OWN1–D-OWN10 in DECISIONS.md. The next gate is owner approval of the finalized architecture and development plan.*
| # | Question | Answer | Where applied |
|---|---|---|---|
| 1 | Alliances in Play Mode before votes exist (R7) | Yes: from arrival; vote talk stays hypothetical; real vote commitments, eligibility and deadlines wait; Lab first, then Play (D-OWN4) | §4.2, §14.8, MILESTONES G2 |
| 2 | Scramble slot window (D-O10) | No slots or counter; a limited strategic time window with natural limits; pacing tested in the Lab first (D-OWN5) | §5.6, §10.5 |
| 3 | Mistake-frequency targets (D-O11) | No quota; mistakes emerge; classify and measure as diagnostics (D-OWN6) | §2.4 |
| 4 | Journal in 5G or deferred | Yes, lightweight, six sections, player knowledge only, on existing memory (D-OWN1, D-OWN7) | §10.4 |
| 5 | "Plan" label vs "Make a Move" | Keep "Make a Move"; Plan only as a contextual subcategory (D-OWN8) | §10.1 |
| 6 | Longevity band and anti-stereotype ceiling | No forced balance; six controlled comparisons; the ceiling becomes a diagnostic (D-OWN9) | §13.3, §13.4 |
| 7 | Real-catalog aggregate calibration access | Authorized, aggregate-only, via the established private-asset workflow; synthetic profiles meanwhile; real-cast calibration outstanding (D-OWN10) | §13.5 |

Also owner-approved on Dec 8, 2026: group conversations are required (D-OWN2) and italic tone notes are accepted for now (D-OWN3).

**Outstanding items (not open decisions):** real-cast calibration and the final validation on the actual 18 contestants in the private environment; the Lab pacing study that precedes any timing system; owner approval of this architecture and plan before any implementation.

## 21. Review resolutions (R1–R14), all accepted [P]

*Status: proposed.*
| R | Resolution | Where |
|---|---|---|
| R1 | `strategy.intents` per-owner vote-intention rows | §3, §5.4 |
| R2 | Lab-only `SeasonDriver`, outcome predicates, bounds and diversity | §5.4, §12 |
| R3 | Style cap = fraction of the full possible range; all-5 direction test | §2.2 |
| R4 | Pairwise distinctness, blind classification, same-decision cases, §20 metrics, wider sign-off | §13.3, §14 |
| R5 | Per-style failing table, persuasion frames, WC `challenge_plan`/`cross_group_proposal` | §9.3 |
| R6 | Detection needs own contradicting evidence; graded confidence | §7.3 |
| R7 | Play-only substitutes, day-window "early", Play/Lab scenario matrix; the owner question was answered "yes" (D-OWN4) | §7.2, §14, §20 |
| R8 | Generic invitation label; no strategic reason codes; derivability test | §10.2, §10.3 |
| R9 | Separate player agreement schema; `ref` containment lint | §3 |
| R10 | Added statuses and evidence rules for pledge/pact | §3, §4.4 |
| R11 | Added mistakes, false-safe derivation, Lab predicate, grudge term | §2.4, §9.2 |
| R12 | One primary tendency per attribute; named, capped secondaries | §2.2, §17 |
| R13 | Delegation fields, report verification, `protect_source` circle rule | §3, §5.5, §6 |
| R14 | Per-listener-state X9; WC stays a candidate; S32–S33 listed | §13.2, §9.3, §14 |

No review item was rejected as technically wrong.

## 22. Approval clarifications (C1–C6) [owner-approved]

*Status: owner-approved. The owner approved this architecture at commit `57a8729` with these clarifications and authorized only P0a, P0b and G1; G2 and later need separate approval (D-OWN11–D-OWN17).*
| C | Clarification | Decision | Where |
|---|---|---|---|
| C1 | Speaker decisions use only the speaker's knowledge, belief and suspicion; listener's own attributes and evidence drive interpretation; suspicion is not proof | D-OWN12, D-F30 | §7.3a |
| C2 | Alliance instability gives reasons, never auto-dissolve or auto-spawn; new agreements need consent; leaving needs no alternative | D-OWN13, D-F31 | §4.4 |
| C3 | Final acceptance requires NPC-only group conversations, approach behaviors, observer/overhearer rules and an explicit group size (2–3 NPCs, player counted separately); the 1:1 fallback is not a substitute | D-OWN14, D-F32 | §10.6, §14 items 10, 16 |
| C4 | Hypothetical plans never auto-activate | D-OWN15, D-F34 | §5.1 |
| C5 | Style weights are hypotheses; double-counting and attribute-dominance checks; no forced distinctness | D-OWN16, D-F35 | §2.2 |
| C6 | Save version fencing, migration validation and downgrade protection | D-OWN17, D-F33 | §11 |
