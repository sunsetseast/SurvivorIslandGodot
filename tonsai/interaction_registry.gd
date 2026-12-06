class_name IslandInteractionRegistry
extends RefCounted
## Presentation registry. Knowledge is owned by a contestant; ownership is supplied
## by the authoritative adapter. Never enumerate raw entries into player UI.
enum Policy { PUBLIC, UNFAMILIAR, CONCEALED }
const CELL := 8.0
const IDENTIFY_METERS := 4.0
const LABEL_CAP := 4
var _entries: Dictionary = {}
var _cells: Dictionary = {}
var _discoveries: Dictionary = {}
var _observations: Dictionary = {}
var selected := ""

func register(id: String, row: Dictionary) -> void:
    assert(not id.is_empty() and row.get("position") is Vector3)
    if _entries.has(id): _remove_cell(id)
    _entries[id] = row.duplicate()
    var cell := _cell(row.position)
    if not _cells.has(cell): _cells[cell] = {}
    _cells[cell][id] = true

func unregister(id: String) -> void:
    if not _entries.has(id): return
    _remove_cell(id)
    _entries.erase(id)
    if selected == id: selected = ""

func _cell(point: Vector3) -> Vector2i:
    return Vector2i(floori(point.x / CELL), floori(point.z / CELL))

func _remove_cell(id: String) -> void:
    var cell := _cell(_entries[id].position)
    _cells[cell].erase(id)
    if _cells[cell].is_empty(): _cells.erase(cell)

func discovered(owner: String, id: String) -> bool:
    return _discoveries.get(owner, {}).has(id)

## The caller must supply trusted physical examination/witness evidence, never a
## proximity roll. Future 5H authority owns durable evidence, not this scene cache.
func discover(owner: String, id: String, evidence: bool) -> bool:
    if owner.is_empty() or not evidence or not _entries.has(id): return false
    if not _discoveries.has(owner): _discoveries[owner] = {}
    _discoveries[owner][id] = true
    return true

func eligible(owner: String, id: String, deliberate := false) -> bool:
    if not _entries.has(id): return false
    var row: Dictionary = _entries[id]
    if row.get("possessor", "") == owner and not owner.is_empty(): return true
    match int(row.get("policy", Policy.PUBLIC)):
        Policy.CONCEALED: return discovered(owner, id) and row.get("exposed", false)
        Policy.UNFAMILIAR: return deliberate or discovered(owner, id)
        _: return true

func nearby(owner: String, point: Vector3, radius := IDENTIFY_METERS, deliberate := false) -> Array[String]:
    var result: Array[String] = []
    var start := _cell(point - Vector3(radius, 0, radius))
    var end := _cell(point + Vector3(radius, 0, radius))
    for x in range(start.x, end.x + 1):
        for z in range(start.y, end.y + 1):
            for id: String in _cells.get(Vector2i(x,z), {}):
                if eligible(owner, id, deliberate) and point.distance_to(_entries[id].position) <= radius: result.append(id)
    result.sort_custom(func(a: String, b: String) -> bool:
        var da := point.distance_squared_to(_entries[a].position)
        var db := point.distance_squared_to(_entries[b].position)
        return a < b if is_equal_approx(da, db) else da < db)
    return result

func describe(owner: String, id: String, deliberate := false) -> Dictionary:
    if not eligible(owner, id, deliberate): return {}
    var row: Dictionary = _entries[id]
    var identified: bool = int(row.get("policy", Policy.PUBLIC)) == Policy.PUBLIC or discovered(owner, id) or row.get("possessor", "") == owner
    return {"id": id, "name": row.get("name", "Object") if identified else "Unfamiliar object", "category": row.get("category", "object") if identified else "object", "position": row.position}

func select(owner: String, id: String) -> bool:
    if not eligible(owner, id, true): return false
    selected = id
    return true

func observe(owner: String, id: String, tick: int, visible: bool) -> void:
    if not visible or not eligible(owner, id): return
    if not _observations.has(owner): _observations[owner] = {}
    var row: Dictionary = _entries[id]
    _observations[owner][id] = {"id": id, "name": describe(owner,id).name, "position": row.position, "tick": tick, "carrier": row.get("possessor", ""), "availability": row.get("availability", "Observed available")}

## Last-known record only: never consult current coordinates/carrier here.
func locate(owner: String, id: String) -> Dictionary:
    if not eligible(owner,id): return {}
    return _observations.get(owner, {}).get(id, {}).duplicate(true)

func known(owner: String) -> Array:
    var result: Array = []
    for id: String in _observations.get(owner, {}):
        var row := locate(owner,id)
        if not row.is_empty(): result.append(row)
    result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.id < b.id)
    return result
