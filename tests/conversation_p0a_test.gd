extends SceneTree
## Phase 5G P0a: neutral-centred candor, and an evidence pass that the earlier
## M4 residual fixes still hold at this baseline (presence checks only; the M4
## suites remain the authority and nothing is duplicated). Synthetic fixtures.
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok: failures += 1; printerr("FAIL: ", label)
func _attrs(sim: SeasonSimulation, id: String, overrides := {}) -> void:
    for key: String in sim.roster[id].attributes: sim.roster[id].attributes[key] = 5
    for key: String in overrides: sim.roster[id].attributes[key] = overrides[key]
func _run() -> void:
    _centred()
    _equivalence()
    _evidence_pass()
    print("conversation_p0a_test: %d checks, %d failures" % [checks, failures])
    quit(1 if failures else 0)
func _centred() -> void:
    var s := ConversationSliceSession.new(); s.start("B5")
    var sim := s.lab.sim; var npc: String = s.lab.roles.partner
    var rng_before: Variant = sim.rng.state
    sim.gameplay_styles[npc] = ""
    _attrs(sim, npc)
    var p := ConversationObjectives.profile(sim, npc)
    for term: String in ["info", "social", "candor", "guard", "risk"]:
        check(int(p[term]) == 0, "all-5 contestant: profile term %s is 0 (got %d)" % [term, int(p[term])])
    check(ConversationFlow.npc_stance(sim, npc, s.lab.roles.third) == "sincere", "all-5 contestant is sincere")
    _attrs(sim, npc, {"honesty":6}); check(int(ConversationObjectives.profile(sim, npc).candor) == 2, "honesty +1 raises candor by 2")
    _attrs(sim, npc, {"deception":6}); check(int(ConversationObjectives.profile(sim, npc).candor) == -1, "deception +1 lowers candor by 1")
    _attrs(sim, npc, {"paratend":7}); check(int(ConversationObjectives.profile(sim, npc).candor) == -1, "paratend +2 lowers candor by 1")
    _attrs(sim, npc, {"honesty":4}); check(int(ConversationObjectives.profile(sim, npc).candor) == -2, "honesty -1 lowers candor by 2")
    _attrs(sim, npc)
    sim.gameplay_styles[npc] = "Lethal Charmer"
    var lc := ConversationObjectives.profile(sim, npc)
    check(int(lc.candor) == -3 and int(lc.guard) == 2, "style layer is unchanged by P0a: Lethal Charmer at all-5 is candor -3, guard 2")
    check(ConversationFlow.npc_stance(sim, npc, s.lab.roles.third) == "withheld", "Lethal Charmer at all-5 still withholds (guard, not a lie)")
    check(sim.rng.state == rng_before, "profile and stance consume no season RNG")
    s.close()
func _equivalence() -> void:
    # The pre-centring formula (kept here only to prove equivalence): candor_old = 2h - d - p/2 - 7.
    var mismatched := 0; var cells := 0
    var s := ConversationSliceSession.new(); s.start("B5")
    var npc: String = s.lab.roles.partner
    s.lab.sim.gameplay_styles[npc] = ""
    for h: int in [1, 3, 5, 6, 8, 10]:
        for d: int in [1, 4, 5, 7, 10]:
            for pr: int in [1, 4, 5, 6, 9, 10]:
                _attrs(s.lab.sim, npc, {"honesty":h, "deception":d, "paratend":pr})
                var now := int(ConversationObjectives.profile(s.lab.sim, npc).candor)
                var old := 2 * h - d - pr / 2 - 7
                cells += 1
                if now != old + 4: mismatched += 1
                # same threshold decisions as before
                if (now >= ConversationObjectives.CANDID_OPEN) != (old >= 0): mismatched += 1
                # same share_information score as before: new base + candor*6 == old base + candor_old*6
                # (P0a's compensated base was 356; G1 retunes the live base, D-F46.)
                if 356 + now * 6 != 380 + old * 6: mismatched += 1
    check(cells == 180 and mismatched == 0, "P0a is behavior-preserving across %d attribute combinations (mismatches %d)" % [cells, mismatched])
    s.close()
