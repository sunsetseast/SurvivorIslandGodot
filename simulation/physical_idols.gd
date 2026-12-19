class_name PhysicalIdols
extends RefCounted
## Trusted local-session item authority. No discovery rolls or location projection.
## Scene supplies current physical contact evidence, for humans and NPCs alike.
const REACH := 0.85
const KINDS := ["package", "idol", "note", "wrapping", "clue"]
var state: Dictionary = {}
var host: LocalGameSession
var contact := Callable()
# Transient physical access, never serialized. Knowledge remains in owner memory.
var access: Dictionary = {}
signal changed

func _init(session: LocalGameSession, saved: Dictionary) -> void:
    host=session
    state=saved.duplicate(true)

static func fixture() -> Dictionary:
    var result := {"version":1,"fixture":"tonsai-5h1","rules":{"label":"Diagnostic idol", "validity":"Season validity and expiration are not configured."},"anchors":{},"items":{}}
    for index in 3:
        var anchor := "cache-"+str(index)
        result.anchors[anchor]={"position":[-3.0+index*3.0,0.0,-45.0],"mode":["exposed","partial","cavity"][index],"clue":"clue" if index==2 else ""}
        for kind: String in ["package","idol","note","wrapping"]:
            var id := anchor+"-"+kind
            result.items[id]={"kind":kind,"authentic":true,"origin":anchor,"owner":"","anchor":anchor if kind=="package" else "","container":anchor+"-package" if kind!="package" else "","life":"sealed" if kind=="package" else "contained"}
    result.anchors["empty"]={"position":[6.0,0.0,-45.0],"mode":"cavity","clue":""}
    result.anchors["clue-site"]={"position":[-6.0,0.0,-45.0],"mode":"exposed","clue":""}
    result.items["clue"]={"kind":"clue","authentic":true,"origin":"cache-2","owner":"","anchor":"clue-site","container":"","life":"loose"}
    return ConversationLab.canonical(result)

static func valid(value: Variant, roster: Dictionary) -> bool:
    if value is not Dictionary or value.get("anchors") is not Dictionary or value.get("items") is not Dictionary:return false
    var template: Dictionary
    if GameStateData.integer(value.get("version"),1,1):
        template=fixture()
        if value.size()!=5:return false
    elif GameStateData.integer(value.get("version"),2,2):
        template=IdolPlacement.template(value)
        if value.size()!=6 or template.is_empty() or value.get("placement")!=template.placement:return false
    else:return false
    if value.get("fixture") is not String or value.get("rules") is not Dictionary or value.get("fixture")!=template.fixture or value.get("rules")!=template.rules:return false
    if value.anchors!=template.anchors or value.items.size()!=template.items.size():return false
    for id: Variant in value.items:
        if id is not String or not template.items.has(id):return false
        var row: Variant=value.items[id]
        if row is not Dictionary or row.size()!=7:return false
        var base: Dictionary=template.items[id]
        for field: String in ["kind","authentic","origin"]:
            if typeof(row.get(field))!=typeof(base[field]) or row.get(field)!=base[field]:return false
        if row.get("owner") is not String or row.get("anchor") is not String or row.get("container") is not String or row.get("life") not in ["sealed","contained","loose","owned","opened","destroyed"]:return false
        if not row.owner.is_empty() and not roster.has(row.owner):return false
        if row.life=="contained":
            if row!=base or value.items.get(row.container,{}).get("life")!="sealed":return false
        elif row.life=="sealed":
            if row.kind!="package" or row.container!="" or (row.owner.is_empty() and row.anchor!=base.anchor) or (not row.owner.is_empty() and row.anchor!=""):return false
        elif row.life=="opened":
            if row.kind!="package" or row.owner!="" or row.anchor!="" or row.container!="":return false
        elif row.life=="destroyed":
            if row.kind not in ["note","wrapping","clue"] or row.owner!="" or row.anchor!="" or row.container!="":return false
        elif row.life=="owned":
            if row.kind=="package" or row.owner.is_empty() or row.anchor!="" or row.container!="":return false
        elif row.life=="loose":
            if row!=base or row.kind!="clue":return false
        if row.kind in ["idol","note","wrapping"] and row.life!="contained" and value.items[row.origin+"-package"].life!="opened":return false
    return true

func knows(actor: String, target: String) -> bool:
    for row: Dictionary in host.island_slice.state.memory.ledger.get(actor,[]):
        if row.prop=={"pred":"physical_examination","args":[target]}:return true
    return false

func remember(actor: String, target: String, text: String) -> void:
    if knows(actor,target):return
    ConversationMemory.remember(host.island_slice.state.memory,actor,{"kind":"observation","class":"observation","channel":"firsthand","sig":5,"tick":host.current_tick(),"place":"tonsai","confidential":true,"prop":{"pred":"physical_examination","args":[target]},"text_ref":text})

func inventory(actor: String) -> Array[String]:
    var ids: Array[String]=[]
    for id: String in state.items:
        if state.items[id].owner==actor:ids.append(id)
    ids.sort()
    return ids

