"""Private actual camp UI acceptance. Telemetry is read-only; decisions use touch."""
import argparse,json,math,time,os,sys,termios
from pathlib import Path
from urllib.parse import urlsplit
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser();p.add_argument('base');p.add_argument('out',type=Path);p.add_argument('--profile',type=Path,required=True);p.add_argument('--sha',required=True);a=p.parse_args();a.out.mkdir(parents=True,exist_ok=True)
errors=[];requests=[];result={};transcripts=[]
with sync_playwright() as driver:
 c=driver.chromium.launch_persistent_context(str(a.profile),executable_path='/usr/bin/chromium',headless=True,viewport={'width':956,'height':440},device_scale_factor=.25,has_touch=True,args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 page=c.pages[0] if c.pages else c.new_page()
 for other in c.pages:
  if other!=page:other.close()
 page.bring_to_front();page.set_default_timeout(120000)
 page.on('pageerror',lambda e:errors.append(str(e)));page.on('console',lambda e:errors.append(e.text) if e.type=='error' else None)
 origin=urlsplit(a.base).netloc
 c.route('**/*',lambda r:r.continue_() if urlsplit(r.request.url).netloc==origin or urlsplit(r.request.url).scheme in ['blob','data','about'] else (requests.append(r.request.url),r.abort())[1])
 def app():return page.evaluate("JSON.parse(window.survivorApp||'{}')")
 def state():return page.evaluate("JSON.parse(window.conversationIsland||'{}')")
 def motor():return page.evaluate("JSON.parse(window.tonsaiMetrics||'{}')")
 def app_tap(k):
  x,y=app()['actions'][k];w,h=page.viewport_size.values();page.touchscreen.tap(x*w,y*h);page.wait_for_timeout(350)
 client=c.new_cdp_session(page)
 def event(kind,pts):client.send('Input.dispatchTouchEvent',{'type':kind,'touchPoints':pts})
 def swipe(x,y,z):
  event('touchStart',[{'x':x,'y':y,'id':711}])
  for n in range(1,9):event('touchMove',[{'x':x,'y':y+(z-y)*n/8,'id':711}]);page.wait_for_timeout(30)
  event('touchEnd',[]);page.wait_for_timeout(200)
 def tap(k):
  for attempt in range(24):
   s=state();row=s.get('controls',{}).get(k)
   if row is None:raise AssertionError('Current control absent: '+k+' '+str(list(s.get('controls',{}))))
   x,y=row['center'];w,h=page.viewport_size.values();b=s['bounds']
   toolbar=k in ['history','end','back','topics','clock','minimize','expand']
   if 1<x<w-1 and 1<y<h-1 and (toolbar or b[1]+row['size'][1]/2-.5<=y<=b[1]+b[3]-row['size'][1]/2+.5):
    assert not row['disabled']
    signature=[s['page'],len(s['history']),s.get('active'),s.get('compact'),s['controls'].get('clock',{}).get('label')]
    page.touchscreen.tap(x,y)
    page.wait_for_function("before=>{if(!window.conversationIsland)return false;let s=JSON.parse(window.conversationIsland);return JSON.stringify([s.page,s.history.length,s.active,s.compact,s.controls.clock?.label])!==JSON.stringify(before)}",arg=signature,timeout=15000)
    return
   swipe(b[0]+b[2]/2,b[1]+b[3]*(.8 if y>b[1]+b[3] else .2),b[1]+b[3]*(.2 if y>b[1]+b[3] else .8))
  raise AssertionError('Unreachable touch control '+k)
 def choice(k):
  s=state();selection=s['selection']
  if any(o['key']==k for o in selection.get('primary',[])):tap('option:'+k);return
  for cat in selection.get('categories',[]):
   for group in cat['groups']:
    if any(o['key']==k for o in group['options']):
     tap('topics');tap('category:'+cat['id'])
     if len(group['options'])>1:tap('group:'+group['id'])
     tap('option:'+k);return
  if any(o['key']==k for o in selection.get('free',[])):tap('topics');tap('option:'+k);return
  raise AssertionError('Not actually offered '+k)
 def offered(k):
  s=state()['selection'];return any(x['key']==k for x in s.get('primary',[])+s.get('free',[])) or any(x['key']==k for cat in s.get('categories',[]) for group in cat['groups'] for x in group['options'])
 def walk_to_available(prefer=None):
  for attempt in range(80):
   s=state();m=motor();me=s['player']['position'];peers=[x for x in s['participants'] if x['available'] and (prefer is None or x['id']==prefer)]
   if not peers:page.wait_for_timeout(500);continue
   target=min(peers,key=lambda x:math.hypot(x['position'][0]-me[0],x['position'][2]-me[2]));dx=target['position'][0]-me[0];dz=target['position'][2]-me[2];dist=math.hypot(dx,dz)
   if dist<2.1 and m.get('nearby')==target['id']:return target['id']
   w,h=page.viewport_size.values();hx,hy=m['controls']['stick'];home={'x':hx*w,'y':hy*h,'id':701};yaw=m['view_yaw'];power=.75 if dist>5 else .45
   event('touchStart',[home]);x=(dx*math.cos(yaw)-dz*math.sin(yaw))/max(.01,dist);y=(dx*math.sin(yaw)+dz*math.cos(yaw))/max(.01,dist)
   event('touchMove',[dict(home,x=home['x']+x*45*power,y=home['y']+y*45*power)])
   page.wait_for_timeout(500 if dist<4 else 900);event('touchEnd',[]);page.wait_for_timeout(200)
  raise AssertionError('No actual available NPC approached')
 def begin(prefer=None):
  for attempt in range(4):
   target=walk_to_available(prefer);m=motor();x,y=m['controls']['talk'];w,h=page.viewport_size.values();page.touchscreen.tap(x*w,y*h);page.wait_for_timeout(700)
   if state().get('active'):return target
  raise AssertionError('Real NPC conversation could not begin')
 def capture(name):
  page.screenshot(path=str(a.out/(name+'.png')),timeout=120000);print('CAPTURE',name,flush=True)
 try:
  page.goto(a.base.rstrip('/')+'/?v10test=1&review');page.wait_for_function("window.survivorApp && JSON.parse(window.survivorApp).screen==='MAIN'");page.wait_for_timeout(1000)
  app_tap('continue');page.wait_for_function("window.conversationIsland && window.tonsaiMetrics && JSON.parse(window.survivorApp).screen==='SESSION'");page.wait_for_timeout(1500)
  assert state()['build_sha']==a.sha
  assert app()['island_v10'] and state()['season_store'].startswith('user://conversation-consolidation-v10') and not state()['cloud']
  print('LOADED ACTUAL ISLAND',flush=True)
  if state()['active']:tap('end')
  partner=begin();print('PHYSICAL TALK',partner,flush=True)
  if offered('introduce_self'):choice('introduce_self')
  if offered('settling_good'):choice('settling_good')
  capture('live-first-conversation-956x440')
  if offered('share_why_here'):choice('share_why_here');result['player_personal_disclosure']=True
  result['initial_history']=state()['history'];transcripts=state()['history']
  for width,height in [(956,440),(812,375)]:
   page.set_viewport_size({'width':width,'height':height});page.wait_for_timeout(700)
   assert not state()['layout_overflow'],state()
   for k in ['save','menu','backup']:
    assert app()['action_rects'][k][3]>=43.5,(k,app()['action_rects'][k])
   tap('topics');assert state()['page']=='categories';tap('back');tap('history');assert state()['page']=='history';position=state()['history_scroll']['value'];page.wait_for_timeout(400);assert state()['history_scroll']['value']==position;tap('history')
   capture('live-play-%dx%d'%(width,height))
  while state()['controls']['clock']['label']!='Held':tap('clock')
  before_touch=state();m=motor();w,h=page.viewport_size.values();hx,hy=m['controls']['stick'];home={'x':hx*w,'y':hy*h,'id':721};look={'x':w-30,'y':h-25,'id':722}
  event('touchStart',[home,look]);page.wait_for_function("(()=>{let m=JSON.parse(window.tonsaiMetrics);return m.move_finger>=0&&m.look_finger>=0&&m.move_finger!==m.look_finger})()")
  event('touchMove',[dict(home,y=home['y']-28),dict(look,x=look['x']-40)]);page.wait_for_timeout(900);event('touchEnd',[])
  page.wait_for_function("before=>Math.abs(JSON.parse(window.tonsaiMetrics).view_yaw-before)>.02",arg=m['view_yaw']);assert len(state()['history'])==len(before_touch['history']);result['two_thumb_movement_camera_without_dialogue_choice']=True
  expected=state()['continuation_hash'];app_tap('save');page.wait_for_function("JSON.parse(window.survivorApp).status.includes('saved on this device')",timeout=30000);assert not app()['save_busy'];result['saved_continuation_hash']=expected
  capture('saved-mid-conversation')
  (a.out/'partial.json').write_text(json.dumps({'passed_so_far':True,'candidate':a.sha,'partner':partner,'results':result,'errors':errors},indent=2))
  assert not errors,errors;assert not requests,requests
  print('LIVE CAMP TOUCH AND DURABLE SAVE PASSED',flush=True)
 except Exception:
  try:
   (a.out/'failure-state.json').write_text(json.dumps({'app':app(),'island':state(),'motor':motor(),'errors':errors},indent=2));capture('failure')
  except Exception:pass
  raise
 finally:c.close()
