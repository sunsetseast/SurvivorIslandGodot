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

# OD6 NPC initiative (used from M3). A balancing target, never a quota: there is
# no daily maximum. Cooldowns are individual and context-sensitive.
const APPROACH_TARGET_PER_DAY := [3, 4]
const INITIATIVE_EVALUATION_TICKS := 240
const INITIATIVE_CANDIDATES := 6
const PAIR_COOLDOWN_TICKS := 480
const REJECTION_WILLINGNESS_PENALTY := 150
const MAX_ACTIVE_PLAYER_INVITATIONS := 1
