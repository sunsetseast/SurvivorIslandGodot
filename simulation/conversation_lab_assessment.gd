class_name ConversationLabAssessment
extends RefCounted
## Measurements are evidence, never assertions that an absent feature works.
## Human semantic labels are deliberately not inferred from punctuation.
const UNIMPLEMENTED := {
    "S4":"Direct player social assertions are absent; read_person asks the listener's opinion.",
    "S6":"Day-1 game-category intents are reserved and disabled in v9.",
    "S7":"No semantic contradiction detector or correction action exists.",
    "S8":"No conversational deception detector exists.",
    "S9":"No semantic inference from conversational beliefs exists.",
    "C6":"No semantic reference-to-last-player-statement evaluator exists.",
    "M7":"No general contextual interpretation evaluator exists. L8 measures existing evidence attribution only."
}
const REVIEW := {
    "S3":"Meaningful question/answer matching needs human annotation; explicit practical answers are recorded separately.",
    "C1":"Unanswered meaningful questions need semantic annotation; punctuation is not a classifier.",
    "C3":"A refusal, topic change and a semantic dead end require contextual review.",
    "C5":"Whether a response continues the opener's purpose needs human annotation.",
    "N4":"Question-response semantic gaps need human annotation."
}
static func measure(value: Variant, n: int, method: String, status := "measured") -> Dictionary:
    return {"status":status if n > 0 else "not_measurable","value":value if n > 0 else null,"samples":n,"method":method}

