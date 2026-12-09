# Phase 5G gameplay style behavior, authenticity and scenarios

Part 1 is the authenticity specification (sections 0, A–H). Part 2 is the authenticity review of ARCHITECTURE.md (items R1–R14, all resolved in ARCHITECTURE.md §21). Deliverables 5 and 16; input to 7, 8, 9.

**Owner decisions applied (Dec 8, 2026; DECISIONS.md D-OWN1–D-OWN10).** These supersede the corresponding recommendations below: the scramble slot window (§H Q3) is replaced by a limited strategic time window with no conversation counter (D-OWN5); the §E frequency guidance is reference observation, not a target or quota (D-OWN6); no longevity band or anti-stereotype ceiling is a pass condition and style comparison is diagnostic (D-OWN9); aggregate-only catalog calibration is authorized, with synthetic profiles until then (D-OWN10); alliances form in Play Mode from arrival with hypothetical vote talk (D-OWN4); group conversations are required (D-OWN2, scenarios in §F.4); "Make a Move" stays the main category (D-OWN8).

Status tags: verified, owner-approved, proposed, future dependency, experimental, open (see README.md). Inline labels `[E]` verified, `[P]` proposed, `[F]` future, `[O]` opinion, `[U]` unverified/limitation, `[open]` needs an owner decision.



Inputs: AUDIT.md (engineering M0, baseline `phase5e1-m5` d37febe), OWNER_DIRECTIVE_5G §4–12, 15–16, 19–20, 25, 28, and the Phase 5E.1 M3 decision-info note.
Status labels: **implemented** (verified in d37febe per AUDIT) · **approved** (owner directive or prior owner decision) · **proposed** (this spec) · **future** (depends on a later phase) · **open** (needs an owner or integration decision).
Fixed inputs (approved, D3): the six style names, the per-contestant style assignments, and the 27 attribute keys and ratings. This spec renames nothing, reassigns nothing, and changes no rating. The tuning numbers in `STYLE_BIAS` and `OBJECTIVE_BIAS` are implementation values, not approved assignments, so §G proposes changes to them.

## 0. Authenticity principles (approved unless marked)

*Status: owner-approved (P1–P8, directive); P9–P12 proposed.*
P1 No omniscience. Every decision reads only the owner's memory, beliefs and observations (directive §12). · P2 No name-based scripting. Behavior comes from style, attributes, state and knowledge (§6). · P3 A proposal is not a promise, and a promise is not a vote (§10, NEG rules). · P4 Talk before immunity is hypothetical. A plan binds only once a real or fixture vote context names eligible targets (§10). · P5 Loyalty is specific to a commitment, not a synonym for trust (§8). · P6 Styles are tendencies, not gates. Any style can take any plausible action (§4). · P7 Every mistake has an internal reason that can be traced; no random flips (§9). · P8 What someone says, intends and does are three separate records (§10). · P9 (proposed) Withholding never voices agreement, and a silent hold is not a lie (M4 finding). · P10 (proposed) Secondhand information always weighs less than the owner's own firsthand observation of the same fact (M4). · P11 (proposed) A declared change of trust ("I trust X less now") is an honest update, not a contradiction (M4). · P12 (proposed) On Day 1–2 the dominant activity is bonding; investigation only matters once there is something to investigate (M2/M4).

## A. Gameplay Style behavioral spec (deliverable 5)

*Status: proposed.*
Status: style names and assignments are **approved**. Every behavior below is **proposed**. Today styles only bias objective ranking and disclosure (**implemented**, AUDIT §2.4).
Abbreviations: PP Power Player · SG Social Genius · SS Shadow Strategist · CO Competitive · WC Wildcard · LC Lethal Charmer.
Attribute keys are the catalog keys: `awareness connections likeability interrogation deception alliances bigmove honesty risk aggression paratend leader memory fortitude focus`, plus the physical and survival keys where noted.

### A.1 The 20 directive areas by style (the preferred tendency; attributes set how strongly)
| Area | PP | SG | SS | CO | WC | LC |
|---|---|---|---|---|---|---|
| Strategic objectives | control the numbers and the target | be the one nobody wants to target; be wanted by everyone | know more than anyone; steer quietly | be useful to the tribe, then get individual safety | find unstable situations that open new paths | turn personal bonds into votes |
| Alliance formation | starts early and is explicit ("we're working together") | relationships first; alliances follow from them | late and implicit, often a hidden pair | builds with the strong and dependable workers | unusual pairs; outsiders and fellow outcasts | one-to-one bonds, several at once |
| Position in alliance | leader or co-leader | hub and connector | the second chair or a hidden partner | a reliable shield or a valued number | a swing, independent of the core | everyone's closest person |
| Coalition structure | a clear majority bloc | an overlapping web | a core of 2 plus disposable numbers | a strong core of workers | loose and shifting | several private pairs that don't know of each other |
| Leadership vs indirect influence | visible | soft and consensual | indirect, through intermediaries | leads only on work and challenges | varies with the situation | indirect, through persuasion |
| Social investment | medium; aimed at what's useful | very high and broad | low-medium, deep with few | medium; aimed at teammates | lumpy and intense | high and targeted |
| Information gathering | asks directly; demands the plan | organic, through chat | watches and probes; checks with a second source | low, until under threat | confronts; tests reactions | draws confidences out |
| Negotiation | proposes terms and pushes for a quick yes | looks for consensus; mediates | gets others to make the offer | trades on usefulness ("you need me for challenges") | unexpected offers; crosses the lines between groups | private and personal ("do it for me") |
| Persuasion | logic of numbers, plus pressure | the value of the relationship | plants an idea and lets the other person own it | merit and tribe strength | novelty, and "they'll never see it coming" | warmth and reassurance |
| Secrecy and disclosure | shares plans with the core and gives orders | shares broadly, minus the strategy | discloses little; protects sources | open on work, closed on votes | discloses impulsively; may name sources | shows selectively; keeps ambition hidden |
| Risk assessment | accepts risk that serves control | avoids risk to relationships | avoids exposure; patient | low strategic risk, high in challenges | high tolerance; looks for upside | medium; avoids being caught |
| Threat assessment | rivals for control and other leaders | people who could isolate them | people who notice them | physical and challenge threats; competitive rivals | whoever is stable and dominant | people who see through charm |
| Strategic delegation | delegates often (recruit, verify) | rarely; does it in person | delegates for cover (use intermediaries) | rarely | rarely; acts directly | delegates warmth and reassurance |
| Target selection | the biggest threat to their control | the least connected, the consensus pick | someone else's threat, with credit kept quiet | the weakest link before the merge, the biggest competitor after | the dominant player, or a surprise | whoever threatens their bonds, or has seen through them |
| Commitment decisions | many; treats them as renegotiable | few, kept | few, specific, mostly kept | few and stable | fluid | many, vague, warm |
| Responses to uncertainty | forces clarity (asks for a verbal commitment) | asks around softly | waits and watches; sets up a backup | sticks with the tribe default | acts to create clarity (a disruption) | checks in personally with key bonds |
| Responses to the minority | recruits hard; counteroffers | uses relationships to pull out swing voters | quiet flip offers; plants decoys | competes for immunity; offers loyalty | wild pitches; cross-group deals | personal appeals to the most emotionally reachable |
| Losing influence | escalates, then lays low if that fails | repairs relationships | goes invisible; looks for a new partner | leans on challenge value | changes sides | intensifies one-on-ones |
| Preferred strategy fails | can switch to a quieter game (approved, §4) | can betray (approved) | can lead visibly (approved) | can blindside (approved) | can choose stability (approved) | can be genuinely loyal (approved) |
| Long-term path to winning | a resume of moves | jury relationships and a clean game | credit revealed at Final Tribal | challenge record and loyalty | memorable moves and a story | being liked by the jury and controlling the votes |

