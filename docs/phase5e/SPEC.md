# Phase 5E — Contextual Conversations and Autonomous Social Initiative (design)

Status: **approved design for Phase 5E milestones M1–M3 (implemented on `phase5e-spec`; owner iPhone acceptance OUTSTANDING).** The owner approved implementation on Dec 1, 2026 with final decisions OD1–OD14, recorded in [OWNER_DECISIONS.md](OWNER_DECISIONS.md) and applied throughout this file. Those decisions override earlier recommendations. Numbers remain initial tuning proposals, centralised for adjustment after playtesting, not owner-final balance. Normal local play stays on ruleset v8 until every M3 gate passes **and** the owner explicitly authorises v9 (OD4). **Owner iPhone acceptance for 5A, 5B.1, 5B.2, 5B.3, 5C, 5D and 5E is OUTSTANDING (OD14) and is not assumed anywhere in this package.**

**Status labels used for every item in this package:**

| Label | Meaning |
|---|---|
| **implemented** | Exists on `main` today (ruleset v7/v8) |
| **approved** | Required deliverable of Phase 5E M1–M3; not yet built |
| **reserved extension** | Not built in 5E; the data shape, hook or gate is reserved so it can be added without rework |
| **future required** | An owner-required gameplay feature scheduled for a later phase (see [the roadmap](../design/PHASE_5_ROADMAP.md)); it must not silently drop off the plan |
| **unresolved** | An open design or tuning question; listed in §15 |

The permanent, platform-neutral conversation requirements are recorded in [GAME_DESIGN_BIBLE.md](../design/GAME_DESIGN_BIBLE.md); this spec scopes the slice of them that 5E builds and reserves the rest.

