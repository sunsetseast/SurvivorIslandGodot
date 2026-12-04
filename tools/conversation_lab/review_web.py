"""Exported Lab QA: read-only telemetry, real UI input, isolated browser storage."""
import argparse,json,os,sys,termios,time
from pathlib import Path
from urllib.parse import urlsplit
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser();p.add_argument('url');p.add_argument('out',type=Path);p.add_argument('--sha',required=True);p.add_argument('--definitions',type=Path,required=True);p.add_argument('--baseline',type=Path,required=True);p.add_argument('--site-auth-stdin',action='store_true');a=p.parse_args();a.out.mkdir(parents=True,exist_ok=True)
credential=None
if a.site_auth_stdin:
 mode=termios.tcgetattr(sys.stdin);mode[3]&=~termios.ECHO;termios.tcsetattr(sys.stdin,termios.TCSANOW,mode)
 print('Ready for scoped Site credential JSON on hidden stdin',flush=True)
 credential=json.loads(sys.stdin.readline())['credential']
 assert urlsplit(a.url).scheme=='https'
definitions={x['id']:x for x in json.loads(a.definitions.read_text())['scenarios']}
baseline={x['scenario']:x for x in json.loads(a.baseline.read_text())['reports']}
results={};errors=[];blocked=[]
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
 context.add_init_script("""if(location.hostname.endsWith('.chatgpt.site')){for(const k of ['survivor-3a-slot-1-a','survivor-3a-v9test-slot-1-a']){if(localStorage.getItem(k)===null)localStorage.setItem(k,'LAB-QA-SENTINEL:'+k)}}""")
 page=context.new_page();page.set_default_timeout(120000)
 page.on('pageerror',lambda e:errors.append(str(e)))
 page.on('console',lambda e:errors.append(e.text) if e.type=='error' else None)
 try:
  page.goto(a.url.rstrip('/')+'/?convlab=1&review');page.wait_for_function('window.conversationLab')
  page.wait_for_function('JSON.parse(window.conversationLab).controls.Talk.center[1]>80')
  def state():return page.evaluate('JSON.parse(window.conversationLab)')
  client=context.new_cdp_session(page)
  def swipe(x,start,end):
   client.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':[{'x':x,'y':start}]})
   for i in range(1,9):
    client.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':[{'x':x,'y':start+(end-start)*i/8}]});page.wait_for_timeout(25)
   client.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]});page.wait_for_timeout(200)
  def tap(key):
   for attempt in range(30):
    s=state();row=s.get('controls',{}).get(key)
    if row:
     x,y=row['center'];height=page.viewport_size['height'];menu=s.get('menu',{})
     toolbar=key in ('scenario','player','partner','analysis','Reset','Talk','End','Wait','Step','Replay','Pause','Resume','Back')
     top=6 if toolbar else s['controls']['Talk']['center'][1]+s['controls']['Talk']['size'][1]/2+20
     bottom=height-6 if toolbar else height-48
     if not toolbar and not menu:
      bounds=s['action_bounds'];top=bounds[1]+row['size'][1]/2;bottom=bounds[1]+bounds[3]-row['size'][1]/2
     if menu and not toolbar:
      bounds=menu['bounds'];top=bounds[1]+row['size'][1]/2;bottom=bounds[1]+bounds[3]-row['size'][1]/2
     # Canvas scaling introduces subpixel rounding in telemetry. Half a CSS
     # pixel tolerates that representation error while requiring a whole row.
     if 5<x<page.viewport_size['width']-5 and top-.5<=y<=bottom+.5 and not row['disabled']:
      page.touchscreen.tap(x,y);page.wait_for_timeout(180);return
     if menu:
      bounds=menu['bounds'];start=bounds[1]+bounds[3]*.8;end=bounds[1]+bounds[3]*.2
      swipe(page.viewport_size['width']*.5,start if y>bottom else end,end if y>bottom else start)
     else:
      bounds=s['action_bounds'];start=bounds[1]+bounds[3]*.8;end=bounds[1]+bounds[3]*.2
      swipe(bounds[0]+bounds[2]*.5,start if y>bottom else end,end if y>bottom else start)
    page.wait_for_timeout(80)
   raise AssertionError('UI action not reachable: '+key)
  def settle_scroll():
   previous=None;stable=0
   for _ in range(50):
    value=state()['transcript_scroll']['value']
    stable=stable+1 if previous is not None and abs(value-previous)<.1 else 0
    if stable>=3:return value
    previous=value;page.wait_for_timeout(100)
   raise AssertionError('Transcript scrolling did not settle')
  def select(key,index):
   tap(key);page.wait_for_function('Object.keys(JSON.parse(window.conversationLab).menu).length>0')
   label=state()['menu']['items'][index];tap(label)
   page.wait_for_function('Object.keys(JSON.parse(window.conversationLab).menu).length===0')
  def scenario(n):
   select('scenario',n-1);page.wait_for_function('(id)=>JSON.parse(window.conversationLab).scenario===id',arg='L'+str(n))
   if state()['trace_count']>0:tap('Reset')
   assert state()['trace_count']==0
  def choice(intent):
   c=next(x for x in state()['choices'] if x['intent']==intent)
   label=c['label'].replace('{subject}','someone')
   tap(label)
   if c.get('subjects'):tap(c['subjects'][0]['label'])
  def capture(name):
   page.screenshot(path=str(a.out/(name+'.png')));print('CAPTURE',name,flush=True)
  assert state()['build_sha']==a.sha
  assert state()['ruleset']==9 and state()['scenario_count']==16 and state()['saves']=='none' and not state()['cloud']
  assert not state()['layout_overflow']
  assert page.evaluate('typeof window.survivorCheckpointStorage')=='undefined'
  original=page.evaluate('JSON.stringify(Object.fromEntries(Object.entries(localStorage).sort()))')
  tap('Talk');page.wait_for_function('JSON.parse(window.conversationLab).active',timeout=5000)
  choice('check_in');choice('get_to_know')
  assert 'You · action' in state()['play_text'] and state()['transcript_lines']>=3
  if any(c['intent']=='read_person:trust' for c in state()['choices']):
   previous_lines=state()['transcript_lines'];choice('read_person:trust')
   assert state()['transcript_lines']==previous_lines+1,'Subject choice did not reach the real engine'
  capture('play-956x440')
  tap('End');assert not state()['active']
  results['interactive_real_engine']=True
  for n in range(1,17):
   scenario(n);print('SCENARIO',n,flush=True)
  results['all16_accessible']=True
  results['scenario_touch_selection']=True
  scenario(3);tap('Replay');page.wait_for_function('(n)=>{let x=JSON.parse(window.conversationLab);return !x.playing&&!x.busy&&x.cursor===n}',arg=len(definitions['L3']['steps']))
  tap('analysis')
  with page.expect_download() as pending:tap('Download report')
  download=pending.value;download.save_as(str(a.out/'L3-web-report.json'))
  actual=json.loads((a.out/'L3-web-report.json').read_text())
  assert actual['hash']==baseline['L3']['hash'],(actual['hash'],baseline['L3']['hash'])
  results['exported_replay_hash']=actual['hash'];results['full_transcript_download']=True
  select('State & intents',3)
  inspection=json.loads(state()['inspection_text'])
  assert inspection['comparison']['identical'],'Complete exported replay differs from saved baseline'
  results['embedded_baseline_comparison']=True
  swipe(740,380,290)
  assert state()['inspection_scroll']['value']>0,'Analysis touch scrolling did not move'
  results['analysis_touch_scroll']=True
  capture('analysis-956x440')
  tap('analysis');tap('Reset');assert state()['trace_count']==0 and state()['transcript_lines']==0
  # Practical responses use the actual request branch, never scripted fake lines.
  for answer in ('agree','decline','defer'):
   scenario(2)
   stop=next(i for i,x in enumerate(definitions['L2']['steps']) if x['op']=='answer_request')
   for _ in range(stop):tap('Step')
   assert all('Request: '+x in state()['controls'] for x in ('agree','decline','defer'))
   tap('Request: '+answer)
   assert not any(k.startswith('Request: ') for k in state()['controls'])
   results['request_'+answer]=True;print('REQUEST',answer,flush=True)
  scenario(12)
  assert len(state()['play_text'])>300 and not state()['layout_overflow']
  tap('Talk');choice('check_in')
  # Real browser touch input; telemetry remains read-only.
  before=state()['transcript_scroll']['value'];swipe(240,330,190);after=state()['transcript_scroll']['value']
  results['touch_scroll_delta']=after-before
  assert abs(after-before)>5,'Touch scrolling did not move transcript'
  page.mouse.move(250,240);page.mouse.wheel(0,400);page.wait_for_timeout(200)
  previous=settle_scroll();assert previous>0
  choice('get_to_know');page.wait_for_timeout(200);settle_scroll()
  assert abs(state()['transcript_scroll']['value']-previous)<2,'Refresh moved a reviewed transcript'
  results['scroll_preserved']=True
  capture('long-text-956x440')
  page.set_viewport_size({'width':812,'height':375});page.wait_for_function('JSON.parse(window.conversationLab).css_size[0]===812')
  assert not state()['layout_overflow'];capture('long-text-812x375')
  page.set_viewport_size({'width':956,'height':360});page.wait_for_function('JSON.parse(window.conversationLab).css_size[1]===360')
  assert not state()['layout_overflow'];results['browser_chrome_resize']=True
  page.set_viewport_size({'width':956,'height':440});page.wait_for_timeout(100)
  # Tick windows can be paused/reset without blocking the UI.
  scenario(1);tap('Replay');page.wait_for_function('JSON.parse(window.conversationLab).busy')
  tap('Pause');page.wait_for_timeout(200);stopped=state()['tick'];page.wait_for_timeout(300)
  assert state()['tick']==stopped
  tap('Reset');assert state()['trace_count']==0
  results['pause_reset']=True
  # Selection must change the real synthetic season, not just labels.
  select('player',17);select('partner',1);tap('Talk')
  page.wait_for_function('JSON.parse(window.conversationLab).active')
  choice('check_in');tap('analysis')
  with page.expect_download() as pending:tap('Download report')
  pending.value.save_as(str(a.out/'selection-web-report.json'))
  selection=json.loads((a.out/'selection-web-report.json').read_text())
  assert selection['roles']['player']['id']=='18'
  assert selection['definition']['selected_player']==18
  assert selection['trace'][0]['step']['with']!='partner' and selection['trace'][0]['ok']
  assert selection['trace'][1]['ok']
  results['player_and_partner_selection']=True
  tap('analysis');select('player',0)
  assert original==page.evaluate('JSON.stringify(Object.fromEntries(Object.entries(localStorage).sort()))'),'normal/v9 storage changed'
  assert not blocked,blocked
  results['normal_and_v9_storage_untouched']=True;results['no_external_requests']=True
  # No URL flag: same synthetic package takes the ordinary entry, not Lab/v9.
  page.goto(a.url.rstrip('/')+'/?review');page.wait_for_function('window.survivorApp')
  assert page.evaluate('typeof window.conversationLab')=='undefined'
  normal=page.evaluate('JSON.parse(window.survivorApp)');results['unflagged_entry']=normal
  capture('unflagged-normal-entry')
  results['errors']=errors;assert not errors,errors
  context.close();browser.close()
 except Exception:
  try:
   page.screenshot(path=str(a.out/'failure.png'))
   (a.out/'failure-state.json').write_text(json.dumps({'state':page.evaluate('window.conversationLab ? JSON.parse(window.conversationLab) : null'),'errors':errors,'blocked':blocked},indent=2))
  except Exception:pass
  raise
results['physical_iPhone_acceptance']='unverified; desktop Chromium touch emulation only'
(a.out/'verification.json').write_text(json.dumps(results,indent=2))
print('LAB_WEB_VERIFICATION PASSED',json.dumps({k:v for k,v in results.items() if k!='unflagged_entry'}),flush=True)
