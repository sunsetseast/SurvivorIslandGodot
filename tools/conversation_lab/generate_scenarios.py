import json
from pathlib import Path
import os
os.chdir(Path(__file__).resolve().parents[2])
ready={'op':'fixture','fixture':{'op':'ready','roles':['player','partner','third','fourth','fifth','sixth','seventh','eighth','ninth']}}
base=[{'op':'meet_all'},{'op':'edge','owner':'partner','subject':'player','scores':[600,500,500,600]}]
def begin(w='partner'):return {'op':'begin','with':w}
def act(i='@first',subject=''):return {'op':'act','intent':i,'subject':subject}
def inspect(label,owner='player'):return {'op':'inspect','label':label,'owner':owner}
def row(n,title,desc,steps,setup=None,**kw):return dict(id=f'L{n}',title=title,description=desc,seed=42,tribes=2,placeholder=False,setup=base if setup is None else setup,steps=steps,**kw)
forced=lambda m:{'op':'forced_approach','motive':m}
accept={'op':'answer_invitation','answer':'accept'}
end={'op':'end'}
rows=[]
rows.append(row(1,'NPC-led agenda','Forced bond opener versus scheduled initiative; engine menu and motive continuity are observed, not repaired.',[ready,forced('bond'),inspect('forced_opener'),accept]+[act() for _ in range(3)]+[end,{'op':'wait_invitation','max_ticks':2400},inspect('autonomous_first_day'),{'op':'wait_invitation','max_ticks':4800},inspect('autonomous_extended'),{'op':'fixture','fixture':{'op':'scheduling','mode':'abstract'}},{'op':'wait_invitation','max_ticks':4800},inspect('autonomous_abstract')]))
# A declared human-activity proxy diagnoses the old idle/physical headless
# fixture separately from forced NPC intentions. This is the existing report
# fixture's player scheduler on an independent fixed RNG, not NPC score tuning.
rows[0]['steps'] = rows[0]['steps'][:13]+[
 {'op':'fixture','fixture':{'op':'scheduling','mode':'abstract'}},
 {'op':'fixture','fixture':{'op':'player_proxy','enabled':True,'seed':9042}},
 {'op':'wait_invitation','max_ticks':4800},inspect('autonomous_active_player'),accept,act(),end]
rows[0]['description'] = 'Compare forced agenda, unattended physical windows, and normal abstract NPC scheduling with an explicitly seeded human activity proxy. No NPC intention or score is forced in the proxy phase.'
rows.append(row(2,'Questions and responses','Compare share-news and practical openers; meaningful-question classification requires review, request answers are explicit.',[ready,{'op':'fixture','fixture':{'op':'memory','owner':'partner','subject':'fourth','kind':1,'key':'L2:news'}},forced('share_news'),inspect('news_question'),accept,inspect('news_responses'),act(),end,ready,{'op':'fixture','fixture':{'op':'need','owner':'partner'}},dict(forced('practical'),subject='water'),inspect('practical_question'),accept,inspect('request_answers'),{'op':'answer_request','answer':'defer'},end]))
setup=[{'op':'meet','a':'player','b':'partner'}]+[{'op':'meet','a':'player','b':r} for r in ['third','fourth','fifth','sixth','seventh']]
rows.append(row(3,'Known identities and eligible subjects','Seven known same-tribe third parties are expected; five have first impressions. Asking for an opinion is not asserting one.',[begin(),inspect('eligibility'),act('read_person:trust','third'),inspect('direct_trust_absent'),{'op':'fixture','fixture':{'op':'status','owner':'third','value':'eliminated'}},inspect('eligibility_after_status'),{'op':'fixture','fixture':{'op':'meet','a':'player','b':'eighth'}},inspect('eligibility_after_encounter'),end],setup))
rows.append(row(4,'Evidence and follow-ups','A witnessed-work record is owned by the player. Measure offered follow-ups without inventing a player statement or reason.',[begin(),act('read_person:trust','third'),inspect('follow_up'),act('@follow_up'),end],base+[{'op':'memory','owner':'player','subject':'third','kind':1,'key':'L4:witnessed-work'}]))
steps=[]
for policy in ['first','follow_up','keyed']:
 for k in range(30):
  steps += [ready,begin()]+[dict(act('@follow_up' if policy=='follow_up' else '@keyed' if policy=='keyed' else '@first'),policy=policy,sample=k) for _ in range(7)]+[inspect('close:'+policy),end]