func reason(actor: String, target: String, operation: String, recipient := "") -> String:
    if host.paused or host.island_slice==null or not host._simulation.roster.has(actor):return "Unavailable"
    var row: Dictionary=state.items.get(target,{})
    if operation in ["examine_cavity","dig","uncover"]:
        var required: String={"examine_cavity":"cavity","dig":"buried","uncover":"covered"}[operation]
        if not state.anchors.has(target) or state.anchors[target].mode!=required:return "Unavailable"
    elif row.is_empty():return "Unavailable"
    elif operation in ["open","read","transfer","burn","examine_owned"]:
        if row.owner!=actor:return "Not possessed"
        if operation=="open" and (row.kind!="package" or row.life!="sealed"):return "Already opened"
        if operation=="read" and row.kind not in ["note","clue"]:return "No writing"
        if operation=="burn" and row.kind not in ["note","wrapping","clue"]:return "Not eligible"
    elif operation in ["retrieve","examine_item"]:
        if row.life not in ["sealed","loose"] or row.owner!="" or row.anchor=="":return "Unavailable"
        var mode: String=state.anchors[row.anchor].mode
        if mode in IdolPlacement.HIDDEN and not knows(actor,row.anchor):return "Examine the hiding place"
        if mode in ["buried","covered"] and access.get(actor,"")!=row.anchor:return "Uncover the hiding place"
    else:return "Unavailable"
    if not contact.is_valid():return "Physical presence unavailable"
    var evidence: Dictionary=contact.call(actor,target,operation,recipient)
    if not evidence.get("safe",false):return "Stand on safe ground"
    if operation in ["retrieve","examine_item","examine_cavity","dig","uncover","transfer"] and (not evidence.get("visible",false) or float(evidence.get("distance",INF))>REACH):return "Move within physical reach"
    if operation=="transfer" and (recipient==actor or not host._simulation.roster.has(recipient)):return "Recipient unavailable"
    if operation=="burn" and not evidence.get("lit_fire",false):return "A legitimate lit fire is required"
    return ""

func act(actor: String, target: String, operation: String, recipient := "") -> Dictionary:
    var denied:=reason(actor,target,operation,recipient)
    if not denied.is_empty():return {"ok":false,"reason":denied}
    var row: Dictionary=state.items.get(target,{})
    if operation in ["examine_cavity","dig","uncover"]:
        remember(actor,target,{"examine_cavity":"Examined a natural cavity.","dig":"Examined loose earth by digging.","uncover":"Examined beneath a loose stone."}[operation])
        if operation in ["dig","uncover"]:access[actor]=target
    elif operation=="examine_item":remember(actor,target+":examined",appearance(target))
    elif operation=="retrieve":
        access.erase(actor)
        row.owner=actor;row.anchor=""
        if row.kind!="package":row.life="owned"
        remember(actor,target,"Retrieved a wrapped object." if row.kind=="package" else "Retrieved a written clue.")
    elif operation=="open":
        # One synchronous transaction, stable preallocated IDs. A repeat is rejected.
        for kind: String in ["idol","note","wrapping"]:
            var child: Dictionary=state.items[row.origin+"-"+kind]
            child.container="";child.owner=actor;child.life="owned"
        row.owner="";row.life="opened"
        remember(actor,target+":opened","Opened a package containing a stone object, a note and reusable wrapping.")
    elif operation=="examine_owned":remember(actor,target+":examined",appearance(target))
    elif operation=="read":remember(actor,target+":read",note_text(target))
    elif operation=="transfer":row.owner=recipient
    elif operation=="burn":row.owner="";row.life="destroyed"
    host._simulation.revision+=1
    changed.emit()
    return {"ok":true}

func note_text(id: String) -> String:
    if state.items[id].kind=="clue" and int(state.version)==2:return IdolPlacement.clue_text(state.items[id].origin)
    if state.items[id].kind=="clue":return "Examine the hollow stump beyond the fallen roots. A clue is not required to examine any cavity."
    return "Congratulations. You found a hidden immunity idol. "+str(state.rules.label)+". "+str(state.rules.validity)

func appearance(id: String) -> String:
    return {"package":"An opaque tied package. Its contents cannot be seen.","idol":"A carved stone object with a cord. Appearance alone does not establish validity.","note":"A congratulatory rules note. Read it to learn its contents.","wrapping":"Reusable burlap wrapping and twine, separate from the stone object.","clue":"A written clue."}[state.items[id].kind]

func genuine_idol(id: String) -> bool:
    var row: Dictionary=state.items.get(id,{})
    return row.get("kind")=="idol" and row.get("authentic")==true and row.get("life")=="owned"

func release_access(actor: String) -> void:
    if access.erase(actor):changed.emit()

func known_clues(actor: String) -> Array[String]:
    # Personal remembered writing only. No catalog, target, occupancy or coordinates.
    var result: Array[String]=[]
    for id: String in state.items:
        if state.items[id].kind=="clue" and knows(actor,id+":read"):result.append(note_text(id))
    result.sort()
    return result
