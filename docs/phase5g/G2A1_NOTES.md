# Phase 5G G2a-1: approaches drive execution, privacy provenance, deception and memory contexts

Branch `phase5g-g2a` (from `phase5g-g1` @ fcf29d1, which stacks on `phase5e1-m5` @ d37febe). Synthetic fixtures, seed 42. Calibrated principles only; no private figures.

## Decisions
- **D-G2A1 Approach on the row.** A new objective row stores `approach`, `about` (the person the approach is aimed through or at), `why_code` (the strongest situational reason, as a code), `social` (owner social-memory ids) and `defer` (privacy waits). Rows with no `approach` (older saves) run the unchanged pre-G2a exchange. `evaluate` still keeps one live objective per (type, recipient). If the best approach for a live pair changes, the row is re-issued with note `approach_changed`.
- **D-G2A1b Execution plan.** `StrategyDecision.plan(sim, owner, row)` is derived on demand from the stored approach and the frozen profile, so it is deterministic and never saved separately. `premise_changed` re-checks the plan's premise at execution time. `ConversationSlice._approach_gate` handles privacy and response to change, and `_approach_exchange` carries the plan out on the existing exchange architecture (line log, owner-only memory, receipts, engine social memory, bystanders).
- **D-G2A2 Owner-only social-memory provenance.** Opportunities created from engine social-state memories (`useful_partner`, the Competitive contribution term) carry those memory ids. The input manifest lists them under `social` and fails `owner_only` if any id is not in that owner's own memory list. A memory held by another contestant never creates the opportunity (tested).
- **D-G2A3 Distinct attributes in the new contexts.**
  - aggression (confrontation) lets a direct challenge go ahead in company;
  - honesty (willingness) gates a false pretext;
  - deception (skill) must also be high enough to attempt the pretext, and makes it harder to see through;
  - awareness (listener accuracy) detects a pretext;
  - memory (recall horizon) limits which older reports can be recalled to notice a contradiction;
  - focus (persistence, previously reserved) sets how long the owner waits for privacy before giving up.
  Paranoia, risk, bigmove and leadership keep their G1 roles. No new effect was added for them, because no G2a-1 mechanic needs them. Ratings and styles are unchanged.
- **D-G2A4 Follow-up.** A resolved approach can leave a follow-up for the next day: `check_back` after an accepted useful_partner offer, or `cultivate` when the rivals_circle probe finds that x has doubts about the threat. The follow-up adds a bounded `follow_up` salience (+20), once, for the same (type, recipient). Direct and indirect approaches rely on the existing mechanic instead: a contradiction becomes a `conflicting_claims` suspicion, which produces `verify_claims`.

## What each approach changes in execution
| approach | who / why | when, privacy | framing, method | disclosure | response to change | follow-up |
|---|---|---|---|---|---|---|
| direct | the person the claim is about / claim about me | waits for privacy, except with high aggression | challenge; confront | cites the claim, never the source; the answer is the recipient's own view (an honest admission, or a denial that is sincere or false) | dropped if the person is no longer a believed threat | verify if conflict |
| indirect | a trusted ally / claim about me | waits for privacy | casual; elicit | discretion, or a **false pretext** (low honesty and enough deception) | dropped if the evidence is gone | verify if conflict |
| rivals_circle | someone seen with a believed threat / close to the threat's circle | waits for privacy | warm; rapport, then a probe about the threat | says nothing about the claim | dropped if the threat is cleared | cultivate if x has doubts about the threat |
| useful_partner | someone seen working / contribution seen | any time | work praise; offers cooperation | own intent (an offer, not a commitment) | dropped if affinity has cooled | check back if accepted |
| both_sides | a believed threat | waits for privacy | confidential share | selective | dropped if no longer a threat | none |
| open | a moderately trusted person | public | news | full | dropped if the news is stale | none |

## Evidence (tools/strategy/g2a_lifecycle_evidence.gd)
- **CO useful_partner, co-located** (all three casts). Recognition: `form_relationship>other4[useful_partner]:458` beats standard `:398`. The approach goes ahead with a bystander present because its privacy is "any". Lines: "You've been carrying a lot around camp. We'd work well together." / "Sounds good. We work well together." Memory: the owner remembers `offered_teamwork` as own_statement and `answered_teamwork(yes)` as told via x; x remembers the offer as told via the owner. The outcome is `accepted` with follow-up `check_back`. Next day the pair carries `follow_up +20`. The manifest's `social` entry lists the owner's own work memory.
- **LC rivals_circle, co-located** (all three casts). Recognition: `[rivals_circle]:519` beats standard `:439`. With a bystander in earshot, the row waits (`waiting_privacy`, defer 1) and nothing is said. Alone, LC bonds and then asks "How are you getting on with Dana?" When x is guarded, the outcome is `bonded_guarded`. When x trusts LC and doubts the threat, x answers "I keep my distance from Dana a bit."; LC remembers `says_distrusts(other4, third)` via other4, and the outcome is `bonded_distrusts` with follow-up `cultivate`. The threat learns nothing.
- **Deception.** An honest owner asks "How do you read Dana lately?" (discretion). A low-honesty, high-deception owner says "Dana was saying good things about you earlier..." Host truth records this as `false`, and the ally stores a planted told claim. An ally with low awareness misses it. A highly aware ally facing a weaker liar forms `possible_pretext` and treats the owner as a suspect. An honest owner with high deception never lies.
- **Memory.** Both owners hear the same admission. An owner with memory 9 (horizon 8 days) reads it as `possible_changed_opinion` against a day-1 report. An owner with memory 1 (horizon 3) does not notice.
- **Save/reload.** Autonomous play over 2880 ticks creates approach rows (open, both_sides, useful_partner, direct and standard). The v2 envelope reloads every approach, target, defer count, outcome and follow-up unchanged.

## Open items / risks
- Player-recipient objectives still become ordinary seek intentions. The approach is stored, but it does not yet shape the player conversation; that needs the flow agenda and comes with G2a-2.
- When a direct confrontation goes ahead in company, bystanders only see that a conversation happened (existing `_bystanders`). What overhearers learn arrives with the G2a-2 privacy model.
- Approach execution now runs in autonomous play, so NPC-to-NPC line and memory mixes differ from G1 (see the full-suite log). Web and physical iPhone performance certification is still outstanding.
