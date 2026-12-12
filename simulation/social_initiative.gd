class_name SocialInitiative
extends RefCounted
## Phase 5E M3 NPC social initiative (SPEC §5, OD6). Pure host-side rules over a
## SeasonSimulation: no season-RNG draws (ties use keyed hashes), no scene
## access, and every motive reads only the initiator's own memories, edges,
## history and what it can currently see. There is no daily approach maximum and
## no global spacing: cadence emerges from individual, context-sensitive
## cooldowns, rejection memory and availability. The human is just another
## candidate (NEG-10); only the consent step differs (an invitation instead of
## an immediate exchange), and that branch lives in `advance`, not the scorer.

const ANSWERS := ["accept", "later", "brush_off"]
## Rows kept in `recent[owner]`: what this NPC did with an initiation.
const OUTCOMES := ["exchange", "accept", "later", "lapse", "retry_later", "brush_off"]
const REJECTIONS := ["later", "lapse", "retry_later", "brush_off"]
const STAGES := ["seek", "later", "invited"]
const INTENTION_FIELDS := 9
const RECENT_FIELDS := 8
const INVITATION_FIELDS := 10

## Phase-supplied activity level in percent (NI14). A transient test override
## may select another profile; it is never saved.
static func activity(sim: SeasonSimulation) -> int:
    var key: String=sim.initiative_profile if not sim.initiative_profile.is_empty() else sim.phase_context()
    return int(ConversationTuning.ACTIVITY_PROFILES.get(key,100))

static func period(sim: SeasonSimulation) -> String:
    return str(LivingCampRules.calendar(sim.calendar_seconds).period)

## Observable availability (SPEC §5.3). The same rule for every contestant.
static func available(sim: SeasonSimulation, id: String) -> bool:
    if not sim.roster.has(id) or sim.roster[id].status!="active": return false
    var camp: CampSimulation=sim.camps[sim.roster[id].location]
    if camp.conversations.has(id) or camp.conversations.values().has(id) or sim._live.has(id): return false
    for row: Dictionary in sim.social_exchange.invitations.values():
        if row.from==id: return false
    if sim.social_exchange.invitations.has(id) or sim.unavailable.has(id): return false
    if sim.slice_engaged.is_valid() and sim.slice_engaged.call(id): return false
    return sim._practical_safe(id)

## Can `a` currently see `b` (own perception only, never hidden coordinates)?
static func sees(sim: SeasonSimulation, a: String, b: String, near := false) -> bool:
    if sim.roster[a].location!=sim.roster[b].location: return false
    var location: String=sim.roster[a].location
    if sim.social_physical_locations.has(location):
        return sim.dynamics_observer.is_valid() and sim.dynamics_observer.call(a,b,location,"nearby" if near else "sight")
    var aa := sim._social_occupied_anchor(a)
    var bb := sim._social_occupied_anchor(b)
    if aa.is_empty() or bb.is_empty() or not SocialVisibility.clear(aa,bb): return false
    return not near or CampGathering.distance(aa,bb)<=ConversationTuning.NEARBY_METERS

## Individual spacing between initiations (SPEC §5.4): social drive and the
## phase activity profile shape it; there is no shared clock.
static func spacing(sim: SeasonSimulation, npc: String) -> int:
    var level := activity(sim)
    if level<=0: return ConversationTuning.MAX_TICK_SPACING
    var social := clampf(float(sim._profiles[npc].social),0,1)
    return maxi(1,roundi(float(ConversationTuning.INITIATIVE_EVALUATION_TICKS)*(1.5-social)*100.0/level))

static func last_initiation(sim: SeasonSimulation, npc: String) -> int:
    var last := -ConversationTuning.MAX_TICK_SPACING
    for row: Dictionary in sim.social_exchange.recent.get(npc,[]):
        last=maxi(last,int(row.tick))
    return last

## Rejection memory (NI11): each Later, lapse or Brush off for this pair and
## motive lowers willingness; it recovers per elapsed day, faster for a high
## social drive, and counts half when the evidence is new (new circumstances).
static func dampening(sim: SeasonSimulation, npc: String, target: String, motive: String, evidence: String) -> int:
    var social := clampf(float(sim._profiles[npc].social),0,1)
    var recovery := roundi(lerpf(ConversationTuning.REJECTION_RECOVERY_PER_DAY[0],ConversationTuning.REJECTION_RECOVERY_PER_DAY[1],social))
    var total := 0
    for row: Dictionary in sim.social_exchange.recent.get(npc,[]):
        if row.to!=target or row.m!=motive or row.a not in REJECTIONS: continue
        var weight := ConversationTuning.REJECTION_WILLINGNESS_PENALTY*(2 if row.a=="brush_off" else 1)
        weight=maxi(0,weight-recovery*(sim.day()-int(row.day)))
        if row.ev!=evidence: weight/=2
        total+=weight
    return total

