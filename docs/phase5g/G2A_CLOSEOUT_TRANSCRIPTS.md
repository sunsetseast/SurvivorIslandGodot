# G2a closeout transcripts (synthetic cast, seed 42)

`u` = the player action (update) that produced the line; follow-on lines are capped at 3 per action.

## 1. NPC-to-NPC replies, then Listen until a natural lull (1 listen rounds; lull=true, Listen no longer offered)

- `join` u1 **Lena**: Evening, all.
- `join` u2 **Kip**: Evening, all.
- `statement` u3 **Sam**: I think Dana has been solid for us.
- `agree` u3 **Theo** → Sam: Yeah, I'd go along with that.
- `agree` u3 **Kip** → Sam: Yeah, that sounds right to me.
- `interjection` u3 **Lena**: Careful with Dana, though.
- `defend` u3 **Theo** → Lena: Hold on, Dana's been fine with me.
- `defend` u3 **Kip** → Lena: That's harsh on Dana.
- `reference` u4 **Theo**: Like Sam said, Dana's alright.

## 2. Memory callback (second conversation, days later; Lena heard Theo's view before)

- `join` u1 **Lena**: Thanks.
- `question` u2 **Sam**: What does everyone make of Dana?
- `statement` u2 **Theo** → Sam: I get on fine with Dana.
- `uncertain` u2 **Lena** → Sam: I don't know Dana well enough yet.
- `callback` u2 **Lena** → Theo: You said something like that the other day too.

## 3. Inconsistency raised with the person who made the earlier claim

- `join` u1 **Lena**: Thanks.
- `question` u2 **Sam**: What does everyone make of Dana?
- `statement` u2 **Theo** → Sam: I keep my distance from Dana a bit.
- `uncertain` u2 **Lena** → Sam: I don't know Dana well enough yet.
- `inconsistency` u2 **Lena** → Theo: That's not what you told me before about Dana.

## 4. Privacy-seeking: a contestant with a private plan asks for a word (no new effect)

- `join` u1 **Lena**: Evening, all.
- `question` u2 **Sam**: How's everyone holding up?
- `statement` u2 **Lena** → Sam: Holding up fine.
- `statement` u2 **Theo** → Sam: Not bad, all things considered.
- `private_request` u2 **Lena** → Sam: Find me after this? I'd rather talk alone. _(wants_private_word)_

## 5. Overheard vs direct (Kip overhears, then joins and hears the same claim)

- `join` u1 **Lena**: Evening, all.
- `statement` u2 **Sam**: I think Dana has been solid for us.
- `agree` u2 **Theo** → Sam: Same here, honestly.
- `join_request` u2 **Kip**: Mind if I join you?
- `join` u3 **Kip**: Evening, all.
- `statement` u4 **Sam**: I think Dana has been solid for us.
- `agree` u4 **Theo** → Sam: Count me in on that.

Kip's memory (lab only): overheard confidence [490], direct confidence [700] (overheard = min(direct-1, 70% of direct)).