### A.2 Style narratives: priorities, betrayal, phase shifts, modulating attributes
**Power Player.** Priorities: build and keep a majority with themselves at the center, and set the target early. Info: direct asks ("who are you voting?"), checks of what people claim against what they do, and delegated recruitment. Risk: high for plays that keep control; leading the plan exposes them. Relationships: transactional but attentive to the core. Cooperation: organizes camp work and plans. Deception: lies when it keeps control, mostly about the target and the size of the alliance, not about personal matters. Voting: drives the vote and rarely splits from its own plan. Betrayal reaction: reads it as a power move, retaliates quickly, and tries to recruit the betrayer's allies. Phases: pre-merge, they lead the tribe majority. At a swap, they recount the numbers immediately. At the merge, they try to absorb the other side's swing votes, then run into threat perception. With a jury, they start wanting credit for moves. Failure mode: overexposure and overconfidence (§E). Attributes: `leader` (sets whether others follow the plan; never guarantees it), `aggression` (pressure and confrontation), `bigmove` (appetite for consequential moves), `risk`, `alliances` (skill at forming and holding a coalition), `deception` (how well cover lies work), `honesty` (how much it costs them to break a deal), `awareness` (spots competing plans).
**Social Genius.** Priorities: a broad network and to be nobody's first target, with relationships kept across group lines. Info: comes organically from conversation (people tell them things); low interrogation. Risk: avoids moves that damage relationships. Relationships: real and broad; mediates conflict. Deception: rarely lies outright; withholds, and stays vague when caught between two allies. Voting: goes with the consensus and steers it softly toward the least connected. Betrayal reaction: repairs first, then remembers, and only retaliates when it is strategically safe. Phases: pre-merge, the hub. At the merge, their cross-group ties become leverage, and the risk of being seen as a social threat rises. With a jury, they guard their jury relationships and avoid visible blindsides of friends. Failure mode: conflicting loyalties and stalling at decision time. Attributes: `connections` (reach), `likeability` (how others take them), `alliances`, `honesty`, `awareness`, `fortitude` (proposed: emotional resilience under conflict).
**Shadow Strategist.** Priorities: information advantage and a hidden core of two, with others visibly leading the plans. Info: watches, probes from the side (`probe_pair`, **implemented**), checks with a second source, and tracks sightings closely. Risk: low exposure, high patience; strikes when the move can't be traced back. Relationships: a few deep bonds, sometimes hidden from everyone else. Deception: hides intentions and protects sources almost always; plants information through intermediaries. Voting: frequently the hidden swing vote; joins the majority while seeding the next target. Betrayal reaction: never confronts; quietly adds the betrayer to the target queue and times it. Phases: pre-merge, they observe. At the merge, they steer from second chair. With a jury, they have to reveal their credit at the end (a difficulty the directive names). Failure mode: under-playing, and being seen as a floater. Attributes: `awareness`, `interrogation`, `paratend` (proposed: raises suspicion weight without adding information), `deception`, `memory` (proposed: detail retention), `focus` (proposed: follows a plan through), `risk`.
**Competitive.** Priorities: a strong tribe before the merge and challenge value as security, then individual immunity. Info: low until threatened, then direct. Risk: low in strategy, high in challenges. Relationships: dependable workers and teammates; builds trust from contribution actually observed (**implemented** for Competitive form_relationship +25). Deception: plain and honest on work, guarded on votes. Voting: weakest-link logic before the merge, threat logic after. Betrayal reaction: takes it as personal disrespect, wants to beat the betrayer in challenges and targets them. Phases: pre-merge, they protect tribe strength. At the merge, they become a big target and must pivot to social play (directive §4: "must still be capable of sophisticated play"). With a jury, they rely on their challenge resume. Failure mode: relying too much on immunity, and the "immunity run ends" cliff. Attributes: physical ratings only through observed challenge and work outcomes (future, Phase 6), plus `focus`, `fortitude`, `leader`, `aggression`, `honesty`, `awareness`.
**Wildcard.** Priorities: unstable situations and paths others dismiss, and keeping themselves unpredictable as a form of security. **Not random** (approved §4). Their unpredictability comes from considering more options, including ones crossing group lines, and putting more weight on how much a move could disrupt. It never comes from added RNG (proposed; legacy "random 0–2" must not migrate). Info: confronts openly and tests reactions (**implemented**: confronts sightings, may name a source when risk ≥5). Risk: high tolerance, but calculated: every bold choice carries a recorded reason. Deception: bluffs openly and leaks for effect. Voting: the most likely to flip or cross over, but only when they believe it helps them. Betrayal reaction: confronts quickly and in public; may realign with the betrayer's enemies. Phases: pre-merge, the outsider and connector. At the merge, they exploit the fluidity. With a jury, big memorable moves. Failure modes: damaged trust and failed gambles. Attributes: `risk`, `bigmove`, `aggression`, `awareness` (sees the opening), `honesty` (lowers how often they flip), `likeability` (how much damage the chaos causes them).
**Lethal Charmer.** Priorities: being the closest person to several people, and turning that into votes without looking strategic. Not romance by default (approved §4). Info: draws confidences out, and people feel comfortable sharing with them. Risk: medium; the main risk is a manipulation being exposed. Relationships: warm and targeted, across strategic divides. Deception: selective reveals, warm vague promises, ambition hidden behind social positioning. **Proposed:** style must not make them lie more often than `deception`/`honesty` imply (see G1). Voting: carries a voting bloc through private one-on-ones. Betrayal reaction: answers coolly and warmly in public, cuts privately, and remembers who saw through them. Phases: pre-merge, they build several bonds. At the merge, they hold the swing through personal debt. With a jury, a fragile reputation if a manipulation comes out. Failure mode: two allies comparing notes. Attributes: `likeability`, `connections`, `deception` (how convincing they are), `honesty`, `interrogation` (eliciting), `awareness`, `alliances`.

### A.3 Same style, different attributes (approved requirement §6; examples are proposed)
- PP with high honesty, high leader and low risk runs a stable, open majority and keeps deals. PP with high deception, high aggression and high risk makes several deals and blindsides early.
- SG with high connections and low likeability is broad but shallow, and people take what they say lightly. SG with high likeability and low connections is deep with a few people.
- SS with high paratend and low awareness sees plots everywhere and is often wrong (§E). SS with high awareness and low paratend reads the game accurately and calmly.
- `leader` is the chance others follow; `aggression` is how hard they push. They are separate (§6). `paratend` raises suspicion; `awareness` makes the suspicion accurate. They are separate.

