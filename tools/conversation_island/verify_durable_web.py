"""Actual M5 browser durability; no synthetic season or fixture state injection."""
import argparse,json,time
from pathlib import Path
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser();p.add_argument('url');p.add_argument('out',type=Path);p.add_argument('--profile',required=True);p.add_argument('--sha',required=True);a=p.parse_args();a.out.mkdir(parents=True,exist_ok=True)
results={};errors=[]
with sync_playwright() as pw:
 def launch(dpr=.25):
  global c,page,cdp
  c=pw.chromium.launch_persistent_context(a.profile,executable_path='/usr/bin/chromium',headless=True,viewport={'width':956,'height':440},device_scale_factor=dpr,has_touch=True,args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
  page=c.pages[0]
  for extra in c.pages[1:]:extra.close()
  page.set_default_timeout(120000);page.on('pageerror',lambda e:errors.append(str(e)));cdp=c.new_cdp_session(page)
  page.goto(a.url.rstrip('/')+'/?v10test=1&review');page.wait_for_function("window.survivorApp && JSON.parse(window.survivorApp).screen==='MAIN'")
 def app():return page.evaluate("JSON.parse(window.survivorApp||'{}')")
 def island():return page.evaluate("JSON.parse(window.conversationIsland||'{}')")
 def tap(key):
  v=app();x,y=v['actions'][key];w,h=page.viewport_size.values();page.touchscreen.tap(x*w,y*h)
 def enter():
  tap('continue');page.wait_for_function("window.conversationIsland && JSON.parse(window.survivorApp).screen==='SESSION'");assert island()['build_sha']==a.sha
 def save():
  tap('save');page.wait_for_function("JSON.parse(window.survivorApp).save_busy");page.wait_for_function("!JSON.parse(window.survivorApp).save_busy",timeout=60000);assert 'saved on this device' in app()['status'],app()['status']
 def db_records():return page.evaluate("""async()=>{let rows=[];for(let info of await indexedDB.databases()){let db=await new Promise((r,j)=>{let x=indexedDB.open(info.name);x.onsuccess=()=>r(x.result);x.onerror=()=>j(x.error)});for(let store of db.objectStoreNames){let tx=db.transaction(store,'readonly'),os=tx.objectStore(store),req=os.openCursor();await new Promise((r,j)=>{req.onsuccess=()=>{let cur=req.result;if(!cur){r();return}rows.push({database:info.name,store,key:cur.key,bytes:cur.value.contents?.length||0});cur.continue()};req.onerror=()=>j(req.error)})}db.close()}return rows}""")
 launch()
 try:
  enter();assert island()['active'],'Requires genuine saved mid-conversation checkpoint';expected=island()['continuation_hash'];assert island()['controls']['clock']['label']=='Held'
  # Hold actual flush completion behind a test-controlled barrier. No success may
  # appear before the real IDB transaction has been allowed to complete.
  page.evaluate("(()=>{window.originalFlush=window.survivorM3Flush;window.survivorM3Flush=()=>new Promise(r=>window.releaseFlush=r).then(()=>window.originalFlush());return true})()")
  tap('save');page.wait_for_function("window.releaseFlush && JSON.parse(window.survivorApp).save_busy");assert 'Saving' in app()['status'] and 'saved on this device' not in app()['status'];results['waits_for_real_flush']=True
  page.evaluate('window.releaseFlush()');page.wait_for_function("!JSON.parse(window.survivorApp).save_busy",timeout=60000);assert 'saved on this device' in app()['status']
  rows=db_records();assert any('conversation-consolidation-v10/' in str(row['key']) and 'gen-' in str(row['key']) and row['bytes']>1000 for row in rows);results['idb_records']=rows
  c.close();launch();enter();assert island()['continuation_hash']==expected,'Cold process altered supported live continuation';results['cold_process_exact_continuation']=True;print('COLD PROCESS EXACT CONTINUATION PASSED',flush=True)
  with page.expect_download(timeout=60000) as download:
   tap('backup')
  path=a.out/'survivor-island-v10-backup.json';download.value.save_as(path);backup=json.loads(path.read_text());assert backup['format']=='survivor-conversation-m3-export';assert backup['counts']['seq']>0;results['complete_backup']=backup['counts'];print('COMPLETE PRIVATE BACKUP DOWNLOADED',flush=True)
  # Reject the durable-storage callback. The UI must show failure, even though
  # the generation's in-memory write/readback has already succeeded.
  page.evaluate("(()=>{window.survivorM3Flush=()=>Promise.reject(Error('QA injected durable-storage failure'));return true})()")
  tap('save');page.wait_for_function("JSON.parse(window.survivorApp).status.includes('could not reach durable storage')",timeout=60000);assert not app()['save_busy'];results['failed_flush_not_success']=True
  # Reopening recovers the actual persisted generation, then perform a genuine
  # save for final screenshots. Existing unrelated browser stores stay intact.
  c.close();launch();enter();save()
  c.close();launch(1);enter()
  for w,h in [(956,440),(812,375)]:
   page.set_viewport_size({'width':w,'height':h});page.wait_for_timeout(1000);assert not island()['layout_overflow']
   page.screenshot(path=str(a.out/('live-camp-%dx%d.png'%(w,h))),timeout=120000)
   from PIL import Image
   assert Image.open(a.out/('live-camp-%dx%d.png'%(w,h))).size==(w,h)
  results.update(candidate=a.sha,errors=errors,physical_iPhone='owner acceptance outstanding');assert not errors,errors
  (a.out/'durability.json').write_text(json.dumps(results,indent=2));print('DURABLE SAVE AND FAILURE CHECKS PASSED',flush=True)
 finally:c.close()