static func compute(report: Dictionary) -> Dictionary:
    var result := {}
    for key: String in UNIMPLEMENTED: result[key] = {"status":"not_implemented","value":null,"samples":0,"method":UNIMPLEMENTED[key]}
    for key: String in REVIEW: result[key] = {"status":"requires_review","value":null,"samples":0,"method":REVIEW[key]}
    var offered := 0
    var invalid := 0
    var subject_checks := 0
    var correct_subjects := 0
    var expected_count := 0
    var root_resets := 0
    var followed := 0
    var strategies := {}
    var closes := {}
    var close_lengths: Array = []
    var ambiguous_costs := 0
    var ambiguous_samples := 0
    var replies := 0
    var forced := 0
    var scheduled := 0
    var scheduled_player := 0
    var scheduled_npc := 0
    var npc_pairs := 0
    var npc_openers := 0
    var ask_moves := 0
    var move_count := 0
    var npc_ask := 0
    var ask_runs := {}
    var longest_ask_run := 0
    var npc_move_count := 0
    var sig_evictions := 0
    var callbacks := 0
    var calls := 0
    var possibilities := 0
    var request_answers := 0
    var histograms := {}
    for entry: Dictionary in report.trace:
        var before: Dictionary = entry.get("before",{})
        var opportunities: Array = entry.get("opportunities",[])
        for choice: Dictionary in before.get("choices",[]):
            offered += 1
            var row: Dictionary = ConversationCatalog.INTENTS.get(choice.intent,{})
            if not opportunities.any(func(o: Dictionary) -> bool: return o.kind == row.get("requires","")): invalid += 1
            if row.get("category","") == "game": strategies[choice.intent] = true
        if entry.op == "inspect" and str(entry.step.get("label","")).begins_with("eligibility"):
            var subjects: Array = before.get("option_subjects",{}).get("read_person:trust",[])
            subject_checks += subjects.size()
            expected_count += entry.expected_subjects.size()
            for id: String in subjects:
                if entry.expected_subjects.has(id): correct_subjects += 1
        if entry.op == "act" and entry.ok:
            var intent: String = entry.chosen.intent
            move_count += 1
            if ConversationCatalog.INTENTS.get(intent,{}).get("act","") == "ask": ask_moves += 1
            if not before.get("follow_ups",[]).is_empty():
                followed += 1
                if not entry.view.get("active",false) or entry.view.get("follow_ups",[]).is_empty(): root_resets += 1
        if entry.op in ["begin","answer_invitation"] and entry.ok:
            calls += 1
            if entry.event.get("recall",false): callbacks += 1
            possibilities += opportunities.filter(func(o: Dictionary) -> bool: return o.kind in ["witnessed_work","witnessed_help","told_claim"]).size()
        request_answers += before.get("request",{}).get("answers",[]).size()
        var closed: Dictionary = entry.event if entry.event.get("type","") == "conversation_closed" else {}
        if closed.is_empty() and entry.op == "act" and not entry.view.get("active",false): closed = entry.view.get("closed",{})
        if not closed.is_empty():
            var kind := str(closed.get("by","unknown"))+":"+str(closed.get("status",closed.get("reason","")))
            closes[kind] = int(closes.get(kind,0))+1
            close_lengths.append(int(entry.event.get("step",before.get("step",0))))
            if closed.get("by","") == "unknown":
                ambiguous_samples += 1
                for delta: Array in entry.state.relationship_deltas.values():
                    if delta.any(func(v: int) -> bool: return v < 0): ambiguous_costs += 1
    for event: Dictionary in report.engine_events:
        for eviction: Dictionary in event.get("evictions",[]):
            if int(eviction.row.get("sig",0)) >= 4: sig_evictions += 1
        if event.kind == "initiative":
            if event.context == "forced_fixture": forced += 1
            else:
                scheduled += 1
                if event.intention.get("to","") == report.roles.player.id: scheduled_player += 1
                else: scheduled_npc += 1
        if event.kind in ["npc_opener","resolved_move"] and (event.kind == "npc_opener" or not event.result.is_empty()):
            var key := str(event.speaker)+":"+str(event.get("exchange",""))
            var asks: bool = ConversationCatalog.INTENTS.get(event.intent,{}).get("act","") == "ask"
            ask_runs[key] = int(ask_runs.get(key,0))+1 if asks else 0
            longest_ask_run = maxi(longest_ask_run,int(ask_runs[key]))
        if event.kind == "npc_opener": npc_openers += 1
        if event.kind != "resolved_move" or event.result.is_empty(): continue
        if event.speaker != report.roles.player.id:
            npc_move_count += 1
            if ConversationCatalog.INTENTS.get(event.intent,{}).get("act","") == "ask": npc_ask += 1
        if event.speaker != report.roles.player.id and event.listener != report.roles.player.id: npc_pairs += 1
        else: replies += 1
        var who: String = str(event.get("style","unknown"))+"|"+event.intent+"|"+str(event.get("band","unknown"))
        if not histograms.has(who): histograms[who] = {}
        var response: String = event.result.response
        histograms[who][response] = int(histograms[who].get(response,0))+1
    result.S1 = measure({"invalid":invalid,"offered":offered},offered,"Offered intents checked against actual owner-local opportunity kinds. Subject eligibility is S2.")
    result.S2 = measure({"precision":float(correct_subjects)/subject_checks if subject_checks > 0 else null,"recall":float(correct_subjects)/expected_count if expected_count > 0 else null,"offered":subject_checks,"expected":expected_count},expected_count,"L3 known active same-tribe identities excluding speaker/listener, independent of first impressions.")
    result.S5 = measure({"negative_edge_changes":ambiguous_costs},ambiguous_samples,"Engine unknown-attribution closes; count negative edge deltas at those exact commands. Not a general walk-away interpretation score.")
    result.C2 = measure({"empty_or_closed_after_followup":root_resets},followed,"Syntactic offered-follow-up continuity proxy; a legitimate close may count. Not semantic root-reset accuracy.")
    result.C4 = measure({"close_lengths":close_lengths,"coefficient_of_variation":_cv(close_lengths),"typed_closes":closes},close_lengths.size(),"Accepted engine close events and pre-close step; explicit player ends separated from cap events.")
    result.C7 = measure(closes,close_lengths.size(),"Typed close reasons only; human naturalness is not inferred.")
    result.N1 = measure({"forced_approaches":forced,"scheduled_initiatives":scheduled,"scheduled_player_approaches":scheduled_player,"scheduled_npc_exchanges":scheduled_npc,"ordinary_npc_replies_to_player_moves":replies,"npc_authored_player_openers":npc_openers,"npc_authored_move_share_including_forced_openers":float(npc_move_count+npc_openers)/(move_count+npc_move_count+npc_openers) if move_count+npc_move_count+npc_openers > 0 else null,"npc_to_npc_beats":npc_pairs},report.engine_events.size(),"Observer context distinguishes forced intentions, normal scheduler success and resolver beats. NPC-to-NPC moves are not player approaches.")
    result.N3 = measure({"player_catalog_asks":ask_moves,"player_moves":move_count,"npc_catalog_asks":npc_ask,"npc_moves":npc_move_count,"longest_same_author_catalog_ask_run":longest_ask_run},move_count+npc_move_count,"Catalog act tags only: syntactic proxy, not meaningful/rhetorical classification; player replies and autonomous moves separated in N1.")
    result.N5 = {"status":"not_implemented","value":null,"samples":0,"method":"During a player exchange the engine replies to selected player moves; there is no autonomous NPC development-move selector to sample across seeds/styles. Offered player menus are not credited as NPC-authored development."}
    result.N6 = measure({"response_histograms_by_style_intent_band":histograms,"pairwise_js_divergence":_js_pairs(histograms)},histograms.size(),"Jensen-Shannon divergence in bits for matching intent/band across observed styles. Three fixed intents per profile in L14: small samples, descriptive only. Human recognizability unmeasured.")
    var recent := {}
    var exact := 0
    var trigram_reuse: Array = []
    var npc_lines := 0
    var structures := {}
    for line: Dictionary in report.transcript:
        if line.role == "player": continue
        npc_lines += 1
        var listener: String = line.get("listener",report.roles.player.id)
        var seen: Array = recent.get(listener,[])
        var normalized := " ".join(str(line.text).to_lower().split(" ",false))
        if seen.has(normalized): exact += 1
        var prior_trigrams := {}
        for previous: String in seen:
            for gram: String in _trigrams(previous): prior_trigrams[gram] = true
        var grams := _trigrams(normalized)
        if not grams.is_empty():
            var reused := grams.filter(func(g: String) -> bool: return prior_trigrams.has(g)).size()
            trigram_reuse.append(float(reused)/grams.size())
        seen.append(normalized)
        if seen.size() > 20: seen.pop_front()
        recent[listener] = seen
        structures[str(line.intent)+":"+str(line.response)] = true
    result.R1 = measure({"repeat_count":exact,"rate":float(exact)/npc_lines if npc_lines > 0 else null},npc_lines,"Lowercase whitespace-normalized text equality against recipient's previous 20 NPC lines; punctuation retained.")
    result.R2 = measure({"mean_reused_trigram_share":_mean(trigram_reuse)},trigram_reuse.size(),"Per recipient, each line's trigrams compared to preceding 20 lines. Mean over lines containing at least one trigram.")
    result.R3 = {"status":"requires_review","value":{"intent_response_shapes":structures.size()},"samples":npc_lines,"method":"Catalog intent/response shapes reported as metadata; structural linguistic repetition needs human annotation."}
    var probes: Array = report.observations
    var seeds: Array = probes.filter(func(p: Dictionary) -> bool: return p.label == "significant_seed")
    var pressure: Array = probes.filter(func(p: Dictionary) -> bool: return p.label == "owner_pressure")
    var retained: Array = []
    var seed_ids: Array = []
    if not seeds.is_empty():
        for row: Dictionary in seeds[0].expectations: seed_ids.append(row.id)
        for probe: Dictionary in pressure:
            retained.append({"owner":probe.owner,"day":probe.day,"surviving_seed_ids":probe.expectations.filter(func(r: Dictionary) -> bool: return seed_ids.has(r.id)).map(func(r: Dictionary) -> int: return int(r.id)),"expectations":probe.expectations.size(),"history":probe.history.size()})
    result.M1 = measure({"seed_ids":seed_ids,"same_owner_pressure":retained},seed_ids.size(),"Actual accepted keep-between-us expectation IDs; same owner, class-5 synthetic competitors through SocialExchange.keep. Zero seeds is not a retention pass.")
    result.M4 = measure({"significant_evictions":sig_evictions},report.engine_events.size(),"Observer differences in bounded history/claims/sightings/expectations; capacity fixtures explicitly labelled.")
    var restores := probes.filter(func(p: Dictionary) -> bool: return p.label == "restore")
    result.M3 = measure(restores,restores.size(),"Real SaveCodec checksum/schema validation with injected synthetic catalog, then canonical persisted snapshot, differing top-level fields and social-exchange equality compared. Live talks are transient and separately counted; probe does not mutate measured season.")
    result.M6 = measure({"callback_openings":callbacks,"openings":calls,"grounded_opportunities":possibilities},calls,"Actual event.recall at opens, with available grounded-work/help/claim opportunities; zero opportunities gives no callback-capability credit.")
    result.M8 = measure(probes.filter(func(p: Dictionary) -> bool: return p.has("social_bytes")).map(func(p: Dictionary) -> Dictionary: return {"day":p.day,"tick":p.tick,"bytes":p.social_bytes}),probes.size(),"UTF-8 serialized social_exchange JSON bytes at declared checkpoints; not total save size.")
    var audited_views := 0
    var foreign_claims := 0
    var forbidden_fields := 0
    var provenance_rows := 0
    var missing_provenance := 0
    for probe: Dictionary in probes:
        if probe.has("projection_audit"):
            audited_views += int(probe.projection_audit.views)
            foreign_claims += int(probe.projection_audit.foreign_claim_ids)
            forbidden_fields += int(probe.projection_audit.forbidden_fields)
        for claim: Dictionary in probe.get("claims",[]):
            provenance_rows += 1
            if str(claim.get("origin","")).is_empty() or claim.get("chain",[]).is_empty() or str(claim.get("speaker","")).is_empty(): missing_provenance += 1
    result.M2 = measure({"foreign_claim_ids":foreign_claims,"forbidden_fields":forbidden_fields},audited_views,"Actual player conversation view plus each owner's engine projection: reject host origin/chain/confidence/truth fields and claim IDs not owned by that projection owner. Field/scope audit only; semantic leaks still need review.")
    result.M5 = measure({"missing_provenance":missing_provenance},provenance_rows,"Owned raw claim rows at checkpoints: nonempty speaker, origin and chain. This checks trace completeness, not factual truth or arbitrary multi-hop reconstruction.")
    result.U1 = {"status":"device_unverified","value":null,"samples":0,"method":"Exported desktop landscape screenshots and bounds checks recorded separately; physical iPhone Safari acceptance outstanding."}
    result.U2 = {"status":"device_unverified","value":null,"samples":0,"method":"Automated desktop scroll preservation recorded in Web verification; physical iPhone touch review outstanding."}
    result.evidence = {"enabled_game_intents":strategies.keys(),"explicit_practical_answer_options":request_answers}
    return result

