import json,time,argparse
from pathlib import Path
from playwright.sync_api import sync_playwright
parser=argparse.ArgumentParser();parser.add_argument('base');parser.add_argument('output',type=Path);args=parser.parse_args();out=args.output;out.mkdir(exist_ok=True,parents=True)
with sync_playwright() as p:
 def launch():
  c=p.chromium.launch_persistent_context(str(out/'profile'),executable_path='/usr/bin/chromium',headless=True,viewport={'width':956,'height':440},has_touch=True,args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']);return c,c.new_page()
 c,page=launch();page.goto(args.base.rstrip('/')+'/?m2play=1&review');page.wait_for_function('window.conversationM2',timeout=120000)
 def state():return page.evaluate('JSON.parse(window.conversationM2)')
 def tap(k):
  x,y=state()['controls'][k]['center'];page.touchscreen.tap(x,y);page.wait_for_timeout(100)
 tap('begin');tap('option:introduce_self');expected=state()['state_hash']
 # Delay a real flush, rather than accepting in-memory file readback as success.
 page.evaluate('window.realFlush=window.survivorM3Flush;window.survivorM3Flush=()=>new Promise(r=>setTimeout(r,700)).then(()=>window.realFlush())')
 tap('save');assert state()['busy'] and 'Keeping' in state()['save_status']
 page.wait_for_function("JSON.parse(window.conversationM2).save_status.includes('kept on this device')",timeout=30000)
 c.close() # close the entire browser, immediately after the completion signal
 c,page=launch();page.goto(args.base.rstrip('/')+'/?m2play=1&review');page.wait_for_function('window.conversationM2',timeout=120000)
 tap('load');assert state()['state_hash']==expected,'cold-process continuation differs'
 dbs=page.evaluate('indexedDB.databases()');assert dbs
 for size in [(956,440),(812,375)]:
  page.set_viewport_size(dict(zip(['width','height'],size)));page.wait_for_timeout(250);assert not state()['layout_overflow'];page.screenshot(path=str(out/('play-%dx%d.png'%size)))
 # A rejected durable flush must not be announced as a successful save.
 page.evaluate("(()=>{window.survivorM3Flush=()=>Promise.reject(Error('injected persistence failure'));return true})()")
 tap('save');page.wait_for_function('!JSON.parse(window.conversationM2).busy');assert 'could not' in state()['save_status']
 (out/'verification.json').write_text(json.dumps({'cold_process_exact_continuation':True,'completion_waits_for_flush':True,'flush_failure_reported':True,'indexeddb':dbs,'landscape_sizes':[[956,440],[812,375]],'physical_Safari':'unverified'},indent=2));c.close()
 print('DURABLE BROWSER SAVE CHECKS PASSED')
