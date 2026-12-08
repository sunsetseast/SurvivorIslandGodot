# Phase 5G player experience: conversation, alliances, information, mobile

Status tags: verified, owner-approved, proposed, future dependency, experimental, open (see README.md). Inline labels `[E]` verified, `[P]` proposed, `[F]` future, `[O]` opinion, `[U]` unverified/limitation, `[open]` needs an owner decision.


Status: design proposal, input to ARCHITECTURE.md (deliverable 12). No code, no UI build.
Baseline: `phase5e1-m5` d37febe as audited in AUDIT.md. `[E]` = AUDIT evidence, `[P]` = proposal here.
Governing directive sections: §13 (conversation), §21 (player experience / UI). Anything numeric stays internal.

## 0. Principles

*Status: proposed.*
1. Strategy is **felt in conversation**, not read from a dashboard. No alliance diagrams, no loyalty bars, no vote predictions.
2. The player knows only what they legitimately learned: saw, heard, were told, or inferred. Everything shown is *their* knowledge, labelled as such.
3. Extend the existing 5E menu structure; do not add a parallel strategy UI. Alliance actions arrive as new moves in existing categories (AUDIT §2.3: `game`/`idols` categories exist, empty/disabled `[E]`).
4. Few options, always relevant, never a dead end. Risky or rude moves stay possible when plausible (§13: no rigid unlock system).
5. Movement and camera stay live; the player can always walk away (no movement lock, 5E OD8).

## 1. What the player can do in a conversation

*Status: proposed.*
Menu shape (unchanged from 5E direction): 3–5 contextual **suggestions** first (direct replies to what was just said), then category chips; empty chips hidden. Labels are shown verbatim, intent ids never shown.

| Chip | Today `[E]` | 5G additions `[P]` (all subject to engine support) |
|---|---|---|
| Say (connect / camp work) | `connect` 7, `camp_work` 4 | Reassure, express doubt, thank, apologise, "let's talk later" |
| Ask (read) | `ask_source`, read rows | Ask where they stand, ask what they've heard, ask who they trust, ask for their plan, ask them to keep an ear out |
| Ask about… (subject picker) | `about` 3, `share_heard` disabled | Same moves with a subject: a person, a plan, a rumor, an earlier conversation |
| Make a Move (existing primary category; Plan appears only as a contextual subcategory, D-OWN8) | `game` 3 disabled (`play_style`, `if_we_lose`, `pitch`) | Propose an alliance, recruit, suggest a target, negotiate, set a backup, coordinate a split, spread misinformation, request strategic help, influence, invite someone in, challenge their plan, offer an alternative, ask for secrecy |
| Pull back | `relationships` incl. disabled `clear_the_air` | Back off, hedge, take back, ask for space, end gracefully |
| Idols | empty `[E]` | Out of scope (Phase 5H, AUDIT §5F). Chip stays hidden. |