static func compare(candidate: Dictionary, baseline: Dictionary) -> Dictionary:
    var changes := {}
    for key: String in candidate:
        if JSON.stringify(ConversationLab.canonical(candidate[key]),"",true) != JSON.stringify(ConversationLab.canonical(baseline.get(key)),"",true): changes[key] = {"baseline":baseline.get(key),"candidate":candidate[key]}
    return {"changed_metrics":changes,"identical":changes.is_empty(),"interpretation":"Differences are observations, not automatic improvements or regressions. Review status, denominator and methodology before judging."}

static func _trigrams(line: String) -> Array[String]:
    var words := line.split(" ",false)
    var result: Array[String] = []
    for i in maxi(0,words.size()-2): result.append(" ".join(words.slice(i,i+3)))
    return result
static func _mean(values: Array) -> Variant:
    if values.is_empty(): return null
    var total := 0.0
    for value: float in values: total += value
    return total/values.size()
static func _js_pairs(histograms: Dictionary) -> Array:
    var result: Array = []
    var keys := histograms.keys()
    for i in keys.size():
        for j in range(i+1,keys.size()):
            var a: PackedStringArray = str(keys[i]).split("|")
            var b: PackedStringArray = str(keys[j]).split("|")
            if a[0] == b[0] or a[1] != b[1] or a[2] != b[2]: continue
            var first: Dictionary = histograms[keys[i]]
            var second: Dictionary = histograms[keys[j]]
            var n := 0.0
            var m := 0.0
            for count: int in first.values(): n += count
            for count: int in second.values(): m += count
            var divergence := 0.0
            for response: String in ConversationCatalog.RESPONSES:
                var p := float(first.get(response,0))/n
                var q := float(second.get(response,0))/m
                var midpoint := (p+q)/2
                if p > 0: divergence += .5*p*log(p/midpoint)/log(2)
                if q > 0: divergence += .5*q*log(q/midpoint)/log(2)
            result.append({"a":keys[i],"b":keys[j],"samples_a":int(n),"samples_b":int(m),"bits":divergence})
    return result

static func _cv(values: Array) -> Variant:
    var mean: Variant = _mean(values)
    if mean == null or mean == 0: return null
    var variance := 0.0
    for value: float in values: variance += pow(value-float(mean),2)
    return sqrt(variance/values.size())/float(mean)