## Hard suppressions that are not counts: Brush off (or a second put-off) ends
## this motive toward this person for today; the same pair, motive and evidence
## is not repeated within the pair cooldown.
static func suppressed(sim: SeasonSimulation, npc: String, target: String, motive: String, evidence: String) -> bool:
    for row: Dictionary in sim.social_exchange.recent.get(npc,[]):
        if row.to!=target or row.m!=motive: continue
        if row.a in ["brush_off","retry_later"] and int(row.day)==sim.day(): return true
        if row.ev==evidence and sim.tick-int(row.tick)<ConversationTuning.PAIR_COOLDOWN_TICKS: return true
    return false

## Last day this NPC's own history shows a talk with `target` (0 = never).
static func _last_talk_day(sim: SeasonSimulation, npc: String, target: String) -> int:
    var last := 0
    for row: Dictionary in sim.social_exchange.history[npc]:
        if row.with==target: last=maxi(last,int(row.day))
    return last

## Motives `npc` holds toward `target`, from its own projection only (SPEC §5.1).
## One pass over the NPC's own memories per evaluation (performance): help by
## subject and today's/yesterday's news, in memory order.
static func facts(sim: SeasonSimulation, npc: String) -> Dictionary:
    var helps := {}
    var news := []
    for memory: Dictionary in sim.social_state.owners[npc].memories:
        if int(memory.kind)>4 or memory.mode=="participant" or memory.subject==npc: continue
        if int(memory.kind)>=2:
            if not helps.has(memory.subject): helps[memory.subject]=[]
            helps[memory.subject].append(memory)
        if sim.roster[memory.subject].tribe==sim.roster[npc].tribe and (int(memory.day)==sim.day() or int(memory.day)==sim.day()-1 and int(memory.kind)>=ConversationTuning.NEWS_NOTABLE_KIND):
            news.append(memory)
    return {"helps":helps,"news":news}

