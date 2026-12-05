"""Private GUI acceptance: read-only telemetry; actions use browser touch input."""
import argparse,json,math,time,os,sys,termios
from urllib.parse import urlsplit
from pathlib import Path
from playwright.sync_api import sync_playwright
ap=argparse.ArgumentParser();ap.add_argument('url');ap.add_argument('out',type=Path);ap.add_argument('--sha',required=True);ap.add_argument('--tribes',type=int,default=2);ap.add_argument('--site-auth-stdin',action='store_true');args=ap.parse_args();args.out.mkdir(parents=True,exist_ok=True)
credential=None
if args.site_auth_stdin:
 settings=termios.tcgetattr(sys.stdin);settings[3]&=~termios.ECHO;termios.tcsetattr(sys.stdin,termios.TCSANOW,settings)
 print('Ready for scoped Site service credential JSON on hidden stdin',flush=True)
 credential=json.loads(sys.stdin.readline())['credential']
 assert urlsplit(args.url).scheme=='https'
with sync_playwright() as p:
 launch_options={}
 if credential and os.environ.get('HTTPS_PROXY'):launch_options['proxy']={'server':os.environ['HTTPS_PROXY']}
 context=p.chromium.launch_persistent_context(str(args.out/'profile'),viewport={'width':956,'height':440},device_scale_factor=.25,has_touch=True,**launch_options,executable_path='/usr/bin/chromium',args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 browser=context
 if credential:
  origin=urlsplit(args.url).netloc
  context.route('**/*',lambda route:route.continue_() if urlsplit(route.request.url).netloc==origin else route.abort())
  context.set_extra_http_headers({'OAI-Sites-Authorization':'Bearer '+credential})
 page=context.new_page();page.set_default_timeout(120000);errors=[];trace=[];captures=[]
 cdp=context.new_cdp_session(page)
 def menu_scroll(x,down=True):
  start,end=(340,125) if down else (125,340)
  cdp.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':[{'x':x,'y':start,'id':611}]})
  for step in range(1,9):
   cdp.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':[{'x':x,'y':start+(end-start)*step/8,'id':611}]});page.wait_for_timeout(35)
  cdp.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]});page.wait_for_timeout(500)
 page.on('pageerror',lambda e:(errors.append(str(e)),print('PAGE_ERROR',str(e),flush=True)));page.on('console',lambda e:errors.append(e.text) if e.type=='error' else None)
 response=context.request.get(args.url.rstrip('/')+'/source-commit.txt');assert response.ok and response.text().strip()==args.sha
 print('NAVIGATE',flush=True);page.goto(args.url.rstrip('/')+'/?review&v10test=1');print('DOCUMENT_LOADED',page.url,flush=True);page.screenshot(path=args.out/'startup.png');page.wait_for_function('window.survivorApp',timeout=120000)
 def state():return page.evaluate('JSON.parse(window.survivorApp)')
 normal_slots_before=page.evaluate("Object.fromEntries(Object.entries(localStorage).filter(([k])=>k.startsWith('survivor-3a-slot-')))")
 last_scene={}
 def scene():
  current=state()
  if 'marooning' in current:
   last_scene.clear();last_scene.update(current['marooning'])
  elif current.get('screen')=='ARRIVAL':
   last_scene['race_phase']=3
  return dict(last_scene)
 def tap(key,game=True):
  print("TAP",key,"game",game,flush=True)
  for attempt in range(24):
   row=scene()['controls'] if game else state()['actions']
   if key not in row:
    page.wait_for_timeout(200);continue
   x,y=row[key]
   if 0<x<1 and .04<y<.96:
    page.touchscreen.tap(x*956,y*440);page.wait_for_timeout(350);return True
   menu_scroll(740,y>.9)
  raise AssertionError('Unreachable UI action '+key)
 def capture(name,view=None):
  if view:page.evaluate('(v)=>window.marooningView(v)',view);page.wait_for_timeout(500)
  page.screenshot(path=str(args.out/(name+'.png')),timeout=120000);captures.append(name);print('CAPTURE',name,flush=True)
 tap('new',False);page.wait_for_function("JSON.parse(window.survivorApp).screen==='SELECTION'")
 # Select an actual roster row through scrolling and touch; no setup mutation.
 for i in range(8):
  s=state();pt=s['actions'].get('cast_18')
  if pt and .20<pt[1]<.85:tap('cast_18',False);break
  menu_scroll(180)
 tap('select',False);page.wait_for_function('JSON.parse(window.survivorApp).actions.standard');tap('standard',False)
 page.wait_for_function("JSON.parse(window.survivorApp).actions['Two Tribes']");tap('Two Tribes' if args.tribes==2 else 'Three Tribes',False)
 page.wait_for_function('JSON.parse(window.survivorApp).actions.marooning');tap('confirm',False);tap('slot1',False)
 page.wait_for_function("JSON.parse(window.survivorApp).screen==='MAROONING'");tap('skip');page.wait_for_function('!JSON.parse(window.survivorApp).marooning.intro');tap('start');page.wait_for_function('!JSON.parse(window.survivorApp).marooning.locked')
 capture('ready-baskets');print('INITIAL_STATE',json.dumps({k:scene()[k] for k in ['intro','locked','suspended','session_state','scramble_elapsed','travel','x','z','controls']}),flush=True)
 def event(kind,points):cdp.send('Input.dispatchTouchEvent',{'type':kind,'touchPoints':points})
 def walk(gx,gz,tol=1.0,limit=45,moving=None):
  s=scene();hx,hy=s['controls']['stick'];h={'x':hx*956,'y':hy*440,'id':41};event('touchStart',[h])
  result=False
  for attempt in range(limit):
   if s['race_phase']==3 or s['aboard']:result=True;break
   if moving:gx,gz=moving(s)
   dx,dz=gx-s['x'],gz-s['z'];distance=math.hypot(dx,dz)
   if distance<tol:result=True;break
   yaw=s.get('move_heading',s['yaw']);x=(dx*math.cos(yaw)-dz*math.sin(yaw))/distance;y=(dx*math.sin(yaw)+dz*math.cos(yaw))/distance
   power=.8 if distance>6 else (.65 if distance>2 else .4)
   event('touchMove',[{'x':h['x']+x*45*power,'y':h['y']+y*45*power,'id':41}])
   try:page.wait_for_function('(v)=>{let s=JSON.parse(window.survivorApp).marooning;return !s||s.race_phase===3||s.travel>v;}',arg=s['travel']+max(.25,min(4.5,distance*.5)),timeout=12000)
   except Exception:
    print('NO_PROGRESS',attempt,gx,gz,flush=True)
    event('touchEnd',[])
    return False
   s=scene();trace.append({'goal':[gx,gz],'position':[s['x'],s['y'],s['z']],'scramble_elapsed':s['scramble_elapsed'],'race_elapsed':s['race_elapsed']})
   print('WALK',round(s['x'],2),round(s['z'],2),'goal',gx,gz,'timer',s['scramble_elapsed'],s['race_elapsed'],flush=True)
  event('touchEnd',[])
  return result
 def look(point):
  s=scene();dx,dz=point[0]-s['x'],point[2]-s['z'];goal=math.atan2(-dx,-dz);angle=(goal-s['yaw']+math.pi)%(2*math.pi)-math.pi
  pitch=math.atan2(point[1]-(s['y']+1.43),max(.1,math.hypot(dx,dz)));pitch=max(-1,min(.42,pitch));vertical=-(pitch-s.get('pitch',-.31))*440/(2.07*.87)
  home={'x':760,'y':240,'id':92};event('touchStart',[home]);event('touchMove',[dict(home,x=home['x']-angle*440/2.07,y=home['y']+vertical)]);page.wait_for_timeout(500);event('touchEnd',[])
 # Inspect and approach an actual supply while the challenge clock is still stopped.
 initial=scene();candidate=min(initial['supply_state']['items'],key=lambda i:math.hypot(i['position'][0]-initial['x'],i['position'][2]-initial['z']))
 # First verify free movement before approaching solid supply props.
 point=candidate['position'].copy();point[1]+=.2;look(point)
 s=scene();hx,hy=s['controls']['stick'];home={'x':hx*956,'y':hy*440,'id':41};right={'x':780,'y':220,'id':92}
 event('touchStart',[home,right]);event('touchMove',[dict(home,y=home['y']+45),dict(right,x=825)]);page.wait_for_function('s=>{let m=JSON.parse(window.survivorApp).marooning;return m.travel>s.travel+.05&&Math.abs(m.yaw-s.yaw)>.01}',arg=s,timeout=12000);print('TOUCH_STATE',json.dumps({k:scene()[k] for k in ['suspended','locked','move_finger','look_finger','travel','yaw']}),flush=True);event('touchEnd',[])
 after=scene();assert after['travel']>s['travel'] and abs(after['yaw']-s['yaw'])>.01,'Dual touch must change movement and camera'
 print('STARTED',after['selected'],after['scramble_elapsed'],flush=True)
 gate_x,gate_z=scene()['deck_access'];side=math.copysign(1,gate_x)
 assert walk(1.4,scene()['z'],.7,20)
 assert walk(1.4,gate_z,.6,25)
 assert walk(gate_x,gate_z,.55,25)
 assert walk(side*6.7,gate_z,.5,25)
 capture('side-ramp')
 for attempt in range(12):
  if 'board' in scene()['controls']:
   tap('board');break
  bx,bz=scene()['boarding_position'];walk(bx,bz,1.3,15)
 page.wait_for_function("JSON.parse(window.survivorApp).marooning.aboard",timeout=12000)
 capture('aboard-own-raft')
 page.wait_for_function("JSON.parse(window.survivorApp).marooning.race_phase!==0",timeout=180000)
 for cycle in range(3):
  if 'paddle' in scene()['controls']:tap('paddle');page.wait_for_timeout(1700)
 capture('paddle-ui');page.set_viewport_size({'width':812,'height':375});page.wait_for_timeout(1000);capture('small-landscape');page.set_viewport_size({'width':956,'height':440})
 capture('loaded-raft','raft-side');page.evaluate("window.marooningView('follow')")
 saw_reward=False
 for tick in range(1200):
  page.wait_for_timeout(1000);s=scene()
  if s['reward'] and not saw_reward:capture('reward-claimed','race');page.evaluate("window.marooningView('follow')");saw_reward=True
  if s['aboard'] and s['vessels'][s['aboard']]['state'] in ['landed','regrouped'] and 'jump_off' in s['controls']:
   tap('jump_off');page.wait_for_timeout(1000);s=scene()
  if s['reward'] and not s['aboard'] and s['race_phase']==2:
   goal=s['arrival_position']
   if s['z']<163:walk(8,165,1,70)
   walk(goal[0],goal[1],2,45)
  if tick%20==0:print('RACE_PROGRESS',s['race_elapsed'],s['race_phase'],s['reward'],s['x'],s['z'],s['race_actor'],flush=True)
  (args.out/'latest-state.json').write_text(json.dumps(state(),indent=2))
  if s['race_phase']==3:break
  if s['race_elapsed']>420:break
 assert scene()['race_phase']==3,'Arrival must be observed'
 capture('arrival-summary');final=state();assert final['screen']=='ARRIVAL'
 tap('begin_day1',False)
 page.wait_for_function("JSON.parse(window.survivorApp).screen==='SESSION'",timeout=120000)
 capture('day1-camp')
 season=state()['season'];assert season
 tap('save',False)
 page.wait_for_function("JSON.parse(window.survivorApp).status.includes('saved on this device')",timeout=30000)
 assert page.evaluate("Object.fromEntries(Object.entries(localStorage).filter(([k])=>k.startsWith('survivor-3a-slot-')))")==normal_slots_before
 (args.out/'full-path-result.json').write_text(json.dumps({'passed':not errors,'season':season,'state':state(),'marooning_to_camp':True,'errors':errors},indent=2))
 assert not errors,errors
 context.close()
 print('M5 COMPLETE MAROONING-TO-CAMP AND DURABLE CHECKPOINT PASSED',flush=True)
