class_name WebStorageProbe
extends "res://exchange_storage_test.gd"
## Phase 5E real-browser storage evidence (headless Chromium via Playwright,
## tools/webstorage/run.sh). Uses the real LocalDataStore -> localStorage,
## LocalSaveProvider and SaveCodec. Two phases with a page reload between them.
## Not a CI test; desktop Chromium evidence is not iPhone acceptance.
const PREFIX := "webprobe"

func js(code: String) -> Variant: return JavaScriptBridge.eval(code,true)
func used_chars() -> int:
    return int(js("(()=>{let t=0;for(let i=0;i<localStorage.length;i++){const k=localStorage.key(i);t+=k.length+(localStorage.getItem(k)||'').length;}return t;})()"))
func out(text: String) -> void: print("WEBSTORE ",text)

func heavy_state() -> Dictionary:
    var base := make(8)
    for i in 600: base.advance(base.roster[me(base)].location)
    var old_state: Dictionary=SaveCodec.decode(SaveCodec.encode(base.snapshot(),1,100)).state
    var up_state := SeasonSimulation.restore(old_state.duplicate(true),true,9).snapshot()
    var heavy := SeasonSimulation.restore(up_state.duplicate(true),true,9)
    heavy.social_exchange=max_exchange(heavy.roster,int(up_state.tick),int(up_state.day))
    return heavy.snapshot()

func _initialize() -> void:
    if not OS.has_feature("web"):
        out("SKIP not a web build")
        return
    var phase := str(js("localStorage.getItem('webprobe-phase')||'1'"))
    var store := LocalDataStore.new(PREFIX)
    var provider := LocalSaveProvider.new(store)
    var heavy := heavy_state()
    var bytes := SaveCodec.encode(heavy,1,100).length()
    if phase=="1":
        js("Object.keys(localStorage).filter(k=>k.startsWith('webprobe')).forEach(k=>localStorage.removeItem(k))")
        out("ua=%s" % str(js("navigator.userAgent")))
        var started := Time.get_ticks_msec()
        for slot in range(1,4):
            check(provider.write(slot,heavy,0).status=="valid","slot %d generation 1" % slot)
            check(provider.write(slot,heavy,1).status=="valid","slot %d generation 2" % slot)
            check(provider.inspect(slot).state==heavy,"slot %d exact readback" % slot)
        out("six_generations bytes_per_save=%d localStorage_chars=%d ms=%d" % [bytes,used_chars(),Time.get_ticks_msec()-started])
        # Interrupted write on slot 3: a third generation lands, then its record is
        # torn (as if the tab died mid-flush in an older IDBFS-style path).
        check(provider.write(3,heavy,2).status=="valid","slot 3 generation 3")
        var newest := int(provider.inspect(3).generation)
        var key := "%s-slot-3-%d" % [PREFIX,newest]
        js("localStorage.setItem('%s', localStorage.getItem('%s').slice(0, Math.floor(localStorage.getItem('%s').length/2)))" % [key,key,key])
        js("localStorage.setItem('webprobe-phase','2')")
        out("PHASE1 checks=%d failures=%d" % [checks,failures])
        return
    # ---- Phase 2 (after a real page reload): persistence, recovery, quota.
    for slot in range(1,3):
        var entry := provider.inspect(slot)
        check(entry.status=="valid" and entry.save_revision==2 and entry.state==heavy and not entry.recovered,"slot %d survives a reload exactly" % slot)
    var torn := provider.inspect(3)
    check(torn.status=="valid" and torn.recovered and torn.save_revision==2 and torn.state==heavy,"torn newest generation recovers the previous valid save")
    check(provider.write(3,heavy,2).status=="valid" and provider.inspect(3).save_revision==3,"slot 3 writable again after recovery")
    # Quota exhaustion. Chromium charges an overwrite only for its size delta, so a
    # same-size generation still lands on a full origin (checked below). For a
    # real refusal, slot 1 keeps only its newest generation and the next write
    # needs fresh space.
    var kept := provider.inspect(1)
    check(store.erase("slot-1-%d" % (1-int(kept.generation))) and provider.inspect(1).save_revision==kept.save_revision,"slot 1 keeps its newest generation alone")
    # Fill the origin with filler until the browser refuses.
    var filled := int(js("(()=>{let n=0;for(const size of [1<<20,1<<16,1<<12,256]){const c='x'.repeat(size);for(;;){try{localStorage.setItem('webprobe-fill-'+(n++),c);}catch(e){break;}}}return n;})()"))
    var quota := used_chars()
    out("quota_chars=%d filler_records=%d" % [quota,filled])
    var before := provider.inspect(1)
    check(provider.write(1,heavy,int(before.save_revision)).status=="write_failed","quota exhaustion is reported as write_failed")
    var after := provider.inspect(1)
    check(after.status=="valid" and after.save_revision==before.save_revision and after.state==heavy,"quota failure leaves the slot's newest valid save intact")
    var same := provider.inspect(3)
    check(provider.write(3,heavy,int(same.save_revision)).status=="valid","same-size overwrite of an existing generation lands on a full origin")
    js("Object.keys(localStorage).filter(k=>k.startsWith('webprobe-fill-')).forEach(k=>localStorage.removeItem(k))")
    check(provider.write(1,heavy,int(before.save_revision)).status=="valid","slot writable again once space is freed")
    var cap: int=SaveCodec.V9_MAX_BYTES
    out("capacity: max-shape saves that fit=%d; cap-size (%d) saves that fit=%d; six cap-size generations need %d chars" % [quota/maxi(1,bytes),cap,quota/cap,6*cap])
    js("Object.keys(localStorage).filter(k=>k.startsWith('webprobe')).forEach(k=>localStorage.removeItem(k))")
    out("PHASE2 checks=%d failures=%d" % [checks,failures])
    out("DONE")