## `deferred_feasibility`: evaluate() checks the target's 5D feasibility for a
## practical motive only when that motive would become the best choice (same
## result, far fewer route searches). Everything else gets fully checked rows.
static func motives(sim: SeasonSimulation, npc: String, target: String, near: bool, known := {}, deferred_feasibility := false) -> Array:
    var result := []
    var edge: Dictionary=sim.social_state.owners[npc].edges[target]
    var scores: Array=edge.scores
    var social := clampf(float(sim._profiles[npc].social),0,1)
    var stamp := "d"+str(sim.day())
    if int(scores[3])<ConversationTuning.ACQUAINTED_FAMILIARITY and (near or not sim.tribal_dynamics.pairs[npc].get(target,{}).get("first",{}).is_empty()):
        result.append({"m":"get_acquainted","ev":stamp,"s":"","score":int(ConversationTuning.MOTIVES.get_acquainted.base)+(150-int(scores[3]))+roundi(social*100)+(100 if near else 0)})
    var friend: bool=int(scores[0])>=ConversationTuning.BOND_AFFINITY
    var need: bool=social>=ConversationTuning.SOCIAL_NEED_DRIVE and int(scores[3])>=ConversationTuning.ACQUAINTED_FAMILIARITY \
        and int(scores[0])>=ConversationTuning.NEED_AFFINITY_FLOOR and int(scores[1])>=ConversationTuning.NEED_TRUST_FLOOR
    var last_talk := _last_talk_day(sim,npc,target)
    if (friend or need) and last_talk<sim.day():
        var lonely: int=0 if last_talk<=0 else mini(ConversationTuning.LONELY_CAP,ConversationTuning.LONELY_PER_DAY*(sim.day()-last_talk))
        result.append({"m":"bond","ev":stamp,"s":"","score":int(ConversationTuning.MOTIVES.bond.base)+maxi(0,int(scores[0])-ConversationTuning.BOND_AFFINITY)/2+roundi(social*200)+(100 if friend else 0)+lonely})
    var help := {}
    var news := {}
    var honesty := LivingCampRules.rating(sim.roster[npc].get("attributes",{}),"honesty")
    var mine: Dictionary=known if not known.is_empty() else facts(sim,npc)
    for memory: Dictionary in mine.helps.get(target,[]):
        if not SocialState.receipt_known(edge,sim._talk_key("thank_for_help:"+str(memory.key))): help=memory
    if int(scores[1])>=ConversationTuning.NEWS_TRUST:
        for i in range(mine.news.size()-1,-1,-1):
            if mine.news[i].subject!=target:
                news=mine.news[i]
                break
    var shortfall := practical_need(sim,npc,target,deferred_feasibility)
    if not shortfall.is_empty():
        var row := practical_row(sim,shortfall)
        # Deferred: an upper bound (highest eligible urgency, feasibility unchecked).
        if shortfall.get("deferred",false): row["deferred"]=true
        result.append(row)
    # Request follow-ups: only the requester's own 5D agreement with the target and
    # its own witnessed memory. Thanks needs the NPC to have seen the help itself
    # (the gratitude receipt then retires both); otherwise, once the deadline passes,
    # it checks back. Each fires at most once (receipt keyed by agreement id).
    if true:
        var record: Dictionary=sim.tribal_dynamics.agreements.get(target,{})
        if not record.is_empty() and record.requester==npc and sim.day()-int(record.day)<=ConversationTuning.FOLLOW_UP_DAYS:
            var ev := "a"+str(record.id)
            if record.status=="fulfilled" and record.observed:
                for memory: Dictionary in mine.helps.get(target,[]):
                    if str(memory.key)==str(record.outcome) and not SocialState.receipt_known(edge,sim._talk_key("thank_for_help:"+str(memory.key))):
                        result.append({"m":"thank_request","ev":ev,"s":str(memory.id),"score":int(ConversationTuning.MOTIVES.thank_request.base)})
                        if help.get("id")==memory.id: help={}
            elif sim.tick>int(record.deadline) and not SocialState.receipt_known(edge,sim._talk_key("check_request:"+str(record.id))):
                result.append({"m":"check_request","ev":ev,"s":str(record.id),"score":int(ConversationTuning.MOTIVES.check_request.base)})
    if not help.is_empty():
        result.append({"m":"gratitude","ev":str(help.id),"s":str(help.id),"score":int(ConversationTuning.MOTIVES.gratitude.base)+SocialState.recency(help,sim.day())/10})
    if not news.is_empty():
        result.append({"m":"share_news","ev":str(news.id),"s":str(news.id),"score":int(ConversationTuning.MOTIVES.share_news.base)+SocialState.recency(news,sim.day())/10+roundi(honesty*100)})
    return result

## practical (SPEC 5.1): the requester's own 5D urgency and public feasibility
## for the target; not repeated with a pair+category already tried today (5D).
static func practical_row(sim: SeasonSimulation, shortfall: Dictionary) -> Dictionary:
    return {"m":"practical","ev":"p"+str(shortfall.category)+str(sim.day()),"s":str(shortfall.category),"score":int(ConversationTuning.MOTIVES.practical.base)+roundi(float(shortfall.urgency)*ConversationTuning.PRACTICAL_URGENCY_WEIGHT)}

static func practical_need(sim: SeasonSimulation, npc: String, target: String, deferred := false) -> Dictionary:
    if sim.ruleset_version<8 or TribalDynamics.busy(sim.tribal_dynamics,npc,sim.tick) or TribalDynamics.busy(sim.tribal_dynamics,target,sim.tick): return {}
    var best := {}
    if sim._tick_memo_at!=sim.tick:
        sim._tick_memo.clear()
        sim._tick_memo_at=sim.tick
    for category: String in TribalDynamics.CATEGORIES:
        # Pure reads of this tick's state, memoized within the tick (performance).
        var ukey := "u:"+npc+":"+category
        if not sim._tick_memo.has(ukey): sim._tick_memo[ukey]=sim._practical_urgency(npc,category)
        var urgency: float=sim._tick_memo[ukey]
        if urgency<ConversationTuning.PRACTICAL_URGENCY or (not best.is_empty() and urgency<=float(best.urgency)): continue
        if int(sim.tribal_dynamics.attempts.get(npc+":"+target+":"+category,{}).get("day",0))==sim.day(): continue
        if deferred:
            best={"category":category,"urgency":urgency,"deferred":true}
            continue
        if not sim._feasible_now(target,category): continue
        best={"category":category,"urgency":urgency}
    return best