Baseline: sunsetseast/SurvivorIslandGodot `main` 8568992c1d1d90ea0c67ddda02530bfac0bb38ef (merged PR #26 documentation refresh, on top of the 5D v8 merge #25). Legacy reference, read-only: sunsetseast/SurvivorIsland2025 @ cf894e578d77fce1e588d793dfc8d14f61ec7628.
Godot 4.7.2, typed GDScript, Compatibility renderer, iPhone landscape, single-player first, $0, no LLM or network dependency. Read AGENTS.md and use survivor-implement / survivor-qa.

Package map (one discipline per file; no file restates another's numbers without a link):
- **SPEC.md** (this file, design): semantics, what a conversation *means*, who may take part, what each party learns, what changes.
- [AUDIT.md](AUDIT.md) (engineering): architecture, v9 save and size budget, determinism, performance, risks, test plan.
- [UI_UX.md](UI_UX.md) (UI/UX): overlay and approach-card layout, components, theme fit, assets, clock accessibility, preview plan.
- [ACCEPTANCE.md](ACCEPTANCE.md): numbered acceptance criteria, scenarios, negative tests, and the regression requirements with exact existing check counts.
- [MILESTONES.md](MILESTONES.md): M1/M2/M3 scope, exit criteria and acceptance mapping.
- [OWNER_DECISIONS.md](OWNER_DECISIONS.md): the owner's final decisions OD1–OD14.
- [CHECKPOINT.md](CHECKPOINT.md): planning status, implementation not started, device acceptance outstanding, follow-ups.


## 0. Purpose and non-negotiable principles

Make camp talk feel like Survivor. People seek each other out for reasons they actually hold. Conversations happen somewhere real and can be seen. What is said reaches only the people who heard it, and then travels imperfectly. Relationships colour every exchange. The player is one contestant among eighteen, not the protagonist NPCs orbit.

Principles (each has a negative test in [ACCEPTANCE.md](ACCEPTANCE.md) §4):

1. **No name-based scripting.** Behaviour, lines and outcomes derive from catalog attributes/style, owned evidence and context, never from contestant identity. (Note: today's `CampSimulation.REPLIES` is keyed by contestant ID; see §13 row 11.)
2. **No omniscient information.** Every option, NPC decision and line is computed from the speaker's own projection (owned memory, claims, first impressions, roles, condition), never from global truth or another owner's state.
3. **A proposal is not a ballot or an order.** Nothing in 5E writes, reserves or predicts a vote. Vote-related speech is recorded as speech. Verbal agreement is not compliance, a promise is not irrevocable, and an expressed intention is not a final ballot.
4. **Pre-immunity vote talk is hypothetical.** Until a real challenge/immunity authority exists (Phase 6), every strategic utterance is framed "if we lose…" and creates no commitment.
5. **Loyalty is commitment-specific.** It is not trust under another name. 5E creates no loyalty value; it reserves the commitment record shape for 5G.
6. **Authenticity beats player-centric scripting.** NPCs talk to each other at least as readily as to the human (OD6). The human gets no special candidate weight, no guaranteed approach and no plot beats, and can be a contestant only, never a commander.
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
- **No hard lock (approved, OD8).** Today the player is locked in place and the stick is hidden during talk. In v9 the player may keep moving; the exchange simply ends as `left` if presence breaks, and the UI shows a "Stay close" hint (UI_UX.md §2.2). This is also what lets `aside` use real positions.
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

Categories adapt the legacy six (Connect / Read the Game / Make a Move / Relationships / Idols & Advantages / Talk About Someone). Every row carries one of the status labels above. A **contextual suggestion** layer (about 2–4 entries computed from the player's own projection) sits above the durable categories and never replaces them.

| Category | Intent (id) | Subject | Status | Notes |
|---|---|---|---|---|
| **Connect** | `check_in` "How are you holding up?" | none | approved | Universal ice-breaker. Low stakes. |
| | `get_to_know` "Tell me about yourself" / `share_personal` | none | approved | Builds familiarity fastest. Disclosure depth follows the band. |
| | `joke` | none | approved | Can fall flat. The outcome depends on the *listener's* profile and band. |
| | `encourage` / `comfort` | none | approved | Stronger when the listener's own condition is actually low (the listener's state, legitimately theirs). |
| | `thank_for_help` | owned_memory (witnessed help *to the speaker* or tribe) | approved | Requires an owned 5C delivery or water observation of the listener. Cannot thank for unseen help. |
| | `compliment_work` | owned_memory (witnessed labour or production) | approved | Grounded praise only. |
| | `spend_time` (keep working side by side) | none | approved (OD5) | Pairs with a shared activity; see §2.4. |
| **Camp & Work** | existing `camp` / `water` topics | camp_topic | implemented (v1–8); approved (v9 re-templated, OD11) | Preserved verbatim for v1–8 (§13). |
| | `practical_request` (materials / water) | need | implemented (5D); approved (reachable from NPC→human approaches with explicit consent) | Unchanged semantics. |
| | `what_needs_doing` | need | approved | Speaker answers from *their* known tribal needs (public camp state they can see) |
| **Read the Camp** | `camp_mood` | none | approved | Answered from the speaker's own recent evidence and relationship summary, as an *assessment*. |
| | `read_person:helping` "Are they pulling their weight?" | person | approved | Answer from the speaker's owned work evidence and roles. "Haven't seen much" ≠ "lazy" (absence of evidence is not evidence). |
| | `read_person:close_with` "Who are they close with?" | person | approved | Answer from the speaker's owned **sightings** (§6.3), never from hidden affinity. |
| | `read_person:trust` "Do you trust them?" | person | approved (OD5) | Speaker's own opinion, deliberately coarse; can be withheld or deflected. Tone reflects the band, never numbers. |
| | `read_person:dangerous` / `name_mention` / `working_with` | person | future required | Needs claims about strategy and the vote-intent model (5G). |
| **Talk About Someone** | `share_observation` "I saw X …" | owned_memory | approved | Turns a firsthand memory into the listener's one-hop *told* claim (§7). |
| | `ask_source` "Who told you?" | owned_claim (the speaker's own claim heard from the listener) | approved (OD5) | One hop only in 5E; the listener may answer or protect the source (§2.4). |
| | `share_heard` "Y told me …" | owned_claim | future required | Second-hand relay (OD2); deferred with the relay extension (Appendix A). |
| **Relationships** | `keep_between_us` (privacy request) | exchange | approved (OD5) | Establishes a **limited social expectation** only (§7.4); implies no complete secrecy, alliance or commitment system. |
| | `clear_the_air` / `apologize` / `confront` | owned incident | future required | Needs owned negative incidents. 5E creates only the bounded negatives of §3.1. |
| | `alliance`, `loyalty` | | future required | 5G |
| **Game Talk (Make a Move)** | `play_style` "How do you want to play this?" | none | reserved extension | Hypothetical-only row, deferred by OD5. |
| | `if_we_lose` "If we lose, who'd be vulnerable?" | none / person | reserved extension | Deferred by OD5. If later enabled it is always hypothetical (§9) and creates a spoken-hypothetical claim only. |
| | `pitch`, `ask_vote`, `promise`, `conditional`, `withdraw`, `backup`, `split`, `decoy`, `bluff`, `delegate`, `bring`, `deal`… | | future required | 5G, gated on `system:vote_intent` and a real post-immunity phase |
| **Idols & Advantages** | all legacy idol rows | | future required | 5H. The category is hidden entirely until an idol system exists. |
| **Response-only** | `reply_accept`, `reply_decline`, `reply_defer`, `reply_withhold`, `reply_deflect`, `ask_why` | | approved | The listener's responses (§4.2) |

**Option generation (no leaks).** The offered set, about 2–4 contextual suggestions above the categories (legacy pattern), is computed from the **human's** own projection only. The person picker lists only contestants the human has a first-impression record for. Memory pickers list only the human's owned records. An option's presence or absence must never reveal hidden state. For example, `thank_for_help` appears because *the player* witnessed help, never because the NPC secretly helped.

**Disabled vs hidden options** (resolves UI_UX.md Q7). An option may appear *disabled with a reason* only when the reason comes from the player's own or public state: "You're carrying something", "They're asleep", "You haven't seen them help". If the reason would derive from anything not owned by the player (the NPC's opinion, a hidden memory, another owner's state), the option is **hidden**. Game Talk in the `open` is **never disabled**. Instead the presence chip ("Others nearby can see you talking") warns the player, and choosing it is a legitimate risk.

**Writing limits** (the stricter UI_UX.md §7.4 limits win, because they drive the dock layout): NPC line ≤ 18 words / 120 characters, choice ≤ 8 words / 40 characters, opener ≤ 14 words / 90 characters, ≤ 4 choices visible per beat (contextual suggestions plus category entry), no information shown only momentarily.

**Expansion rule.** A future phase adds rows plus resolvers plus tests, and flips `enabled_in`. It never adds a code path that bypasses the registry, the receipt or the presence check.

### 2.4 Opportunities, follow-ups and no dead ends (approved)

**Opportunity registration (approved).** Conversation relevance comes from events and information the participants actually know, not from a fixed topic list. A gameplay system registers an *opportunity* by emitting a typed record (event kind, subject, owner(s) who legitimately know it, salience, expiry); the registry's rows declare which opportunity kinds they consume through `requires`. In 5E the only producers are existing owned evidence: witnessed work, help and delivery, sightings, told claims, unresolved requests and previous exchanges. Later systems (arguments, challenge performances, broken promises, rumours, idol discoveries, upcoming Tribal) plug in as new producers and new rows with no change to the engine (§10).

**Follow-ups and memory of previous topics (approved).** Each resolved beat records its intent, subject and stance in the participants' history. The next opener and the follow-up suggestions read that history, so a pair does not restart the same subject ("We covered that earlier"), unresolved items are offered again, and an answer can refer back ("Like I said about the water run"). A repeated identical intent is acknowledged rather than replayed.

**Every live row is complete (approved).** Each row must define, in data: its listener responses (§4.2), its consequence (a score vector, a memory or claim, an expectation, or an explicit "none"), at least one follow-up or topic change, and an exit. Refusals and an NPC ending the conversation are legitimate outcomes, but an option with no resolver, an unreachable state, an invalid transition or a screen with no way out is a defect. CM1 and CM8 validate this automatically.

**The four OD5 additions, in full:**

| Intent | Listener responses | Consequence | Follow-up / exit |
|---|---|---|---|
| `read_person:trust` | `engage` (coarse, from the speaker's own evidence: "I haven't seen a reason not to", "Not sure yet"), `withhold`, `deflect`, `brief` | Asker gains an `assessment` claim (owned by the asker, said by the speaker); a prying cap applies (§3.1) | "Why do you say that?" (`ask_why`), ask about another person, change topic, End |
| `ask_source` | `engage` (names the teller or says they saw it themselves), `withhold` (protects the source), `deflect`, `brief` | Asker learns the one-hop source or that it was withheld; an asker who pushes after a withhold is a prying case | Ask what exactly they saw, change topic, End |
| `spend_time` | `engage` (works alongside for a bounded span), `busy`, `decline` | Both stay present for the span; small familiarity and affinity vector (§3.1); both can be seen working together; no production credit is created by talking | Chat while working (Connect intents), stop early, End |
| `keep_between_us` | `engage` (agrees), `hedge` ("I'll try, but I can't promise"), `decline` ("Don't tell me anything you don't want repeated") | A limited social expectation record (§7.4); never a commitment | "Thanks", say what it is, change topic, End |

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
| `keep_between_us` agreed | [2,4,0,2] (`hedge` [1,1,0,1]; `decline` 0) | (none) | Records a limited social expectation (§7.4) |
| `spend_time` accepted, per completed span | [3,0,0,8] | [3,0,0,8] | Once per pair per day under the shared daily caps |
| `ask_source` answered / withheld | [0,1,0,2] / 0 | [1,0,0,2] | A withheld answer is not penalised once; repeated pushing counts as prying |
| `if_we_lose` / `play_style` (reserved extension, not live) | [0,±3,0,4] | (none) | Reserved vector: trust ± by listener `risk`/`paratend` vs. speaker openness; early heavy game talk can cost trust (§9) |
| **Later** on an NPC approach ("Give me a minute"), or an invitation that lapses | 0 the first time per NPC per day; [−1,0,0,0] if that NPC's single retry is also put off | (none) | Small and capped. A lapse is never worse than Later. The NPC reconsiders alternatives. Repeated Later or Brush off also lowers that NPC's *willingness to approach* the player (§5.4, OD6); that is a behaviour effect, not a further score penalty. |
| **Brush off** an NPC approach (deliberate third action) | [−8,−4,0,0] (profile-scaled), once per NPC per day | (none) | Costs more than Later. Bounded; no re-approach by that NPC for that motive today. |
| Ending normally | 0 | | Leaving is always free. |
| Walking away mid-NPC-sentence (end during an unresolved NPC request) | [−2,0,0,0] | | Bounded. The NPC's need stays unresolved, with no phantom refusal (legacy). |

Rules:
- Positive deltas share the **existing 5C daily caps**. Conversation cannot grind relationships faster than shared work can. A second identical intent for the same pair on the same day records memory but applies **no** delta (5C "once per topic/day"). Different Connect intents in the same day apply at 100 %, then 50 %, then 25 %.
- **Trust from talk is small by design.** Trust is willingness to rely on someone's intentions. Words alone earn little of it. Fulfilled practical agreements (5D) and, later, kept commitments (5G) carry trust.
- Signed (negative) deltas use the existing signed interface of `SocialState.apply`, which already holds an independent negative budget per dimension at the same `CAPS [25,15,45,40]` per owner/subject/day. **Approved (OD7): negative consequences are contextual, proportional and bounded. 5E adds no new cap and no pre-clamp layer, and no penalty may punish legitimate player agency (declining, leaving, withholding) or reward repetitive grinding.**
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

## 5. NPC approach motives, triggers and cadence

Adapt the legacy NpcInitiative lifecycle: **identified → seeking → travel/wait → invitation → consent → conversation → resolved / follow-up / deferred / declined / abandoned / expired**. Each NPC has **one active intention**. The private motive is stored separately from the spoken opener.

### 5.1 Motives in the 5E slice (approved; all from the NPC's own projection)

| Motive | Trigger (owned state) | Typical target | Opener intent |
|---|---|---|---|
| `get_acquainted` | Same-tribe contestant with a first-impression record of `encounter` only, or familiarity < 150 | Nearby (physically present) people first | `get_to_know` |
| `bond` | Affinity ≥ 600 toward target and no beat with them today | Friend | `check_in` / `share_personal` |
| `gratitude` | Owned witnessed help from target (5C water/delivery benefiting owner or tribe) not yet thanked | Helper | `thank_for_help` |
| `share_news` | Owned *salient fresh* observation (§7): e.g., saw two tribemates leave together aside/walk, saw notable work. Relevant to a listener the NPC trusts (trust ≥ 550) and not the subject | Trusted listener ≠ subject | `share_observation` |
| `seek_read` (reserved extension) | Owner has a low-information, high-salience person (frequently seen in private sightings; recognised organizer) and a trusted confidant | Confidant | `read_person:helping/close_with` |
| `practical` | Existing 5D feasibility (shortfall, water need) | Tribemate incl. human | `practical_request` |
| `comfort` (reserved extension) | Target *visibly* struggling: observable cue only (resting while urgent hydration/energy shown by animation state that any bystander could see). Never hidden numbers. | Nearby | `encourage` |
| `game_feel` (reserved extension) | Profile `alliances`/`bigmove` high, day ≥ 2, owner has ≥ 2 owned positive edges | Trusted, aside/walk | `play_style` / `if_we_lose` |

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

### 5.4 Cadence (approved, OD6)

**No fixed daily maximum on approaches, and no rigid global cooldown.** The earlier per-day caps and the global 480-tick spacing between invitations are removed. Cadence is an emergent result of individual motives, bounded by availability and by individual, context-sensitive cooldowns.

| Element | Rule |
|---|---|
| **Balancing target** | A configurable target of about **3–4 meaningful NPC→player approaches per ordinary camp day** (an "ordinary camp day" has no challenge or Tribal pressure). It is a **balancing target, not a quota**: the system never forces, schedules or fabricates an approach to hit it, and legitimately quiet days are reported, not corrected. |
| **Emergence** | An approach arises from the NPC's own personality, relationships, proximity, motivation, social need, recent events, owned knowledge, unresolved conversations and circumstances (§5.1). Distinct motives can justify more frequent approaches, so a day with many motives may exceed the target. |
| **Individual cooldowns** | Each NPC has its own spacing between initiations, derived from its social drive, current motive, relationship to the target, recency of last exchange with that target and any unresolved item. The 5D 240-tick spacing is the proposed base for the tuning curve, not a flat rule. Same pair and same motive is suppressed until new evidence, an unresolved item or enough time exists, not by a daily count. |
| **Urgency bypass** | Urgent circumstances (fresh credible evidence the listener should hear, a practical shortage, an NPC in visible distress) may bypass ordinary cooldowns, once per evidence item. |
| **Repeated rejection** | Each Later, lapse or Brush off lowers that NPC's willingness to approach that person for that motive, recovering with elapsed days and new circumstances. A well-liked, high-social-drive NPC recovers faster than a guarded one. |
| **One active player invitation** | At most one pending invitation to the human at a time. A second NPC waits physically (§5.5). |
| **Anti-intrusion** | No approach to anyone carrying, harvesting, swimming, resting, in urgent need or already in an exchange (§5.3). No new approaches at `night`; dusk approaches only `bond` / `practical`. Repetitive or meaningless approaches are prevented by the recency and rejection rules above, not by an artificial activity ceiling. |
| **NPC↔NPC** | Exactly the same lifecycle, motives and cooldown rules, and equal in importance. Concurrency is bounded only by physical availability; if engineering adds a performance guard it is reported whenever it binds. |
| **Scramble headroom** | Every cadence parameter is a function of a phase-supplied activity profile (camp life in 5E). Later post-immunity scrambles will supply a higher-activity profile through the phase provider (§9) without a new cadence system. |
| **Tuning and evidence** | All parameters live in one centralised tuning resource. Multi-seed distribution reports (ACCEPTANCE NI9) cover approach frequency, motives, repetition, NPC↔NPC activity, social variability and legitimate low-activity circumstances. |

### 5.5 Invitation and player agency

An NPC approach appears as an **inline, non-modal cue**: the NPC walks up and says the actual opener, then the player chooses one of **three actions**:

| Action | Meaning | Cost (NPC's edge toward the human; see §3.1) |
|---|---|---|
| **Talk now** | Accept; opens an exchange through the normal consent path | none |
| **Later** ("Give me a minute") | Defer; the NPC keeps the intention and may retry once | free the first time per NPC per day; small capped cost if that NPC's single retry is also put off. An unanswered invitation that lapses counts as Later and is never worse |
| **Brush off** | Explicit rejection | costs more than Later: `[−8, −4, 0, 0]` (profile-scaled), once per NPC per day, under the existing per-dimension negative daily caps |

Brush off is a deliberate, visually separate third action, never the default. A private opener may add **Walk somewhere quieter** only once the `walk` privacy mode (reserved extension, §6.2) exists. The invitation never auto-accepts and never auto-opens a modal (legacy removed the 1.8 s auto-accept). It never interrupts the player's own active exchange, action, carry or swim.

**Provisional default (resolves the 10 s vs 20 s difference between earlier analyses; OD12 provisional UI defaults): the invitation lapses after 80 ticks ≈ 20 real seconds** while co-present, or immediately if the player walks out of REACH+1 m. A lapse counts as Later, is never a worse penalty than Later, and is shown as a visible "moved on" note, never a silent removal. **In the accessible Held mode (§11) a pending invitation holds the clock and has no lapse**, so a slow reader is never penalised for reading the opener.

**Mapping to the approach card (UI_UX.md C5).** The card carries exactly the three actions above, with Brush off separated by a gap and divider. **Busy player:** NPCs do not approach a player who is carrying, harvesting or swimming (§5.3). They wait nearby for an observable completion, so the card appears after the action ends. A "peek chip" during the action is therefore only valid for an NPC *already waiting*, and it must not accept anything mid-action.

**Queueing:** one active invitation at a time (§5.4). A second NPC with a motive waits physically and is never shown as an active second card. A "+N" badge may show visibly waiting people the player can actually see, never a hidden queue.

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
| `walk` (reserved extension, deferred by OD5) | Paired real travel to a known quieter anchor (well path, beach edge), using existing routes | Both absent from camp while away; seen leaving and returning together. Needs paired-travel rollback tests; not in the 5E slice |

The intent's `privacy_min` controls default offering. Game Talk and `share_observation` prompt for at least `aside`. The player may still choose `open`. That is a legitimate choice: in 5E the risk is being seen talking in the open about game topics, and, once the extension in Appendix A exists, being overheard.

### 6.3 Being seen (bystanders)

**Approved (OD2): 5E ships the reduced, privacy-safe version.** Bystanders learn *that* two people talked, never *what* was said. **Overhearing, partial fragments, multi-hop rumours, information distortion, secrecy agreements and breaches, deliberate deception, and provenance and credibility evaluation are required future features, not optional extras** (status: future required). Appendix A specifies their staged introduction and 5E preserves their extension points.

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

`overheard` content and `told` claims relayed beyond one hop are **future required** (Appendix A); the schema reserves them.

**What was said ≠ what is true.** A claim stores `speaker`, `listener`, `subject`, `claim_kind` (one of `work_seen`, `help_seen`, `seen_talking`, `assessment`, and `hypothetical_game` only once the reserved game-talk rows exist), `source_chain`, `confidence`, `detail level`, `day/tick`. Owned by the listener's bucket. **Bound: C = 24 claims per owner**, separate from the 96-memory ring (provisionally approved with the v9 bounds, OD3; the design proposal of 48 doubled the v9 save bound, see [AUDIT.md](AUDIT.md) §5.3). Claim payloads are compact enums and ids, no free text. 5E creates only hop-1 claims (the chain holds the origin provenance and the speaker); the chain field is sized for up to 3 so the later relay extension needs no schema rewrite. Dedup by (origin event key, owner) so hearing the same story twice corroborates rather than duplicates.

### 7.2 How it spreads

Only through **actual utterances** (`share_observation`, read answers). There is no background diffusion, no tribe-wide broadcast, no relay of a told claim in 5E (the resolver rejects a `share_observation` whose payload is itself a told claim), and abstract camps follow the same rule, with no "everyone knows by dawn".

### 7.3 Reliability and effect (deterministic)

- **Told confidence**: `told = source_conf × trust_weight(listener→speaker) × 700/1000`. `trust_weight` maps trust 0–1000 → 0.4–1.0.
- **Corroboration**: an independent second teller about the same origin event raises confidence (max of the two + 100, capped at 900 for second-hand). Hearing the same teller again does not.
- **Effect on the listener's view of the subject** (owner decision OD9): a told work or help claim may shift the listener's *perceived contribution* of the subject at 30 % of the 5C firsthand vector (confidence-scaled), under a separate hearsay cap, proposed `[0, 0, 10, 0]` per owner/subject/day (affinity, trust, perceived contribution, familiarity). **Hearsay never moves trust in 5E.** Assessments ("I don't trust him") create no score change. They are retained for 5G interpretation. This keeps "absence of evidence ≠ evidence" and "no unseen credit" intact. A told claim is clearly second-hand, not owned witnessing.
- **Contradiction**: 5E's evidence is overwhelmingly positive or neutral, so contradictions are rare. The schema reserves `contradicts` links. A contradiction produces uncertainty (lower confidence on both), never a truth reveal (legacy).

### 7.4 Secrecy request (`keep_between_us`), approved (OD5)

`keep_between_us` establishes a **limited social expectation only**. The listener may agree, hedge or decline (§2.4). On agreement or hedge the game records an expectation on the listener (`exchange_id`, `speaker`, scope = this exchange's claims). It does not imply complete secrecy, an alliance, a commitment or any strategic system. In 5E its effects are social and conversational: the small vector in §3.1, the listener's later dialogue and follow-ups can refer to it, and the record is visible to the listener's own future decisions as owned context. Because 5E has no relay, it cannot yet change how information spreads. The record reserves exactly what later work needs (OD2): reduced willingness to share covered claims, private breach detection on the leaker, and the speaker learning of a breach only through owned evidence, as suspicion rather than proof. Those effects are **future required**; a breach is never a commitment violation and never touches loyalty or trust directly in 5E.

### 7.5 No omniscience: hard rules

- NPC planning, option lists, templates and answers read only the owner's projection.
- No incoming scores, other owners' claims, private motives or willingness values appear in any player projection. `include_knowledge=false` hides all new records.
- The human sees their own claims with attribution ("Heard from X this morning"), never confidence numbers, and only inside existing conversation context. A dedicated knowledge-review surface is deferred until the character interface redesign (OD10); 5E must nevertheless keep the underlying owned records complete enough to support it, and no normal interface may expose hidden NPC information.
- **Source chip vocabulary** (resolves UI_UX.md Q8):
  - `physical`/`abstract`/`participant`: "You saw this" / "You were there".
  - `seen_talking` sighting: "You saw A and B talking".
  - `told`: "X told you".
- **Relationship chips** may only use the player's own facts: "Haven't spoken yet", "You've talked", "You worked together", "You saw them help". Never the NPC's opinion of the player.
- Option presence must not leak (§2.3).
- Witness identity is never returned to an actor.
- Hearing about a person ≠ having met them. A told claim does not create a first impression or familiarity with the subject (legacy FirstDayExperience test).

### 7.6 Memory retention by significance (approved)

Conversation history and claims are bounded, but eviction must follow **significance, recency and relevance**, not blind first-in-first-out. A significant item (a refusal, a secrecy expectation, an unresolved request, a grounded help or work memory that justifies a pending thank-you, a strong negative incident) outlives routine small talk. Proposed rule: each record carries a compact significance class set at creation; eviction removes the lowest class, then the oldest within it; the newest record of each class per pair is never evicted while a lower-class record exists. Durable score summaries and first-impression summaries already survive eviction (5C/5D). Retention must stay consistent across save/load, interruption and season progression, and migration never fabricates history. The record layout and the exact class table belong to the technical audit and milestone plan; this spec only requires the behaviour (ACCEPTANCE MEM1).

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

**Three personality layers (OD11).** *Behavioural personality* (how a contestant weighs opportunities, risks and relationships) comes from the catalog attributes and drives willingness and motive scoring. *Conversational personality* (bluntness, diplomacy, humour, warmth, evasiveness, persuasiveness) comes from style and attributes and selects template families. *Individual flavor* (characteristic vocabulary, mannerisms, an occasional recognisable expression) is a **reserved extension**: an optional data-driven layer, keyed by a catalog flavor profile rather than by contestant identity in code, that may colour wording but may never change outcomes, override agency, or reveal knowledge the speaker does not own. 5E ships the first two layers; v1–8 keep their existing replies.

Constraint: a line may only reference facts the speaker owns. Template slots are filled exclusively from the speaker's projection. A validator test renders every template with a projection-only context.

## 9. Phase gating for strategy talk

5E introduces a **phase-context provider**, a read-only function from authoritative season state. Until challenge/council systems exist it can only return camp-life values. Intents declare allowed phases.

| Phase context | Exists in 5E? | Allowed game talk | Framing / authenticity |
|---|---|---|---|
| `day1_arrival` (Day 1 after handoff) | yes | Connect, Camp; `play_style` (reserved extension) would carry an early-game risk modifier (listener trust −2 if the band ≤ acquainted) | Getting to know, being seen to work. Coming in hot on Day 1 is noticed. |
| `camp_life` (no challenge scheduled/known) | **yes (the only steady state in 5E)** | none; `if_we_lose` (reserved extension) would be **hypothetical only** | "If we ever lose…" If enabled later, creates a `hypothetical_game` claim, no commitment, no ballot, no target list. |
| `pre_immunity` (a challenge is scheduled and not yet run) | no (Phase 6) | Hypothetical vote talk; preference *exploration*; still no commitments that bind a ballot | "If we lose tomorrow…" Legacy `PRE_CAMP_LABELS` copy pattern |
| `post_immunity_losing` (losing tribe before Tribal) | no (5G + 6) | Real targets, pitches, promises, conditions, backups, splits; negotiation | The scramble. Time is precious; plans form, flip and converge individually |
| `post_immunity_safe` (winning tribe) | no | Relaxed; future talk; no current vote | Bonding while the other tribe scrambles |
| `tribal_day` (deadline hours before council) | no (7) | Last checks, verification | Convergence is individual; nothing writes ballots except the Tribal system |
| `merge` / `individual` | no | Cross-tribe first impressions become legal; individual immunity; jury considerations | New exposure creates new first impressions, no inherited knowledge |

The phase provider also supplies the **cadence activity profile** (§5.4), so a later scramble raises initiative without a new system.

Rules:
- Disabled phases are never offered, and their resolvers reject.
- A `hypothetical_game` claim created in `camp_life` stays hypothetical forever. It never upgrades into a commitment when a real challenge later appears. 5G must re-ask.
- No 5E clock or countdown implies Tribal pressure (legacy test "a short camp clock does not imply Tribal pressure").

## 10. Extension points

Status key: **reserved extension** = shape reserved in 5E; **future required** = owner-required later feature (OD2, directive requirements). None is implemented in 5E.

| Extension | 5E reserves | Status | Owner phase |
|---|---|---|---|
| **Opportunity producers** | The typed opportunity record (§2.4); rows consume kinds via `requires` | approved (engine), reserved extension (new producers: arguments, challenge performance, broken promises, rumours, idols, Tribal) | 5G, 5H, 6, 7 |
| **Group conversations** | `participants` array; per-listener independent responses; per-listener receipts | reserved extension | 5G or later |
| **Negotiation** | `exchange.checkpoint` slot: proposal history with statuses `pending/rejected/challenged/accepted/conditional/withdrawn`, bounded rounds (legacy ≤ 3 follow-ups, ≤ 2 counteroffers), attempted-argument keys, counterproposals, requests for assurance | future required | 5G |
| **Persistent strategic entities** | A plan record type with owner, primary and secondary targets, assigned participants, per-participant awareness and response, revisions, contingencies, delegation, leaks, abandonment and execution outcome; a split-vote proposal is the model case. Conversation receipts reference a plan; they never contain one. | future required | 5G |
| **Independent NPC evaluation** | The listener-willingness function (§4.1) takes an intent and a proposal reference; strategic evaluation (personality, risk, objectives, obligations, private knowledge, alternatives) extends it rather than replacing it | future required | 5G |
| **Commitments and loyalty** | Commitment record shape (owner = speaker, audience, subject, condition, state); loyalty computed **per commitment** from kept/broken *as known by each owner* | future required | 5G |
| **Deception** | `truth_mode` values `fabricated/bluff/cover`; speaker-private sincerity; explicit "Bluff:" labelling for the human | future required | 5G |
| **Alliances** | `system:alliances` gate on rows; membership is personal knowledge, never a global flag; friendship, trust, loyalty, membership, alignment, commitment, self-interest and perceived reliability remain distinct fields; ally-only and non-ally rows | future required | 5G |
| **Delegation** | Motive adapter: an intention may carry a `task_ref` / `plan_ref` (legacy 15 purposes) | future required | 5G |
| **Vote intent** | A separate owner-private preference model. Conversation receipts feed it only as *evidence*. **No ballot writer outside Tribal.** | future required | 5G (model), 7 (ballot) |
| **Overheard content, fragments, multi-hop relay, distortion, secrecy breach, provenance and credibility** | `source_chain` sized for 3 hops, `overheard` provenance, `detail` field, `keep_between_us` expectation record (Appendix A) | future required (OD2) | information-propagation phase, see roadmap |
| **Individual flavor data** | Optional flavor-profile layer (§8) | reserved extension | any time after 5E |
| **Phase provider and cadence profile** | §9 contexts | reserved extension | 6 / 7 |
| **Idols** | Category hidden; `owned_claim` kind `idol_*` reserved | future required | 5H |
| **Tribal questioning** | Questions built from owned claims and public events only | future required | 7 |
| **Private walk** | `walk` privacy mode via paired travel | reserved extension | 5F or later |
| **Scenario catalog** | A growing Survivor strategic scenario catalog used to validate coverage of the registry (ACCEPTANCE §8) | reserved extension | grows each phase |

Each extension enters through the registry, receipt and presence contract. None may introduce a second memory store, a group belief map or a vote shortcut.

### 10.1 Constraints that keep later systems possible

5E must not make these choices, because each would force a rewrite when alliances, plans and voting arrive:
- Hard-coding categories, intents or topics outside the data registry.
- Letting the receipt carry strategic content instead of referencing a record, or making `subject` a single-person field only.
- Closing the `claim_kind`, `truth_mode`, `provenance` or `phase_context` enumerations, or sizing `source_chain` below 3 hops.
- Using blind FIFO eviction for significant memories (§7.6).
- Storing one global belief, alliance or plan map instead of owner-scoped records.
- Making cadence a global constant instead of a profile-scaled, per-NPC function.
- Writing any value that a later vote system would have to treat as a ballot.
- A save block that cannot be extended by a versioned additive block.

## 11. Clock during conversations (approved, OD1)

**Current behaviour (merged v8, verified in source):** in standalone single-player, the whole local season clock **pauses** while the player has a conversation partner. See `tonsai/camp.gd` `set_paused(is_instance_valid(partner), …)` and `application/game_app.gd` `_physics_process`. Practical requests are allowed while paused. NPC↔NPC talk does not exist. In private multiplayer, the clock keeps running and talking locks are transient.

**Time scale:** 1 tick = 0.25 real s = 30 sim s (120×). One real minute of reading costs **2 sim hours**, about −4 hydration points (rate −2/h) and about 8 % of a 12-real-minute game day.

### 11.1 Modes (approved, OD1)

All three modes ship in v9. One set of names is used in every file:

| Mode | Policy `{k, charge}` | Behaviour | Status |
|---|---|---|---|
| **Relaxed** ("Relaxed ¼ clock") | `{¼, 0}` | The world runs at a quarter rate during an exchange (60 real s = 60 ticks). The loaded scene still animates at 1×; only game-time accrual slows. | approved; **provisional default** |
| **Live** ("Live clock") | `{1, 0}` | The world keeps running at full rate during an exchange. | approved |
| **Held** ("Paused while reading") | `{0, 20}` | Accessible, action-based mode. The world holds between beats; each resolved beat then runs a fixed **20 ticks** (10 sim minutes). Reading speed does not matter, the opportunity cost remains, and per-beat bystander checks still run. | approved |
| Full pause (today) | `{0, 0}` | v1–v8 behaviour. | implemented for v1–v8 only; not offered in v9 |

Socialising must carry a meaningful opportunity cost without penalising reading speed. All timing parameters (`k`, `charge`, invitation lapse, per-beat caps) live in **one centralised tuning resource** so playtesting can adjust them, and historical rulesets keep their old behaviour exactly.

| Mode | Gameplay | Authenticity | Accessibility / mobile |
|---|---|---|---|
| Full pause (today) | Talk is free, so farming is bounded only by caps. | Breaks shared presence: nobody can see, approach or wait while the player talks, and NPC↔NPC talk freezes too. | Best: read at any pace |
| Relaxed | Reduced but real cost | The camp still looks alive. NPC arrivals can land "early" in game time, which is cosmetic. | Better, but still reading-speed dependent |
| Live | Every chat costs work time and condition, the authentic trade-off. | Best. Camp never stops, and being seen talking matters. | Reading penalty at 120×; slow readers and assistive-technology users pay in sim hours |
| Held | Predictable cost per beat | World freezes between beats | Good: removes reading speed from the equation |

### 11.2 Defaults and constraints

- **Default: Relaxed (provisional, OD1)**, in v9 only. The default is a setting; the final value is tuned after playtesting and device testing. Live and Held are selectable at any time through the pace chip and settings (UI_UX.md).
- **Held is the accessible mode.** Suggest it once when text scale ≥ 130 %. It is not today's unlimited pause, which would bring back free talk.
- **Switching is a behaviour change, not a fix.** It requires dialogue to stop calling `set_paused` (today that wipes every gathering route in every camp) and a per-exchange token instead of the global `expected_revision` fence (AUDIT §3.4, §8.4). It is gated by ruleset v9; **v1–v8 saves keep today's pause exactly.** Local play stays on v8 until the M3 gates pass and the owner authorises v9 (OD4), so no player sees the new clock before then.
- **Relief settings exist only in single-player;** a future online mode would have none.

**Mitigations in every mode:**
1. **Bounded, beat-paced exchanges.** At most 6 player beats, NPC line ≤ 18 words / 120 characters, choice ≤ 8 words / 40 characters. **Design for a realistic full chat of 60–100 real seconds**, not 20–40: reading alone takes about 11 s per beat at an average 238 wpm and about 17 s at 150 wpm (UI_UX.md §7.1). At Live that is roughly 2–3.4 sim hours (up to about 14 % of a game day); at Relaxed it is about 30–50 sim minutes; at Held it is exactly 6 × 10 = 60 sim minutes. The owner should see this cost explicitly (OD1).
2. **The accessibility mode** (Held), single-player only.
3. **No pressure UI in camp life.** No choice timer and no countdown tied to the exchange. The invitation lapse (§5.5) is the only timeout, and it is free or small.

For the **post-immunity scramble and the day of Tribal** (Phases 5G/6/7) the clock policy is **unresolved**. The legacy design held the clock while reading and charged time per action there, because an always-running scramble clock adds a mobile reading penalty in the one phase where reading matters most; Held-style act-to-advance is the leading candidate. It needs its own decision then.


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
| Secrecy agreements; leak updates the leaker's private obligation only | **Adapt** (limited expectation record in 5E, OD5; breach consequences future required) | Needed for privacy realism; full breach logic needs claims maturity |
| CampInteraction overhearing via `Math.random` chance | **Drop RNG; 5E keeps sightings only** | Godot has real geometry/LOS; determinism required. The overheard / fragment tiers are a **required future feature** (Appendix A, OD2). |
| Gameplay-style adapters (Social Genius, Power Player, …) affecting decisions | **Adapt** | Use the catalog `style` and the 27 attributes via a verified adapter. Never name keys. |
| NpcInitiative lifecycle; one active intention; private motive ≠ spoken proposition | **Adopt** | Exactly the 5E approach model |
| ≤ 6 candidates with 2 nearby-unfamiliar slots (first-day fix) | **Adopt** | Prevents remote-friend bias and player bias |
| `locate()` from owned same-day sightings; bounded search (2 locations / 3 attempts); no live-coordinate shortcut | **Adopt** | No omniscience |
| Inline attention cue: Talk now / Give me a minute / Not right now; rude dismissal distinct; no auto-accept | **Adapt** (Talk now / Later / Brush off) | Consent and agency; one polite-decline and one rude variant merge into Later and Brush off |
| Private relocation as a real paired graph walk with rollback | **Reserved extension** (`walk` via existing routes) | Godot has physical routes; deferred (OD5) |
| Pre-immunity motives from owned danger, contradictions, alliance opportunity | **Adapt subset** | 5E motives use owned 5C/5D evidence and sightings. Danger/alliance are 5G. |
| NpcNegotiation counterproposals, rounds, conditions, withdrawal | **Reserve; future required** (checkpoint slot) | 5G. Its invariants are ported now as negative tests where they apply to 5E (hesitation ≠ agreement, unrelated reply never settles a proposal). |
| StrategicTask / delegation (15 purposes), ScrambleStrategy, convergence | **Defer to 5G** | Needs vote-intent and phase authority |
| Hybrid clock (pre-immunity runs; post-immunity act-to-advance) | **Adapt** (§11) | Relaxed default in camp life, Live and Held selectable. Held-style act-to-advance is a candidate for the scramble. |
| Graph locations, DOM views, 600 s routine scramble invitation timer, 1.8 s auto-accept, hidden timers/chatter | **Drop** | Superseded (migration brief) |
| Bounded histories (conversation 100/owner, obligations 80, receipts 500) | **Adapt numbers to Godot save budget** | [AUDIT.md](AUDIT.md) §5.3 sizes these for the v9 cap (H = 24, C = 24, SG = 24, E = 8, R = 8) |
| Deterministic templates, no external AI | **Adopt** | $0, offline, deterministic |


## 13. Reconciliation of the design, engineering and UI/UX analyses, and compatibility notes

The three disciplines were analysed independently, reconciled, and then overridden where necessary by the owner's decisions. The last column gives the governing decision.

| # | Topic | Resolution | Decision |
|---|---|---|---|
| 1 | Overhearing and gossip scope | Reduced privacy-safe slice: being seen talking, one-hop told claims, no overheard content. Overhearing, fragments, multi-hop rumours, distortion, secrecy breach, deception and provenance/credibility are **future required** (Appendix A); the shapes are reserved. | OD2 (approved) |
| 2 | Clock | Relaxed default (provisional), Live, Held; full pause only for v1–v8 (§11). | OD1 (approved) |
| 3 | Claims bound | C = 24 per owner, with significance-based retention (§7.6). | OD3 (provisional) |
| 4 | Negative deltas | Contextual, proportional, bounded by the **existing** `SocialState.apply` negative budgets. No new cap or pre-clamp layer. | OD7 (approved) |
| 5 | Approach candidates | ≤ 6 per evaluation (4 relationship-relevant plus up to 2 physically nearby unfamiliar). | OD6 (approved) |
| 6 | Invitation lapse | 20 s (80 ticks); Held mode has no lapse (§5.5). | OD12 (provisional default) |
| 7 | Approach card | Three actions: Talk now, Later, Brush off (§3.1, §5.5). | OD6, OD7 |
| 8 | Approach cadence | No fixed daily maximum and no global cooldown; configurable 3–4 per ordinary day balancing target; individual context-sensitive cooldowns (§5.4). | OD6 (approved) |
| 9 | Realistic chat length | Design for 60–100 s (§11.2). | OD1 |
| 10 | NPC initiative milestone | M3, after sightings, claims and the clock policy land. Local play stays on v8 until M3 passes and the owner authorises v9. | OD4 (approved) |
| 11 | v9 save cap | `V9_MAX_BYTES` = 3,250,000; v1–v8 caps unchanged; storage evidence per OD3 (desktop Chromium is not iPhone Safari). | OD3 (provisional) |
| 12 | Name-keyed replies | `CampSimulation.REPLIES` stays byte-identical for v1–v8. v9 uses personality templates (§8) for all intents, including the old `camp` topic; individual flavor is a reserved extension. | OD11 (approved) |
| 13 | Player lock during talk | No hard lock; the exchange ends cleanly if presence breaks (§2.2). | OD8 (approved) |
| 14 | Writing limits | The stricter UI limits win: NPC line ≤ 18 words / 120 characters, choice ≤ 8 words / 40 characters, opener ≤ 14 words / 90 characters, ≤ 4 choices per list. | OD12 (provisional) |
| 15 | OD5 additions | `read_person:trust`, `ask_source`, `spend_time`, `keep_between_us` join the slice; `walk`, `play_style`, `if_we_lose`, the `comfort` and `game_feel` motives and `seek_read` stay reserved extensions. | OD5 (approved) |
| 16 | Hearsay effect | Small capped perceived-contribution effect only; never trust (§7.3). | OD9 (approved) |
| 17 | Knowledge-review UI | Deferred to the character interface redesign; the underlying records are kept (§7.5). | OD10 (approved) |
| 18 | Option leak | The existing `practical_options` reveals the helper's route feasibility before the helper speaks. v9 availability depends only on the player's knowledge plus public camp facts; v8 behaviour is unchanged on v8. | engineering finding |

Compatibility notes retained from review:

1. **Name-keyed replies exist today.** `simulation/camp_simulation.gd` `REPLIES` maps specific contestant IDs to lines. That is flavour text, not behaviour, but it contradicts "no name-based scripting" for new content (row 12).
2. **5D excluded NPC→human approaches** ("future 5E may present explicit human consent"). 5E is where that changes, and only with the explicit consent UI in §5.5.
3. **5C barred negative score sources in gameplay.** 5E introduces the first ones (brush off, repeated prying, a flat joke, walking out mid-request, a repeated Later), all bounded and signed through `SocialState.apply`. Approved by OD7.
4. **Catalog legacy defaults** (`threat`, `suspicion`, `roles`, `teamPlayer` in `defaults`) must **not** be read by 5E. They are global hidden scalars from 2025 and would violate owned-knowledge rules.
5. **NPC↔NPC resolution.** Engineering resolves NPC↔NPC exchanges at semantic boundaries with a saved `hold` between beats (AUDIT §3.3). Sightings are evaluated at each beat.
6. **Catalog source of claims.** A told claim may come from any owned firsthand memory (work or help seen, seen talking) with detail fields; claim kinds stay compact enums (§7.1).


## 14. The 5E slice and what follows

**approved (M1–M3):**
1. Exchange record, utterance receipts, per-beat presence revalidation; two participants; End always available; no hard movement lock.
2. Data-driven intent registry with automated validation of missing resolvers, unreachable options, invalid transitions and incomplete rows; live rows: Connect (`check_in`, `get_to_know`/`share_personal`, `joke`, `encourage`/`comfort`, `thank_for_help`, `compliment_work`, `spend_time`); Camp & Work (existing topics re-templated for v9, `what_needs_doing`, 5D `practical_request`); Read the Camp (`camp_mood`, `read_person:helping`, `read_person:close_with`, `read_person:trust`); Talk About Someone (`share_observation`, `ask_source`); Relationships (`keep_between_us`); the response set. Each with responses, consequences, follow-ups and exits (§2.4).
3. Opportunity registration, follow-ups and memory of previous topics (§2.4); significance-based retention (§7.6).
4. Relationship-band × style × context deterministic templates for v9, replacing name-keyed replies there (OD11).
5. NPC initiative lifecycle with motives `get_acquainted`, `bond`, `gratitude`, `share_news`, `practical`, identical for NPC↔NPC and NPC→human, with the OD6 cadence (§5.4) and centralised tuning (milestone M3).
6. Inline consent cue (Talk now / Later / Brush off); lapse = Later.
7. Privacy `open`/`aside`; deterministic `seen_talking` sightings only; the human is an ordinary bystander.
8. One-hop `told` claims, corroboration, hearsay cap on perceived contribution only.
9. Phase provider returning `day1_arrival`/`camp_life` only; every game-talk row disabled; cadence activity profile.
10. Clock modes Relaxed (provisional default), Live, Held, centralised timing (§11).
11. v9 migration with no fabricated history, save/replay determinism, projections with no leaks, an authorised v9 test pathway (dev flag or test entry point) while normal play stays on v8 (OD4).

**reserved extension (shape reserved, not built):** `walk` privacy, `play_style` and `if_we_lose` hypotheticals with the `game_feel` motive, `comfort` and `seek_read` motives, individual flavor data, group conversations, phase provider beyond camp life.

**future required (owner-required, scheduled later):** overheard content and fragments, multi-hop relay, distortion, secrecy breach, deliberate deception, provenance and credibility evaluation (Appendix A); alliance-aware conversations, persistent strategic entities, negotiation, commitments and loyalty, vote intent, delegation (5G); idols (5H); real pre/post-immunity gating (6); Tribal questioning and ballots (7).

## 15. Unresolved items

The owner's decisions OD1–OD14 are final for 5E ([OWNER_DECISIONS.md](OWNER_DECISIONS.md)). These **unresolved** questions remain for tuning, later phases or the owner:
1. Final numeric tuning of the OD6 target band, per-NPC cooldown curve, rejection recovery, Relaxed rate `k` and the invitation lapse; set from multi-seed reports and device playtests, not from this spec.
2. Clock policy for the post-immunity scramble and the day of Tribal (§11.2).
3. Whether the significance-class table (§7.6) needs more than the classes listed once real saves are measured.
4. The staging of the required future privacy features (Appendix A) against 5G and the roadmap subdivisions.
5. Whether `walk`, the hypothetical game-talk rows and the `comfort` motive join a later conversation-refinement subdivision.
6. The design of the dedicated knowledge-review surface (OD10, character interface redesign).
7. Owner iPhone acceptance for 5A–5E remains OUTSTANDING (OD14).

## Appendix A. Required future extension: overheard content, relay, secrecy breach and deception (not in 5E)

**Status: future required (OD2), reserved extension points in 5E, not implemented and not part of the 5E acceptance criteria.** The owner approved the reduced privacy scope for the first implementation but required these features for the game: overhearing, partial fragments, multi-hop rumours, information distortion, secrecy agreements and breaches, deliberate deception, and provenance and credibility evaluation. This appendix preserves the design and proposes stages; the roadmap lists them as a proposed information-propagation subdivision.

**Proposed stages (all proposed, none scheduled):**
1. **Earshot and fragments (A.1):** the trusted callback returns a tier; adds `overheard` provenance.
2. **Relay and distortion (A.2):** `share_heard`, three-hop chains, loss-only distortion, corroboration.
3. **Secrecy breach:** gives `keep_between_us` a behavioural effect and a private breach record on the leaker.
4. **Provenance and credibility evaluation:** original source, immediate source, acquisition method and uncertainty drive how a listener weighs a claim; contradictions raise uncertainty and investigation opportunities rather than replacing knowledge.
5. **Deliberate deception (with 5G):** `truth_mode` `fabricated/bluff/cover`, speaker-private sincerity, labelled bluffs for the human, leak tests and verification.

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
