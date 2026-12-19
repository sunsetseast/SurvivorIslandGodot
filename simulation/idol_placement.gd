class_name IdolPlacement
extends RefCounted
## Authored environmental opportunities, independent of occupancy. Never project this
## catalog to contestants. Future reward/flag adapters must supply real physical items.
const CATALOG := "tonsai-h2-1"
const METHODS := ["exposed","partial","cavity","buried","covered"]
const HIDDEN := ["cavity","buried","covered"]

static func locations() -> Dictionary:
    return {
        "shelter-edge":place("exposed",[6,0,-44],"Shelter", "beside the western shelter post"),
        "well-path":place("exposed",[104,0,36],"Water well", "beside the well's western approach"),
        "fig-roots":place("partial",[39,0,2],"Ancient buttress fig", "among the low roots beside the great fig"),
        "root-bridge":place("partial",[85,0,-2],"Root bridge", "among the roots beside the root bridge"),
        "storm-stump":place("cavity",[27,0,-10],"Hollow storm stump", "in the small broken stump beside the tall hollow storm stump"),
        "fallen-tree":place("cavity",[59,0,53],"Fallen giant", "in the small broken stump beside the fallen giant and its root plate"),
        "tamarind-earth":place("buried",[-6,0,40],"Leaning tamarind", "under the loose earth beside the leaning tamarind"),
        "fern-earth":place("buried",[39,0,77],"Fern bowl", "under the loose earth beside the fern-filled bowl"),
        "limestone-stone":place("covered",[16,0,61],"Limestone fissure", "beneath the small loose stone on the trail approach to the limestone fissure"),
        "roof-stone":place("covered",[-22,0,92],"Limestone roof", "beneath the small loose stone beside the limestone roof")}

static func place(mode: String, at: Array, landmark: String, description: String) -> Dictionary:
    return {"position":at,"mode":mode,"landmark":landmark,"description":description,"clue":""}

static func clue_sites() -> Dictionary:
    # Readable visible/partly screened scrolls, never another hidden-cache puzzle.
    return {"storm-stump":[-4,0,-28],"fallen-tree":[53,0,36],"tamarind-earth":[-4,0,-8],"fern-earth":[25,0,59],"limestone-stone":[6,0,58],"roof-stone":[-17,0,86]}

static func clue_text(destination: String) -> String:
    var row: Dictionary=locations()[destination]
    match destination:
        "storm-stump":return "LANDMARK NOTE\nFollow the freshwater trail from camp to the tall hollow storm stump. Look nearby, in the small broken stump. Examine its natural hollow."
        "fallen-tree":return "RIDDLE\nA giant lies down, its roots raised to the sky. Nearby, its little broken neighbour keeps a hollow eye. Examine that small stump."
        "tamarind-earth":return "DIRECTIONS\nTake the southern forest trail to the leaning tamarind. Beside its trunk, dig in the loose earth. You need no special token to dig there."
        "fern-earth":return "LANDMARK NOTE\nAt the fern-filled bowl on the boulder loop, look beside the ferns. Dig in the loose earth."
        "limestone-stone":return "DIRECTIONS\nFrom the boulder loop, take the short spur toward the limestone fissure. Before the fissure, lift the small loose stone on the trail approach."
        "roof-stone":return "RIDDLE\nA roof of stone, no builder's hand. Nearby a smaller stone rests on the land. Lift that loose stone beside the limestone roof."
    return str(row.description)

static func create(seed: int, counts := {"exposed":1,"partial":1,"cavity":1,"buried":1,"covered":1}) -> Dictionary:
    if seed<0 or seed>2147483647 or counts.size()!=METHODS.size():return {}
    var anchors:=locations()
    var selected: Array[String]=[]
    for method: String in METHODS:
        if not GameStateData.integer(counts.get(method),0,2):return {}
        var candidates: Array[String]=[]
        for id: String in anchors:
            if anchors[id].mode==method:candidates.append(id)
        # Local stable ranking; does not consume season RNG or depend on Dictionary order.
        candidates.sort_custom(func(a: String,b: String) -> bool:
            return (str(seed)+":"+a).sha256_text()<(str(seed)+":"+b).sha256_text())
        for i in int(counts[method]):selected.append(candidates[i])
    selected.sort()
    var result:={"version":2,"fixture":"tonsai-h2","rules":{"label":"Exploration review idol","validity":"Season validity and expiration are not configured."},"placement":{"catalog":CATALOG,"seed":seed,"counts":counts.duplicate(true),"selected":selected},"anchors":anchors,"items":{}}
    for id: String in selected:
        for kind: String in ["package","idol","note","wrapping"]:
            result.items[id+"-"+kind]={"kind":kind,"authentic":true,"origin":id,"owner":"","anchor":id if kind=="package" else "","container":id+"-package" if kind!="package" else "","life":"sealed" if kind=="package" else "contained"}
        if anchors[id].mode in HIDDEN:
            var clue:=id+"-clue"
            var site:=id+"-clue-site"
            anchors[id].clue=clue
            anchors[site]=place("exposed",clue_sites()[id],"Written clue","a visible written clue")
            result.items[clue]={"kind":"clue","authentic":true,"origin":id,"owner":"","anchor":site,"container":"","life":"loose"}
    return ConversationLab.canonical(result)

static func template(value: Dictionary) -> Dictionary:
    var p: Variant=value.get("placement")
    if p is not Dictionary or p.size()!=4 or p.get("catalog") is not String or p.get("catalog")!=CATALOG or not GameStateData.integer(p.get("seed"),0,2147483647) or p.get("counts") is not Dictionary or p.get("selected") is not Array:return {}
    return create(int(p.seed),p.counts)