static func _urgent_need(sim: SeasonSimulation, npc: String) -> bool:
    if sim._tick_memo_at!=sim.tick:
        sim._tick_memo.clear()
        sim._tick_memo_at=sim.tick
    for category: String in TribalDynamics.CATEGORIES:
        var ukey := "u:"+npc+":"+category
        if not sim._tick_memo.has(ukey): sim._tick_memo[ukey]=sim._practical_urgency(npc,category)
        if float(sim._tick_memo[ukey])>=ConversationTuning.PRACTICAL_URGENCY: return true
    return false

## Candidate pool (SPEC §5.1, NI6): four relationship-relevant tribemates plus
## up to two nearby unfamiliar ones, at most six. Deterministic order.
static func pool(sim: SeasonSimulation, npc: String) -> Array:
    var rows := []
    for other: String in sim.roster:
        if other==npc or sim.roster[other].tribe!=sim.roster[npc].tribe or not available(sim,other): continue
        var scores: Array=sim.social_state.owners[npc].edges[other].scores
        rows.append({"id":other,"rel":int(scores[0])+int(scores[3]),"near":sees(sim,npc,other,true),"fam":int(scores[3])})
    rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.rel>y.rel if x.rel!=y.rel else x.id<y.id)
    var picked := []
    for row: Dictionary in rows:
        if picked.size()>=ConversationTuning.INITIATIVE_CANDIDATES-ConversationTuning.INITIATIVE_NEARBY_SLOTS: break
        picked.append(row)
    var nearby := 0
    for row: Dictionary in rows:
        if nearby>=ConversationTuning.INITIATIVE_NEARBY_SLOTS: break
        if row in picked or not row.near or row.fam>=ConversationTuning.ACQUAINTED_FAMILIARITY: continue
        picked.append(row)
        nearby+=1
    for row: Dictionary in rows:
        if picked.size()>=ConversationTuning.INITIATIVE_CANDIDATES: break
        if row not in picked: picked.append(row)
    return picked

## Evaluate at a semantic boundary (activity completion). Returns the chosen
## intention or {} (a legitimate quiet result; nothing is forced).
static func evaluate(sim: SeasonSimulation, npc: String) -> Dictionary:
    if activity(sim)<=0 or not available(sim,npc): return {}
    var now := period(sim)
    if now=="night": return {}
    var rested: bool=sim.tick-last_initiation(sim,npc)>=spacing(sim,npc)
    var social := clampf(float(sim._profiles[npc].social),0,1)
    var best := {}
    var known := facts(sim,npc)
    # Not rested: only urgent motives (share_news, practical) may bypass spacing.
    # Skip the pool entirely when neither can exist (same result, far cheaper).
    if not rested and known.news.is_empty() and not _urgent_need(sim,npc): return {}
    for candidate: Dictionary in pool(sim,npc):
        var target: String=candidate.id
        for listed: Dictionary in motives(sim,npc,target,candidate.near,known,true):
            var motive := listed
            var row: Dictionary=ConversationTuning.MOTIVES[motive.m]
            if now=="dusk" and not row.dusk: continue
            if motive.get("deferred",false):
                # Resolve the exact practical motive (5D feasibility) only if its
                # upper bound could still win; dampening >= 0 so the bound holds.
                if not rested and not row.urgent: continue
                var bound: int=int(motive.score)*activity(sim)/100
                if bound<ConversationTuning.INITIATIVE_THRESHOLD or not best.is_empty() and bound<int(best.score): continue
                var exact := practical_need(sim,npc,target)
                if exact.is_empty(): continue
                motive=practical_row(sim,exact)
            if suppressed(sim,npc,target,motive.m,motive.ev): continue
            # Urgency bypass (once per evidence item, enforced by `suppressed`).
            if not rested and not row.urgent: continue
            var score: int=int(motive.score)-dampening(sim,npc,target,motive.m,motive.ev)
            score=score*activity(sim)/100
            if score<ConversationTuning.INITIATIVE_THRESHOLD: continue
            var tie := SocialExchange.roll(str(sim.rng.seed),npc+":"+target+":"+str(motive.m)+":"+str(sim.tick))
            if best.is_empty() or score>int(best.score) or score==int(best.score) and tie<int(best.tie):
                best={"m":motive.m,"to":target,"ev":motive.ev,"s":motive.s,"score":score,"tie":tie}
    if best.is_empty(): return {}
    return {"m":best.m,"to":best.to,"st":"seek","ev":best.ev,"s":best.s,"at":sim.tick,"n":0,"r":-1,"day":sim.day()}