Rules:
- **Relevance, not rank.** Suggestions rotate with context: who you're with, what was just said, open threads, what the NPC wants. A stranger gets get-acquainted openers; a trusted ally gets plan talk; a former ally gets repair, confront or cold-shoulder options (§13 relationship list).
- **Bluffing is a real choice, not a hidden toggle.** Deceptive moves (false proposal, hiding an intention, cover story) sit with their honest twins in the same chip, worded in-character. The UI gives no "this is a lie" badge; the player knows what they meant. AUDIT G6/§2.3: only `bluff_trust` and `stir_conflict` exist today.
- **Threads can be revisited.** "Pick up where we left off" appears as the first suggestion when an unresolved thread exists with this person; opening a thread shows a one-line memory callback.
- **Natural endings.** An exchange resolves into an acknowledgment, a follow-up promise (shown in the Journal as the player's own words) or a clean close. No dead-end replies; the NPC always answers in kind, deflects in character, or ends the talk in character.
- **NPC-initiated talks** arrive as an approach (existing approach card `[E]`): accept / later / brush off. A pending NPC question survives walking away (see §4).

### 1.1 Group conversations (owner requirement, D-OWN2) `[P]`
- A talk can include **2–3 present NPCs**. Each NPC line is labelled with its speaker; the transcript and current line show who is talking.
- The menu **targets everyone or one person**: a target chooser sits above the options ("Everyone" plus one entry per participant). Moves keep their usual labels; the target decides who must answer.
- Only the addressed person always answers; at most one other person may chime in, and silence stays silence. Nobody is assumed to agree because they said nothing.
- People nearby who are not in the talk may overhear. This is expressed through the existing "Other people are nearby" cue and who is in view, never a meter.
- Joining and leaving use the existing approach card ("wants to join": accept, later, brush off) and a short narration beat. Walking away still ends your part in the talk.
- Mobile: speaker names stay in the 45–60 character line budget; the target chooser is one row above the options and does not add a scrolling list.
- Fallback: if groups are not ready, talks stay one-on-one and the shortfall is reported to the owner (ARCHITECTURE.md §10.6.7).

## 2. Alliance-specific interactions `[P]`

*Status: proposed (future dependency: needs the strategy store).*
Foundation gap: no alliance/plan/commitment system exists (AUDIT §1.1, G1/G2). Everything below is blocked on ARCHITECTURE (step 4) and must follow the migration category C semantics (AUDIT §5: individual consent, personal knowledge, no shared "truth" object).

| Situation | Player-facing experience | Notes |
|---|---|---|
| Proposing | Say a plain pitch ("I want us to stick together"), a conditional pitch, or a vague feeler. NPC answers per their own read: agrees, hedges, counter-offers, deflects, declines. Hesitation is not agreement. | AUDIT §4 negotiation rules. |
| Confirming | Explicit confirm moves ("so we're good?", shake-on-it line). Ambiguous answers stay ambiguous in the text; the player must read them. | No "Alliance formed!" popup. A memory callback later is the receipt. |
| Naming / group | No required name. If the group talks, the player may give it one; the label is the player's own. | Alliances are personal belief, not a global entity. |
| Checking in | Ask about their loyalty, ask where they're leaning, ask what they've heard. Replies are tone and wording, not numbers. | |
| Confronting | Raise conflicting information with a source ("X said you…"); NPC style decides defend, deny, admit, or turn it around. | Reuses `_cite_evidence` behavior `[E]`. |
| Warning / reassuring | Distinct moves; risk of being overheard is expressed through location and who is in view, not a meter. | Physical presence rules `[E]`. |
| Asking for a favor | Ask them to gather info, carry a message, keep a secret. NPC may agree, delay, or agree and not do it. | Delegation, AUDIT §5C. Outcome surfaces later as observed behavior or a conversation. |
| Betraying | Break a commitment or go behind someone's back by acting, then facing them later. The game never announces it to the betrayed person. | Consequences arrive through their behavior and conversation. |
| Leaving / being left | Quietly pull back, openly leave, or be excluded. Excluded players find out by what stops being offered and what NPCs stop saying, or by being told. | No automatic "you were removed" notice (§21). |
| Repair | Former ally: apology, explanation, offer, or cold close. NPC memory shapes what is accepted. | `reconciliation` class exists `[E]`. |
| Group talks | A talk can include 2–3 present NPCs; each speaker is labelled; the player's menu targets "everyone" or one person (§1.1). Owner-approved (Dec 8, 2026): group conversations are required in 5G, not just one-on-one. | Designed in ARCHITECTURE.md §10.6. |

Out of scope for the player UI: ballots, Tribal, idol plays (Phase 6/7/5H). 5G only defines owner-private *intentions* (AUDIT O5).

## 3. What the player sees, and what stays hidden

*Status: proposed.*
**Visible, qualitative only**

| Channel | Examples |
|---|---|
| Wording | Warmer or guarded phrasing, hedges, over-assurance, dodged questions |
| Tone tag on the current NPC line (text, not icon rating) | e.g. *says warmly*, *flatly*, *a little too quickly*, *glancing around* |
| Body language | Existing character poses/gaze/distance: leans in, turns away, steps back, checks who is nearby |
| Memory callbacks | "You told me last night…" / "Didn't you say you'd…" / "I heard you were with X" |
| Relationship descriptor | One word or phrase from the existing bands (stranger/guarded/tense/close/friendly/acquainted `[E]`) plus a short "how you've gotten along" sentence in the person card |
| Personal journal (optional, see §3.1) | Only what the player learned, with source and freshness |
| Consequences | Behavior over time: who sits where, who greets you, who avoids you |

**Never shown (Play Mode):** affinity/trust/contribution/familiarity numbers, loyalty percentages, hidden NPC opinion of others, omniscient alliance maps, vote predictions as fact, delta popups, NPC objective/motive names, truth-mode labels, style or attribute names, scenario ids, exchange/intent ids, debug counts, "secret betrayal" alerts.

### 3.1 Journal: "What I Know" (owner-approved, lightweight and optional, D-OWN1, D-OWN7)
One compact, optional sheet, collapsed by default, in the premium Survivor look (parchment, restrained ornament). Six sections:
1. **My alliances**: the groups the player is in, as the player knows them.
2. **Agreements and commitments**: the player's own promises and what was promised to them.
3. **Strategic plans**: plans the player proposed or was told about.
4. **Information and rumors**: what the player was told, overheard or worked out, with the source.
5. **Unresolved questions**: open threads, pending asks, contradictions not yet settled.
6. **Important conversations**: significant talks, with who was present.

Rules:
- Every row is `{statement, who said / how I know, when, context, contradictions, how known in plain words (saw it / was told / overheard / guess)}`.
- It records **what someone said**, not objective truth. If someone says three contestants are targeting the player, the row reads "X told me …", never "three contestants are targeting you". A later conflicting claim is attached beside it, and the first is kept.
- It never shows hidden NPC loyalty, secret alliances, undiscovered plans, other people's private conversations or actual intentions, and it never summarizes alliances the player does not know about.
- It is built from the memory the game already keeps; it has no database of its own and never slows the simulation.

## 4. Mobile presentation (iPhone Safari landscape: 956×440, 844×390, 812×375)

*Status: proposed.*
Design space 1280×720; 88-unit targets ≈ 44pt. 5E build (panel 504, 4-row cap) is provisional; adjust per below.

| Element | Spec |
|---|---|
| Container | Right-side sheet, ≈40% safe-area width, full safe-area height, parchment over hardwood edge. No dimming. World and movement stick stay visible and live. |
| Header | Speaker name + descriptor line (left), pace toggle, **End ×** top-right inside safe area (≥44pt). |
| Current line | Prominent, ~17pt, tone tag in italic, one beat at a time. Long NPC lines split into 1–2 sentence beats; tap-to-skip or auto-advance on the Relaxed clock. |
| History | Compact, 6–8 lines, ~15pt, 45–60 chars/line (current build allows up to 120: shorten). Auto-follow newest; "Latest" pill appears when scrolled up. Fixes the scroll-reset-on-refresh behavior. |
| Options | 3–5 suggestion rows (max 4–5 visible), then category chips; no scrolling of the primary list. Overflow = chips and paging, not scroll. |
| Subject picker | Paged 3×3 grid of name chips; nearest/most-recent first; filter by tribe (and later "people I've discussed"); text only, no likenesses. One back button, UI-only. |
| Back | UI-only; sends nothing; returns to previous menu state. |
| Walk away | Beyond conversation distance the sheet collapses to an edge tab with a badge if the NPC asked something pending. Tapping re-expands if still in range or walks back to them. Pending question expiry TBD (conversation architecture/engineering). |
| Touch ownership | Panel owns only touches that *start* inside its rect. Joystick and camera drag stay live. While open: world long-press, pinch zoom and edge swipes disabled. Practical actions hidden while talking (5E `[E]` from UI contract). |
| Clock | Relaxed (¼ rate) default; Live; Held never offered in shared/remote play. No change to timing behavior without owner approval (§13). |
| Styling | Light wood/parchment/stone, restrained ornament. Survivant font for titles/names only where privately available; Noto fallback everywhere else; never distribute restricted fonts or likenesses. |
| Text safety | Tone tags and callbacks must fit within the line budget or wrap to a second beat, never truncate meaning. |

Reuse: existing approach card, chip grid, lapse bar and transcript view in `tonsai/conversation/`. The partial redesign on an unmerged UX work-in-progress branch (commit 9c6e245; categories, suggestions, picker, history; untested) is reusable groundwork if the M2 redesign is revived.

## 5. How styles feel different in dialogue

*Status: proposed.*
Constraint: Gameplay Styles are preferences, not gates (directive §4), and today they touch only objective ranking and a few disclosure choices (AUDIT §2.4, §8). The table is the *target feel*; implementation belongs in ARCHITECTURE.

| Style | Word choice and length | Pacing / beats | Options it opens or pushes | Tone tag and body language | Panel treatment |
|---|---|---|---|---|---|
| Social Genius | Warm, personal, names you, callbacks to shared moments | Easy, quick back-and-forth | Offers connect/repair options first; invites you in | warm, leans in | Standard |
| Shadow Strategist | Short, questioning, rarely commits; answers with questions | Pauses, withheld beats | Pushes read/verify; offers "keep this between us" | measured, watches the room | Standard; ellipsis beats |
| Power Player | Direct, declarative, claims the plan | Brisk, one-sentence beats | Pushes proposals and ultimatums; confronts openly | firm, steps in | Standard |
| Lethal Charmer | Flattering, smooth, reveals just enough | Even rhythm, longer warm lines | Shares info readily, hides intent; ambiguity in replies | too-friendly, easy smile | Standard |
| Competitive | Blunt, work/results framing, low small talk | Fast, clipped | Challenge and contribution topics | sharp, restless | Standard |
| Wildcard | Unusual phrasing, sudden topic turns, names sources | Uneven, occasional rambling beats | Surprising openers; may blurt | animated, unpredictable | Standard |

Rules: personality shows in wording, beat length, which suggestions surface and how plainly NPCs answer. It must **not** show in colors, icons or labels that name the style. Line budget is the same for all (45–60 chars); distinctness cannot come from longer text. Lab fixtures are uniform 5s today (AUDIT §2.8, G9), so none of this is currently testable: needs differentiated fixtures (AUDIT Q2).

## 6. Play Mode vs Laboratory

*Status: proposed.*
| | Play Mode | Laboratory (`?convlab=1`, owner-only) |
|---|---|---|
| Numbers, scores, style names, intent ids, objective names, memory tiers, scenario ids | Hidden | Allowed, clearly outside the in-game frame |
| Presentation | Immersive third-person, panel as above | Right-hand one-handed column: scenario picker, NPC/player pick, state toggles, transcript, export  |
| Journal | Only player-legitimate knowledge | Show truth vs player-known side by side for debugging |
| Typography | Survivant/Noto, ≥15pt | Smaller allowed; no Survivant requirement |
| Betrayal / secret events | Never announced | Visible in analysis only |
The Lab reuses 5E structures `[E]` (AUDIT §2.8) and must not leak into the shipped Play Mode path.

## 7. Dependencies and resolved questions

*Status: owner-approved (resolutions); proposed (answers).*

**Resolved by the owner directive (Dec 8, 2026):**
- Journal: ship a lightweight version in 5G (§3.1).
- Group conversations (2–3 NPCs): required, in scope (§1.1).
- "Make a Move" stays the primary category; Plan is a contextual subcategory only (§1).
- Italic tone notes are accepted for now.
- Reading, scrolling and navigating never cost the player game time; meaningful actions cost fair semantic time (ARCHITECTURE.md §5.6).

**Engineering answers (ARCHITECTURE.md §10):**
1. Presentation API: speaker per beat, participants, targets, line beats (text plus short tone note), suggestions, category chips with nonempty flags and contextual subcategories, subject-picker rows, pending-thread flags. No numeric fields in Play Mode payloads except `step`; the Lab gets a separate, gated payload (§10.2).
2. Journal and commitment rows: derived projection built on demand from the player's own memory and agreement rows; player-scoped by construction (§10.4).
3. Held clock freezing and the post-immunity policy: Held unchanged; no slot counter (§5.6, §10.5).
4. Deceptive moves: twin options per context; an NPC with its own contradicting evidence may call a bluff in the same exchange (§7.3, §10.6.3).
5. Pending NPC question lifetime after walk-away remains an implementation detail, set in the Lab.

**Authenticity review answers (STYLE_AND_SCENARIOS.md):** which alliance moves fit early versus later play, wording ranges and tone notes per style, how betrayal, suspicion and exclusion show through behavior without popups, and the journal's fit (it records statements, not truths).
