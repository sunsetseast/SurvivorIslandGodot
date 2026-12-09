# Phase 5G G2a-2: group conversations

Branch `phase5g-g2a`. Synthetic M2 venue, seed 42. UI contract: `G2A2_UI_CONTRACT.md`.

## Decisions
- **D-G2A2-1 One system, on the slice.** `ConversationGroup` (static functions over `ConversationSlice`) keeps its state at `slice.state.group`. A group forms from a live 1:1 when the player invites someone nearby or accepts a nearby NPC's request. The 1:1 engine exchange then closes with `by="group"`, which never counts as a walk-out. Members are unavailable for other initiatives (`sim.slice_engaged`). Player commands are the receipt-guarded engine command `talk.group`. With no group, nothing changes: the M2 1:1 demo transcripts hash identically to 0362c92.
- **D-G2A2-2 Independent evaluation.** Every NPC participant's reaction to a statement comes from `react()`. It reads only that listener's own attributes, edges, owner-only memory, appraisal and style channels. All reactions are computed before any is applied or heard, so there is no agreement cascade. Listener order is a seeded roll. Speaking up unaddressed depends on initiative (leader), rapport and whether the line was addressed to the group. Strong reactions depend on confrontation. A listener who disagreed and has enough confrontation may press someone who agreed (follow_up), but that changes nobody's view.
- **D-G2A2-3 Physical knowledge.**
  - Participants hear everything said after they joined. A joiner starts at the current seq, so it gets no history.
  - A non-member is an overhearer when it can hear a member, and it receives a statement only if it can hear that speaker at that moment.
  - A visual observer records only `seen_group_talking` (who was there), once per group, with no content.
  - Perception is recomputed at every beat, join and leave.
- **D-G2A2-4 Credibility per listener.**
  - Each hearer stores its own told record. Confidence comes from trust in the speaker, minus suspicion (paratend, interpretation only), less for overhearing.
  - A false claim (host truth from the speaker's own sightings) is detected only by the listener's awareness against the speaker's deception skill, the G2a-1 rule. Detection becomes that listener's own `possible_pretext` belief and a follow_up question.
  - A subject knows the truth about itself and denies a false claim.
  - In company, an NPC's candour is set by the least-trusted hearer, via `StrategyDecision.stance` per hearer. A false stance can produce a planted view. Every other hearer then independently assesses it as `possible_false_view`.
- **D-G2A2-5 One origin.** Every statement carries `origin = g<group>:<seq>` on every hearer's record. `corroboration()` counts distinct origins, so many hearers, or a later relay of the same statement, count once. Agreement lines store no proposition.
- **D-G2A2-6 Player-targeted approaches.**
  - **1:1:** the G2a-1 gate applies before an intention is issued (premise re-check, privacy wait, focus patience). The opener follows the stored plan:
    - useful_partner: a work-praise offer;
    - open: news from the owner's own sighting;
    - indirect with cover_story: a false pretext (host truth false);
    - direct: the cite-evidence agenda;
    - indirect and rivals_circle: the trust-map agenda, which already requires privacy.
  - **Group:** plans with privacy "any" or "public" run in company (useful_partner offer, open news), and the player can answer the offer. Plans that seek privacy are gated, so they wait or are given up. They also lower that NPC's willingness to join.
- **Effects, existing mechanics only.** A praised or criticised participant's edge to the speaker changes through the engine's participant memory, receipt-keyed. Nothing else.

## Extension points (not built)
`_beat(slice, stmt)` takes any speaker, so an NPC-only group can drive it with no player. `_hear`, `react`, `credence` and the event shape are speaker-agnostic. Alliance or commitment kinds would add statement keys and event kinds; the contract reserves them. Votes, delegation and Tribal Council are not included.

## Open items / risks
- Slice receipts grow with every command, as in 1:1 play. Group events are capped at 80, and the archive keeps the last 4 groups.
- The line pool is small: two variants per family. Repetition over long groups is noticeable; that is copy work for later.
- Web and physical iPhone performance are not certified. All measurements are headless.
- The UI contract's subjects are now `{id, name}`. The PR #39 panel still reads them as ids (see the checkpoint report).

## Follow-ups (line hygiene, repetition, review pack)
- **Markup.** No template, fixture or evidence line in the engine contains `[`, `]`, `{` or `}` after rendering; `ConversationGroup.clean()` and a test over every template and a 24-beat mixed group enforce it. The one place the text "I can take one [if] the path is clear." appears is a hand-written fixture event in the UI branch's `tests/conversation_ui_test.gd` (line 84).
- **Repetition.** Group reaction families gained 2 plain-text variants each (agree, disagree, uncertain, views, chat, press, follow-up, join, leave). The seeded pick skips the speaker's last variant of the family, saved with the group (`group.last`). Decisions and weights do not use the variant.
- **Review pack.** `G2A2_TRANSCRIPTS_FOR_REVIEW.md`, regenerated by `tools/strategy/g2a2_group_evidence.gd`.

## Island session
`ConversationIslandSession` extends the Lab session and inherits the contract §1 methods (`group_view`, `group_say`, `group_invite`, `group_answer_join`, `group_leave`); it overrides only `group_send`, which sends the engine command `talk.group` through the host (`LocalGameSession.submit`), so receipts, the held clock and the `resolved` signal behave as for 1:1 commands. There is one implementation (`ConversationGroup`). `tests/conversation_island_group_test.gd` (in `ci/test-simulation.sh`) forms a group, plays a reaction and a departure on that session. Island 1:1 identity against 0362c92 is shown by a scripted island conversation whose line log, slice state, social state and conversation_view hash identically.

## G2a closeout stage 1 (engine checkpoint)

- D-G2A2-7 Credibility: overheard confidence = min(direct-1, direct*70/100) of the
  same listener/source/claim (ordering-preserving; replaces flat -150). Provenance
  and single-origin corroboration unchanged.
- D-G2A2-8 Follow-on: after each player action, NPCs reply to each other (agree,
  reference, challenge, defend, question, clarify, callback, inconsistency,
  private_request, change_subject). Each candidate is computed from a snapshot of
  that NPC's own profile, edges and told records (no cascade); at most
  FOLLOW_ON_MAX=3 lines per action, one per NPC. `listen` buys one more bounded
  round. Topic interest decays deterministically (-20-25n per round; new subject
  100, same 60, small talk 40) and sets `lull`, which removes `listen`.
- Small talk replies are kind `statement`, never `agree`. Lines addressed to the
  subject use second-person families.
- Pending: evidence tool transcripts for the new kinds (stage-1 budget stop).