rows.append(row(5,'Conversation endings','Ninety exchanges, thirty per first/follow-up/keyed policy. Refusals and forced caps are counted separately.',steps))
steps=[]
for day in range(10):
 for k in range(4):steps += [ready,begin(),act('check_in'),act('get_to_know'),act('joke'),end]
 steps += [{'op':'advance','ticks':2880},inspect('day_checkpoint')]
for r in ['partner','third','fourth','fifth','sixth','seventh']:steps += [ready,begin(r),act('check_in'),act('get_to_know'),end]
rows.append(row(6,'Repetition over time','Forty pair exchanges across ten full 2880-tick calendar windows plus six-partner round robin; calendar days are recorded, never assumed.',steps))
steps=[ready,dict(begin(),privacy='aside'),act('read_person:trust','third'),act('keep_between_us'),end,inspect('significant_seed','partner')]
for day in range(10):steps += [{'op':'fixture','fixture':{'op':'pressure','owner':'partner','count':4,'sig':5}},inspect('owner_pressure','partner'),{'op':'restore_probe'},{'op':'advance','ticks':2880}]
steps += [ready,begin(),inspect('callback_after_pressure','partner'),end]
rows.append(row(7,'Owner-specific significant memory pressure','Day-1 keep-between-us is attempted through the engine. Forty explicitly labelled same-owner class-5 capacity fixtures exercise retention, not fabricated conversations.',steps,pressure_method='actual retention API; synthetic competing records owned by the seeded record owner'))
steps=[]
for label,by in [('world_call','unknown'),('ambiguous','unknown'),('player_movement','player')]:
 steps += [ready,{'op':'fixture','fixture':{'op':'position','owner':'player'}},{'op':'fixture','fixture':{'op':'position','owner':'partner'}},{'op':'fixture','fixture':{'op':'need','owner':'partner'}},dict(forced('practical'),subject='water'),accept,inspect('before:'+label,'partner'),{'op':'separate','a':'player','b':'partner','evidence':by},act(),inspect('after:'+label,'partner'),{'op':'rejoin','a':'player','b':'partner'}]
rows.append(row(8,'Evidence-based walk-away','Measure pinned corrections: unknown separation versus observed player movement. Context interpretation beyond existing evidence is unsupported.',steps))
rows.append(row(9,'Day-1 strategy availability','Inspect actual enabled game-category intents; unavailable proposal, alliance and target statements remain not implemented.',[begin(),inspect('day1_strategy'),act('pitch'),end]))
rows.append(row(10,'Independent social dimensions','Read-person moves ask for an NPC opinion, not assert the player opinion. Contradiction/correction/deception detection receives no vacuous credit.',[begin(),act('read_person:trust','third'),end,begin('fourth'),act('read_person:helping','third'),inspect('opinion_claims'),end]))
rows.append(row(11,'Owner-scoped provenance','Seed owned witnessed work; relay via actual share-observation/source commands and inspect only engine projections for forbidden truth fields.',[ready,forced('share_news'),accept,inspect('acquired_claim'),act('ask_source','@first'),end,begin('third'),inspect('unacquired_projection'),act('ask_source','@first'),end],base+[{'op':'memory','owner':'partner','subject':'fourth','kind':1,'key':'L11:observed'}]))
rows.append(row(12,'Long text and scrolling','Synthetic 300+ character presentation stress is labelled UI-only. Engine lines remain unchanged; mobile measurements are separate from semantic measurements.',[begin(),act(),inspect('long_text'),end],ui_fixture='A long Laboratory presentation sample. '*12))
steps=[]
for k in range(40):steps += [ready,forced(['bond','get_acquainted','bond'][k%3]),accept,act('check_in'),act('@follow_up'),end]
rows.append(row(13,'Questions versus conversational moves','Forty forced NPC-led samples. Catalog ask/tell acts are a syntactic proxy, not proof that rhetorical or meaningful questions were understood.',steps))
steps=[]
for r in ['partner','third','fourth','fifth','sixth','seventh']:steps += [ready,begin(r),act('check_in'),act('get_to_know'),act('joke'),end]
profiles=[{}, {'aggression':10}, {'paratend':10}, {'likeability':10}, {'connections':10}, {'honesty':9}]
cast={r:{'attributes':dict({'likeability':5,'connections':5,'honesty':5,'paratend':5,'aggression':5},**attrs)} for r,attrs in zip(['partner','third','fourth','fifth','sixth','seventh'],profiles)}
rows.append(row(14,'Personality contrasts','Six declared rating profiles spanning all five resolver styles, fixed intents and equal relationship bands. Response distributions are measured; human recognizability remains unmeasured.',steps,base+[{'op':'edge','owner':r,'subject':'player','scores':[600,500,500,600]} for r in ['third','fourth','fifth','sixth','seventh']],cast=cast))
rows.append(row(15,'Save/reload continuity','Compare exact saved state, transient live-talk restoration and identical continued commands; intentional release of transient talks is reported rather than hidden.',[ready,forced('bond'),{'op':'restore_probe'},accept,act(),{'op':'restore_probe'},end,{'op':'advance','ticks':2880},{'op':'restore_probe'}]))
rows.append(row(16,'Autonomous NPC-to-NPC exchanges','Two NPCs own observations about a third. Normal abstract scheduling, player unavailable elsewhere; owner-local provenance and all real resolver beats captured.',[
 {'op':'fixture','fixture':{'op':'scheduling','mode':'abstract'}},
 {'op':'fixture','fixture':{'op':'unavailable','owner':'player','reason':'elsewhere'}},
 {'op':'advance','ticks':480}]+[dict(inspect('npc_network',r),include_sightings=True) for r in ['partner','third','fourth','fifth','sixth','seventh','eighth','ninth']],base+[
 {'op':'memory','owner':'partner','subject':'fourth','kind':1,'key':'L16:partner-observed'},
 {'op':'memory','owner':'third','subject':'fourth','kind':1,'key':'L16:third-observed'}]))
