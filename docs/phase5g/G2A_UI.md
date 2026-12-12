# Phase 5G G2a: group conversation UI

Built against `G2A2_UI_CONTRACT.md` (§2 view, §3 events, §4 actions, §6 additions).
The group view replaces the 1:1 body inside the existing right-side island
conversation sheet (no dimming; the camp stays visible and the movement and camera
strips are untouched). In group mode the sheet runs a little lower (20 px bottom
margin instead of 55) to fit the header, transcript, selector and options.

## Components
- `tonsai/conversation/group_panel.gd` (`ConversationGroupPanel`): reads
  `source.group_view()` and calls only `group_say`, `group_invite`,
  `group_answer_join`, `group_leave` and `group_listen`. `source` is the live
  session or any contract-shaped object, so the engine drops in unchanged.
- `tonsai/conversation/group_portrait.gd`: placeholder portrait (accent circle with
  an initial, name below). Real portraits replace the circle later; no textures,
  catalog or likenesses are loaded.
- `tonsai/conversation/conversation_glyph.gd`: extra icon kinds (lock, ear,
  history, minimize, end).
- `tonsai/conversation/island_panel.gd`: shows the group panel while a group is
  active, routes the panel's clock, history, minimize and end icons to the existing
  handlers, hides its own header while grouped.

## Layout (top to bottom)
1. **Header:** one portrait per NPC participant (current speaker gold-ringed and
   labelled "speaking"), the privacy pill, and four round 48 px icons: conversation
   clock (glyph follows Relaxed/Live/Held and cycles the mode), history, minimize, end.
2. **Transcript:** one continuous parchment log. Each run of lines has one label
   "● Name → target" in the speaker's accent; the player's lines sit on the right as
   "You → Everyone", or "You → Rae · heard by all". NPC to NPC lines read
   "Lena → Theo". Join/leave/request/declined/silence are short centred italic lines
   ("Lee joined."). Auto-follows. Beat pacing from `delay_ms` is unchanged.
3. **Join bar:** non-blocking "Lee would like to join." with Let them join / Not now.
   When the group already has 3 NPCs it says so and Accept is disabled.
4. **Reply to:** Everyone + one chip per NPC, directly above the options. Choosing
   a chip is UI-only; a chosen person adds the note "heard by all". Listen sits at the
   right of the row when the engine lists the `listen` action.
5. **Options:** the `say` actions valid for the chosen target, four cells per page
   with "More ›". The subject picker shows names three across, six per page, with
   Back and "More names ›", so every `{id, name}` is reachable without scrolling.
   There is no "Back to everyone" tile; the Everyone chip does that.

## Contract additions
- `to` may be another NPC: label "Name → Name".
- New kinds (`challenge`, `defend`, `clarify`, `reference`, `change_subject`,
  `private_request`, `callback`, `inconsistency`) render as spoken lines; unknown
  kinds are still ignored.
- `privacy_note` shows as a small parenthetical on the line ("holding back", "would
  like a private word", "changes the subject"); a `wants_private_word` note on the
  latest line also appends "· Rae wants a word" to the pill.
- `listen` action: shown as Listen and repeatable. `lull: true` with no `listen`
  action shows "the conversation is quiet" instead.
- Privacy pill: "Private · just the N of us" (N counts the player), "Overheard ·
  Lee nearby" (ear icon), "Seen · Kai nearby" (eye icon).

Screenshots are llvmpipe placeholders, not device captures.