## Bounded search (NI3): the activity an NPC seeking someone prefers next, toward
## where it can itself see the target now; never hidden coordinates. Derived each
## tick from saved state (the intention), so save/load cannot change it.
static func preference(sim: SeasonSimulation, npc: String) -> String:
    var held: Dictionary=sim.social_exchange.intentions.get(npc,{})
    if held.is_empty() or held.st=="invited" or not sim.roster.has(held.to) or not sees(sim,npc,held.to): return ""
    var theirs: Dictionary=sim.camps[sim.roster[held.to].location].people.get(held.to,{})
    return str(theirs.activity) if theirs.get("stage")=="occupied" else ""

## Records what happened to an initiation (bounded, significance-aware ring).
static func note(sim: SeasonSimulation, npc: String, target: String, motive: String, outcome: String, evidence: String) -> void:
    if not sim.social_exchange.recent.has(npc): sim.social_exchange.recent[npc]=[]
    var sig: int={"brush_off":4,"retry_later":4,"later":3,"lapse":3}.get(outcome,1)
    SocialExchange.keep(sim.social_exchange,"recent",npc,{"id":SocialExchange.issue(sim.social_exchange),"to":target,"m":motive,"a":outcome,"ev":evidence,"tick":sim.tick,"day":sim.day(),"sig":sig})

static func valid_intention(row: Variant, owner: String, roster: Dictionary, tick: int, day: int) -> bool:
    if row is not Dictionary or row.size()!=INTENTION_FIELDS or roster.get(owner,{}).get("controller")!="ai": return false
    if not ConversationTuning.MOTIVES.has(row.get("m")) or row.get("st") not in STAGES: return false
    if not SocialExchange._same_tribe(roster,owner,row.get("to")): return false
    if row.get("ev") is not String or row.ev.length()>24 or row.get("s") is not String or row.s.length()>24: return false
    return GameStateData.integer(row.get("at"),0,tick) and GameStateData.integer(row.get("n"),0,ConversationTuning.SEEK_ATTEMPTS+1) \
        and GameStateData.integer(row.get("r"),-1,SeasonSimulation.MAX_TICK+ConversationTuning.LATER_RETRY_TICKS) and GameStateData.integer(row.get("day"),1,day)

static func valid_recent(row: Variant, owner: String, roster: Dictionary, issued: int, tick: int, day: int) -> bool:
    if row is not Dictionary or row.size()!=RECENT_FIELDS or not SocialExchange._same_tribe(roster,owner,row.get("to")): return false
    if not ConversationTuning.MOTIVES.has(row.get("m")) or row.get("a") not in OUTCOMES or row.get("ev") is not String or row.ev.length()>24: return false
    return GameStateData.integer(row.get("id"),1,issued) and GameStateData.integer(row.get("tick"),0,tick) and GameStateData.integer(row.get("day"),1,day) and GameStateData.integer(row.get("sig"),0,6)

## AS15 continuity: the earlier-day exchange this NPC itself remembers in which
## `target` asked it something (its own history only; both were present). The
## most significant, then most recent, wins. 0 when there is nothing to recall.
static func callback(sim: SeasonSimulation, npc: String, target: String) -> int:
    var best := {}
    for row: Dictionary in sim.social_exchange.history[npc]:
        if row.with!=target or row.speaker!=target or int(row.day)>=sim.day() or not ConversationLines.OPTION_LABELS.has(row.intent): continue
        if best.is_empty() or int(row.sig)>int(best.sig) or int(row.sig)==int(best.sig) and int(row.id)>int(best.id): best=row
    return int(best.get("id",0))

static func valid_invitation(row: Variant, owner: String, roster: Dictionary, issued: int, tick: int, day: int) -> bool:
    if row is not Dictionary or row.size()!=INVITATION_FIELDS or roster.get(owner,{}).get("controller")!="human": return false
    if not SocialExchange._same_tribe(roster,owner,row.get("from")) or roster[row.from].controller!="ai": return false
    if not ConversationTuning.MOTIVES.has(row.get("m")) or row.get("ev") is not String or row.ev.length()>24 or row.get("s") is not String or row.s.length()>24: return false
    if row.get("line") is not String or row.line.length()>24 or not GameStateData.integer(row.get("c"),0,issued): return false
    return GameStateData.integer(row.get("tok"),1,issued) and GameStateData.integer(row.get("at"),0,tick) and GameStateData.integer(row.get("left"),0,ConversationTuning.INVITATION_LAPSE_TICKS) and GameStateData.integer(row.get("day"),1,day)
