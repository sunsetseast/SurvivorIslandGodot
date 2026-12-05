class_name ConversationSliceDemos
extends RefCounted
## Phase 5E.1 M2 demonstrations as data (contract §7), run through the real
## Laboratory harness. Synthetic fixture names only. The M1 scenario set
## (ConversationLabScenarios) and its baseline are unchanged.

const NAMES := {"player":{"name":"Sam"}, "partner":{"name":"Theo"}, "third":{"name":"Dana"}, "fourth":{"name":"Kip"},
    "fifth":{"name":"Rosa"}, "sixth":{"name":"Lena"}, "seventh":{"name":"Abe"}, "eighth":{"name":"Joy"}, "ninth":{"name":"Wes"}}
const WARM := {"likeability":8, "connections":6, "paratend":3, "aggression":3, "honesty":7}
const RESERVED := {"likeability":4, "connections":4, "paratend":9, "aggression":3, "honesty":6}
const SCHEMER := {"likeability":6, "connections":4, "paratend":7, "aggression":4, "honesty":3, "deception":8}
const DIRECT := {"likeability":5, "connections":5, "paratend":4, "aggression":8, "honesty":6}

static func _cast(overrides: Dictionary) -> Dictionary:
    var cast := NAMES.duplicate(true)
    for role: String in overrides: cast[role]["attributes"] = overrides[role]
    return cast

## Demo B setup: partner knows the player well; the player has met third,
## fourth and fifth and saw third haul water; sixth and later are unmet.
static func _trust_setup() -> Array:
    return [{"op":"meet", "a":"player", "b":"partner"}, {"op":"meet", "a":"player", "b":"third"}, {"op":"meet", "a":"player", "b":"fourth"},
        {"op":"meet", "a":"player", "b":"fifth"}, {"op":"meet", "a":"partner", "b":"third"}, {"op":"meet", "a":"partner", "b":"fourth"},
        {"op":"edge", "owner":"partner", "subject":"player", "scores":[600, 500, 500, 600]},
        {"op":"edge", "owner":"partner", "subject":"third", "scores":[560, 620, 500, 400]}]

static func all() -> Array:
    return [
        {"id":"M2.E","title":"Independent competitors: meaningful strategic choices","seed":42,"tribes":2,"cast":_cast({"partner":WARM,"third":RESERVED,"fourth":DIRECT}),"setup":_trust_setup(),"steps":[{"op":"slice_begin","with":"partner"},{"op":"choose","key":"request_confidentiality"},{"op":"choose","key":"stir_conflict","subject":"third"},{"op":"choose","key":"strategy_probe_early"},{"op":"choose","key":"strategy_unsure"},{"op":"slice_leave"}]},
        {"id":"M2.B1", "title":"Demo B: NPC-led trust conversation (gives a reason)", "seed":42, "tribes":2, "cast":_cast({"partner":WARM}), "setup":_trust_setup(),
            "steps":[{"op":"slice_approach", "from":"partner", "motive":"bond"}, {"op":"choose", "key":"answer_trust", "subject":"third"}, {"op":"choose", "key":"give_reason:@third"},
                {"op":"slice_leave"}]},
        {"id":"M2.B2", "title":"Demo B: trust question declined", "seed":42, "tribes":2, "cast":_cast({"partner":WARM}), "setup":_trust_setup(),
            "steps":[{"op":"slice_approach", "from":"partner", "motive":"bond"}, {"op":"choose", "key":"decline"}, {"op":"slice_leave"}]},
        {"id":"M2.B3", "title":"Demo B: guarded partner, player asks back", "seed":42, "tribes":2, "cast":_cast({"partner":RESERVED}), "setup":_trust_setup(),
            "steps":[{"op":"slice_approach", "from":"partner", "motive":"bond"}, {"op":"choose", "key":"answer_trust", "subject":"third"}, {"op":"choose", "key":"ask_back_view"}, {"op":"choose","key":"change_subject"},
                {"op":"slice_leave"}]},
        {"id":"M2.B4", "title":"Demo B: player says they trust the partner", "seed":42, "tribes":2, "cast":_cast({"partner":DIRECT}), "setup":_trust_setup(),
            "steps":[{"op":"slice_approach", "from":"partner", "motive":"bond"}, {"op":"choose", "key":"trust_listener"}, {"op":"slice_leave"}]},
        {"id":"M2.A", "title":"Demo A: first encounter, then recognition on return", "seed":42, "tribes":2, "cast":_cast({"sixth":WARM}), "setup":_trust_setup(),
            "steps":[{"op":"slice_begin", "with":"sixth"}, {"op":"choose", "key":"introduce_self"}, {"op":"choose", "key":"settling_rough"},
                {"op":"slice_leave"}, {"op":"advance","ticks":64}, {"op":"slice_begin", "with":"sixth"}, {"op":"choose","key":"settling_ask_back"}, {"op":"slice_leave"}]},
        {"id":"M2.B5", "title":"M4: guarded, deceptive partner answers the trust question", "seed":42, "tribes":2, "cast":_cast({"partner":SCHEMER}), "setup":_trust_setup(),
            "steps":[{"op":"slice_approach", "from":"partner", "motive":"bond"}, {"op":"choose", "key":"answer_trust", "subject":"third"}, {"op":"choose", "key":"feeling"}, {"op":"slice_leave"}]},
        {"id":"M2.C", "title":"Demo C: personal disclosure remembered later", "seed":42, "tribes":2, "cast":_cast({"partner":WARM}), "setup":_trust_setup(),
            "steps":[{"op":"slice_begin", "with":"partner"}, {"op":"choose", "key":"share_why_here"}, {"op":"slice_leave"},
                {"op":"advance", "ticks":2880}, {"op":"slice_begin", "with":"partner","quiet_request":true}, {"op":"choose","key":"personal_hard"}, {"op":"slice_leave"}]},
        {"id":"M2.D", "title":"Demo D: Day 1 strategy probe, three personalities", "seed":42, "tribes":2,
            "cast":_cast({"partner":RESERVED, "third":DIRECT, "fourth":WARM}),
            "setup":_trust_setup() + [{"op":"edge", "owner":"third", "subject":"player", "scores":[600, 500, 500, 600]}, {"op":"edge", "owner":"fourth", "subject":"player", "scores":[600, 500, 500, 600]},
                {"op":"edge", "owner":"player", "subject":"third", "scores":[600, 500, 500, 600]}, {"op":"edge", "owner":"player", "subject":"fourth", "scores":[600, 500, 500, 600]},
                {"op":"edge", "owner":"player", "subject":"partner", "scores":[600, 500, 500, 600]}],
            "steps":[{"op":"slice_begin", "with":"partner", "privacy":"aside"}, {"op":"choose", "key":"strategy_probe_early"}, {"op":"slice_leave"},
                {"op":"slice_begin", "with":"third", "privacy":"aside"}, {"op":"choose", "key":"strategy_probe_early"}, {"op":"slice_leave"},
                {"op":"slice_begin", "with":"fourth", "privacy":"aside"}, {"op":"choose", "key":"strategy_probe_early"}, {"op":"slice_leave"}]},
    ]

