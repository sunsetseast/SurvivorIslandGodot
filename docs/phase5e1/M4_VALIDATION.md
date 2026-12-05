# M4 independent contestant intelligence

Continues draft PR #32 (`phase5e1-m4` → `phase5e1-m3`) from
`66801dc9894d780e01d37711c0b83e509fdda39a`; comparison base
`3581695fd183df6344bef0ca7e91c715ecbd3ec6`. No merge. Acceptance follows the
owner's M4 directions and supplied Grok handoff/transcripts. The referenced
M4_CONTRACT.md was not included in the repository or supplied attachments.

## Corrections

- Catalog gameplay styles were absent from the roster field being read. Rebuild
  style metadata from the catalog during configure/restore, outside the v8/v9
  snapshot. Objective preferences now distinguish relationship maintenance,
  discreet investigation and information sharing/influence. Relationships,
  familiarity, observed helpful work, distrust, current availability and owned
  evidence affect priorities. Open objectives are reconsidered when context changes.
- The optional M4 hook runs before the ordinary initiative fallback only when a
  slice is attached. Normal seasons retain the legacy path and RNG consumption.
- Import an owner's actual engine sightings into that owner's M3 memory once,
  with saved cursors. NPC exchanges obey co-presence, availability, cadence and
  audience; acquaintance/bonding, trust inquiry and sharing have distinct effects.
  Withheld replies do not fabricate successful information transfer.
- Conflicting claims preserve both records. Exact proposition relevance,
  recency, confidence, provenance and relay depth determine relative weights.
  A supported source-interest hypothesis can reduce credibility; it reads only
  what the listener previously learned, never the source's hidden objective.
- Explicit source clarification respects confidentiality, audience and guardedness.
  Confidentiality requests can be declined. Stirring conflict is an explicit
  player intention, heard as a suggestion/claim rather than a fact.
- NPC false covers require a protected relationship, deceptive/guarded/risky
  profile and relationship-protection value exceeding a context-sensitive cover cost. Early deception remains possible;
  it is not the automatic answer of every guarded contestant. Intent metadata
  stays out of spoken dialogue and player-facing knowledge.
- Trust, distrust, liking without strategic trust, uncertainty, changed views,
  refusal, clarification and deliberate bluffing remain separate intentions. Player-initiated assessments also remain reachable
  through organized categories without waiting for an NPC question.
  Contradiction questions support changing one's view or correcting the record.
  Meaningful distrust follow-up questions have direct response branches.
- M4 season generations and temporary synthetic catalog use
  `user://conversation-m4`. Existing M2 slots are read-only compatibility input.
  M3 generations, normal/v9 saves, published previews and M1 baseline are retained.

## Targeted evidence before release build

Godot 4.7.2 Compatibility, Linux headless; synthetic fixtures only.

| Area | Evidence |
| --- | --- |
| Owner corrections | `conversation_m4_test.gd`: 66 checks; comparable style contexts, real interactive intentions, source protection, claim weighting, correction, exact continuation and isolation |
| Original M4 coverage | `conversation_objectives_test.gd`: 38 checks; objective lifecycle, actual engine invitation, source-aware NPC exchange/relay, supported suspicions, save round trip |
| Normal v8/v9 | All 60 pinned state/RNG/tick hashes match M3, 3000 ticks per version; no slice attached |
| M2 interaction | Slice 78; flow 888, 90 natural endings, zero missing question branches; layout 11 at 956×440 / 812×375 |
| M1 | 186 checks, including the unchanged saved baseline and scenario replay hashes |
| M3 | Memory 24; persistence 28; long-memory 20, including the actual Day-39 personal callback; authenticity 14 |
| Autonomous activity | Three seeds (42, 99, 117), 18 contestants, 8640 ticks each; no forced readiness/intentions/memories during scheduling; exact save/reload continuation in every sample |

[Measurements](M4_MEASUREMENTS.json) record actual counts, distributions, timing
methodology and deterministic hashes. Successful NPC exchanges were 71/66/84;
objectives using received reports were 0/3/6 for seeds 42/99/117 respectively.
Zero in seed 42 is retained as an observed quiet result. Evaluation of all 18
owners averaged 8.7–12.4 ms per batch on this container; successful NPC exchange
cost averaged 0.30–0.34 ms. These are desktop measurements, not iPhone budgets.
Player-initiative counts in bounded history are explicitly labelled and must not
be treated as full-run invitation frequency.

## Failed Tonsai run 47455760585

The original log confirms incomplete deposits and a 36-second jam in
`[2, "Battle of the Sexes", 7, 3]`. A controlled full deck suite with identical
staged assets, Godot version, fixtures, seeds and fixed 60-fps execution produced:

