extends SceneTree
## Run with --main-pack from an empty working directory. Only aggregate private
## validation is printed; the catalog and portrait paths stay inside the pack.
func _initialize() -> void:
    var args:=OS.get_cmdline_user_args()
    var cast:=SurvivorContestantCatalog.new()
    var failures: Array=[]
    var portraits:=0
    var styles: Dictionary={}
    if not cast.available or cast.all().size()!=18:failures.append("catalog")
    for row: Dictionary in cast.all():
        var path: String=row.portrait_path
        if not ResourceLoader.exists(path) or load(path) is not Texture2D:failures.append("portrait")
        else:portraits+=1
        styles[row.style]=true
    if not bool(ProjectSettings.get_setting(ConversationIslandSave.SETTING,false)):failures.append("island_build_gate")
    for key: String in ["survivor_phase5e_lab/conversation_lab","survivor_phase5e_lab/conversation_slice","survivor_phase5e/v9_test_pathway"]:
        if bool(ProjectSettings.get_setting(key,false)):failures.append("unexpected_entry_gate")
    var sha: String=ProjectSettings.get_setting("marooning_build/implementation_sha","")
    if args.is_empty() or sha!=args[0]:failures.append("source")
    if ConversationIslandSave.ROOT!="user://conversation-consolidation-v10" or ConversationIslandSave.ENVELOPE_VERSION!=2 or ConversationCompatibility.BUILD!=2:failures.append("candidate_save_fence")
    var report: Dictionary={"source":sha,"catalog_entries":cast.all().size(),"portraits_loaded":portraits,"gameplay_styles":styles.size(),"island_gate":true,"other_experimental_entries":false,"passed":failures.is_empty(),"failures":failures}
    if args.size()>1:
        var file:=FileAccess.open(args[1],FileAccess.WRITE)
        file.store_string(JSON.stringify(report,"  ",true))
    print("M5_PACK ",JSON.stringify(report))
    quit(0 if failures.is_empty() else 1)