# Use a source constant so Godot export includes definitions without extra loose files.
Path('simulation/conversation_lab_scenarios.gd').write_text('''class_name ConversationLabScenarios
extends RefCounted
## Reproducible M1 measurements, not future-engine success demonstrations.
const DEFINITIONS = '''+json.dumps(rows,ensure_ascii=False,indent=None).replace('true','true').replace('false','false')+'''
static func all() -> Array: return DEFINITIONS.duplicate(true)
static func ids() -> Array: return all().map(func(s: Dictionary) -> String: return s.id)
static func find(id: String) -> Dictionary:
    for row: Dictionary in all():
        if row.id == id: return row
    return {}
static func from_json(text: String) -> Array:
    var parser := JSON.new()
    if parser.parse(text) != OK: return []
    var data = ConversationLab.canonical(parser.data)
    var rows: Array = data.get("scenarios",[data]) if data is Dictionary else data if data is Array else []
    return rows.filter(func(r: Variant) -> bool: return r is Dictionary and r.get("id") is String and r.get("steps") is Array)
static func run(scenario: Dictionary) -> Dictionary:
    var lab := ConversationLab.new()
    lab.start(scenario)
    var report := lab.run_all()
    lab.close()
    return report
''')
Path('docs/phase5e1/scenario_definitions.json').write_text(json.dumps({'format':2,'scenarios':rows},indent=2)+'\n')

with Path("simulation/conversation_lab_scenarios.gd").open("a") as output:
    output.write('\n## Worst-case line per family, using the real authored template content with\n## maximum-width slots. Displayed as labelled UI samples, never engine events.\nstatic func presentation_samples() -> Array:\n    var result: Array = []\n    var families: Array = ConversationCatalog.INTENTS.keys()+ConversationTemplates.SPECIAL+ConversationTemplates.INVITE+ConversationTemplates.REQUEST\n    for family: String in families:\n        var longest := ""\n        for responses: Dictionary in ConversationTemplates._family(family).values():\n            for lines: Array in responses.values():\n                for raw: String in lines:\n                    var filled := raw\n                    for token: String in ConversationTemplates.SLOTS:\n                        filled = filled.replace(token,"W".repeat(int(ConversationTemplates.SLOT_MAX[token.substr(1,token.length()-2)])))\n                    if filled.length() > longest.length(): longest = filled\n        if not longest.is_empty(): result.append({"family":family,"text":longest})\n    return result\n')