func _evidence_pass() -> void:
    # #3 style-scaled objectives, Day 1, neutral attributes (the M4 suite asserts this too).
    var s := ConversationSliceSession.new(); s.start("E")
    var sim := s.lab.sim; var owner: String = s.lab.roles.partner; var me := s.lab.player(); var third: String = s.lab.roles.third
    _attrs(sim, owner)
    for other: String in sim.social_state.owners[owner].edges: sim.social_state.owners[owner].edges[other].scores = [600, 600, 500, 100]
    ConversationMemory.remember(s.slice.state.memory, owner, {"kind":"observation", "channel":"firsthand", "counterparty":me, "subject":third, "day":1, "tick":0, "sig":3, "prop":{"pred":"seen_together", "args":[me, third]}})
    sim.gameplay_styles[owner] = "Social Genius"
    check(ConversationObjectives.candidates(s.slice.state, sim, owner)[0].type == "form_relationship", "evidence #3: Day-1 Social Genius bonds before investigating")
    sim.gameplay_styles[owner] = "Shadow Strategist"
    check(ConversationObjectives.candidates(s.slice.state, sim, owner)[0].type == "investigate", "evidence #3: Day-1 Shadow Strategist investigates legitimate evidence")
    # #6 conflicting claims are time- and confidence-weighted, both records kept.
    var memory: Dictionary = s.slice.state.memory
    var old_id := ConversationMemory.remember(memory, owner, {"kind":"opinion", "channel":"told", "source":me, "counterparty":me, "subject":third, "day":1, "tick":0, "sig":3, "confidence":900, "chain":[me], "prop":{"pred":"says_trusts", "args":[me, third]}})
    var new_id := ConversationMemory.remember(memory, owner, {"kind":"opinion", "channel":"told", "source":me, "counterparty":me, "subject":third, "day":8, "tick":0, "sig":3, "confidence":700, "chain":[me], "prop":{"pred":"says_distrusts", "args":[me, third]}})
    var suspicion := ConversationObjectives.interpret(memory, owner, new_id, 8)
    var belief: Dictionary = ConversationMemory.beliefs_about(memory, owner, me).back()
    check(suspicion > 0 and belief.prop.has("weights") and belief.prop.favored_record == new_id and memory._index[owner].rows.has(old_id), "evidence #6: conflicting_claims is weighted by recency and confidence and keeps both records")
    # #2 stir-conflict intent exists as a player move; the old naming gap is G1.
    check(ConversationMoves.ROWS.has("stir_conflict") and ConversationMoves.ROWS.stir_conflict.category == "move", "evidence #2: stir-conflict intent exists under Make a Move")
    # #7 listener-side sharer motive from own earlier knowledge.
    var src: String = s.lab.roles.fourth
    ConversationMemory.remember(memory, owner, {"kind":"opinion", "channel":"told", "source":src, "counterparty":src, "subject":third, "day":1, "tick":0, "sig":3, "confidence":600, "chain":[], "prop":{"pred":"says_distrusts", "args":[src, third]}})
    var report := ConversationMemory.remember(memory, owner, {"kind":"opinion", "channel":"told", "source":src, "counterparty":src, "subject":third, "day":2, "tick":0, "sig":3, "confidence":600, "chain":[], "prop":{"pred":"says_trusts", "args":[src, third]}})
    ConversationObjectives.assess_source(memory, owner, report, 2)
    check(ConversationObjectives.source_interest(memory, owner, report), "evidence #7: a sharer with a prior contradicting statement is discounted (listener side)")
    s.close()
    # #5 false covers are rare and gated: grid at Day 1, default edges, then with a distrusted listener.
    var s2 := ConversationSliceSession.new(); s2.start("B5")
    var sim2 := s2.lab.sim; var npc: String = s2.lab.roles.partner; var listener: String = s2.lab.roles.third
    sim2.gameplay_styles[npc] = ""
    var falses := 0; var combos := 0; var gated := true
    for h: int in [3, 5, 8]:
        for d: int in [3, 5, 8]:
            for pr: int in [3, 5, 8]:
                for rk: int in [5, 8]:
                    _attrs(sim2, npc, {"honesty":h, "deception":d, "paratend":pr, "risk":rk, "bigmove":rk})
                    for trusts: Array in [[500, 500], [650, 200]]:
                        sim2.social_state.owners[npc].edges[listener].scores[1] = trusts[0]
                        sim2.social_state.owners[npc].edges[s2.lab.player()].scores[1] = trusts[1]
                        var p := ConversationObjectives.profile(sim2, npc)
                        var stance := ConversationFlow.npc_stance(sim2, npc, listener)
                        combos += 1
                        if stance == "false":
                            falses += 1
                            var sp := StrategyProfile.of(sim2, npc)
                            if -int(sp.ch.honest) < 40 or int(sp.ch.deceit_skill) < 40: gated = false
    # G1: the stance now keeps willingness (honesty) and ability (deception) apart.
    check(gated, "evidence #5: a false cover only occurs with both low willingness to be honest and high deception ability")
    print("REPORT P0A false covers: %d of %d attribute/trust/risk combinations (Day 1)" % [falses, combos])
    check(falses > 0 and falses * 4 <= combos, "evidence #5: false covers exist but stay a minority of combinations (%d of %d)" % [falses, combos])
    s2.close()
