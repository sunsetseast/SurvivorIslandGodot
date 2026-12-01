# Phase 5E — Contextual Conversations and Autonomous Social Initiative (design)

Status: **planning/specification package, docs only. Not an implementation authorization.** The owner approved Phase 5E *planning*; implementation has not started and needs separate owner approval after this package is reviewed. Every number below is an initial tuning proposal, not owner-final balance. Statements marked **Recommendation** are studio recommendations that settle differences between the design, engineering and UI/UX analyses; the ones that are genuinely the owner's call are listed in [OWNER_DECISIONS.md](OWNER_DECISIONS.md) as OD1–OD14. **Owner iPhone acceptance for 5A, 5B.1, 5B.2, 5B.3, 5C, 5D and 5E is OUTSTANDING and is not assumed anywhere in this package.**

Baseline: sunsetseast/SurvivorIslandGodot `main` 8568992c1d1d90ea0c67ddda02530bfac0bb38ef (merged PR #26 documentation refresh, on top of the 5D v8 merge #25). Legacy reference, read-only: sunsetseast/SurvivorIsland2025 @ cf894e578d77fce1e588d793dfc8d14f61ec7628.
Godot 4.7.2, typed GDScript, Compatibility renderer, iPhone landscape, single-player first, $0, no LLM or network dependency. Read AGENTS.md and use survivor-implement / survivor-qa.

Package map (one discipline per file; no file restates another's numbers without a link):
- **SPEC.md** (this file, design): semantics, what a conversation *means*, who may take part, what each party learns, what changes.
- [AUDIT.md](AUDIT.md) (engineering): architecture, v9 save and size budget, determinism, performance, risks, test plan.
- [UI_UX.md](UI_UX.md) (UI/UX): overlay and approach-card layout, components, theme fit, assets, clock accessibility, preview plan.
- [ACCEPTANCE.md](ACCEPTANCE.md): numbered acceptance criteria, scenarios, negative tests, and the regression requirements with exact existing check counts.
- [MILESTONES.md](MILESTONES.md): M1/M2/M3 scope, exit criteria and acceptance mapping.
- [OWNER_DECISIONS.md](OWNER_DECISIONS.md): numbered unresolved owner decisions plus the record of studio recommendations.
- [CHECKPOINT.md](CHECKPOINT.md): planning status, implementation not started, device acceptance outstanding, follow-ups.


## 0. Purpose and non-negotiable principles

Make camp talk feel like Survivor. People seek each other out for reasons they actually hold. Conversations happen somewhere real and can be seen. What is said reaches only the people who heard it, and then travels imperfectly. Relationships colour every exchange. The player is one contestant among eighteen, not the protagonist NPCs orbit.

Principles (each has a negative test in [ACCEPTANCE.md](ACCEPTANCE.md) §4):

1. **No name-based scripting.** Behaviour, lines and outcomes derive from catalog attributes/style, owned evidence and context, never from contestant identity. (Note: today's `CampSimulation.REPLIES` is keyed by contestant ID; see §13 row 11.)
2. **No omniscient information.** Every option, NPC decision and line is computed from the speaker's own projection (owned memory, claims, first impressions, roles, condition), never from global truth or another owner's state.
3. **A proposal is not a ballot.** Nothing in 5E writes, reserves or predicts a vote. Vote-related speech is recorded as speech.
4. **Pre-immunity vote talk is hypothetical.** Until a real challenge/immunity authority exists (Phase 6), every strategic utterance is framed "if we lose…" and creates no commitment.
5. **Loyalty is commitment-specific.** It is not trust under another name. 5E creates no loyalty value; it reserves the commitment record shape for 5G.
6. **Authenticity beats player-centric scripting.** NPCs talk to each other at least as readily as to the human. The human gets no special candidate weight, no guaranteed approach and no plot beats.
7. **One social engine.** 5E extends `SocialState` (v7) and `TribalDynamics` (v8) and the existing talk command path. It does not create a parallel relationship store.

## 1. Survivor grounding (well-known show conventions only)

The spec relies on broadly known conventions, not on specific season facts:
- Camp is small and public. Who wanders off with whom, and for how long, is noticed and discussed. A visible private huddle is information, even when nobody heard a word.
- Ordinary chores (fetching water, collecting wood) are the classic cover for a private chat, and a reason to be alone together.
- Early days are about getting to know people, working, and being seen to work. Heavy game talk on Day 1 is risky and can mark someone as a strategic threat.
- Before an immunity challenge, vote talk is conditional ("if we lose…"). The real scramble begins only after a tribe loses immunity and lasts until Tribal Council.
- Words are cheap. Promises get broken, plans flip late, and the votes are secret until read. What someone says to you is evidence, not a fact about their ballot.
- Information degrades as it is passed on. Second-hand reports lose detail and attribution, and people weigh a story by who told it.
- Players who are seen strategising but never working, or who pry too hard, get labelled.

## 2. Conversation model

### 2.1 Entities (semantic, scene-free, owned by `SeasonSimulation`)

**Exchange** (one live conversation). The proposed bounded record holds:
- `exchange_id`: host-issued and monotonic.
- `initiator` and `participants`: 5E is limited to exactly 2 participants. The array shape is reserved for groups (§10).
- `location` and `anchor`: the actual co-present spot.
- `privacy`: `open`, `aside`, or `walk` (`walk` is deferred, §6.2).
- `opened_tick`, `last_beat_tick`, `beat_count`, `phase_context` (§9).
- `status`: `invited` → `open` → `ended` | `left` | `interrupted` | `expired`.
- `intention_ref`: set when an NPC approach led to this exchange.
- `checkpoint`: a slot for exchange-scoped state, reserved for 5G negotiation.

At most one exchange per participant. The existing `camp.conversations[actor] = target` lock stays the participation lock. The exchange record adds the semantics around it.

**Utterance receipt.** This follows the legacy "one authoritative action receipt" contract. Fields:
- `receipt_id`, `exchange_id`, `speaker`, `listeners` (the actual co-present participants at resolution).
- `intent_id` (§3), `subject` (validated: must be a contestant the *speaker* legitimately knows, or a valid camp topic), `payload_ref` (for example the owned memory or claim being shared).
- `truth_mode`: 5E uses `sincere` and `withheld`. `fabricated`, `bluff` and `cover` are reserved for 5G.
- `response`: the listener's semantic reply (§4.2).
- `tick`, `day`, `phase_context`.

A receipt resolves exactly once. Rendering, Back, reopen, replay or reload never re-resolves, rerolls or re-awards. Bound the receipts and protect them with the existing dedup approach (5C per-pair filter for social credit, 5D monotonic generation fence for commands). [AUDIT.md](AUDIT.md) §3.4 decides: a durable monotonic `issued` id fence in v9, not the v7 Bloom filter.

**Sighting records.** These are owned observations created at beat resolution for legitimate bystanders (§6.3). They are not copies of the transcript and carry no content.

### 2.2 Lifecycle

```
(intention identified) → approach (travel/wait) → invitation → consent
      → open → beat … beat → closing
      → ended | left (one party walks away) | interrupted | expired
```

- **Beat** = one utterance plus its response. Beats are the only unit that changes state. Opening and closing the overlay is not evidence (consistent with 5C).
- **Presence is revalidated at every beat.** The test: same location, awake, on land, not swimming, within `REACH` (2.65 m), clear line of sight. That is the existing `_direct_presence`. If it fails, the exchange becomes `left` or `interrupted`, and the pending beat does not resolve.
- **No hard lock (Recommendation, OD8).** Today the player is locked in place and the stick is hidden during talk. In v9 the player may keep moving; the exchange simply ends as `left` if presence breaks, and the UI shows a "Stay close" hint (UI_UX.md §2.2). This is also what lets `aside` use real positions.
- **Bounded length.** Ordinary exchanges get at most 6 player-chosen beats. NPC↔NPC exchanges run 2–4 beats, chosen deterministically by motive and profile. After the cap, the NPC naturally wraps up ("I should get back to the fire"). This is an anti-farming bound and a time bound, not a punishment.

### 2.3 Taxonomy: categories → intents → subjects (data-driven, expandable)

The catalog is **data, not code paths**. Each intent is a typed row in a registry, for example `conversation_catalog.gd` or a resource. [AUDIT.md](AUDIT.md) §1.2 picks the format (a constant typed Dictionary, or a sibling `conversation_catalog.gd`). Each row carries:

| Field | Meaning |
|---|---|
| `id`, `category`, `speech_act` (ask / tell / offer / request / propose) | Identity and grammar |
| `subject_kind` | `none`, `person` (owned-known contestant), `owned_memory`, `owned_claim`, `camp_topic`, `need` |
| `requires` | Capability gates: `ruleset>=9`, `owned_evidence_kind`, `phase in […]`, `system:<alliances/vote_intent/idols/challenge>` |
| `privacy_min` | Lowest privacy mode the intent is offered in (for example, `share_observation` defaults to aside) |
| `resolver` | Handler key. A registry validator fails when an intent has no resolver, two resolvers, or is unreachable (adopted from legacy `validateConversationCatalog`). |
| `effects` | Reference to the bounded effect rule (§4) |
| `template_set` | Line templates keyed by relationship band × style (§8) |
| `enabled_in` | First ruleset/phase in which it is live. Rows for future phases can exist **disabled**. A disabled row is never offered and never resolves. |

Categories adapt the legacy six (Connect / Read the Game / Make a Move / Relationships / Idols & Advantages / Talk About Someone). In 5E, live rows are marked ●, optional/stretch rows ◐, and reserved but disabled rows ○.

| Category | Intent (id) | Subject | Status | Notes |
|---|---|---|---|---|
| **Connect** | `check_in` "How are you holding up?" | none | ● | Universal ice-breaker. Low stakes. |
| | `get_to_know` "Tell me about yourself" / `share_personal` | none | ● | Builds familiarity fastest. Disclosure depth follows the band. |
| | `joke` | none | ● | Can fall flat. The outcome depends on the *listener's* profile and band. |
| | `encourage` / `comfort` | none | ● | Stronger when the listener's own condition is actually low (the listener's state, legitimately theirs). |
| | `thank_for_help` | owned_memory (witnessed help *to the speaker* or tribe) | ● | Requires an owned 5C delivery or water observation of the listener. Cannot thank for unseen help. |
| | `compliment_work` | owned_memory (witnessed labour or production) | ● | Grounded praise only. A generic compliment is `joke` / `check_in` territory. |
| | `spend_time` (keep working side by side) | none | ◐ | Pairs with a shared activity. Requires a working activity lifecycle tie-in. |
| **Camp & Work** | existing `camp` / `water` topics | camp_topic | ● | Preserved verbatim for v1–8. Re-templated for v9 (§13). |
| | `practical_request` (materials / water) | need | ● | The existing 5D command, unchanged semantics, now reachable from NPC→human approaches with explicit consent. |
| | `what_needs_doing` | need | ● | Speaker answers from *their* known tribal needs (public camp state they can see) |
| **Read the Camp** | `camp_mood` | none | ● | Answered from the speaker's own recent evidence and relationship summary, as an *assessment*. |
| | `read_person:helping` "Are they pulling their weight?" | person | ● | Answer from the speaker's owned work evidence and roles. "Haven't seen much" ≠ "lazy" (absence of evidence is not evidence). |
| | `read_person:close_with` "Who are they close with?" | person | ● | Answer from the speaker's owned **sightings** (§6.3), never from hidden affinity. |
| | `read_person:trust` "Do you trust them?" | person | ◐ | Speaker's own opinion, deliberately coarse. They can withhold or deflect. Tone leaks band, never numbers. |
| | `read_person:dangerous` / `name_mention` / `working_with` | person | ○ | Needs 5G claims about strategy and the vote-intent model. |
| **Talk About Someone** | `share_observation` "I saw X …" | owned_memory | ● | Turns a firsthand memory into the listener's one-hop *told* claim (§7). |
| | `share_heard` "Y told me …" | owned_claim | ○ | Second-hand relay. Deferred with the relay extension (Appendix A). |
| | `ask_source` "Who told you?" | owned_claim (the speaker's own claim heard from the listener) | ◐ | The speaker may answer or protect the source (one hop) |
| **Relationships** | `keep_between_us` (privacy request) | exchange | ◐ | Records a soft secrecy expectation only; no behavioural effect until relay or 5G breach logic exists (§7.4). |
| | `clear_the_air` / `apologize` / `confront` | owned incident | ○ | Needs owned negative incidents. 5E creates only the bounded negatives of §3.1 (brush off, repeated prying, a flat joke, walking away mid-request), so this waits. |
| | `alliance`, `loyalty` | | ○ | 5G |
| **Game Talk (Make a Move)** | `play_style` "How do you want to play this?" | none | ◐ | Hypothetical, abstract. Records disclosed *stated* style, which can differ from truth (style later). |
| | `if_we_lose` "If we lose, who'd be vulnerable?" | none / person | ◐ | Always hypothetical in 5E (§9). Creates a **spoken-hypothetical claim** only. No commitment, no ballot. |
| | `pitch`, `ask_vote`, `promise`, `conditional`, `withdraw`, `backup`, `split`, `decoy`, `bluff`, `delegate`, `bring`, `deal`… | | ○ | 5G, gated on `system:vote_intent` and a real post-immunity phase |
| **Idols & Advantages** | all legacy idol rows | | ○ | 5H. The category is hidden entirely until an idol system exists. |
| **Response-only** | `reply_accept`, `reply_decline`, `reply_defer`, `reply_withhold`, `reply_deflect`, `ask_why` | | ● | The listener's responses (§4.2) |

**Option generation (no leaks).** The offered set, about 2–4 contextual suggestions above the categories (legacy pattern), is computed from the **human's** own projection only. The person picker lists only contestants the human has a first-impression record for. Memory pickers list only the human's owned records. An option's presence or absence must never reveal hidden state. For example, `thank_for_help` appears because *the player* witnessed help, never because the NPC secretly helped.

**Disabled vs hidden options** (resolves UI_UX.md Q7). An option may appear *disabled with a reason* only when the reason comes from the player's own or public state: "You're carrying something", "They're asleep", "You haven't seen them help". If the reason would derive from anything not owned by the player (the NPC's opinion, a hidden memory, another owner's state), the option is **hidden**. Game Talk in the `open` is **never disabled**. Instead the presence chip ("Others nearby can see you talking") warns the player, and choosing it is a legitimate risk.

**Writing limits** (the stricter UI_UX.md §7.4 limits win, because they drive the dock layout): NPC line ≤ 18 words / 120 characters, choice ≤ 8 words / 40 characters, opener ≤ 14 words / 90 characters, ≤ 4 choices visible per beat (contextual suggestions plus category entry), no information shown only momentarily.

**Expansion rule.** A future phase adds rows plus resolvers plus tests, and flips `enabled_in`. It never adds a code path that bypasses the registry, the receipt or the presence check.

## 3. Player choices and their consequences

All effects flow through existing state: `SocialState` directed edges `[affinity, trust, perceived_contribution, familiarity]` (0–1000, 10 units = 1 display point), the 5C per-owner/subject/day positive caps `[25,15,45,40]`, the 5C cooldown/receipt guards, `TribalDynamics` first impressions (cue `dialogue`, confidence 400), roles/influence evidence, and practical agreements. 5E adds new **event kinds**, not new dimensions.

### 3.1 Proposed base vectors (listener's edge toward speaker unless noted; all scaled by the 5C sociability weighting 80–120 %)

| Intent / outcome | Listener → speaker Δ | Speaker → listener Δ | Notes |
|---|---|---|---|
| `check_in` accepted | [3,0,0,8] | [2,0,0,8] | Replaces the existing generic reply vector [5,0,0,12] for v9 rows (via the v9-only `delta_override`, AUDIT §2.3); that row stays for v1–8 topics |
| `get_to_know` / `share_personal` | [6,2,0,12] | [4,1,0,10] | Disclosure reciprocity: larger when both share in the same exchange |
| `joke` lands / falls flat | [5,0,0,6] / [−3,0,0,4] | [2,0,0,4] | "Lands" is deterministic from listener profile (likeability/connections of *speaker*, listener band, time of day, condition) plus a stateless hash. No season RNG. |
| `encourage` / `comfort` | [5,3,0,6] (+50 % if the listener's actual condition < 35 %) | [2,0,0,4] | |
| `thank_for_help` (grounded) | [6,4,0,4] | (none) | Once per owned help memory. The listener learns "you saw me help" |
| `compliment_work` (grounded) | [6,2,0,4] | (none) | Once per owned work memory |
| `what_needs_doing` / camp topics | [2,0,0,6] | [2,0,0,6] | |
| `read_person:*` answered | [0,2,0,4] (being confided in) | [2,1,0,4] | The asker gains a told claim. The answerer gains nothing from the subject |
| `read_person:*` repeated prying (≥ 3 person-reads in one exchange or ≥ 5 per pair per day) | [−4,−6,0,0] | (none) | Bounded signed delta. Character-aware (listener `paratend`/`awareness` amplify ±20 %) |
| `share_observation` heard and credited | [2,3,0,4] if the listener values it (relevant subject, credible) | (none) | The *subject* of the gossip is unchanged except through the capped hearsay effect on perceived contribution (§7.3) |
| `keep_between_us` agreed (stretch) | [2,4,0,2] | (none) | Records a secrecy expectation (§7.4) |
| `if_we_lose` / `play_style` (stretch) | [0,±3,0,4] | (none) | Trust ± by listener `risk`/`paratend` vs. speaker openness. Early heavy game talk can cost trust (§9) |
| **Later** on an NPC approach ("Give me a minute"), or an invitation that lapses | 0 the first time per NPC per day; [−1,0,0,0] if that NPC's single retry is also put off | (none) | Small and capped. A lapse is never worse than Later. The NPC reconsiders alternatives. |
| **Brush off** an NPC approach (deliberate third action) | [−8,−4,0,0] (profile-scaled), once per NPC per day | (none) | Costs more than Later. Bounded; no re-approach by that NPC for that motive today. |
| Ending normally | 0 | | Leaving is always free. |
| Walking away mid-NPC-sentence (end during an unresolved NPC request) | [−2,0,0,0] | | Bounded. The NPC's need stays unresolved, with no phantom refusal (legacy). |

Rules:
- Positive deltas share the **existing 5C daily caps**. Conversation cannot grind relationships faster than shared work can. A second identical intent for the same pair on the same day records memory but applies **no** delta (5C "once per topic/day"). Different Connect intents in the same day apply at 100 %, then 50 %, then 25 %.
- **Trust from talk is small by design.** Trust is willingness to rely on someone's intentions. Words alone earn little of it. Fulfilled practical agreements (5D) and, later, kept commitments (5G) carry trust.
- Signed (negative) deltas use the existing signed interface of `SocialState.apply`, which already holds an independent negative budget per dimension at the same `CAPS [25,15,45,40]` per owner/subject/day. **Recommendation (OD7): 5E adds no new cap and no pre-clamp layer; negative deltas are capped per dimension per day by that existing budget.**
- **First impressions.** An accepted beat can be the first cue (`dialogue`, conf 400) under 5D rules. One first bonus ever per directed pair.
- **Roles.** Accepted `practical_request` keeps feeding organizer evidence exactly as in 5D. 5E adds **no** new role, so talking a lot does not make someone a leader. Recognition of a "social hub" or "strategist" waits for 5G evidence.
- **Opportunity cost (the real consequence).** While talking, both people are not working, not fetching water and not resting. Their condition keeps ticking (when the clock runs, §11). They can be **seen** together (§6.3). The spec treats this as the primary trade-off: time spent socialising versus being seen to contribute.

### 3.2 Responses available to the player (when an NPC speaks)

The player always chooses their own words. NPC questions never auto-disclose the human's state.
- Answer sincerely, from the player's own projection.
- Withhold ("I'd rather not say"). This creates a memory "declined to share", with no penalty unless the band is close and repeated.
- Deflect / change topic.
- Accept / decline / defer an NPC request.
- End.
- 5G will add explicit labelled bluff options (legacy shows "Bluff:" before fabrication). 5E has no fabrication.

## 4. NPC responses (listener evaluation)

### 4.1 Listener willingness

A private integer 0–1000, deterministic from:
- Listener → speaker affinity/trust/familiarity band.
- First-impression cue.
- Relevant roles (helper/provider recognised).
- Listener condition (urgent need → busy).
- Current activity interruptibility.
- Profile: `connections`, `likeability` (as social drive), `honesty` (disclosure), `paratend` (guardedness), `awareness`.
- Intent sensitivity (Connect < Read < Game Talk).
- Privacy mode (game talk in `open` reduces willingness).
- Phase context.

This mirrors the 5D willingness formula style (weighted, integer, stateless hash variation only). It has no name keys and reads no hidden values of the speaker.

### 4.2 Response vocabulary

| Response | Meaning | Memory |
|---|---|---|
| `engage` | Answers or reciprocates | Both own the beat |
| `brief` | Short, polite, closes soon (low band or busy) | Both own it; reduced delta (50 %) |
| `withhold` | "I'd rather not say" | Asker learns *that* they declined, not why |
| `deflect` | Changes subject | Asker learns nothing |
| `decline` / `defer` / `busy` | The NPC says no to the *player's* overture or request | No penalty |
| `leave` | Ends the exchange (urgent need, wrap-up, offence) | Exchange `left` |

An NPC answer to a read (`read_person:*`) is **an assessment from the NPC's own evidence**, phrased with its confidence ("I've seen him hauling wood twice today" vs. "Not sure, I haven't really seen"). It is never a global truth.

## 5. NPC approach motives, triggers and anti-spam limits

Adapt the legacy NpcInitiative lifecycle: **identified → seeking → travel/wait → invitation → consent → conversation → resolved / follow-up / deferred / declined / abandoned / expired**. Each NPC has **one active intention**. The private motive is stored separately from the spoken opener.

### 5.1 Motives in the 5E slice (all from the NPC's own projection)

| Motive | Trigger (owned state) | Typical target | Opener intent |
|---|---|---|---|
| `get_acquainted` | Same-tribe contestant with a first-impression record of `encounter` only, or familiarity < 150 | Nearby (physically present) people first | `get_to_know` |
| `bond` | Affinity ≥ 600 toward target and no beat with them today | Friend | `check_in` / `share_personal` |
| `gratitude` | Owned witnessed help from target (5C water/delivery benefiting owner or tribe) not yet thanked | Helper | `thank_for_help` |
| `share_news` | Owned *salient fresh* observation (§7): e.g., saw two tribemates leave together aside/walk, saw notable work. Relevant to a listener the NPC trusts (trust ≥ 550) and not the subject | Trusted listener ≠ subject | `share_observation` |
| `seek_read` (◐) | Owner has a low-information, high-salience person (frequently seen in private sightings; recognised organizer) and a trusted confidant | Confidant | `read_person:helping/close_with` |
| `practical` | Existing 5D feasibility (shortfall, water need) | Tribemate incl. human | `practical_request` |
| `comfort` (◐) | Target *visibly* struggling: observable cue only (resting while urgent hydration/energy shown by animation state that any bystander could see). Never hidden numbers. | Nearby | `encourage` |
| `game_feel` (◐) | Profile `alliances`/`bigmove` high, day ≥ 2, owner has ≥ 2 owned positive edges | Trusted, aside/walk | `play_style` / `if_we_lose` |

Motive scoring is a deterministic integer, built from:
- Motive salience: fresh evidence > stale; recency decays as in the 5C `confidence*0.8^age` table.
- Owner → target relationship.
- Personality: social drive from `connections`/`likeability`, `alliances` for game_feel, `honesty` for share_news.
- Condition.
- Opportunity: distance and availability now.
- Recency guards.

Candidate pool per evaluation: at most 6 listeners. Take 4 relationship-relevant ones plus up to 2 eligible unfamiliar people who are *physically nearby* (the legacy first-day fix), so nearby strangers can compete with remote friends. **The human is just another candidate. The human gets no bonus or penalty, and no special rules beyond explicit consent.**

### 5.2 When evaluation runs (triggers)

Evaluation runs only at existing semantic boundaries:
- Activity arrival or completion.
- Entering `waiting`.
- A new first-impression encounter.
- Receipt of a fresh owned memory or claim (event-driven, with a stamp so the same evidence never re-triggers after reload).

It never runs per frame and never as all-pairs, and there is no periodic omniscient chatter timer (legacy dropped it too).

### 5.3 Availability (approach never hijacks)

The initiator and target must both be awake, on land, not swimming, not carrying a load, not mid active harvest/gather action, not in urgent need (energy/hydration at or under the 5D threshold), not in another exchange, not travelling to an unrelated commitment, and not resting/sleeping. The NPC waits (bounded) for an *observably* imminent completion, or abandons. Target whereabouts come only from the NPC's owned sightings of the same day (legacy `locate()` rule). Live remote coordinates are not a planning source. Search is bounded: ≤ 2 common camp locations, ≤ 3 attempts. Then abandon or wait for a sighting. No teleport, no starting a conversation before actual arrival.

### 5.4 Cadence limits (anti-spam), proposed

| Limit | Value |
|---|---|
| Initiation attempts per NPC | ≤ 1 per 240 ticks (same as 5D); ≤ 4 started exchanges per NPC per sim day |
| NPC approaches **to the human** (all NPCs combined) | ≤ 1 pending invitation at a time; ≥ 480 ticks between invitations; ≤ 4 per sim day; none in the first 120 ticks after the human ended any exchange or brushed anyone off |
| Per directed pair | ≤ 1 approach per day per motive family; after a brush-off, no re-approach by that NPC for that motive that day; after Later, one retry ≥ 120 ticks later, then drop |
| Urgent bypass | Only `share_news` with *new* evidence may bypass routine recency, once per evidence item |
| NPC↔NPC exchanges per tribe | ≤ 2 concurrent; bounded per-day total (≈ tribe size × 2) as a perf guard, not as a script |
| Night | No new approaches during `night` period; dusk approaches only `bond`/`practical` |

Limits are per ruleset tuning constants and must be measured in the seed matrix (ACCEPTANCE.md NI9 report). If natural approaches are sparse, report it; do not inflate them.

### 5.5 Invitation and player agency

An NPC approach appears as an **inline, non-modal cue**: the NPC walks up and says the actual opener, then the player chooses one of **three actions**:

| Action | Meaning | Cost (NPC's edge toward the human; see §3.1) |
|---|---|---|
| **Talk now** | Accept; opens an exchange through the normal consent path | none |
| **Later** ("Give me a minute") | Defer; the NPC keeps the intention and may retry once | free the first time per NPC per day; small capped cost if that NPC's single retry is also put off. An unanswered invitation that lapses counts as Later and is never worse |
| **Brush off** | Explicit rejection | costs more than Later: `[−8, −4, 0, 0]` (profile-scaled), once per NPC per day, under the existing per-dimension negative daily caps |

Brush off is a deliberate, visually separate third action, never the default. A private opener may add **Walk somewhere quieter** only if the `walk` stretch is approved (OD5). The invitation never auto-accepts and never auto-opens a modal (legacy removed the 1.8 s auto-accept). It never interrupts the player's own active exchange, action, carry or swim.

**Recommendation (resolves the 10 s vs 20 s difference between earlier analyses): the invitation lapses after 80 ticks ≈ 20 real seconds** while co-present, or immediately if the player walks out of REACH+1 m. A lapse counts as Later, is never a worse penalty than Later, and is shown as a visible "moved on" note, never a silent removal. **In the accessible Held mode (§11) a pending invitation holds the clock and has no lapse**, so a slow reader is never penalised for reading the opener.

**Mapping to the approach card (UI_UX.md C5).** The card carries exactly the three actions above, with Brush off separated by a gap and divider. **Busy player:** NPCs do not approach a player who is carrying, harvesting or swimming (§5.3). They wait nearby for an observable completion, so the card appears after the action ends. A "peek chip" during the action is therefore only valid for an NPC *already waiting*, and it must not accept anything mid-action.

**Queueing:** one invitation at a time (§5.4). A second NPC with a motive waits physically and is never shown as an active second card. A "+N" badge may show visibly waiting people the player can actually see, never a hidden queue.

## 6. Consent and shared presence

### 6.1 Who can be in a conversation

- **5E: exactly two participants**, both same-tribe at the same camp location (cross-tribe contact stays unknown until a later phase creates legitimate exposure).
- Both must consent. Human consent is always an explicit choice. NPC consent is listener willingness (§4.1).
- Presence must hold at open **and at every beat** (§2.2).
- A third person who arrives does not join. They are a bystander (§6.3) and may wait for the participant they want. **Group conversations are an extension point** (§10).
- Either party can end at any time. The **End** option is always visible.

### 6.2 Privacy modes

| Mode | How | Effect |
|---|---|---|
| `open` | Talk where you stand (default for Connect/Camp) | Any bystander in range gets a sighting with mode `open` |
| `aside` | Both step ~2–3 m away from the nearest other person (semantic flag plus actual positions; no teleport) | Bystanders in range still get a sighting, with mode `aside`; stepping away from other people usually puts them out of range or out of LOS. Being seen "pulling someone aside" is itself information |
| `walk` (◐, **Recommendation: defer**, OD5) | Paired real travel to a known quieter anchor (well path, beach edge), using existing routes | Both absent from camp while away; seen leaving and returning together. Needs paired-travel rollback tests; not in the minimum slice |

The intent's `privacy_min` controls default offering. Game Talk and `share_observation` prompt for at least `aside`. The player may still choose `open`. That is a legitimate choice: in 5E the risk is being seen talking in the open about game topics, and, once the extension in Appendix A exists, being overheard.

### 6.3 Being seen (bystanders)

**Recommendation (OD2): 5E ships the reduced, privacy-safe version.** Bystanders learn *that* two people talked, never *what* was said. Overheard content (earshot tiers) and multi-hop hearsay are a documented extension point for a later phase (Appendix A) and are not part of the 5E slice or its acceptance criteria.

Computed at **each beat resolution**, for each same-camp, awake, non-participant bystander not locked in another exchange. Physical loaded camp uses the 5C trusted observation callback (actual positions, eye-ray LOS, facing cone ±70°, ≤ 1.5 m bypasses facing, 8 m limit). Offscreen camps use only the verified same anchor plus `SocialVisibility`, never routes or last-land.

| Bystander state at the beat | Result |
|---|---|
| ≤ 8 m from the nearest participant, clear LOS, inside the facing cone (or ≤ 1.5 m), awake, not swimming, not in another exchange | **Sighting**: "A and B were talking" with the mode (`open` or `aside`), tick and location. No content. |
| > 8 m, no LOS, asleep, swimming, absent, or in another exchange | nothing |

- No RNG. The legacy `overhearingChance` used `Math.random()`. 5E uses deterministic geometry evaluated at the beat, never retroactively.
- **A sighting is an owned memory** (new v9 record kind `seen_talking`, with participants, mode, tick, location). It is the evidence for `read_person:close_with` and for 5G suspicion. Repeated sightings of the same pair on the same day coalesce into one record with a count. **No relationship delta by default.** Interpretation is deferred, except an optional tiny familiarity +1 for the bystander → participants under existing caps.
- **Being seen is information.** Being seen "pulling someone aside" is itself a sighting (mode `aside`); that is the cost of a private chat in a small public camp.
- **The human is a bystander like anyone else.** An NPC↔NPC exchange the player stands near produces the same sighting rule, and the player simply sees the two characters talking in the world. Nothing about the content reaches the human, and there is no "you overheard!" banner.
- **Participants are not told who saw them**, in line with 5C's "no observer names returned to actor". A participant may *see* a bystander (that is their own sighting) and may choose `aside` next time.

### 6.4 Declining, leaving, interruption

- An NPC saying no to the player's request is free. On an NPC *approach*, Later is free or carries a small capped cost and Brush off costs more (§3.1, §5.5).
- When the presence check fails mid-exchange (someone walks off, falls asleep, enters water), the exchange becomes `left`. The pending beat doesn't resolve. If the departing party chose to walk away mid-request, the bounded rule in §3.1 applies. Otherwise there is no penalty.
- Urgent need: an NPC may leave politely ("I need water").
- Future camp-wide events (tree mail, challenge call) set the exchange to `interrupted` with no content.
- Save/suspend while an exchange is open: on restore the lock is released and the exchange closes as `interrupted`, with resolved beats kept and no reroll. This matches the multiplayer "talking locks are transient" contract in TECHNICAL_DESIGN.md. [AUDIT.md](AUDIT.md) §3.5 confirms and recommends ending the exchange on restore.

## 7. Information privacy: who knows what

### 7.1 Knowledge kinds (extend the 5C memory boundary; 5C reserved hearsay/inference but rejected creation)

| Provenance | Created by | Confidence (0–1000) |
|---|---|---|
| `participant` | Being in the beat | 1000 for what was *said* (not for its truth) |
| `physical` / `abstract` firsthand | 5C/5D observations and 5E sightings | existing |
| `told` | Hearing `share_observation` (or a person-read answer as an `assessment`) from the speaker, **one hop only** | f(speaker trust) |

`overheard` content and `told` claims relayed beyond one hop are reserved for a later phase (Appendix A).

**What was said ≠ what is true.** A claim stores `speaker`, `listener`, `subject`, `claim_kind` (one of `work_seen`, `help_seen`, `seen_talking`, `assessment`, and `hypothetical_game` only if that stretch is approved), `source_chain`, `confidence`, `detail level`, `day/tick`. Owned by the listener's bucket. **Bound: C = 24 claims per owner**, separate from the 96-memory ring (**Recommendation**; the design proposal of 48 doubled the v9 save bound, see [AUDIT.md](AUDIT.md) §5.3). Claim payloads are compact enums and ids, no free text. 5E creates only hop-1 claims (the chain holds the origin provenance and the speaker); the chain field is sized for up to 3 so the later relay extension needs no schema rewrite. Dedup by (origin event key, owner) so hearing the same story twice corroborates rather than duplicates.

### 7.2 How it spreads

Only through **actual utterances** (`share_observation`, read answers). There is no background diffusion, no tribe-wide broadcast, no relay of a told claim in 5E (the resolver rejects a `share_observation` whose payload is itself a told claim), and abstract camps follow the same rule, with no "everyone knows by dawn".

### 7.3 Reliability and effect (deterministic)

- **Told confidence**: `told = source_conf × trust_weight(listener→speaker) × 700/1000`. `trust_weight` maps trust 0–1000 → 0.4–1.0.
- **Corroboration**: an independent second teller about the same origin event raises confidence (max of the two + 100, capped at 900 for second-hand). Hearing the same teller again does not.
- **Effect on the listener's view of the subject** (owner decision OD9): a told work or help claim may shift the listener's *perceived contribution* of the subject at 30 % of the 5C firsthand vector (confidence-scaled), under a separate hearsay cap, proposed `[0, 0, 10, 0]` per owner/subject/day (affinity, trust, perceived contribution, familiarity). **Hearsay never moves trust in 5E.** Assessments ("I don't trust him") create no score change. They are retained for 5G interpretation. This keeps "absence of evidence ≠ evidence" and "no unseen credit" intact. A told claim is clearly second-hand, not owned witnessing.
- **Contradiction**: 5E's evidence is overwhelmingly positive or neutral, so contradictions are rare. The schema reserves `contradicts` links. A contradiction produces uncertainty (lower confidence on both), never a truth reveal (legacy).

### 7.4 Secrecy request (`keep_between_us`), stretch

`keep_between_us` is a stretch row (◐). If approved, an agreement records a secrecy expectation on the listener (`exchange_id`, `speaker`, scope = this exchange's claims). Because 5E has no relay, the expectation has **no behavioural effect yet**; it reserves the record so 5G (and the relay extension, Appendix A) can reduce the listener's willingness to share and detect breaches. Breach consequences are 5G. If the owner leaves the stretch off, nothing else in 5E changes.


### 7.5 No omniscience: hard rules

- NPC planning, option lists, templates and answers read only the owner's projection.
- No incoming scores, other owners' claims, private motives or willingness values appear in any player projection. `include_knowledge=false` hides all new records.
- The human sees their own claims with attribution ("Heard from X this morning"), never confidence numbers. The UI surface belongs to UI_UX.md and must respect the information mode.
- **Source chip vocabulary** (resolves UI_UX.md Q8):
  - `physical`/`abstract`/`participant`: "You saw this" / "You were there".
  - `seen_talking` sighting: "You saw A and B talking".
  - `told`: "X told you".
- **Relationship chips** may only use the player's own facts: "Haven't spoken yet", "You've talked", "You worked together", "You saw them help". Never the NPC's opinion of the player.
- Option presence must not leak (§2.3).
- Witness identity is never returned to an actor.
- Hearing about a person ≠ having met them. A told claim does not create a first impression or familiarity with the subject (legacy FirstDayExperience test).

## 8. How relationship context shapes dialogue

Each beat's line and the listener's response are chosen from **template sets keyed by**:

1. **Band** (private, per directed edge, never shown). Proposed bands:
   - `stranger`: no first impression.
   - `acquainted`: familiarity < 300.
   - `friendly`: affinity ≥ 600 and familiarity ≥ 300.
   - `close`: affinity ≥ 750, trust ≥ 650, familiarity ≥ 500.
   - `guarded`: trust ≤ 400 or any recent signed negative.
   - `tense`: affinity ≤ 350.
2. **Style** from catalog `style` plus attributes (`connections`, `likeability`, `honesty`, `paratend`, `aggression`, `alliances`). Adapt the legacy six gameplay styles' distinct openers as tone variants, **without name keys**.
3. **Context**: the shared current or just-finished activity ("Good haul on that bamboo"), time of day, condition, the first-impression cue ("We haven't really talked since the beach"), and recognised roles ("You've been on water duty all day").
4. **Variant**: stateless hash of (season seed, receipt id), so a resolved line is stable across replay and no season RNG is consumed.

Band affects more than wording:
- **Disclosure depth**: close bands answer reads with detail, while strangers say "Too early to tell".
- **Willingness** and **response type**: guarded → `brief`/`withhold` more often.
- **Effect magnitude**: praise from a `close` speaker lands +25 %, from a `stranger` −25 %. This reuses the cap, not more of it.
- **Tone of declines**.

Constraint: a line may only reference facts the speaker owns. Template slots are filled exclusively from the speaker's projection. A validator test renders every template with a projection-only context.

## 9. Phase gating for strategy talk

5E introduces a **phase-context provider**, a read-only function from authoritative season state. Until challenge/council systems exist it can only return camp-life values. Intents declare allowed phases.

| Phase context | Exists in 5E? | Allowed game talk | Framing / authenticity |
|---|---|---|---|
| `day1_arrival` (Day 1 after handoff) | yes | Connect, Camp; `play_style` ◐ allowed but carries an early-game risk modifier (listener trust −2 if the band ≤ acquainted) | Getting to know, being seen to work. Coming in hot on Day 1 is noticed. |
| `camp_life` (no challenge scheduled/known) | **yes (the only steady state in 5E)** | `if_we_lose` ◐ as **hypothetical only** | "If we ever lose…" Creates a `hypothetical_game` claim, no commitment, no ballot, no target list. |
| `pre_immunity` (a challenge is scheduled and not yet run) | no (Phase 6) | Hypothetical vote talk; preference *exploration*; still no commitments that bind a ballot | "If we lose tomorrow…" Legacy `PRE_CAMP_LABELS` copy pattern |
| `post_immunity_losing` (losing tribe before Tribal) | no (5G + 6) | Real targets, pitches, promises, conditions, backups, splits; negotiation | The scramble. Time is precious; plans form, flip and converge individually |
| `post_immunity_safe` (winning tribe) | no | Relaxed; future talk; no current vote | Bonding while the other tribe scrambles |
| `tribal_day` (deadline hours before council) | no (7) | Last checks, verification | Convergence is individual; nothing writes ballots except the Tribal system |
| `merge` / `individual` | no | Cross-tribe first impressions become legal; individual immunity; jury considerations | New exposure creates new first impressions, no inherited knowledge |

Rules:
- Disabled phases are never offered, and their resolvers reject.
- A `hypothetical_game` claim created in `camp_life` stays hypothetical forever. It never upgrades into a commitment when a real challenge later appears. 5G must re-ask.
- No 5E clock or countdown implies Tribal pressure (legacy test "a short camp clock does not imply Tribal pressure").

## 10. Extension points (reserved, not implemented)

| Extension | 5E reserves | Owner phase |
|---|---|---|
| **Group conversations** | `participants` array; per-listener independent responses; per-listener receipts | 5E+ / 5G |
| **Negotiation** | `exchange.checkpoint` slot: proposal history with statuses `pending/rejected/challenged/accepted/conditional/withdrawn`, bounded rounds (legacy ≤ 3 follow-ups, ≤ 2 counteroffers), attempted-argument keys | 5G |
| **Commitments and loyalty** | Commitment record shape (owner = speaker, audience, subject, condition, state); loyalty computed **per commitment** from kept/broken *as known by each owner* | 5G |
| **Deception** | `truth_mode` values `fabricated/bluff/cover`; speaker-private sincerity; explicit "Bluff:" labelling for the human | 5G |
| **Alliances** | `system:alliances` gate on rows; alliance membership is personal knowledge, never a global flag | 5G |
| **Delegation** | Motive adapter: an intention may carry a `task_ref` (legacy 15 purposes) | 5G |
| **Vote intent** | A separate owner-private preference model. Conversation receipts feed it only as *evidence*. **No ballot writer outside Tribal.** | 5G (model), 7 (ballot) |
| **Overheard content and multi-hop relay** | `source_chain` sized for 3 hops, `overheard` provenance, `detail` field (Appendix A) | later phase, likely with 5G |
| **Phase provider** | §9 contexts | 6 / 7 |
| **Idols** | Category hidden; `owned_claim` kind `idol_*` reserved | 5H |
| **Tribal questioning** | Questions built from owned claims and public events only | 7 |
| **Private walk** | `walk` privacy mode via paired travel | deferred (OD5): 5F or later |

Each extension enters through the registry, receipt and presence contract. None may introduce a second memory store, a group belief map or a vote shortcut.

## 11. Clock during conversations: recommendation (owner decision OD1)

**Current behaviour (merged v8, verified in source):** in standalone single-player, the whole local season clock **pauses** while the player has a conversation partner. See `tonsai/camp.gd` `set_paused(is_instance_valid(partner), …)` and `application/game_app.gd` `_physics_process`. Practical requests are allowed while paused. NPC↔NPC talk does not exist. In private multiplayer, the clock keeps running and talking locks are transient.

**Time scale:** 1 tick = 0.25 real s = 30 sim s (120×). One real minute of reading costs **2 sim hours**, about −4 hydration points (rate −2/h) and about 8 % of a 12-real-minute game day.

### 11.1 Reference options and the unified mode names

The drafts used letters A–D for the engineering policy `{k, charge_per_beat}`. This package uses **one set of names in every file**:

| Letter | **Mode name** (UI label) | Policy `{k, charge}` | Behaviour | v9 status |
|---|---|---|---|---|
| B | **Live** ("Live clock") | `{1, 0}` | The world keeps running at full rate during an exchange. Every chat costs work time and condition. | **Default** |
| D | **Held** ("Paused while reading") | `{0, 20}` | The world holds between beats; each resolved beat then runs a fixed **20 ticks** (10 sim minutes). Reading speed does not matter, but the opportunity cost remains, and per-beat bystander checks still run. | **Accessible mode** (setting) |
| C | **Relaxed** ("Relaxed ¼ clock") | `{¼, 0}` | The world runs at a quarter rate during an exchange (60 real s = 60 ticks). The loaded scene still animates at 1×; only game-time accrual slows. | **Optional**, owner decision |
| A | **Full pause** | `{0, 0}` | Today's v1–v8 behaviour. | **Unchanged for v1–v8 saves only; not offered in v9** |

| Mode | Gameplay | Authenticity | Accessibility / mobile |
|---|---|---|---|
| Full pause (today) | Talk is free, so farming is bounded only by caps. Strategy has no opportunity cost. | Breaks shared presence: nobody can see, approach or wait while the player talks, and NPC↔NPC talk freezes too. Contradicts 5E's core. | Best: read at any pace |
| Live | Every chat costs work time and condition, the authentic trade-off. Others can notice. | Best. Camp never stops, and being seen talking matters. | Reading penalty at 120×. Slow readers, dyslexic players and VoiceOver users pay in sim hours. |
| Relaxed | Reduced but real cost | The camp still looks alive. NPC arrivals can land "early" in game time, which is cosmetic. | Better, but still reading-speed dependent |
| Held | Predictable cost per beat | World freezes between beats | Good: removes reading speed from the equation |

### 11.2 Recommendation

- **Default: Live in camp life, in v9 only.** The owner leans toward a running clock, and the engineering analysis shows the policy is a few lines in `LocalGameSession` with no change to per-tick determinism ([AUDIT.md](AUDIT.md) §8).
- **Accessible mode: Held** (a setting; the owner chooses whether it defaults on; recommended default off, suggested once when text scale ≥ 130 %). Not today's unlimited pause, which would bring back free talk.
- **Relaxed ¼ is optional.** It costs nothing extra technically; offer it only if the owner wants a three-way "Live · Relaxed · Paused while reading" menu.
- **Switching is a behaviour change, not a fix.** It requires dialogue to stop calling `set_paused` (today that wipes every gathering route in every camp) and a per-exchange token instead of the global `expected_revision` fence (AUDIT §3.4, §8.4). It is gated by ruleset v9; **v1–v8 saves keep today's pause exactly.** Local play stays on v8 until the M3 gates pass, so no player sees the new clock before then.
- **Relief settings exist only in single-player;** a future online mode would have none.

**Mitigations whichever modes the owner picks:**
1. **Bounded, beat-paced exchanges.** At most 6 player beats, NPC line ≤ 18 words / 120 characters, choice ≤ 8 words / 40 characters. **Design for a realistic full chat of 60–100 real seconds**, not 20–40: reading alone takes about 11 s per beat at an average 238 wpm and about 17 s at 150 wpm (UI_UX.md §7.1). At Live that is roughly 2–3.4 sim hours (up to about 14 % of a game day); at Relaxed it is about 30–50 sim minutes; at Held it is exactly 6 × 10 = 60 sim minutes. The owner should see this cost explicitly (OD1).
2. **The accessibility setting** (Held), single-player only.
3. **No pressure UI in camp life.** No choice timer and no countdown tied to the exchange. The invitation lapse (§5.5) is the only timeout, and it is free or small.

For the **post-immunity scramble and the day of Tribal** (Phases 5G/6/7) this package leans toward Held-style act-to-advance in single player (legacy evidence: an always-running scramble clock "adds a mobile reading penalty" in the one phase where reading matters most). That is noted for those phases, not decided now.


## 12. Legacy 2025: adopt / adapt / drop

| Legacy element (cf894e57) | Disposition | Why |
|---|---|---|
| One semantic action receipt; resolve once; render/Back/reload never reroll (conversations/ARCHITECTURE.md) | **Adopt** | Matches Godot's receipt/journal contracts and 5C/5D replay guards |
| Catalog vs resolver separation + graph validator (missing/duplicate/unreachable fail) | **Adopt** | Gives expandability without dead menu items |
| Six categories; ~2–4 contextual suggestions above durable categories; subject picked only when missing | **Adapt** | Keep the structure. Add "Camp & Work" for 5B–5D activities. Hide Idols/Make a Move until backing systems exist. Layout per UI_UX.md. |
| 74 capabilities | **Adapt: subset** (~16 live rows; rest reserved/disabled) | Bible/brief: smallest authentic slice; no strategy/idol actions without 5G/5H/6 authority |
| Same resolver for player→NPC, NPC→NPC, NPC→player | **Adopt** | Parity; no human special-casing |
| Truth / hearsay / inference / fabrication distinct; source chains; contradictions create uncertainty | **Adopt the shape, phase it** | 5E: sincere + withheld + one-hop told claims. Relay and overheard content: Appendix A. Fabrication 5G. |
| Hearsay promise ≠ promise of the alleged voter; bluff never alters a ballot | **Adopt as invariants** (tests) | Principles 3 and 5 |
| Secrecy agreements; leak updates the leaker's private obligation only | **Adapt** (soft expectation record as a stretch in 5E, consequences with relay or 5G) | Needed for privacy realism; full breach logic needs claims maturity |
| CampInteraction overhearing via `Math.random` chance | **Drop RNG; 5E keeps sightings only** | Godot has real geometry/LOS; determinism required. The overheard / fragment tiers are an extension (Appendix A). |
| Gameplay-style adapters (Social Genius, Power Player, …) affecting decisions | **Adapt** | Use the catalog `style` and the 27 attributes via a verified adapter. Never name keys. |
| NpcInitiative lifecycle; one active intention; private motive ≠ spoken proposition | **Adopt** | Exactly the 5E approach model |
| ≤ 6 candidates with 2 nearby-unfamiliar slots (first-day fix) | **Adopt** | Prevents remote-friend bias and player bias |
| `locate()` from owned same-day sightings; bounded search (2 locations / 3 attempts); no live-coordinate shortcut | **Adopt** | No omniscience |
| Inline attention cue: Talk now / Give me a minute / Not right now; rude dismissal distinct; no auto-accept | **Adapt** (Talk now / Later / Brush off) | Consent and agency; one polite-decline and one rude variant merge into Later and Brush off |
| Private relocation as a real paired graph walk with rollback | **Adapt, defer** (`walk` via existing routes) | Godot has physical routes; deferred (OD5) |
| Pre-immunity motives from owned danger, contradictions, alliance opportunity | **Adapt subset** | 5E motives use owned 5C/5D evidence and sightings. Danger/alliance are 5G. |
| NpcNegotiation counterproposals, rounds, conditions, withdrawal | **Reserve** (checkpoint slot) | 5G. Its invariants are ported now as negative tests where they apply to 5E (hesitation ≠ agreement, unrelated reply never settles a proposal). |
| StrategicTask / delegation (15 purposes), ScrambleStrategy, convergence | **Defer to 5G** | Needs vote-intent and phase authority |
| Hybrid clock (pre-immunity runs; post-immunity act-to-advance) | **Adapt** (§11) | Live in camp life. Held-style act-to-advance is the accessible mode now and a candidate for the scramble. |
| Graph locations, DOM views, 600 s routine scramble invitation timer, 1.8 s auto-accept, hidden timers/chatter | **Drop** | Superseded (migration brief) |
| Bounded histories (conversation 100/owner, obligations 80, receipts 500) | **Adapt numbers to Godot save budget** | [AUDIT.md](AUDIT.md) §5.3 sizes these for the v9 cap (H = 24, C = 24, SG = 24, E = 8, R = 8) |
| Deterministic templates, no external AI | **Adopt** | $0, offline, deterministic |


## 13. Reconciliation of the design, engineering and UI/UX analyses, and compatibility notes

The three disciplines were analysed independently and then reconciled. Each row is a **studio recommendation**; the ones that need the owner are cross-referenced to OWNER_DECISIONS.md.

| # | Topic | Recommendation (rationale) | Owner decision |
|---|---|---|---|
| 1 | Overhearing and gossip scope | Reduced privacy-safe slice: being seen talking, one-hop told claims, no overheard content. Full earshot tiers and 3-hop relay are a documented extension (Appendix A). Rationale: smallest authentic privacy model, no new tier callback, smaller save, keeps 5D's "no overhearing" boundary; the legacy migration brief assigns full hearsay to 5E/5G, so the extension is reserved rather than dropped. | OD2 |
| 2 | Clock | Live default, Held accessible mode, Relaxed ¼ optional, full pause only for v1–v8 (§11). | OD1 |
| 3 | Claims bound | C = 24 per owner (not 48 or 16). Rationale: halves the v9 claim bound (≈ 230,889 → 115,545 escaped characters) with no loss for one-hop claims. | OD3 |
| 4 | Negative deltas | Capped per dimension per day by the **existing** `SocialState.apply` negative budgets (`CAPS [25,15,45,40]`). No new symmetric cap and no pre-clamp layer. | OD7 |
| 5 | Approach candidates | ≤ 6 per evaluation (4 relationship-relevant plus up to 2 physically nearby unfamiliar), not 8. | OD6 |
| 6 | Invitation lapse | 20 s (80 ticks), Held mode has no lapse (§5.5). | OD6 |
| 7 | Approach card | Three actions: Talk now, Later, Brush off. Later is free or small; Brush off costs more (§3.1, §5.5). | OD6, OD7 |
| 8 | Realistic chat length | Design for 60–100 s (§11.2). | OD1 |
| 9 | NPC initiative milestone | M3, after sightings, claims and the clock policy land. Local play stays on v8 until M3 passes. | OD4 |
| 10 | v9 save cap | `V9_MAX_BYTES` = 3,250,000; v1–v8 caps unchanged. | OD3, OD4 |
| 11 | Name-keyed replies | `CampSimulation.REPLIES` stays byte-identical for v1–v8. v9 uses personality templates (§8) for all intents, including the old `camp` topic. The `water` directions line is a map fact and can stay. | OD11 |
| 12 | Player lock during talk | No hard lock; the exchange ends if presence breaks (§2.2). The UI works either way. | OD8 |
| 13 | Writing limits | The stricter UI limits win: NPC line ≤ 18 words / 120 characters, choice ≤ 8 words / 40 characters, opener ≤ 14 words / 90 characters, ≤ 4 choices per list. | — |
| 14 | `walk` privacy mode | Defer (not in the minimum slice); `open` and `aside` only. | OD5 |
| 15 | Option leak | Adopt the engineering finding: the existing `practical_options` reveals the helper's route feasibility before the helper speaks. v9 availability depends only on the player's knowledge plus public camp facts; v8 behaviour is unchanged on v8. | — |

Compatibility notes retained from review:

1. **Name-keyed replies exist today.** `simulation/camp_simulation.gd` `REPLIES` maps specific contestant IDs to lines. That is flavour text, not behaviour, but it contradicts "no name-based scripting" for new content (row 11).
2. **5D excluded NPC→human approaches** ("future 5E may present explicit human consent"). 5E is where that changes, and only with the explicit consent UI in §5.5.
3. **5C barred negative score sources in gameplay.** 5E introduces the first ones (brush off, repeated prying, a flat joke, walking out mid-request, a repeated Later), all bounded and signed through `SocialState.apply`. Owner confirmation: OD7.
4. **Catalog legacy defaults** (`threat`, `suspicion`, `roles`, `teamPlayer` in `defaults`) must **not** be read by 5E. They are global hidden scalars from 2025 and would violate owned-knowledge rules.
5. **NPC↔NPC resolution.** Engineering resolves NPC↔NPC exchanges at semantic boundaries with a saved `hold` between beats (AUDIT §3.3). Sightings are evaluated at each beat.
6. **Catalog source of claims.** A told claim may come from any owned firsthand memory (work or help seen, seen talking) with detail fields; claim kinds stay compact enums (§7.1).


## 14. Smallest authentic 5E slice vs. later

**Minimum slice (recommended for approval, OD5):**
1. Exchange record + utterance receipts + per-beat presence revalidation; dyads only; End always available.
2. Data-driven intent registry + validator, with live rows: Connect (`check_in`, `get_to_know`/`share_personal`, `joke`, `encourage`/`comfort`, `thank_for_help`, `compliment_work`); Camp & Work (existing topics re-templated for v9, `what_needs_doing`, 5D `practical_request`); Read the Camp (`camp_mood`, `read_person:helping`, `read_person:close_with`); Talk About Someone (`share_observation`); the response set. About 16 live rows.
3. Relationship-band × style × context deterministic templates (v9), replacing name-keyed replies for v9.
4. NPC initiative lifecycle with motives `get_acquainted`, `bond`, `gratitude`, `share_news`, `practical`, applied identically to NPC↔NPC and NPC→human, with the §5.4 cadence limits (milestone M3).
5. Inline consent cue (Talk now / Later / Brush off); lapse = Later.
6. Privacy `open`/`aside`; deterministic `seen_talking` sightings only; the human is an ordinary bystander.
7. One-hop `told` claims, corroboration, hearsay cap on perceived contribution only.
8. Phase provider returning `day1_arrival`/`camp_life` only; every game-talk row disabled.
9. Clock policy per OD1 (§11): Live default, Held accessible mode.
10. v9 migration (no fabricated history), save/replay determinism, projections with no leaks.

**Stretch (◐, off by default; owner choice):** `read_person:trust`, `ask_source`, `spend_time`, `keep_between_us`, `walk` privacy, `comfort` motive, `play_style`/`if_we_lose` hypotheticals with the `game_feel` motive, optional Relaxed ¼ clock.

**Later:** overheard content tiers and multi-hop relay (Appendix A); group conversations; negotiation, commitments, loyalty, deception, alliances, delegation, vote intent (5G); idols (5H); real pre/post-immunity gating (6); Tribal questioning and ballots (7); merge exposure.

## 15. Open questions for the owner

All open owner questions are numbered OD1–OD14 in [OWNER_DECISIONS.md](OWNER_DECISIONS.md), each with the studio recommendation and its rationale. Owner iPhone acceptance for 5A–5D and 5E remains OUTSTANDING (OD14).

## Appendix A. Deferred extension: overheard content and multi-hop relay (not in 5E)

**Status: documented extension point, not implemented, not budgeted in the 5E acceptance criteria.** It is the design the three-discipline analysis preserved when the owner-facing recommendation (OD2) chose the reduced privacy-safe slice. A later phase (most likely alongside 5G) may adopt it unchanged or tuned. It must enter through the registry, receipt and presence contract (§10) and may not add a second memory store.

### A.1 Earshot tiers (replaces the single sighting rule of §6.3)

| Distance from nearest participant (LOS ok) | `open` | `aside` | `walk` |
|---|---|---|---|
| ≤ 4 m (facing not required ≤ 1.5 m) | **Overheard**: full beat content as an `overheard` claim | ≤ 2 m only: overheard. Otherwise **fragment** | only actual bystanders at destination, same table |
| 4–6 m | **Fragment**: knows *who* talked and the **subject's name** if a person subject was mentioned, not the content | **Sighting** only | — |
| 6–8 m | **Sighting**: "A and B were talking (open / aside)" | Sighting | Sighting of departure/return together |
| > 8 m, no LOS, asleep, swimming, absent | nothing | nothing | nothing |

- Deterministic, no RNG. Optional modifiers: loud work (chopping) shrinks the fragment band by 1 m, and listener `awareness` ≥ 8 extends it by 1 m.
- `overheard` provenance confidence: overheard full 0.8× told; fragment subject-only, 300.
- The human receives exactly the same tier as an NPC at the same position, through the normal speech presentation, with no banner. Engineering would add a trusted callback that returns a tier, bound and cleared like the existing observers.

### A.2 Relay, distortion and corroboration across up to 3 hops

- **Hop confidence**: `told = source_conf × trust_weight(listener→speaker) × 700/1000`. Maximum 3 hops. Beyond that it is not shareable.
- **Distortion only loses detail, never invents.** At hop 2, quantities drop ("brought a lot of wood" → "brought wood"). At hop 2+, time coarsens ("this morning" → "earlier"). At hop 3, the origin attribution may collapse to "someone said". Deterministic by hop. **Fabrication is a deliberate act (5G `truth_mode`), never noise.**
- Adds the `share_heard` intent, source-chip vocabulary for hop ≥ 2 ("X heard it from someone") and `overheard` ("You overheard this"; fragment: "You heard your/their name"), and gives `keep_between_us` a behavioural effect (reduced willingness to share covered claims, private breach record on the leaker).
- Its acceptance criteria (hop limit and distortion, overheard tiers, secrecy breach, AS7 gossip degrades, AS10 overheard by the player, the distortion property test) are kept in ACCEPTANCE.md Appendix B so the extension can be adopted without rediscovery.
