import json,argparse
from pathlib import Path
from playwright.sync_api import sync_playwright
parser=argparse.ArgumentParser();parser.add_argument('base');parser.add_argument('output',type=Path);args=parser.parse_args();args.output.mkdir(parents=True,exist_ok=True)
with sync_playwright() as p:
 b=p.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']);page=b.new_page(viewport={'width':956,'height':440});page.goto(args.base.rstrip('/')+'/?m2play=1&review');page.wait_for_function('window.conversationM2',timeout=120000)
 def s():return page.evaluate('JSON.parse(window.conversationM2)')
 def tap(k):
  x,y=s()['controls'][k]['center'];page.mouse.click(x,y);page.wait_for_timeout(100)
 def choose(key):
  view=s()['selection']
  if not any(o['key']==key for o in view['primary']):
   for cat in view['categories']:
    for group in cat['groups']:
     if any(o['key']==key for o in group['options']):
      tap('topics');tap('category:'+cat['id'])
      if len(group['options'])>1:tap('group:'+group['id'])
      break
    else:continue
    break
  tap('option:'+key)
 tap('scenes');tap("Why you're here");tap('begin');choose('share_why_here');tap('end');before=s()['tick'];tap('week');page.wait_for_function('!JSON.parse(window.conversationM2).busy',timeout=600000);assert s()['tick']-before==20160
 print('WEEK ADVANCE EXACT',s()['tick'],flush=True)
 for attempt in range(90):
  if 'invite:decline' in s()['controls']:tap('invite:decline')
  tap('private_begin')
  if s()['active']:break
  tap('later');page.wait_for_function('!JSON.parse(window.conversationM2).busy',timeout=60000)
 assert any(r['move']=='callback_disclosure' and r['day']>=8 for r in s()['history'])
 page.screenshot(path=str(args.output/'week-callback.png'));(args.output/'week-verification.json').write_text(json.dumps({'week_ticks':20160,'callback_history':s()['history'],'reconnect_tick':s()['tick']},indent=2));print('BROWSER WEEK MEMORY CALLBACK PASSED');b.close()
