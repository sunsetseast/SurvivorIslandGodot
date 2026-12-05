"""M2 export acceptance through real touch UI input; telemetry is read-only."""
import argparse,json,os,sys,termios
from pathlib import Path
from urllib.parse import urlsplit
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser();p.add_argument('url');p.add_argument('out',type=Path);p.add_argument('--sha',required=True);p.add_argument('--site-auth-stdin',action='store_true');a=p.parse_args();a.out.mkdir(parents=True,exist_ok=True)
credential=None
if a.site_auth_stdin:
 mode=termios.tcgetattr(sys.stdin);mode[3]&=~termios.ECHO;termios.tcsetattr(sys.stdin,termios.TCSANOW,mode)
 print('Ready for scoped Site credential JSON on hidden stdin',flush=True)
 credential=json.loads(sys.stdin.readline())['credential'];assert urlsplit(a.url).scheme=='https'
results={};errors=[];blocked=[];transcripts={}
with sync_playwright() as automation:
 options={'executable_path':'/usr/bin/chromium','args':['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']}
 if credential and os.environ.get('HTTPS_PROXY'):options['proxy']={'server':os.environ['HTTPS_PROXY']}
 browser=automation.chromium.launch(**options)
 context=browser.new_context(viewport={'width':956,'height':440},device_scale_factor=1,has_touch=True,service_workers='block')
 origin=urlsplit(a.url).netloc
 def route(request):
  u=urlsplit(request.request.url)
  if u.netloc==origin or u.scheme in ('blob','data','about'):request.continue_()
  else:blocked.append(request.request.url);request.abort()
 context.route('**/*',route)
 if credential:context.set_extra_http_headers({'OAI-Sites-Authorization':'Bearer '+credential})
 context.add_init_script("""for(const k of ['survivor-3a-slot-1-a','survivor-3a-v9test-slot-1-a']){if(localStorage.getItem(k)===null)localStorage.setItem(k,'M2-QA-SENTINEL:'+k)}""")
 page=context.new_page();page.set_default_timeout(120000)
 page.on('pageerror',lambda e:errors.append(str(e)))
 page.on('console',lambda e:errors.append(e.text) if e.type=='error' else None)
 client=context.new_cdp_session(page)
 def state():return page.evaluate('JSON.parse(window.conversationM2)')
 def wait_ready():
  page.wait_for_function('window.conversationM2 && JSON.parse(window.conversationM2).controls.scenes.center[1]>0')
  page.wait_for_timeout(150)
 def swipe(x,start,end):
  client.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':[{'x':x,'y':start}]})
  for i in range(1,9):
   client.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':[{'x':x,'y':start+(end-start)*i/8}]});page.wait_for_timeout(25)
  client.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]});page.wait_for_timeout(150)
 def tap(key):
  for attempt in range(24):
   s=state();row=s['controls'].get(key)
   if not row:raise AssertionError('No current UI control '+key+': '+str(list(s['controls'])))
   x,y=row['center'];w,h=page.viewport_size.values();menu=s['menu']
   toolbar=key in ('scenes','people','history','end','back','topics','save','load','Back')
   bounds=menu['bounds'] if menu and not toolbar else s['bounds']
   top=4 if toolbar else bounds[1]+row['size'][1]/2
   bottom=h-4 if toolbar else bounds[1]+bounds[3]-row['size'][1]/2
   if 4<x<w-4 and top-.5<=y<=bottom+.5 and not row['disabled']:
    page.touchscreen.tap(x,y);page.wait_for_timeout(180);return
   assert not row['disabled'],('disabled control',key)
   swipe(bounds[0]+bounds[2]*.5,bounds[1]+bounds[3]*(.8 if y>bottom else .2),bounds[1]+bounds[3]*(.2 if y>bottom else .8))
  raise AssertionError('Touch control unreachable '+key)
 def select(key,index):
  tap(key);label=state()['menu']['items'][index];tap(label)
  assert not state()['menu']
 def scene(index):
  if state()['active']:tap('end')
  select('scenes',index);assert not state()['active']
 def people(role):
  s=state();id=s['roles'][role]
  tap('people');items=state()['menu']['items']
  names={'partner':'Theo','third':'Dana','fourth':'Kip','sixth':'Lena'}
  tap(names[role]);return id
 def begin(quiet=False):tap('private_begin' if quiet else 'begin')
 def choice(key,subject=None):
  s=state();sel=s['selection'];option=next((o for o in sel['primary'] if o['key']==key),None)
  if not option:
   for category in sel['categories']:
    for group in category['groups']:
     for o in group['options']:
      if o['key']==key:
       tap('topics');tap('category:'+category['id'])
       if len(group['options'])>1:tap('group:'+group['id'])
       option=o;break
     if option:break
    if option:break
  if not option:
   option=next((o for o in sel['free'] if o['key']==key),None)
   if option:tap('topics')
  assert option,('option not offered',key)
  previous=len(state()['history']);tap('option:'+key)
  if state()['page']=='subject':
   assert subject;before=state()['state_hash'];tap('subject:'+subject)
   assert state()['state_hash']!=before
  assert len(state()['history'])>previous,'UI input did not reach engine'
 def capture(name):page.screenshot(path=str(a.out/(name+'.png')));print('CAPTURE',name,flush=True)
 def return_to_partner(quiet=False):
  for attempt in range(90):
   if 'invite:decline' in state()['controls']:tap('invite:decline')
   begin(quiet)
   if state()['active']:return
   tap('later');page.wait_for_function('!JSON.parse(window.conversationM2).busy')
  raise AssertionError('NPC never became available')
 try:
  page.goto(a.url.rstrip('/')+'/?m2play=1&review');wait_ready()
  assert state()['build_sha']==a.sha
  assert state()['ruleset']==10 and state()['save_namespace']=='survivor-conversation-m2-slot-1' and not state()['cloud']
  original=page.evaluate("JSON.stringify(Object.fromEntries(Object.entries(localStorage).filter(([k])=>!k.startsWith('survivor-conversation-m2')).sort()))")
  begin();choice('introduce_self');choice('settling_good')
  assert not state()['gaps'];capture('first-encounter-956x440')
  before=state()['state_hash'];tap('topics');tap('back');assert state()['state_hash']==before
  results['back_has_no_game_effects']=True
  tap('end');tap('later');page.wait_for_function('!JSON.parse(window.conversationM2).busy');return_to_partner()
  assert state()['tick']>=64 and any(x['move']=='recall_prior_meeting' for x in state()['history'])
  transcripts['A']=state()['history'];results['A_elapsed_recognition']=state()['tick']
  scene(1);tap('invite:accept');choice('answer_trust',state()['roles']['third'])
  assert state()['selection']['primary'][0]['subject']==state()['roles']['third']
  capture('trust-subject-956x440')
  tap('change_person');before=state()['state_hash'];tap('back');assert state()['state_hash']==before
  tap('save');page.wait_for_function('!JSON.parse(window.conversationM2).busy');assert 'kept on this device' in state()['save_status'];saved=state();page.reload();wait_ready();tap('load')
  assert state()['state_hash']==saved['state_hash'],'live reload changed simulation/slice state'
  key=next(o['key'] for o in state()['selection']['primary'] if o['move']=='give_reason')
  choice(key);assert any('Dana' in x['text'] and not x['npc'] for x in state()['history'])
  transcripts['B_reason']=state()['history'];results['live_reload_and_bound_evidence']=True
  tap('change_person');tap('subject:'+state()['roles']['fourth'])
  assert any(not r['npc'] and 'Kip' in r['text'] for r in state()['history'])
  results['deliberate_subject_change']=True
  scene(1);tap('invite:accept');choice('unsure');transcripts['B_uncertain']=state()['history']
  scene(1);tap('invite:accept');choice('decline');transcripts['B_refusal']=state()['history']
  scene(2);tap('invite:accept');choice('answer_trust',state()['roles']['third']);choice('ask_back_view')
  assert state()['selection']['primary'];capture('guarded-follow-up-956x440')
  choice('change_subject');assert state()['selection']['expectation']['kind']=='choose_topic';choice('ask_camp');transcripts['B_guarded']=state()['history']
  scene(3);tap('invite:accept');choice('trust_listener');transcripts['B_listener']=state()['history']
  scene(4);begin();choice('share_why_here');tap('end')
  for day_window in range(12):
   if state()['tick']>=2880:break
   if 'invite:decline' in state()['controls']:tap('invite:decline')
   tap('tomorrow');page.wait_for_function('!JSON.parse(window.conversationM2).busy')
  return_to_partner(True)
  assert state()['tick']>=128 and state()['history'][-1]['move']=='callback_disclosure'
  results['C_callback_tick']=state()['tick'];capture('memory-callback-956x440');choice('personal_hard');transcripts['C_elapsed_memory']=state()['history']
  scene(6);begin();choice('request_confidentiality');choice('stir_conflict',state()['roles']['third']);choice('strategy_probe_early');choice('strategy_unsure')
  assert not state()['gaps'];transcripts['E_strategic_freedom']=state()['history'];capture('m4-strategic-conversation-956x440')
  results['E_private_strategic_intentions']=True
  scene(6);begin();choice('bluff_trust',state()['roles']['third'])
  assert any(not r['npc'] and r['text'].startswith('I feel I can trust ') and 'Bluff' not in r['text'] for r in state()['history'])
  assert state()['season_store']=='user://conversation-m4';results['M4_isolated_store']=True
  styles={}
  for role in ('partner','third','fourth'):
   scene(5);people(role);begin();choice('strategy_probe_early')
   styles[role]=[x['move'] for x in state()['history'] if x['npc']]
   transcripts['D_'+role]=state()['history']
   if role=='fourth':capture('early-strategy-956x440')
  assert len({json.dumps(x) for x in styles.values()})==3;results['D_substantive_personality_contrast']=styles
  # Actual long story, long options, history and response dragging at both sizes.
  for width,height in ((956,440),(812,375)):
   page.set_viewport_size({'width':width,'height':height});page.wait_for_timeout(250)
   scene(4);begin();choice('get_to_know')
   assert not state()['layout_overflow']
   assert state()['history'][-2]['text'] in state()['dialogue']['text'],'NPC answer hidden by follow-up question'
   bounds=state()['dialogue']['bounds'];before=state()['state_hash']
   assert state()['dialogue']['maximum']>0,'long NPC turn did not exercise scrolling'
   swipe(bounds[0]+bounds[2]*.5,bounds[1]+bounds[3]*.85,bounds[1]+bounds[3]*.2)
   assert state()['dialogue']['scroll']>0 and state()['state_hash']==before,'dialogue touch scroll failed or changed state'
   capture(f'play-{width}x{height}')
   tap('topics');bounds=state()['bounds'];before=state()['state_hash']
   swipe(bounds[0]+bounds[2]*.5,bounds[1]+bounds[3]*.85,bounds[1]+bounds[3]*.2)
   assert state()['state_hash']==before,'response swipe selected a move'
   tap('back');tap('history');page.wait_for_timeout(300)
   previous=page.screenshot();swipe(width*.5,height*.7,height*.3);page.wait_for_timeout(300)
   settled=state()['history_scroll']['value'];page.wait_for_timeout(350)
   assert state()['history_scroll']['value']==settled,'history position changed while reviewing'
   capture(f'history-{width}x{height}');assert state()['controls']['history']['label']=='Back';tap('history');assert not state()['gaps']
  page.set_viewport_size({'width':956,'height':360});page.wait_for_timeout(250);assert not state()['layout_overflow'];results['chrome_resize_956x360']=True
  assert original==page.evaluate("JSON.stringify(Object.fromEntries(Object.entries(localStorage).filter(([k])=>!k.startsWith('survivor-conversation-m2')).sort()))")
  assert page.evaluate('typeof window.survivorCheckpointStorage')=='undefined'
  results['normal_v9_storage_preserved']=True;results['touch_956x440_812x375']=True
  page.goto(a.url.rstrip('/')+'/?review');page.wait_for_function('window.survivorApp')
  assert page.evaluate('typeof window.conversationM2')=='undefined';results['unflagged_normal_entry']=page.evaluate('JSON.parse(window.survivorApp)')
  assert not blocked,blocked;assert not errors,errors
  results.update(passed=True,candidate=a.sha,errors=errors,no_external_requests=True,physical_iPhone='Owner acceptance outstanding')
  (a.out/'transcripts.json').write_text(json.dumps(transcripts,indent=2));(a.out/'verification.json').write_text(json.dumps(results,indent=2));print('M2 WEB TOUCH PASSED',flush=True)
 except Exception:
  try:page.screenshot(path=str(a.out/'failure.png'));(a.out/'failure-state.json').write_text(json.dumps(state(),indent=2))
  except Exception:pass
  (a.out/'errors.json').write_text(json.dumps(errors));raise
 finally:context.close();browser.close()
