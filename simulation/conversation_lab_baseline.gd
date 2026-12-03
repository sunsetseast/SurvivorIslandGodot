class_name ConversationLabBaseline
extends RefCounted
const PATH := "res://docs/phase5e1/baseline_cedc8f9.json"
static func load_report(id: String) -> Dictionary:
    if not FileAccess.file_exists(PATH): return {}
    var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
    if not data is Dictionary: return {}
    for report: Dictionary in data.get("reports",[]):
        if report.scenario == id: return report
    return {}
