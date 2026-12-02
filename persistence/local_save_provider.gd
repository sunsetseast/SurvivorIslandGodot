class_name LocalSaveProvider
extends PersistenceProvider

const SLOTS := 3
var store: LocalDataStore

func _init(data_store: LocalDataStore) -> void:
    store = data_store

func inspect(slot: int) -> Dictionary:
    if slot < 1 or slot > SLOTS:
        return {"status": "invalid_slot"}
    var best := {"status": "empty"}
    var corrupt := false
    var fingerprint := ""
    for generation in 2:
        var raw: Variant = store.read(_key(slot, generation))
        if raw == null:
            return {"status": "unavailable"}
        fingerprint += String(raw).sha256_text()
        if raw == "":
            continue
        var entry := SaveCodec.decode(raw)
        if entry.status == "unsupported":
            best = entry
            continue
        if entry.status == "corrupt":
            corrupt = true
            continue
        if best.status == "unsupported":
            continue
        if best.status == "empty" or int(entry.save_revision) > int(best.save_revision):
            best = entry
            best["generation"] = generation
    if corrupt and best.status == "empty":
        best = {"status": "corrupt"}
    best["fingerprint"] = fingerprint
    best["recovered"] = corrupt
    return best

func write(slot: int, state: Dictionary, expected_revision: int) -> Dictionary:
    return _write(slot, state, expected_revision, false)

# A user-confirmed cloud replacement keeps the prior generation recoverable.
func replace(slot: int, state: Dictionary, expected_revision: int) -> Dictionary:
    return _write(slot, state, expected_revision, true)

