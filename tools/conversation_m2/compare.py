"""Descriptive M1/M2 comparison. No provisional numerical threshold is a pass gate.

Requires the immutable M1 baseline, a raw reproducible M1 capture, and the M2
flow-test report. Does not overwrite either baseline or manufacture capabilities.
"""
import argparse,collections,hashlib,itertools,json,math,statistics
from pathlib import Path
p=argparse.ArgumentParser(description=__doc__);p.add_argument('baseline',type=Path);p.add_argument('m1_run',type=Path);p.add_argument('m2_flow',type=Path);p.add_argument('--candidate',required=True);p.add_argument('--out',type=Path,required=True);a=p.parse_args()
b=json.loads(a.baseline.read_text());old=next(r for r in json.loads(a.m1_run.read_text())['reports'] if r['scenario']=='L6');new=json.loads(a.m2_flow.read_text())
assert old['hash']==next(r['hash'] for r in b['reports'] if r['scenario']=='L6'),'M1 capture does not match immutable baseline'
def repetition(lines):
 prior=collections.defaultdict(list);repeats=0
 for row in lines:
  text=' '.join(row['text'].lower().split());listener=row.get('listener','player')
  repeats+=int(text in prior[listener][-20:]);prior[listener].append(text)
 return {'samples':len(lines),'repeat_count':repeats,'rate':repeats/len(lines) if lines else None}
m1_player=[r for r in old['transcript'] if not r.get('npc_to_npc',False) and str(r.get('listener',''))=='1']
m1=repetition(m1_player);m2=repetition([r for r in new['benchmark_transcript'] if r['npc']]);assert m2['repeat_count']==new['repetition']['exact_repeats_last20']
# These nine transcripts are declared samples, three per personality. No claim
# of whole-engine semantic precision follows from a template-family histogram.
distributions={k:collections.Counter() for k in ('warm','reserved','direct')}
for sample in new['representative_transcripts']:
 key=('warm','reserved','direct')[sample['sample']%3]
 distributions[key].update(r['move'] for r in sample['lines'] if r['npc'])
def js(left,right):
 keys=left.keys()|right.keys();lp=sum(left.values());rp=sum(right.values());value=0
 for k in keys:
  x,y=left[k]/lp,right[k]/rp;middle=(x+y)/2
  if x:value+=.5*x*math.log2(x/middle)
  if y:value+=.5*y*math.log2(y/middle)
 return value
report={'candidate':a.candidate,'m1_engine':b['engine_commit'],'m1_baseline_sha256':hashlib.sha256(a.baseline.read_bytes()).hexdigest(),'method':'Fixed fixture policies, descriptive comparison only. M2 adds choices, memory and agendas, so content/length are not paired semantic-equivalence tests. The original M1 aggregate includes NPC-to-NPC activity and is not directly comparable to M2 player-only transcripts. Both rested-pair benchmarks retain explicit readiness fixtures.','R1':{'m1_original_all_npc':old['assessment']['R1']['value'],'m1_player_facing':m1,'m2_player_facing':m2,'player_rate_delta_percentage_points':100*(m2['rate']-m1['rate']),'m2_planned_accepted':{k:new['repetition'][k] for k in ('planned_conversations','accepted_conversations')},'actual_m2_calendar_days':sorted(set(x['day'] for x in new['repetition']['inputs']))},'T9':{'m1_cap_wraps':61,'m1_samples':90,'m2_samples':new['natural_close_samples'],'m2_reasons':new['close_reasons'],'m2_engine_gaps':new['engine_gaps'],'m2_lengths':dict(collections.Counter(new['close_lengths'])),'m2_median':statistics.median(new['close_lengths'])},'T14':{'metrics':new.get('npc_metrics',{}),'method':new.get('npc_metrics_method','Not recorded in older captures')},'T15':{'method':'Jensen-Shannon divergence (base 2) of actual NPC move-family distributions; descriptive nine-conversation sample (three policies per personality), not a semantic intelligence score.','samples':len(new['representative_transcripts']),'distributions':distributions,'pairwise_js':{x+'/'+y:js(distributions[x],distributions[y]) for x,y in itertools.combinations(distributions,2)}},'unsupported':['General semantic contradiction/deception detection','Full-season memory/persistence migration (M3)','Physical iPhone Safari acceptance; owner review pending'],'interpretation':'Less repetition or fewer questions is not automatically better dialogue. Review actual transcripts, meaningful responses, privacy and personality decisions. No metrics were used to force NPC compliance.'}
a.out.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps({k:report[k] for k in ('R1','T9','T15')},indent=2))
