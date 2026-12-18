extends SceneTree
class ReviewSave extends ConversationIslandSave:
    func root_for(slot: int) -> String:return "user://h2-placement-regression/slot-"+str(slot)
var failures:=0
var checks:=0
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize() -> void:call_deferred("run")
func run() -> void:
    var cast:=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast);sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id);host.enable_island_conversations()
    var owner:=sim.contestant_for(sim.player_id)
    var npc: String=sim.roster.keys().filter(func(id: String)->bool:return id!=owner)[0]
    var state:=IdolPlacement.create(42)
    var variants: Dictionary={}
    for seed in 64:
        var generated:=IdolPlacement.create(seed)
        check(PhysicalIdols.valid(generated,sim.roster),"seed validates "+str(seed))
        variants[str(generated.placement.selected)]=true
    check(variants.size()>8,"new playthrough seeds provide varied authored combinations")
    check(state==IdolPlacement.create(42),"same seed exact deterministic state")
    check(IdolPlacement.create(42,{"exposed":0,"partial":0,"cavity":0,"buried":0,"covered":0}).items.is_empty(),"counts configurable; review profile is not season policy")
    check(IdolPlacement.create(-1).is_empty() and IdolPlacement.create(1,{"buried":3}).is_empty(),"invalid profile rejected")
    var idols:=PhysicalIdols.new(host,state);host.physical_idols=idols
    var contact: Dictionary={"safe":true,"visible":true,"distance":.3,"lit_fire":false}
    idols.contact=func(_a: String,_t: String,_o: String,_r: String)->Dictionary:return contact
    var save:=ReviewSave.new(LocalDataStore.new("idol-h2-test"),cast)
    save.erase(1);save.live_session=host
    check(save.write(1,host.checkpoint(),0).status=="valid","initial placement recovery generation")
    for id: String in state.placement.selected:
        var mode: String=state.anchors[id].mode
        var parcel:=id+"-package"
        if mode in IdolPlacement.HIDDEN:
            var clue: String=state.anchors[id].clue
            check(not clue.is_empty() and state.items.has(clue) and state.anchors[state.items[clue].anchor].mode in ["exposed","partial"],"mandatory discoverable physical clue "+id)
            check(not idols.act(owner,parcel,"retrieve").ok,"hidden package inaccessible before physical examination "+id)
            var operation: String={"cavity":"examine_cavity","buried":"dig","covered":"uncover"}[mode]
            contact.distance=3
            check(not idols.act(owner,id,operation).ok,"reach required for "+operation)
            contact.distance=.3;contact.visible=false
            check(not idols.act(owner,id,operation).ok,"LOS required for "+operation)
            contact.visible=true
            check(idols.act(owner,id,operation).ok and idols.inventory(owner).is_empty(),"independent physical discovery without any clue "+id)
            check(not idols.knows(npc,id),"owner-only examination knowledge "+id)
            if mode in ["buried","covered"]:
                var raw:=ConversationIslandSave.encode(sim,host.island_slice,{}, {},idols.state)
                var reload:=save.restore(raw)
                check(reload.ok and reload.session.physical_idols.access.is_empty(),"no persistent uncovered state/search trace "+id)
                if reload.ok:reload.session.close_island_conversations()
                idols.release_access(owner)
                check(not idols.act(owner,parcel,"retrieve").ok and idols.knows(owner,id),"knowledge alone cannot reopen earth/stone "+id)
                check(idols.act(owner,id,operation).ok,"repeat legitimate uncover "+id)
        check(idols.act(owner,parcel,"retrieve").ok,"shared authority retrieval "+id)
        check(not idols.act(npc,parcel,"retrieve").ok,"exclusive contested retrieval "+id)
        var raw:=ConversationIslandSave.encode(sim,host.island_slice,{}, {},idols.state)
        var reload:=save.restore(raw)
        check(reload.ok and reload.session.physical_idols.state==idols.state,"sealed possession save/load "+id)
        if reload.ok:reload.session.close_island_conversations()
        check(idols.act(owner,parcel,"open").ok and not idols.act(owner,parcel,"open").ok,"atomic opening without duplicate "+id)
        check(idols.act(owner,id+"-note","read").ok and not "final 5" in idols.note_text(id+"-note"),"rules remain configuration-driven "+id)
        check(idols.act(owner,id+"-wrapping","transfer",npc).ok,"independent packaging transfer "+id)
        check(idols.act(npc,id+"-wrapping","transfer",owner).ok,"NPC parity transfer "+id)
        # Clear possessions for next independent discovery assertion without deleting anything.
        for item: String in idols.inventory(owner):idols.act(owner,item,"transfer",npc)
    for id: String in state.items:
        if state.items[id].kind!="clue":continue
        check(idols.act(owner,id,"retrieve").ok and idols.act(owner,id,"read").ok,"physical clue possession/read "+id)
        var text:=idols.note_text(id)
        check(not text.is_empty() and not "found by" in text and not "coordinate" in text,"clue remains accurate without occupancy oracle "+id)
        check(idols.act(owner,id,"transfer",npc).ok and text in idols.known_clues(owner),"clue transfer retains personal reading "+id)
    check(idols.known_clues(owner).size()==3 and idols.known_clues(npc).is_empty(),"future knowledge interface has only personally read text")
    var raw:=ConversationIslandSave.encode(sim,host.island_slice,{}, {},idols.state)
    var reload:=save.restore(raw)
    check(reload.ok and reload.session.physical_idols.state==idols.state,"complete lifecycle save/load continuity")
    if reload.ok:reload.session.close_island_conversations()
    check(JSON.parse_string(JSON.parse_string(raw).payload).version==4,"new envelope explicitly fenced")
    var envelope: Dictionary=JSON.parse_string(JSON.parse_string(raw).payload)
    envelope.version=3
    var text:=JSON.stringify(envelope,"",true)
    check(not save.decode(JSON.stringify({"payload":text,"sha256":text.sha256_text()})).ok,"old envelope cannot smuggle new placements")
    check(save.write(1,host.checkpoint(),1).status=="valid","complete lifecycle generation")
    var manifest:=ConversationSeasonStore.manifest(save.root_for(1))
    var damaged:=FileAccess.open(save.root_for(1)+"/gen-"+str(int(manifest.active))+".json",FileAccess.WRITE)
    damaged.store_string("damaged");damaged.close()
    check(save.inspect(1).status=="corrupt","new placement checksum corruption rejected")
    var recovered:=save.recover_slot(1,int(manifest.previous))
    check(recovered.ok and recovered.session.physical_idols.state==state,"explicit recovery retains exact seeded placements")
    if recovered.ok:recovered.session.close_island_conversations()
    save.erase(1)
    for field: String in ["placement","anchors","rules","items","version","fixture"]:
        var bad:=state.duplicate(true);bad[field]=false
        check(not PhysicalIdols.valid(bad,sim.roster),"malformed "+field+" rejected")
    for field: String in ["catalog","seed","counts","selected"]:
        var bad:=state.duplicate(true);bad.placement[field]=false
        check(not PhysicalIdols.valid(bad,sim.roster),"malformed manifest "+field+" rejected")
    var bad:=state.duplicate(true);bad.anchors[state.placement.selected[0]].position[0]+=1
    check(not PhysicalIdols.valid(bad,sim.roster),"placement tampering rejected")
    check(PhysicalIdols.valid(PhysicalIdols.fixture(),sim.roster),"historical v1 fixture remains valid")
    var old:=save.restore(ConversationIslandSave.encode(sim,host.island_slice))
    check(old.ok and old.session.physical_idols==null,"no silent idol introduction into historical saves")
    if old.ok:old.session.close_island_conversations()
    host.close_island_conversations();DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("Idol placement: ",checks," checks; ",failures," failures")
    quit(1 if failures else 0)