func _write(slot: int, state: Dictionary, expected_revision: int, replacement: bool) -> Dictionary:
    var previous := inspect(slot)
    if not previous.status in ["empty", "valid"]:
        return previous
    if int(previous.get("save_revision", 0)) != expected_revision:
        return {"status": "conflict"}
    if not replacement and previous.status == "valid" and (previous.state.season_id != state.season_id \
            or int(previous.state.revision) > int(state.revision)):
        return {"status": "conflict"}
    if not replacement and previous.status == "valid" and previous.state.get("ruleset_version", 1) >= 2:
        if state.get("ruleset_version", 1) < previous.state.get("ruleset_version") or state.get("configuration") != previous.state.get("configuration") \
                or state.get("opening_history") != previous.state.get("opening_history") \
                or state.get("initialization") != previous.state.get("initialization"):
            return {"status":"conflict"}
    if not replacement and previous.status == "valid" and previous.state.get("ruleset_version", 0) >= 4 and state.get("ruleset_version", 0) >= 4:
        if int(state.get("transaction_state", {}).get("sequence", -1)) < int(previous.state.transaction_state.sequence) or int(state.get("water_state", {}).get("completion", -1)) < int(previous.state.water_state.completion): return {"status":"conflict"}
        for tribe: String in previous.state.tribal_inventory:
            for instance: String in previous.state.tribal_inventory[tribe]:
                var old_item: Dictionary = previous.state.tribal_inventory[tribe][instance]
                if int(state.get("tribal_inventory", {}).get(tribe, {}).get(instance, {}).get("acquired_quantity", -1)) < int(old_item.acquired_quantity): return {"status":"conflict"}
        for actor: String in previous.state.water_state.statistics:
            for key: String in ["delivered_ml", "services", "points_milli"]:
                if int(state.get("water_state", {}).get("statistics", {}).get(actor, {}).get(key, -1)) < int(previous.state.water_state.statistics[actor][key]): return {"status":"conflict"}
    if not replacement and previous.status == "valid" and previous.state.get("ruleset_version",0) >= 5:
        var old: Dictionary = previous.state.gathering_state
        var next: Dictionary = state.get("gathering_state", {})
        if int(next.get("sequence", -1)) < int(old.sequence) or int(next.get("dawn", -1)) < int(old.dawn): return {"status":"conflict"}
        for actor: String in old.statistics:
            if int(next.get("statistics", {}).get(actor, {}).get("trips", -1)) < int(old.statistics[actor].trips): return {"status":"conflict"}
            for field: String in ["gathered", "delivered"]:
                for type: String in CampGathering.TYPES:
                    if int(next.get("statistics", {}).get(actor, {}).get(field, {}).get(type, -1)) < int(old.statistics[actor][field][type]): return {"status":"conflict"}
        for source: String in old.sources:
            if int(next.get("sources", {}).get(source, {}).get("generation", -1)) < int(old.sources[source].generation): return {"status":"conflict"}
    if not replacement and previous.status == "valid" and previous.state.get("ruleset_version",0) >= 6:
        var old: Dictionary = previous.state.gathering_state.harvesting
        var next: Dictionary = state.get("gathering_state",{}).get("harvesting",{})
        if int(next.get("sequence",-1))<int(old.sequence) or int(next.get("dawn",-1))<int(old.dawn): return {"status":"conflict"}
        for actor: String in old.labor:
            for field: String in ["labor","production"]:
                for type: String in CampGathering.TYPES:
                    if int(next.get(field,{}).get(actor,{}).get(type,-1))<int(old[field][actor][type]): return {"status":"conflict"}
        for id: String in old.sources:
            var row: Dictionary = next.get("sources",{}).get(id,{})
            if int(row.get("generation",-1))<int(old.sources[id].generation) or int(row.get("produced",-1))<int(old.sources[id].produced): return {"status":"conflict"}
            if row.get("generation")==old.sources[id].generation and int(row.get("contacts",-1))<int(old.sources[id].contacts): return {"status":"conflict"}
    if not replacement and previous.status == "valid" and previous.state.get("ruleset_version",0)>=7:
        var old: Dictionary=previous.state.social_state
        var next: Dictionary=state.get("social_state",{})
        if next.get("initialized_tick")!=old.initialized_tick or int(next.get("sequence",-1))<int(old.sequence): return {"status":"conflict"}
        for key: String in old.cursors:
            if int(next.get("cursors",{}).get(key,-1))<int(old.cursors[key]): return {"status":"conflict"}
        if int(state.get("tick",-1))<int(previous.state.tick): return {"status":"conflict"}
        for owner: String in old.owners:
            if int(next.get("owners",{}).get(owner,{}).get("sequence",-1))<int(old.owners[owner].sequence): return {"status":"conflict"}
            for subject: String in old.owners[owner].edges:
                var a: Dictionary=old.owners[owner].edges[subject]
                var b: Dictionary=next.get("owners",{}).get(owner,{}).get("edges",{}).get(subject,{})
                if int(b.get("day",-1))<int(a.day): return {"status":"conflict"}
                if b.get("receipts") is not String or b.receipts.length()!=512: return {"status":"conflict"}
                for index in 512:
                    var bits: int = a.receipts.substr(index,1).hex_to_int()
                    if (b.receipts.substr(index,1).hex_to_int() & bits)!=bits: return {"status":"conflict"}

                if b.get("cooldowns") is not Array or b.cooldowns.size()!=3: return {"status":"conflict"}
                for i in 3:
                    if int(b.cooldowns[i])<int(a.cooldowns[i]): return {"status":"conflict"}
                if b.day==a.day:
                    for field: String in ["positive","negative"]:
                        if b.get(field) is not Array or b[field].size()!=4: return {"status":"conflict"}
                        for i in 4:
                            if int(b[field][i])<int(a[field][i]): return {"status":"conflict"}
                    for topic: String in a.topics:
                        if not b.get("topics",{}).has(topic): return {"status":"conflict"}
                    for source: String in a.episodes:
                        var row: Dictionary=b.get("episodes",{}).get(source,{})
                        if int(row.get("generation",-1))<int(a.episodes[source].generation): return {"status":"conflict"}

    if not replacement and previous.status=="valid" and previous.state.get("ruleset_version",0)>=8:
        if not SaveCodec._valid_state(state): return {"status":"invalid_save"}
        if not TribalDynamics.monotonic(previous.state.tribal_dynamics,state.get("tribal_dynamics",{})): return {"status":"conflict"}
    if not replacement and previous.status=="valid" and previous.state.get("ruleset_version",0)>=9:
        if not SocialExchange.monotonic(previous.state.social_exchange,state.get("social_exchange",{})): return {"status":"conflict"}
    var next_revision := expected_revision + 1
    var raw := SaveCodec.encode(state, next_revision, int(Time.get_unix_time_from_system()))
    if SaveCodec.decode(raw).status != "valid":
        return {"status": "invalid_save"}
    var key := _key(slot, 1 - int(previous.get("generation", 1)))
    if not store.write(key, raw) or store.read(key) != raw:
        return {"status": "write_failed"}
    return {"status": "valid", "save_revision": next_revision}

func erase(slot: int) -> bool:
    if slot < 1 or slot > SLOTS:
        return false
    var previous := inspect(slot)
    if previous.status == "unavailable":
        return false
    var newest := int(previous.get("generation", 1))
    return store.erase(_key(slot, 1 - newest)) and store.erase(_key(slot, newest))

func _key(slot: int, generation: int) -> String:
    return "slot-%d-%d" % [slot, generation]
