# Group conversation transcripts for authenticity review (Phase 5G G2a-2)

Synthetic fixture cast, seed 42, produced by tools/strategy/g2a2_group_evidence.gd on the real conversation slice. Each transcript shows the dialogue the player sees (kind, speaker, addressee, line), then a short note on what each listener privately holds. Private notes are lab-only: the player never sees credibility, suspicion or memory. Names are synthetic. Web and physical iPhone behaviour are not covered.


## 1. Addressing the whole group; a join; different readings of one person

The player (Sam) speaks to everyone. Theo trusts Dana and Lena distrusts her, so they answer differently. Kip stood within earshot, asks to join, and is let in. Rosa can see the group from further away but cannot hear it.

- `join` **Lena**: Evening, all.
- `statement` **Sam** → everyone: I think Dana has been solid for us.
- `interjection` **Lena**: Careful with Dana, though.
- `agree` **Theo** → Sam: Same here, honestly.
- `join_request` **Kip**: Mind if I join you?
- `statement` **Sam** → Kip: Pull up a spot.
- `join` **Kip**: Evening, all.
- `question` **Sam** → everyone: What does everyone make of Dana?
- `uncertain` **Kip** → Sam: I can't say much about Dana.
- `statement` **Theo** → Sam: I've got no complaints about Dana.
- `statement` **Lena** → Sam: I'd keep an eye on Dana.

*Private (lab only, never shown to the player):*
- **Theo** (trusts Dana): heard: says_trusts(Sam,Dana) participant, confidence 500; asked_view(Sam,Dana) participant, confidence 500; says_distrusts(Lena,Dana) participant, confidence 500
- **Lena** (distrusts Dana): heard: says_trusts(Sam,Dana) participant, confidence 500; asked_view(Sam,Dana) participant, confidence 500; says_trusts(Theo,Dana) participant, confidence 500
- **Kip** (overheard the first line, then joined): heard: says_trusts(Sam,Dana) overheard, confidence 550; asked_view(Sam,Dana) participant, confidence 700; says_trusts(Theo,Dana) participant, confidence 700; says_distrusts(Lena,Dana) participant, confidence 700
- **Rosa** (visual observer): heard: nothing | remembers only that the group met

## 2. A false claim to the whole group, assessed by each listener

The player claims to have seen Kip scheming. The player did not see this (recorded as false in host truth only). Theo is highly aware; Lena is not. The player's deception skill is low.

- `join` **Lena**: Evening, all.
- `statement` **Sam** → everyone: I saw Kip having a quiet strategy talk earlier.
- `agree` **Lena** → Sam: I can see that.
- `follow_up` **Theo** → Sam: How do you know?

*Private (lab only, never shown to the player):*
- **Theo** (awareness 10, sees through it): heard: seen_scheming(Kip) participant, confidence 250 | suspects: possible_pretext about Sam
- **Lena** (awareness 1, takes it at face value): heard: seen_scheming(Kip) participant, confidence 600

## 3. Joining, then a departure

A nearby NPC (Kip) asks to join and is accepted. Later the player says they can't count on Lena, who is thin-skinned and not confrontational, so she leaves on her own; the others stay.

- `join` **Lena**: Evening, all.
- `question` **Sam** → everyone: How's everyone holding up?
- `agree` **Lena** → Sam: Holding up fine.
- `agree` **Theo** → Sam: Not bad, all things considered.
- `join_request` **Kip**: Mind if I join you?
- `statement` **Sam** → Kip: Pull up a spot.
- `join` **Kip**: Evening, all.
- `statement` **Sam** → Lena: I'm not sure we can count on Lena.
- `interjection` **Kip**: Lena's been decent with me.
- `disagree` **Lena** → Sam: Hold on, I've pulled my weight.
- `leave` **Lena**: I've got things to do.

*Private (lab only, never shown to the player):*
- **Theo** (stays): heard: says_distrusts(Sam,Lena) participant, confidence 500
- **Lena** (criticised, low resilience, leaves): heard: says_distrusts(Sam,Lena) participant, confidence 500
- **Kip** (joined mid-conversation, holds only what came after): heard: says_distrusts(Sam,Lena) participant, confidence 700

## 4. A player-targeted offer made in company, then the player leaves

Lena's stored plan toward the player is a work-praise teamwork offer, which can happen in company. Theo's stored plan needs privacy, so it never runs in a group.

- `join` **Lena**: Evening, all.
- `question` **Sam** → everyone: How's everyone holding up?
- `agree` **Lena** → Sam: Holding up fine.
- `agree` **Theo** → Sam: Not bad, all things considered.
- `statement` **Lena** → Sam: You've been carrying a lot around camp. We'd work well together.
- `statement` **Sam** → Lena: Yeah, let's work together.
- `agree` **Lena** → Sam: Good. We'll make it work.
- `leave` **Sam**: (leaves the group)
- *Lab:* Lena's plan [useful_partner] ended as resolved (accepted)
- *Lab:* Theo's plan [rivals_circle] ended as reconsidered (premise_no_longer_threat)