- M3: zero failures.
- Original M4: all deposits completed; the same case had a 25-second jam.
- Reverse-order isolated case: original M4 zero failures (2-second longest jam),
  then M3 zero failures (3 seconds).

Challenge physics/test sources were unchanged. The optional callback is unset in
these challenge runs; normal v8/v9 snapshots including RNG matched at all 60
checkpoints. Together with the previously reported intermittent M3 jam, evidence
supports an intermittent physics/test-order problem rather than demonstrated M4
RNG or tick contamination. The precise physical scheduling cause is unresolved.
No challenge mechanics, assertions, 8-second bound or deadlines were altered
for that deck comparison. The later independent arrival correction is below.
No CI retry was used to conceal the failure. Final-candidate CI is a separate
required release check and will be recorded in PR #32.

## Independent concurrent-arrival blocker

Exact-head run 47479902961 passed deck traffic but failed concurrent full arrival
for two tribes at the unchanged 360-second deadline. Two underway rafts blocked
one another's crossing shore courses after spending their dock recovery budgets.
The recorded nonpenetrating hull geometry (1 cm outward correction for rounded
log coordinates) stalls deterministically in both M3 and original M4 with identical
results. The real-scene probe also stalls without any static-world collision:
this is an existing vessel-to-vessel traffic defect, not a conversation/RNG or
font failure. MarooningRace was byte-identical at both comparison checkpoints.

The correction assigns deterministic right of way. The later-configured hull
backwaters once per blocking underway peer and follows a seaward passing leg;
the other holds clearance during that backwater. All travel still uses accepted
strokes and the existing hull/world collision checks. Static/dock retry caps stay
at three each; total manoeuvre diagnostics include the separate traffic yield.
No test deadline, jam bound, arrival condition, cargo or reward rule changed.

`raft_yield_test.gd` adds 39 checks: light/heavy crews, zero-input immobility,
nonpenetrating accepted poses, real arrival distance, once-only yielding and
permanently denied world clearance. Existing race authority and stalled-approach
checks pass. The unchanged natural concurrent physical test completes both tribe
formats at 142.10 / 161.68 seconds, within its existing 360-second observation.
The original published game remains untouched; this correction is only on the
unmerged candidate branch and its separate preview.

## Release verification

The full local slice-enabled build passed at `0b639c8`, including all eight
unchanged deck scenarios (all carriers deposited; maximum jam 4 seconds,
previously failing case 2 seconds). Actual mounted-PCK checks verified the source
marker, both gate flags, 18 synthetic contestants, a real conversation and
SaveCodec round trip. The packaged export passed real Chromium touch interactions
at 956×440 and 812×375, including Demo E, player-initiated bluffing, direct trust
responses, recognition, elapsed personal callback, subject changes, Back,
scrolling, browser-chrome resize, reload and unflagged normal entry.

The subsequent QA-only change teaches the browser driver to find existing free
actions inside Topics; it changes no game code. Final revision-marker export,
private-host checks, browser durability/isolation and exact-head CI evidence are
linked from the PR. Physical Safari acceptance is not inferred from Chromium.


Exported Web interactions, browser persistence, hosted integrity/access checks and
all three exact-candidate CI workflows are required before publication. Final
release evidence is recorded in [draft PR #32](https://github.com/sunsetseast/SurvivorIslandGodot/pull/32);
headless passes alone are insufficient.

## Boundaries and limitations

This remains the supported synthetic conversation slice, not full island
integration, voting, alliances or a complete strategy solver. NPC-to-NPC moves
are bounded exchanges rather than a full negotiated multi-turn strategy model.
Source-interest and conflicting-claim interpretations are uncertain beliefs;
they are not lie detection. Style tendencies can agree under the same conditions.
The M3 16-MiB supported-envelope guard, browser quota/failure reporting and
season-memory growth limitations remain; no significant memory was discarded.
Physical iPhone Safari acceptance remains with the owner.

## Private build pathway

At the final source SHA:

```sh
SURVIVOR_CONVERSATION_SLICE=1 bash ci/build-tonsai.sh
python3 tools/tonsai/package_preview.py build/tonsai build/conversation-m4-preview FULL_SOURCE_SHA
```

Stage no private cast/assets in public CI. Add the package only under the
separate owner-private `conversation-m4` path, open with `?m2play=1`, and retain
all existing deployments/downloads byte-for-byte. Verify anonymous GET and Range
requests for the page, engine, pack parts, previous previews and continuity
archive. Private host addresses and credentials stay outside this public repo.
