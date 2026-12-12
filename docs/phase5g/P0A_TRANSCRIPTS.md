# P0a evidence: neutral-centred candor, before and after

Synthetic profiles and seeds only. Produced by `tools/strategy/p0a_evidence.gd` (run against the baseline commit d37febe and against this branch) and checked by `tests/conversation_p0a_test.gd`. Desktop headless, strictly typed GDScript, no player input beyond the scripted opening lines.

## Finding in one paragraph

Candor was the only profile term that was not centred: an all-5 contestant scored -4, so a perfectly neutral NPC read as secretive. P0a centres it (`2h - d - p/2 - 3`, an all-5 contestant now scores 0 on every term) and moves the old threshold into a named constant (`CANDID_OPEN = 4`, equal to the old `candor >= 0`) plus a compensated `share_information` base (380 to 356). The change is deliberately behaviour-preserving: **every ranking, stance, player-facing line and NPC-to-NPC line below is byte-identical before and after.** Only the printed candor numbers move. The authenticity-relevant behaviour change (the speaker's own motive for sharing, NPC-side naming of a stirring speaker) is G1 work and will be reviewed with the combined set.

## 1. Profile terms (candor is the only column that changes)

| attribute set | candor before | candor after | info | social | guard | risk | stance before / after |
|---|---|---|---|---|---|---|---|
| neutral_all5 | -4 | 0 | 0 | 0 | 0 | 0 | sincere / sincere |
| even_keel_h6_d6_p6 | -4 | 0 | 1 | 0 | 2 | -1 | withheld / withheld |
| honest_h8 | 2 | 6 | 0 | 0 | 0 | 0 | sincere / sincere |
| reserved_p9_h6 | -4 | 0 | 4 | -1 | 5 | -4 | withheld / withheld |
| schemer_h3_d8_p7 | -12 | -8 | 2 | 0 | 5 | -2 | withheld / withheld |

All-5 (`neutral_all5`) is the headline: candor -4 before, 0 after, with info/social/guard/risk already 0.

## 2. Objective rankings by style (top three, and best share_information score)

Identical before and after for all six styles; the compensation exists to guarantee this.

| style | top three (before = after) | best share_information |
|---|---|---|
| Social Genius | form_relationship:563, form_relationship:563, form_relationship:563 | 488 |
| Shadow Strategist | investigate:443, investigate:443, share_information:421 | 421 |
| Power Player | share_information:526, share_information:526, share_information:526 | 526 |
| Competitive | share_information:491, share_information:491, share_information:491 | 491 |
| Wildcard | share_information:526, share_information:526, share_information:526 | 526 |
| Lethal Charmer | share_information:562, share_information:562, share_information:562 | 562 |

## 3. Player-facing trust conversations (NPC-led stance, Day 1)

Identical before and after.

Speaker labels corrected (review M3): an earlier version of the evidence tool read the history's NPC flag inverted, so the NPC's opening question was labelled "You" and the player's scripted answer ("Honestly? Dana.") was labelled "NPC". In each conversation the NPC asks who the player trusts, the player names Dana, and the NPC reacts. The reaction is where the stance shows: the candid all-5 NPC agrees ("I feel similarly"); the withholding profiles (even_keel_h6_d6_p6, reserved_p9_h6) do not echo agreement and stay non-committal ("Interesting. What makes you say that?"). No withholding NPC volunteers a trust name. The stance column is for listener = player and subject = the third role.

**neutral_all5**

> NPC: Got a minute? I've been wondering who you actually trust around here.  
> You: Honestly? Dana.  
> NPC: Dana? I feel similarly. What makes you say that?  

**even_keel_h6_d6_p6**

> NPC: Got a minute? I've been wondering who you actually trust around here.  
> You: Honestly? Dana.  
> NPC: Dana. Interesting. What makes you say that?  

**reserved_p9_h6**

> NPC: Can I ask you something, quietly? Who do you trust here?  
> You: Honestly? Dana.  
> NPC: Dana. Interesting. What makes you say that?  

## 4. Autonomous NPC play, day 4 (seeds 42, 99, 117)

Objective counts, resolutions and every sharing line are identical before and after.

| seed | NPC lines | objectives formed | resolved |
|---|---|---|---|
| 42 | 142 | {'form_relationship': 264, 'investigate': 72, 'learn_trust': 78, 'learn_unfamiliar': 7, 'share_information': 4} | {'form_relationship': 41, 'share_information': 2} |
| 99 | 132 | {'form_relationship': 242, 'investigate': 69, 'learn_trust': 57, 'learn_unfamiliar': 4, 'share_information': 3} | {'form_relationship': 34, 'share_information': 2} |
| 117 | 168 | {'form_relationship': 259, 'investigate': 99, 'learn_trust': 61, 'learn_unfamiliar': 5, 'share_information': 5} | {'form_relationship': 46, 'share_information': 3} |

Sharing lines observed (the authenticity reviewer should read these):

- seed 42:
  - Theo: I saw Rosa and Kip talking at the camp.
  - Theo: I noticed Rosa and Abe together at the camp. I don't know what they discussed.
- seed 99:
  - Theo: I noticed Kip and Abe together at the camp. I don't know what they discussed.
  - Theo: I noticed Lena and Wes together at the camp. I don't know what they discussed.
- seed 117:
  - Theo: I noticed Abe and Kip together at the camp. I don't know what they discussed.
  - Theo: I noticed Joy and Abe together at the camp. I don't know what they discussed.
  - Theo: I saw Wes and Rosa talking at the camp.

## 5. What the evidence pass confirms is already in the stack (not re-fixed)

| item | status at this commit | evidence |
|---|---|---|
| style-scaled objective weights | in place (`OBJECTIVE_BIAS`, base 280, Day-1 penalty) | section 2 rankings differ by style; test checks Day-1 Social Genius bonds first and Day-1 Shadow Strategist investigates legitimate evidence |
| time-weighted `conflicting_claims` | in place (`claim_weight`, `effective_weight`) | test checks a conflicting claim yields suspicion with recency/confidence weights, favours the newer record and keeps both records |
| stir-conflict | in place as a player move; NPC-side naming that ignores a stirring speaker is deferred to G1 | test checks the `stir_conflict` intent exists under Make a Move |
| rarity of false covers | in place (needs deception >= 7, guard >= 4, an incentive, and protection value above a day-scaled cover cost) | test grid: 3 of 108 attribute/trust/risk combinations produce a false cover on Day 1, all with deception >= 7 and guard >= 4 |
| sharer's motive | listener-side `possible_sharer_interest` only; speaker-side motive moves to G1 | test checks a sharer with a prior contradicting statement is discounted by the listener |

## 6. How to reproduce

```
GODOT_BIN=<godot 4.7.2> bash tools/strategy/stage_and_run.sh <source-root> tools/strategy/p0a_evidence.gd
```
Use the baseline checkout as `<source-root>` for the before column and this branch for the after column.
