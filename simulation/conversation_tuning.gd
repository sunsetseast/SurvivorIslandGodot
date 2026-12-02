class_name ConversationTuning
extends RefCounted
## Central Phase 5E tuning (OD1, OD6). Playtesting adjusts values here only.
## Values are ruleset tuning, never saved; changing one never invalidates a save.

const RULESET_VERSION := 9
## Normal local play stays on this ruleset until the owner authorizes v9 (OD4).
const NORMAL_RULESET_VERSION := 8

# OD1 conversation clock. k scales simulation time while a conversation is open;
# charge is ticks added after each resolved beat. Order is the offered order.
const CLOCK_MODES := {
    "relaxed": {"k": 0.25, "charge": 0},
    "live": {"k": 1.0, "charge": 0},
    "held": {"k": 0.0, "charge": 20},
}
const CLOCK_ORDER := ["relaxed", "live", "held"]
const DEFAULT_CLOCK_MODE := "relaxed"

# Exchange length and spacing.
const MAX_PLAYER_BEATS := 6
const NPC_BEATS := [2, 4]
const BEAT_SPACING_TICKS := 8
const INVITATION_LAPSE_TICKS := 80
# CC8: a spend_time span lasts this many world ticks (10 s Live, 40 s Relaxed;
# Held advances it immediately because Held time moves only by acts).
const SPEND_TIME_SPAN_TICKS := 40
# Bystanders hear open beats; aside beats are not overheard in 5E (OD2).
const SIGHTING_MAX_COUNT := 1000

# Bounded per-owner records (OD3). Eviction is significance-aware.
const HISTORY := 24
const CLAIMS := 24
const SIGHTINGS := 24
const EXPECTATIONS := 8
const RECENT := 8
const CHAIN := 3

# Same-day diminishing returns for distinct Connect intents per pair (percent).
const CONNECT_DECAY := [100, 50, 25]
# Repeated prying: person-reads per exchange / per directed pair per day.
const PRYING_PER_EXCHANGE := 3
const PRYING_PER_DAY := 5
# Hearsay effect cap per owner/subject/day [affinity, trust, contribution, familiarity] (OD9).
const HEARSAY_CAP := [0, 0, 10, 0]
const HEARSAY_PERCENT := 30
# Told confidence: source x trust weight (400..1000 permille) x 700 permille.
const TOLD_PERMILLE := 700
const CORROBORATION_BONUS := 100
const SECONDHAND_MAX_CONFIDENCE := 900

# OD6 NPC initiative (M3). A balancing target, never a quota: there is no daily
# maximum and no global spacing. Cooldowns are individual and context-sensitive.
const APPROACH_TARGET_PER_DAY := [3, 4] # reported against; never enforced
const INITIATIVE_EVALUATION_TICKS := 240 # base of the individual cooldown curve (5D spacing)
const INITIATIVE_CANDIDATES := 6
const INITIATIVE_NEARBY_SLOTS := 2
const NEARBY_METERS := 8.0
const PAIR_COOLDOWN_TICKS := 480 # same pair, same motive, no new evidence
const REJECTION_WILLINGNESS_PENALTY := 150 # per Later/lapse/Brush off, per pair+motive
const REJECTION_RECOVERY_PER_DAY := [100, 200] # guarded .. high social drive
const MAX_ACTIVE_PLAYER_INVITATIONS := 1
const INITIATIVE_THRESHOLD := 400 # motive score needed to act
const SEEK_TICKS := 240 # an intention waits this long for actual arrival, then lapses
const SEEK_ATTEMPTS := 3 # bounded search: re-checks of where the target was seen
const LATER_RETRY_TICKS := 120 # AS6: one retry no sooner than this after Later
# CC7 costs on the NPC's edge toward the person who put them off.
const LATER_RETRY_COST := [-1, 0, 0, 0] # only when the single retry is also put off
const BRUSH_OFF_COST := [-8, -4, 0, 0] # profile-scaled; once per NPC per day
# Motive table (SPEC 5.1): opener intent, base salience and the periods it may run in.
const MOTIVES := {
    "gratitude": {"intent":"thank_for_help", "base":420, "urgent":false, "dusk":false},
    "share_news": {"intent":"share_observation", "base":380, "urgent":true, "dusk":false},
    "get_acquainted": {"intent":"get_to_know", "base":300, "urgent":false, "dusk":false},
    "bond": {"intent":"check_in", "base":300, "urgent":false, "dusk":true},
    "practical": {"intent":"practical_request", "base":380, "urgent":true, "dusk":true},
    # Request follow-ups (5D agreement with the player as helper; requester's own view).
    "thank_request": {"intent":"thank_for_help", "base":460, "urgent":false, "dusk":true},
    "check_request": {"intent":"check_in", "base":420, "urgent":false, "dusk":true},
}
## The player's explicit answers to an NPC's practical request (UI_CONTRACT §5.3).
## agree makes a normal 5D agreement (player = helper); decline records the 5D
## declined attempt; defer records nothing. None costs affinity.
const REQUEST_ANSWERS := ["agree", "decline", "defer"]
## A follow-up (thanks or check-back) is considered only this many days after the agreement day.
const FOLLOW_UP_DAYS := 1
# practical (SPEC 5.1): the requester's own 5D urgency for a category (0..1) must
# reach PRACTICAL_URGENCY and the work must be feasible for the target; score adds
# urgency * PRACTICAL_URGENCY_WEIGHT. CC7: walking away mid-request costs WALKOUT_COST.
const PRACTICAL_URGENCY := 0.25
# Held intentions re-check presence every INTENTION_STEP_TICKS (performance; 4 s
# of game time between checks, well inside SEEK_TICKS).
const INTENTION_STEP_TICKS := 16
const PRACTICAL_URGENCY_WEIGHT := 200
const WALKOUT_COST := [-2, 0, 0, 0]
# Motive triggers (SPEC 5.1, close-out retune). SPEC's 600/550/150 sit above what
# the daily edge caps (affinity +25, trust +15, familiarity +40 per day) allow
# before day 4-5, so bond and share_news could never fire in a camp's first
# days. Values below are the design teammate's proposal, adopted.
const BOND_AFFINITY := 520
const NEWS_TRUST := 503
const ACQUAINTED_FAMILIARITY := 40
# Social-need bond path: a sociable NPC checks in on an acquainted tribemate it
# has not talked to today, only if it likes and trusts them (never guarded/tense).
const SOCIAL_NEED_DRIVE := 0.5
const NEED_AFFINITY_FLOOR := 500
const NEED_TRUST_FLOOR := 401
# Loneliness: +LONELY_PER_DAY to bond per day since this NPC last talked with
# the target (its own history), capped.
const LONELY_PER_DAY := 50
const LONELY_CAP := 150
# share_news may use a notable (kind >= NEWS_NOTABLE_KIND) memory from yesterday.
const NEWS_NOTABLE_KIND := 2
# NI14 scramble headroom: cadence reads a phase-supplied activity profile
# (percent). Camp life is 100; later phases (post-immunity scrambles) supply
# their own profile through the phase provider with no cadence code change.
const ACTIVITY_PROFILES := {"day1_arrival": 100, "camp_life": 100, "quiet": 0, "scramble_test": 250}
const SIGHT_METERS := 16.0 # physical "sight" range for seeking a target
const MAX_TICK_SPACING := 1_000_000_000