static func find(id: String) -> Dictionary:
    for row: Dictionary in all():
        if row.id == id: return row
    return {}

## Reproducible explicit owner-input scripts, not an interactive autoplay policy.
## Availability retries advance the actual scheduler; NPC readiness is not reset.
static func run(scenario: Dictionary) -> Dictionary:
    var session:=ConversationSliceSession.new()
    session.start(str(scenario.id).trim_prefix("M2."))
    var trace: Array=[]
    var error: String=""
    for step: Dictionary in scenario.steps:
        var result: Dictionary={"ok":true,"reason":""}
        var attempts: Array=[]
        match str(step.op):
            "slice_approach": result=session.answer_invitation("accept")
            "slice_begin":
                session.approach(str(step["with"]))
                result=session.begin(bool(step.get("quiet_request",false)))
                attempts.append({"tick":session.lab.sim.tick,"command_id":result.get("id",""),"ok":result.ok,"reason":result.get("reason","")})
                for retry in 80:
                    if result.ok:break
                    session.later(8)
                    result=session.begin(bool(step.get("quiet_request",false)))
                    attempts.append({"tick":session.lab.sim.tick,"command_id":result.get("id",""),"ok":result.ok,"reason":result.get("reason","")})
            "advance":session.later(int(step.ticks))
            "choose":
                var key: String=str(step.key)
                if key.contains("@"):
                    var role:=key.get_slice("@",1)
                    key=key.replace("@"+role,str(session.lab.roles[role]))
                result=session.choose(key,str(session.lab.roles.get(step.get("subject",""),"")))
            "slice_leave":
                if session.slice.active():result=session.choose("leave")
        trace.append({"index":trace.size(),"op":step.op,"input":step.duplicate(true),"command_id":result.get("id",""),"availability_attempts":attempts,"tick":session.lab.sim.tick,"ok":result.ok,"reason":result.get("reason","")})
        if not result.ok:error=str(result.get("reason","unknown"));break
    var report: Dictionary={"id":scenario.id,"definition":scenario,"trace":trace,"error":error,"transcript":session.history().duplicate(true),"slice_state":session.slice.to_dict(),"slice_gaps":session.slice.gaps.duplicate(true),"engine_tick":session.lab.sim.tick}
    report["hash"]=JSON.stringify(ConversationLab.canonical(report),"",true).sha256_text()
    session.close()
    return report