### A.4 Proposed strategic meanings of attributes (input to engineering's Attribute Utilization (proposed), deliverable 4)
| Attribute | authenticity review meaning in 5G | Use in 5G? |
|---|---|---|
| awareness | how accurately the owner reads others' intentions and spots plans (reduces misreads) | yes, core |
| paratend | how much weight suspicion gets; more false positives; never adds information | yes, core |
| interrogation | skill at extracting information in a question; the quality of answers they get | yes |
| deception | how convincing a lie or cover is (lowers the listener's chance of detecting it); not how often they lie | yes, core |
| honesty | the internal cost of lying or breaking a commitment, which sets how often they do it | yes, core |
| alliances | skill at forming and holding a coalition; never guarantees loyalty (§6) | yes, core |
| connections | the breadth of their network and how fast they become familiar with people | yes |
| likeability | how others receive them: listener affinity gain and forgiveness | yes |
| leader | how readily others accept a proposed plan; how visible their leadership looks (a threat input) | yes, core (G4) |
| aggression | pressure, ultimatums, confrontation in public or private | yes (today cosmetic, G4) |
| bigmove | appetite for consequential moves (blindsides, flips) | yes |
| risk | tolerance for an uncertain payoff; split votes, gambles | yes |
| memory | proposed: how much detail is kept in T2/T3 and how well past claims are compared (catches contradictions) | yes (G5) |
| fortitude | proposed: resilience under pressure, in the minority and after betrayal; lowers emotional votes | yes (G5) |
| focus | proposed: following a plan through versus being distracted by new information near Tribal | light |
| idolhunt, idolshare | idol behavior | future (5H) |
| strength, speed, endurance, dexterity, balance, puzzles | challenge outcomes, which become observed threat and usefulness | future, indirect only |
| fishing, campcraft, firemaking, laziness | work that others observe as contribution evidence | indirect only (**implemented** path) |

## B. Alliance and commitment authenticity (input to deliverable 7; all proposed)

*Status: proposed.*
B1 **Representations are distinct** (§7 "consider distinct representations"):
- `pair` is a two-person partnership.
- `pact` is an explicit group, which can be named.
- `vote_agreement` covers one vote and expires at that Tribal.
- `pledge` is a one-way protection promise.
- `final_n` is an endgame deal.
- `coalition` is an *inferred* informal bloc that no one agreed to; it exists only in an owner's beliefs.
Every agreement row, per member and privately, holds: expressed (what they said), accepted (an explicit yes), actual commitment (`core|numbers|convenience|false`), perceived commitment of each other member, known roster (which can be wrong), and usefulness. Only a lab or audit log holds the objective history; NPC decisions never read it (P1).
B2 **Formation.** Pre-merge alliances form from accumulated affinity, trust, observed contribution, familiarity, and *a perceived shared threat or shared outsider status*. They do not form from a single good chat. Typical timing: pairs on Day 1–3, the first majority pact before the first vote, and in practice formed or hardened the night before a vote. Asking someone into a pact needs an existing bond above an acquaintance threshold. An offer to a stranger is a WC or PP move, and the stranger is likely to hedge.
B3 **Sizes.** A pair is the most stable unit. Core groups are 3–4. A voting bloc is the majority needed plus 0–1 (for example 4 of a 6–7 tribe). A bloc bigger than majority + 2 is unstable: it splits from within along its pairs at the next scarcity point (the merge or the first vote with no outside target). This is a common real-season pattern: big merge alliances fracture into their constituent pairs.
B4 **Overlap is normal.** One owner can hold 2–4 agreements, ranked privately by value. Conflicts resolve by that ranking plus how strongly each commitment binds and how visible the betrayal would be. SG and LC run the most overlap; SS keeps a hidden pair inside a visible pact.
B5 **Core vs numbers.** Each member privately labels the others as core, numbers or shields. A "numbers" member who works out they're on the bottom (from being left out of plans or hearing the target late) becomes a top flip risk. Being left out of the planning conversation is the strongest bottom signal.
B6 **Trust maintenance.** It is maintained by check-ins before every vote, sharing plans early, claimed votes later confirmed by the tally (future vote authority), and protecting sources. It decays with neglect (no private talk for 2+ days around a vote), with sightings of the person in private with rivals, and with contradictions.
B7 **Defection triggers**, each a recorded reason:
- (a) their own name is believed to be on the table;
- (b) they perceive they're at the bottom (B5);
- (c) a better endgame path is on offer (a final-N spot better than their current rank);
- (d) a betrayal or leak is discovered;
- (e) an ally becomes the biggest threat to them (usually at the merge);
- (f) the numbers flipped, so they jump to the winning side;
- (g) an emotional rupture (§E).
The cost of defecting is higher with high `honesty`, a witnessed promise, a commitment from early on, `core` membership, and once a jury exists (reputation).
B8 **Flipping.** A flip needs a destination: someone who offers a better position. Flips are usually told to the receiving side late, and hidden from the old side with a cover. A flipper loses trust with *everyone who learns of it*. That's knowledge-gated: those who don't know are unaffected.
B9 **Swaps and the merge** (future authority, proposed interface). At a swap, each owner recounts their position: original-tribe loyalty gets a bonus but is not absolute, and minority members look for the swing. At the merge, pre-merge groups enter as blocs, cross-tribe pairs from swaps become hinges, and threat assessment switches from tribe strength to individual threat.
B10 **Commitment-specific loyalty** (P5). Loyalty attaches to an agreement, not to a person in general. "I'm loyal to our final 3" does not mean "I'll vote your way tonight." Breaking a vote agreement hurts that agreement's standing and the betrayed person's trust. A personal bond can survive it (friendship ≠ trust, §8).

## C. Planning and negotiation authenticity (input to deliverables 8 and 9; proposed)

*Status: proposed.*
C1 **The plan record** (owner-private): purpose, target, backup target, required votes, believed supporters each with a confidence and a source, idol risk (hypothetical until 5H), condition (for example, "if we lose immunity"), deadline (Tribal), information circle (who has been told), cover story for the target, and status (`hypothetical|live|executed|failed|abandoned`). Plans hold *intentions*, never ballots (agreeing with AUDIT O5).
C2 **Viability arithmetic.** A plan counts as viable when the sum of each supporter's confidence that they will vote as told ≥ the needed votes plus a margin. The margin grows with `paratend`, shrinks with `risk`, and goes up when any supporter's commitment is `numbers` or unknown. A split vote is viable only if the majority holds at least 2 more votes than the opposing maximum (the believed opposing votes plus any uncertain voters). Each split side must have at least 2 votes, or 1 plus a tiebreak that's acceptable. A split is considered only when idol risk is believed > low. Unviable split = the arithmetic fails under worst-case defection, and NPCs must decline or restructure it.
C3 **Timing.** Before immunity everything is `hypothetical` (P4): "if we lose, I'm thinking X" is not a promise and cannot be broken. After immunity the scramble starts. Plans become `live`, conversation volume rises, last-minute changes are common, and checking someone's vote replaces bonding. Clock policy for that window is in §H (Q3).
C4 **Pitching and responses.** A pitch is a proposal. The listener answers from their own evaluation with one of: agree, refuse, counter-propose, request clarification, express uncertainty, delay, lie about agreement, privately disagree, accept conditionally (the approved list, §10). Agreement is an owner decision based on their own interest, so the player's dialogue choice never forces it (§10). A pitch's influence comes from the persuader's `leader`/`likeability`/`interrogation`, the listener's trust in them, and how well the pitch matches the listener's own threat model.
C5 **Counteroffers.** The listener counters when they like the outcome but not the target, or when they want a concession (a protection pledge, a final-N spot, information). Counteroffers must name a target the listener actually prefers and that is eligible.
C6 **Deals vs promises.** A vague "I'm with you" from an LC or SG is a *weak commitment*. A recorded `promise` needs explicit terms and acceptance. A conditional deal stores its condition, and if the condition fails the status is `moot`, not `broken` (**implemented** status vocabulary). Witnesses raise the cost of breaking a promise.
C7 **Information leakage.** Everyone told about a plan may leak it. Leak likelihood grows with low `deception` skill, many connections to the target's side, low commitment to the plan, and high affinity for the target. The planner chooses the circle size by style: SS uses 1–2, PP the whole bloc, and WC is inconsistent. A target who hears a leak gets a `told` claim attributed to its source and starts a defensive scramble. Decoys: tell the likely leakers a fake target (the decoy appears in §F).
C8 **Last-minute changes** need a reason: new information, an idol suspicion, a better offer, or a supporter wavering. Every switch records the trigger so the Lab can show why it happened (§20 counterfactual requirement).

## D. Exploit list and required countermeasures (proposed; engineering to place each in the architecture)

*Status: proposed.*
| # | Exploit | Countermeasure (required) |
|---|---|---|
| X1 | Approach spam: repeatedly approaching one NPC to farm affinity or trust | Keep the existing daily budgets (`CAPS`, **implemented**) and the per-NPC cooldown (OD6). Add a "clingy" read: beyond the norm, more approaches lower trust, and onlookers note the pairing (sightings feed others' suspicion). |
| X2 | Trust farming with cheap truths, then cashing in with one big lie | Trust from talk is capped well below trust from verified actions (claims later confirmed by tallies or by seen events). A discovered lie wipes recent talk-trust in a way that's proportional to it, not symmetric. |
| X3 | Omniscience leak: an NPC acting on a fact it never acquired, through shared helpers or global state | All 5G decision functions take an owner knowledge view only (like `knowledge_view`, **implemented**). A Lab audit test diffs an NPC's decision inputs against its memory provenance. Any input row without a source = fail. |
| X4 | Predictable votes: the player computes the vote from visible bands | Decisions depend on hidden owner beliefs, commitments and plans. Deterministic keyed-hash tie-breaks vary across seeds. Bands stay coarse (**implemented**). The Lab measures that, from player-visible info only, the vote predicts at well below 100%. |
| X5 | Name scripting: behavior keyed to a real contestant's identity | Lint check: no contestant id or name literal in any 5G decision module or tuning file (approved, §6). |
| X6 | Information laundering: the player relays their own claim through an NPC so it looks firsthand or corroborated | Provenance chains (`chain`, **implemented** field) keep the original source. Two claims from the same root count as one source, not corroboration. |
| X7 | Promise inflation: a player gets many NPCs to "promise," then treats a promise as a guaranteed vote | A promise never decides a vote (P3, §7 "never guarantee"). The NPC re-evaluates when it acts, and the promise only adds a cost to breaking it. |
| X8 | Pre-immunity commitment lock-in | Before immunity a plan is `hypothetical` (P4). A promise about a target who wins immunity is `moot`. |
| X9 | Persuasion-option dominance: one dialogue line always works | Outcomes come from the listener's evaluation (C4). The same pitch to a different listener or state gives a different answer. Lab test: no player move has more than X% success across varied listeners (engineering sets X). |
| X10 | Source-burning without consequence: naming sources freely to win trust | Naming a source damages the named source's trust in the teller *when they find out* (knowledge-gated). Styles other than WC and PP protect sources by default (M4). |
| X11 | Bluff loops: the player claims false votes repeatedly with no detection | Contradictions against the tally (future), against witnesses and against the owner's own memory accumulate as suspicion. Higher `memory` and `awareness` catch it sooner. |
| X12 | Passive player getting a free ride while NPCs stall waiting for them | NPCs pursue their own objectives without the player (§F scenario S28). No NPC objective may need player input to resolve. |
| X13 | Hiding in the middle forever: being everyone's number 2 | Overlap is visible through sightings. Once 2+ allies compare notes (a real NPC-NPC exchange), a "playing both sides" belief forms and gives a threat bonus. |
| X14 | Save-scumming to read a hidden intention | Deterministic replay (**implemented** pattern) is fine. No UI surface may show NPC intentions, and reloading doesn't reveal new information. Reload-to-retry is accepted as a player choice, not an exploit to fix. |
| X15 | Delegation as remote control: telling an NPC to do a task for the player | The recipient evaluates the request (accept, refuse, mislead). Execution needs a real conversation and physical presence (§11). Reports can be false (S20). |
| X16 | Threat-dodging by looking weak: deliberately losing visible work | Contribution is observed, so loafing lowers others' perceived usefulness and makes the player a pre-merge target (CO and PP weigh it). |

## E. Mistakes model (proposed)

*Status: proposed.*
Every mistake is a decision made on a wrong belief or a weight that's off, with its reason recorded (P7). Mistakes come from limited evidence, attribute biases and style blind spots. They never come from a random flip. A keyed hash may break near-ties only.
| Mistake | Mechanism | Who is prone (style / attribute) |
|---|---|---|
| Misreading | builds a belief from weak or single-source evidence (one sighting, one claim) | low `awareness`, low `interrogation`; CO and SG under-read strategy |
| Overconfidence | counts proposals or vague assurances as committed votes; overrates own influence | PP, LC; high `leader`, high `bigmove`, low `paratend` |
| Paranoia | suspicion weight inflated; sees an alliance in innocent pairings; moves pre-emptively | high `paratend` with low `awareness`; SS, PP under threat |
| Leaking | tells too many people, or the wrong one; misjudges whose side the listener is on | high `honesty` + high `connections`, low `deception`; SG, WC |
| Over-playing | makes a move when the default was safe, or burns bridges for the resume | high `bigmove` + `risk`; PP, WC; increases with a jury |
| Emotional vote | grudge or loyalty outweighs strategy after a recent betrayal or conflict | low `fortitude`, high `aggression`; any style |
| Under-playing | doesn't act when on the bottom; relies on challenges or invisibility | low `risk`, low `aggression`; CO (immunity), SS (waiting) |
| Trusting the wrong person | projects their own honesty; the charm halo | high `honesty`; whoever is targeted by an LC with high `deception` |
| Loyal to a sinking ship | the commitment cost outweighs the updated arithmetic | high `honesty`, `core` commitment; SG, CO |
**Reference observations** (not targets; owner decision D-OWN6: there is no universal mistake percentage, and none of these figures is enforced or used to alter a decision. They are what an authenticity review would expect to see in a measured Lab season, and a large departure is a prompt to investigate the inputs):
- At each vote, 1–3 NPCs hold a materially wrong belief about the target.
- 30–60% of the people voted out did not believe they were the target (modern-era blindside norm).
- About 1 pre-merge plan leak reaches its target per 2 vote cycles.
- Emotional votes are ≤10% of all NPC votes.
- Each NPC makes at least one traceable mistake per 3 cycles, and no NPC is mistake-free across a season.
- Fewer than 5% of decisions have *no* recorded reason (target 0).
- A higher `awareness` group must make measurably fewer misreads than a lower one with everything else held equal (a paired counterfactual).

## F. Scenario catalog (deliverable 16; proposed)

*Status: proposed.*
Support key: **5G** = runs on 5G systems plus a Lab fixture. **5G+VF** = needs a Lab-only vote and immunity fixture (the outcome injected by the scenario, not a real ballot engine; see H/Q2). **FUT** = needs Phase 6/7 swap, merge or jury authority, so use an isolated fixture only. Every scenario runs across all six styles at neutral attributes plus one attribute variant, on ≥3 seeds. Each decision must log its reason. "Style-differentiated" means the style table A.1 predicts the direction. Exact numbers are not asserted, and identical outcomes across styles are allowed when they're rational (§20).
### F.1 Directive §19 required scenarios
| # | Scenario | Setup | Expected style-differentiated behavior | Acceptance (Lab) | Support |
|---|---|---|---|---|---|
| S1 | Organic Day 1 alliance formation | 6 strangers, Day 1–3, no vote fixture | PP proposes a pair or pact by Day 2; SG and LC bond broadly first; SS forms 0–1 hidden pair; CO bonds with workers | ≥1 pair forms from ≥2 interactions plus a bonding basis; nobody forms a pact with someone they've had <2 interactions with; Day 1 is mostly bonding (P12) | 5G |
| S2 | Unfamiliar tribe, no prior relationships | All edges at the initial value | Early info-gathering is light; first impressions drive the first pairs | No agreement before familiarity reaches the acquaintance threshold; first-impression rows are cited as reasons | 5G |
| S3 | Isolated in the minority | One NPC holds a correct belief that it's in a 2 v 4 | PP pitches counteroffers; SG uses relationships; SS offers quiet flips and decoys; CO goes for immunity; WC makes cross pitches; LC makes personal appeals | Minority NPC raises its outreach versus baseline and takes ≥1 recruitment action; does not keep acting like the majority (§16) | 5G+VF |
| S4 | Two competing majority coalitions | 3 v 3 plus 1 swing | Both sides court the swing; PP leads the courting, SS courts through an intermediary | Each side makes ≥1 offer to the swing; both sides' plans list the swing as uncertain | 5G+VF |
| S5 | Swing voter with competing offers | Swing has offers A and B with different terms | The swing evaluates terms, its trust in each side, and its position after the vote; may counter or delay | Decision cites the specific offer terms; the counter or delay rate is >0 across seeds; the choice flips with the terms in a counterfactual | 5G+VF |
| S6 | Overlapping alliances, incompatible plans | NPC in pacts P1 and P2 with opposite targets | SG mediates or stalls; PP picks the one it controls; LC tells each what it wants to hear; SS quietly picks and hides it | The resolution follows the private ranking (B4); at least one pact's believed commitment is wrong afterward | 5G+VF |
| S7 | Secret suballiance | A pair inside a 4-pact with its own final-2 deal | The pair coordinates privately; the outer members don't know | Outer members' rosters lack the sub-pact; discovery happens only through sighting, leak or inference | 5G |
| S8 | Friendship vs strategy | High affinity and low strategic value; the friend is the consensus target | SG and LC are torn (delay, try to redirect); PP and CO usually vote strategically | Affinity and trust are separate in the reason log; some fraction protect the friend; the counterfactual with higher affinity changes the rate | 5G+VF |
| S9 | Loyal contestant resists a beneficial betrayal | High-`honesty` core member gets a better offer | Stays loyal; tells the ally (SG) or quietly declines (SS) | The decline reason cites the commitment cost; with `honesty` low, the same setup flips more often | 5G+VF |
| S10 | False alliance agreement | NPC accepts a pact with commitment=`false` | Expresses agreement and privately plans to leave; LC/PP with high `deception` | The other members believe the pact; the false member's intention differs from its statement (P8); no internal "lie" marker reaches the listeners (§12) | 5G |
| S11 | Convincing blindside | The majority targets X; X is told a decoy | Information circle kept small; X believes it's safe | X's belief "safe" holds at the vote; the leak path didn't reach X; credit is recorded with the planners | 5G+VF |
| S12 | Failed blindside | Same, but a low-commitment member is in the circle | A leak reaches X; X scrambles | X gets a `told` row with its source; X takes a defensive action; the plan outcome is `failed` with the leak cited | 5G+VF |
| S13 | Conditional voting agreement | "Vote X if A wins immunity, else Y" | Condition stored; the vote follows the condition | Status becomes `moot` or `kept` correctly; no "broken" when the condition failed | 5G+VF |
| S14 | Viable split vote | 7 in the majority vs 3, hypothetical idol risk | PP or SS proposes a 4/3 split | Passes the C2 arithmetic; supporters accept their assigned side | 5G+VF |
| S15 | Unviable split vote | 4 vs 3 with an idol suspicion | The proposer considers a split; the arithmetic fails | Split rejected or restructured; the reason cites the numbers | 5G+VF |
| S16 | Decoy target | Planners tell likely leakers a fake target | SS and PP use it; SG rarely does | The decoy reaches the leakers; the real target stays unaware; the decoy target's suspicion rises | 5G+VF |
| S17 | Backup plan activated | Target B wins immunity, or an idol is suspected | Switch to the stored backup | The backup existed beforehand; the switch reason is logged; supporters get the update | 5G+VF |
| S18 | Successful recruitment | A minority member pitches a bottom-numbers swing | The pitch matches the swing's own threat model | The swing's position estimate improves; it accepts with a cited reason | 5G+VF |
| S19 | Failed recruitment | The same pitch to a core member | The core member refuses or lies about agreeing, and may tell their alliance | Refusal or a false yes; the recruiter's trust in the core member doesn't rise on a false yes until it's verified | 5G+VF |
| S20 | Deceptive delegated task report | An NPC is asked to verify a vote and its interest conflicts | Reports falsely or shades the report | The requester's memory stores a `told` claim from the delegate; no truth marker; later contradiction is possible | 5G |
| S21 | Rumor through multiple contestants | A→B→C→D chain | Confidence decays per hop; the source chain is kept; protective styles hide the source | D's belief has a lower confidence than B's; the chain root is preserved; no hop counts as corroboration (X6) | 5G |
| S22 | Conflicting info from credible sources | Two trusted sources disagree | SS verifies; PP forces a confrontation; SG asks around; WC confronts | An objective of `verify_claims` or an equivalent fires; the belief keeps both claims, at reduced confidence | 5G |
| S23 | Discovering a betrayal | A tally or witness shows an ally voted against them | Reactions per A.2 (SS goes silent, WC confronts) | A betrayal row is created only if the victim has knowledge; trust in the betrayer falls; affinity can stay | 5G+VF |
| S24 | Strategically incorrect assessment | Misleading sightings plus high `paratend` and low `awareness` | The NPC targets the wrong "alliance" | The wrong belief is traceable to specific evidence; the action is consistent with the wrong belief (§E) | 5G |
| S25 | Power Player losing control | PP's bloc is flipped by a counter-coalition | PP escalates, then lays low or rebuilds; doesn't keep issuing orders | After the loss, PP's plan support estimate falls; the next actions are recruitment and repair, not directives (§16) | 5G+VF |
| S26 | Adapting outside the preferred style | An SS whose hidden partner is gone; a CO that lost immunity | SS takes visible leadership; CO orchestrates a blindside (approved §4 examples) | An off-style action happens with a recorded reason; style tendencies resume when the conditions pass | 5G+VF |
| S27 | Same style, different attributes | Two PPs per A.3 | Stable-open vs volatile-deceptive | Measurable differences in deal count, breaks and lie frequency; the counterfactual names the attribute responsible | 5G |
| S28 | Passive player | The player idles for N days | NPCs form pairs and plans and gossip about each other | NPC-to-NPC agreements and plans grow without player involvement; no objective waits on the player (X12) | 5G |
| S29 | Long-term memory | The M3 Day 2→Day 14 cases | The Day 2 observation is cited on Day 14 | Recall returns the original row with provenance; style weights apply (M3 doc §8) | 5G (M3 tests, implemented subset) |
| S30 | Season-long loyalty change | Repeated small betrayals by one ally across cycles | Loyalty to that commitment wears down; they eventually defect | The commitment's standing trends down monotonically with the cited incidents; the defection cites the accumulated history (§16) | 5G+VF |
| S31 | Exact continuation after save and reload | Save mid-scramble with live plans | — | After reload, the plans, agreements, beliefs and next decisions are byte-identical to an unbroken run (deterministic replay) | 5G |
### F.2 Directive §28 outcomes (emergent; never scripted)
Acceptance for every row: across a batch of ≥20 seeded natural Lab seasons (synthetic varied cast, vote fixture), the outcome happens in ≥1 season and in a plausible minority of seasons (authenticity review reviews the rate qualitatively). Each instance can be traced to logged reasons, and no scenario code forces it.
| # | Outcome | Natural ingredients the sim must make possible |
|---|---|---|
| O1 | Dominant alliance collapses | Oversized bloc (B3), a numbers member who knows they're at the bottom (B5), an outside offer |
| O2 | Quiet contestant becomes influential | SS or SG hub position; plants ideas; credit hidden but recorded |
| O3 | Close friends on opposing sides | High affinity, with commitments in different pacts (B10) |
| O4 | Minority recruits a swing | S18 conditions occurring naturally |
| O5 | Dominant strategist becomes overconfident | §E overconfidence: counts weak commitments as votes |
| O6 | Underestimated contestant orchestrates a blindside | Threat perception is organic (§15); low perceived threat plus high actual `awareness` |
| O7 | Loyal contestant refuses betrayal | S9 conditions |
| O8 | Persuasive contestant sells a false plan | LC or PP with high `deception`; a decoy accepted by the listeners |
| O9 | Someone discovers they were manipulated | Contradiction found after a vote; betrayal row; a reaction by style |
| O10 | An NPC's strategy surprises the player | The player is excluded from a plan's information circle; the plan comes out at the vote |
| O11 | Style meaningfully shapes a journey | Per-season style trace: action mix by style differs from the pooled mix |
| O12 | The player finds a whole plan formed without them | X12, S28; NPC-NPC planning (AUDIT G11 must be closed) |
| O13 | A previously unsuccessful contestant adapts | After a failed plan or minority status, a change in strategy mix (S26) followed by a success |
### F.3 Authentic extras (proposed)
S32 **Pre-immunity hypotheticals:** "if we lose" talk followed by a tribe win means every row is `moot`, and nobody reacts as if betrayed (P4). S33 **Comparing notes:** two allies of an LC talk and find the same promise was made to both, giving a "playing both sides" belief (X13). S34 **Swap recount** (FUT): original-tribe loyalty vs new numbers. S35 **Bottom of the alliance:** a member excluded from a planning talk infers they're the bottom and becomes a flip risk (B5). S36 **Clingy approaches:** spamming one NPC lowers trust and creates sightings (X1). S37 **Jury-aware restraint** (FUT): an SG declines a blindside on a friend because of a jury cost.

### F.4 Group conversations, alliances from arrival, journal, time window and mistakes (owner decisions; proposed scenarios)
Support key as above. S38–S46 need no vote fixture and are meaningful in Play. S49 and S50 are Lab analyses.
| # | Scenario | Setup | Expected behavior | Acceptance (Lab) | Support |
|---|---|---|---|---|---|
| S38 | Group privacy and confidence | The player talks with A, with B and C present as participants; the player asks for confidence | Each NPC decides on confidence independently; a refusal is heard by all | A, B and C each hold a `told` row with `witnesses` = all present; a refusal by B appears in everyone's rows; no one outside the group gets content | 5G |
| S39 | Overhearing | D stands nearby but is not a participant | If D passes the hearing check D overhears with reduced confidence; otherwise D only sees | D's row has `heard_as: overheard`, no trust credit to the speaker; a D that fails the check holds a sighting only | 5G |
| S40 | A lie in a group, mixed knowledge | A PP or LC states something false to the group; one hearer holds contradicting evidence | That hearer interjects or privately suspects; the others do not | independent `possible_lie` beliefs only for hearers with own evidence; graded confidence; no marker shown to the player | 5G |
| S41 | Group pitch, divergent answers | The player pitches an alliance to A and B with C silent | A agrees, B hedges, C says nothing | only A holds an accepted row; B and C are not members; no "alliance formed" notice | 5G |
| S42 | Bounded conformity | B answers after A's public yes | B follows only when B's own evaluation is near the threshold | a B with a strong contrary threat model declines despite A's yes | 5G |
| S43 | Turn-taking | An "everyone" move with three NPCs present | The addressee replies, at most one interjection, at most one response | ≤3 NPC beats per player move; no NPC↔NPC loop; Held charge equals the 1:1 charge; identical across seeds | 5G |
| S44 | Joining, leaving and reload | An NPC asks to join; a participant walks off; the primary leaves; save and reload mid-group | join request shown as an approach; the next participant becomes primary | continuation is byte-identical to an unbroken run | 5G |
| S45 | Co-hearer corroboration | Two NPCs who heard the same statement both tell a third | The third counts one source | corroboration weight equals one source (X19) | 5G |
| S46 | 1:1 fallback equivalence | A conversation without `others` | Behaves as the baseline | existing conversation suites pass unchanged; transcripts byte-identical | 5G |
| S47 | Alliances from arrival | Day 1–3, six strangers, no vote context, Play Mode | Pairs and bonds form; hypothetical vote talk occurs; nobody reacts as if a vote were live | no `vote_agreement` or binding commitment rows; no betrayal alerts; hypotheticals end `moot` (P4) | 5G |
| S48 | Journal fidelity | Someone tells the player three contestants are targeting them; another denies it | The row records the statement and its source, then the contradiction | the journal row is "X told me …", never a fact; no hidden loyalty, plan or private conversation is derivable (truth-diff test); no extra store | 5G |
| S49 | Strategic time window pacing | A Lab vote context with a deadline | Players and NPCs spend time by their own priorities; urgency rises | no counter exists; the same cost function for NPCs and the player; a pacing report; frustration proxy 0 | 5G+VF |
| S50 | Mistake classification | A season batch with Lab truth | Mistakes are classed reasonable-with-incomplete-info, calculated risk, or poor decision | each mistake has one class; strong strategists err sometimes and weak ones occasionally decide well; no decision is degraded to create a mistake | 5G+VF |


## G. Challenges to engineering's audit (ranked)

*Status: proposed.*
G1 **Lying is driven by style and neutral attributes, not by deception and honesty** (settled with source: `conversation_objectives.gd: profile`, `conversation_flow.gd: npc_stance`). `candor = honesty*2 − deception − paratend/2 − 7`. At all-5 attributes that comes to −4 (below the `>= 0` sincere gate), so a *neutral* contestant is non-sincere by default, and LC's −3 bias pushes them further toward false covers. This is unrealistic: most contestants are sincere about low-stakes things, and LC's craft is selective reveals, not lying more often. AUDIT §8 counts "secrecy/disclosure" as *present*, so it misses this. Fix (proposed): make the neutral profile sincere; keep how often someone lies on `honesty`/`deception`; LC style biases toward *withholding* and *vague promises*, not toward false statements. This also explains the M4 residual "false trust claims not rare enough".
G2 **There's no way to validate the core scenarios without a vote and immunity fixture.** Of the §19 scenarios, 19 of 31 need a vote outcome (F.1, 5G+VF). AUDIT category F defers all vote, immunity and Tribal work to Phase 6/7 and does not propose a Lab-only, scenario-injected outcome interface. Without one, step 4's acceptance criteria for blindsides, splits, backups and betrayal discovery are untestable. Request: ARCHITECTURE defines a Lab-only `VoteContext` fixture (eligible targets, immunity holder, the injected tally) that later Phase 6/7 authority replaces, with no second ballot engine (consistent with O5).
G3 **The proposed attribute groupings misplace `memory`, `fortitude` and `focus`** (AUDIT §6 [O] puts them under "indirect-via-outcomes: future challenges"). In real Survivor, remembering exactly who said what is a strategic skill (catching a contradiction or a lie), resilience decides how someone plays from the minority or after betrayal, and focus is about following a plan through. Recommend moving them into the 5G strategic set as in A.4 (light weight, no forced use). The rest of the [O] grouping is agreed.
G4 **`leader` and `aggression` need real strategic meaning, kept separate** (AUDIT O3 agrees on `leader` but leaves `aggression` cosmetic). Directive §6 requires "aggression vs leadership" to be distinct, which can't be tested while one is raft-only and the other is wording-only. See A.4.
G5 **Current `STYLE_BIAS` misattributes risk** (implementation values, not approved assignments). PP `risk +3` conflates seeking control with risk-taking (a controlling PP is often risk-averse about their numbers). CO `risk +2` has no authentic basis (CO is strategically conservative and only bold in challenges). Proposed: PP gets control and info bias but no risk bias; CO gets risk 0 and a `contribution` weight; WC keeps risk. Also, LC `share_information +100` on par with `form_relationship` makes LC a gossip-broadcaster. LC should elicit more than it shares (proposed: `learn_trust` up, `share_information` down to about SG level).
G6 **Double-layer style bias (AUDIT R4) should become a single layer** (agrees with O2), and Wildcard must stay deterministic. A legacy "random 0–2 on all purposes" must *not* migrate. WC's distinctness comes from considering more options and weighting upside, not noise (A.2). AUDIT §2.4 notes the determinism but doesn't state this migration rule.
G7 **The migration matrix underweights legacy `TribalKnowledgeModel`** (who knows which alliance or deal, `perceivedDanger`). It is the closest legacy analogue to owner-scoped alliance knowledge (B1 rosters that can be wrong) and should sit in category C explicitly. It currently only appears inside B's memory row.
G8 **Breach consequences must be gated by knowledge.** The legacy `learnBreach` and `processPostTribalFallout` semantics in category C should be marked "apply only to contestants who know of the breach" (directive §8 last line). Otherwise they leak omniscience (X3).
G9 **§8 "information gathering: weak input" understates a known defect.** The M4 residual (Day 1 warm profiles still rank `investigate` above `form_relationship`) breaks P12 and should be listed as a 5G prerequisite fix, not only as an M4 residual.

## H. Answers to AUDIT §9 open questions (authenticity review domain)

*Status: open.*
Q1 Private catalog access (**resolved, owner**, D-OWN10). Aggregate-only figures are authorized through the established private-asset workflow. Synthetic profiles are used until then, real-cast calibration is outstanding, and final validation uses the actual 18 contestants inside the private environment.
Q2 Scenario-only Lab fixtures with differentiated attributes (**proposed: yes, strongly**). Without them no style or attribute differentiation can be shown (AUDIT G9). Fixtures must be explicitly synthetic, use no contestant names (X5), and include the Lab-only `VoteContext` (G2) plus hypothetical merge and swap phase flags for A.2 phase shifts.
Q3 Clock for the post-immunity scramble and Tribal day (**resolved, owner**, D-OWN5). The earlier recommendation of a bounded number of private-conversation slots is superseded: there is no conversation counter. A limited strategic time window is shaped by remaining time, travel, conversation duration, availability, privacy, competing objectives, willingness and urgency, with the same rules for NPCs and the player, no time charged to the player for reading or navigating, and pacing tested in the Lab first (ARCHITECTURE.md §5.6).
Q4 Contract target (M5 stack vs `main`): integration/engineering domain. No authenticity review position.
New owner-level questions:
- **OQ1** (resolved, D-OWN6) The §E reference observations are not targets; no mistake quota exists.
- **OQ2** Is LC biasing toward withholding and vague promises rather than lying (G1/G5) consistent with the owner's approved style definition?

---

# Part 2: authenticity review of ARCHITECTURE.md (ranked issues)
Reviewed ARCHITECTURE.md and D-F1..D-F15 against STYLE_AND_SCENARIOS Part 1 (`S§`), the directive and `conversation_objectives.gd: profile` / `conversation_flow.gd: npc_stance`. `A§` = ARCHITECTURE. 

## Verification of engineering's three claims (all confirmed; I concede)

*Status: proposed.*
- **Neutral candor (D-F5, A§7.2): engineering is right and S§G1 was wrong on the effect.** All-5 gives `candor = 5*2-5-5/2-7 = -4` (integer division), `guard = 5+5-5-5 = 0`. `npc_stance` skips the early `sincere` return, but the `false` branch needs `deception>=7` and `guard>=4`, and `withheld` needs `guard>=2`, so it returns `sincere`. The real defect is the -24 penalty on neutral `share_information` (`p.candor*6`), plus the `deception>=7` gate on lying. LC does not reach `false` either; it reaches `withheld` through guard. The fix (neutral-centring plus honesty-driven lying, deception = detection only) is better than mine.
- **`memory` (D-F8, A§17):** right. Rating-dependent storage would make saves and performance cast-dependent, and T3 is never evicted. Comparison horizon is the correct meaning. Optional rider: let `memory` also set the fidelity of recalled *terms* (exact promise wording vs gist) at read time, with no storage change.
- **Inferred coalition (D-F15):** right. S§B1 already said it exists only in an owner's beliefs; storing it as an agreement row implied an agreement that never happened. Rider: the Lab "truth vs belief" view must derive the objective bloc from agreement `ref`s, and a coalition belief must be revisable by new sightings (S33).

## Ranked issues

*Status: proposed.*
**R1. No owner-private vote-intention record (A§3, A§5.4, A§16, D-F3).** `plans` hold the *planner's* proposal; `agreements.actual` is per agreement. Nothing stores, per owner and vote context, what they will actually vote, how firm it is, and what they told each person. The Lab "tally from intentions" and Phase 7 "final plan intention" have nothing to read. Without it, "said / intended / done" (S§P8, directive §10) fails for votes, and S9, S11, S12, S19, S23, X7 are untestable. Fix: add `strategy.intents[owner]` rows `{vote_ctx, target, firmness, told[{to, target}], status, why}`, append-only, owner-only; a supporter's row is independent of the planner's `supporters` guess.

**R2. Natural-season batch has no driver (A§12.5, §13.1.5, §14.5).** O1–O13 and the "no dominant style" longevity band need multi-cycle immunity, tally, elimination, merge flags and memory consequences, but A§5.4 only injects a tally per scenario. Fix: specify a Lab-only `SeasonDriver` (seeded immunity, tally copied from R1 intentions, elimination, eligibility, jury flag, memory rows to attendees), import-linted out of Play, and named as the *only* vote-resolution code. Add one machine-checkable predicate per outcome (for example O5: planner counted ≥N weak commitments as support and lost the vote). Add upper bounds and diversity: no outcome in more than a stated share of seasons, and outcome sets must differ across seeds (directive §28: "never predict").

**R3. The 40% style cap is ambiguous and may erase style at neutral (A§2.2, D-F1).** "≤40% of the attribute range" read as the owner's value gives style = 0 at all-5, which breaks the M4 `_styles` test and every uniform-fixture baseline (A§12.1 keeps them). Define the cap as an absolute fraction of the full possible tendency range, and add a test: at all-5, every style row produces its predicted direction. Also state that an extreme attribute can outweigh style (the directive's PP-with-low-risk case).

**R4. Style coverage test is too weak (A§13.3, §14.2, §14.7).** "Predicted direction for ≥4 of 6 styles" lets two styles be indistinguishable on every area. Add: (a) pairwise distinctness, with each style the outlier on ≥3 areas; (b) a blind classification of anonymised action logs (above chance, but no style above ~85%, to avoid stereotyping); (c) cases where styles must decide the same way. Directive §20 metrics missing from A§13/§14 (grep confirms): tribe compositions, passive vs active player, player-centric bias, repetition, inactivity/over-activity. Add S5, S8, S9, S19 and S24 and two §28 outcome narratives to the §14.7 qualitative sign-off.

**R5. Five of the 20 style areas have no per-style hook (A§2.3 last bullet, A§9.3).** Responses to uncertainty, minority, losing influence, failed strategy and long-term path all route to one generic rule ("situational terms change, never the style"). That contradicts S§A.1 and cannot satisfy A§13.3 "each area has a hook and a test". Fix: a per-style table on the "strategy failing" state (PP escalate then lie low; SG repair; SS go invisible, new partner; CO lean on contribution; WC change side; LC intensify one-to-one), plus merge/swap shifts as [F] flags. Related thinness: the "pitch framing chooser" (A§5.3) is one phrase, so six persuasion styles are undefined (S§A.1 persuasion row). WC has no objective for "challenge an established plan" or "cross-group proposal" beyond a candidate cap of 6 (A§2.2); add both so WC is more than a wider list.

**R6. Lie detection is a deterministic threshold (A§7.3).** `accuracy > deceit_skill + penalty` means deception 10 vs accuracy 9 always succeeds and the reverse always fails, violating directive §6 ("high deception must not guarantee successful lies"). Fix: detection yields a graded suspicion strength (a T4 `possible_lie` with confidence) from the gap *and* the strength of the listener's own contradicting evidence; no contradicting evidence means no detection regardless of awareness. Keyed hash only for near-ties.

**R7. Play Mode has dead zones because the provider is always `{}` (A§5.4, A§7.2, A§14.8).** With no vote context: `vote_agreement` and `pledge` never resolve, so trust maintenance and defection triggers (a), (c), (d), (f) (S§B7) never fire; `cover_cost` is "raised before the first vote context", so NPCs *never* lie in Play, which defeats S10 and O8 for the shipped game. Fix: define Play-only substitutes (agreement staleness and expiry, check-in decay, leak-driven discovery); define "before first Tribal" from a day window (set by the season-phase hint), not from vote-context presence; list which of S1–S31 are meaningful in Play vs Lab-only. Put "ship alliances without votes?" in A§20 as an owner decision.

**R8. Presentation leaks of NPC strategy (A§10.2, A§8.1).** `invitation{from, motive_label}` would expose motives such as `check_vote`, `pitch_plan`, `warn` before anyone speaks (a real contestant learns intent only on talking). `closed{...}` with `npc_left_for` reason codes could do the same. Fix: strategic motives map to one generic label ("wants a word") in PlayView; reason codes limited to existing social enums; add a CI test that no strategic objective type name is derivable from PlayView text.

**R9. Rows owned by the player can hold NPC-only fields (A§3, A§10.4).** `actual`, `perceived{}` and `why` are meaningful for NPC rows only; for `owner == player` they would either be empty, or invented, or (worse) leak what the NPCs privately believe. Fix: a separate player row schema (statement, who heard it, status as the player knows it) and a lint that the `ref` token never appears in memory text, claims, or PlayView.

**R10. Alliance lifecycle is thinner than directive §7 (A§3 status enum, A§4).** Statuses `{proposed, open, kept, broken, moot, left, superseded}` cover withdrawal but not exclusion by others, dissolution (believed roster falls below 2), fracture into sub-pairs (S§B3), or repair. `kept`/`broken` for `pledge` and `pact` have no evidence rule outside votes. Fix: add `excluded`, `dissolved`, `repaired` (or a reason-coded `left`) and define the observable evidence that moves a pledge to `kept` or `broken` (R7 overlap).

**R11. Mistakes model lacks mechanism and measurement (A§2.4; S§E, D-O11).** "Trusting the wrong person" and "loyal to a sinking ship" (S§E rows 8–9) are dropped. There is no rule that produces a *false safe* belief (own-name rows absent plus excluded from the circle), which O5, O6 and S11 depend on. The frequency targets need a Lab predicate for "materially wrong belief" (belief vs objective truth from Lab data). §9.2 `argmax` has no grudge term although "emotional decision" is listed. Fix: add the two mistakes, the false-safe derivation, the predicate, and a resilience-damped grudge term in target selection.

**R12. Double-counting is restated, not resolved (A§2.2 table vs A§17).** `awareness` sits under both `inquiry` and `accuracy`, while A§17 says "inquiry gets interrogation, not awareness weight twice". `paratend` feeds `suspicion`, `guard` and margin (the R3 pattern in AUDIT §7.2). Fix: one primary tendency per attribute, with any secondary use named and capped; each A§17 counterfactual test must isolate a single path.

**R13. Delegation rows omit what the directive requires (A§3 `tasks`, A§6).** Missing `disclosed` (what the delegate was told), `deadline`, `follow_up`, and a rule for how the requester can verify a report (legacy `verifyReport`). `protect_source` and `repair` are deferred, but X10 and directive §11 need at least `protect_source` as a plan-circle rule. Fix: add the fields and a minimal `protect_source` rule in A§5.5.

**R14. Minor.** (a) X9 cap ≤60% must be measured per listener-state, not averaged. (b) The WC "cross-group candidate always considered" must stay a candidate, not an outcome. (c) A§14.1 excuses S34/S37 as [F]; also list S32–S33 as needing no vote fixture so they are not skipped.

## engineering's §18 disagreements with STYLE_AND_SCENARIOS Part 1

*Status: proposed.*
- **G1 effect (neutral contestant is sincere):** ACCEPT. Verified against the formula; D-O2 effect claim withdrawn, fix adopted.
- **A.4 `memory` as storage:** ACCEPT. Comparison horizon, not storage; D-O7 amended.
- **B1 `coalition` as a belief, not an agreement row:** ACCEPT, with the Lab-derivation rider above; D-O3 amended.
- **X9 threshold ≤60%:** ACCEPT (R14a).
- **CONTEST:** none. engineering's PX disagreements (Plan chip, public seam, recency field) carry no authenticity stake; I do not object.
