"""Fault-inject only the disposable QA profile's persisted M5 generation."""
import argparse,json
from pathlib import Path
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser();p.add_argument('url');p.add_argument('out',type=Path);p.add_argument('--profile',required=True);p.add_argument('--backup',type=Path,required=True);p.add_argument('--sha',required=True);a=p.parse_args();a.out.mkdir(parents=True,exist_ok=True)
result={};errors=[]
with sync_playwright() as pw:
 c=pw.chromium.launch_persistent_context(a.profile,executable_path='/usr/bin/chromium',headless=True,viewport={'width':956,'height':440},device_scale_factor=.25,has_touch=True,args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']);page=c.pages[0];page.set_default_timeout(120000);page.on('pageerror',lambda e:errors.append(str(e)))
 for extra in c.pages[1:]:extra.close()
 def app():return page.evaluate("JSON.parse(window.survivorApp||'{}')")
 def island():return page.evaluate("JSON.parse(window.conversationIsland||'{}')")
 def tap(key):
  for attempt in range(16):
   x,y=app()['actions'][key]
   if .04<y<.94:
    page.touchscreen.tap(x*956,y*440);return
   client=c.new_cdp_session(page);start=352 if y>.94 else 110;end=110 if y>.94 else 352
   client.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':[{'x':478,'y':start,'id':701}]})
   for step in range(1,9):
    client.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':[{'x':478,'y':start+(end-start)*step/8,'id':701}]});page.wait_for_timeout(35)
   client.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]});client.detach();page.wait_for_timeout(700)
  raise AssertionError('Unreachable menu action '+key)
 def main():
  page.goto(a.url.rstrip('/')+'/?v10test=1&review');page.wait_for_function("window.survivorApp && JSON.parse(window.survivorApp).screen==='MAIN'")
 try:
  # Plain same-origin resource ensures no game filesystem exists in memory while
  # the test damages the active IndexedDB record. Other stores are untouched.
  page.goto(a.url.rstrip('/')+'/source-commit.txt')
  fault=page.evaluate("""async()=>{for(let info of await indexedDB.databases()){let db=await new Promise((r,j)=>{let q=indexedDB.open(info.name);q.onsuccess=()=>r(q.result);q.onerror=()=>j(q.error)});for(let name of db.objectStoreNames){let tx=db.transaction(name,'readonly'),os=tx.objectStore(name);let rows=await new Promise((r,j)=>{let q=os.getAllKeys();q.onsuccess=()=>r(q.result);q.onerror=()=>j(q.error)});let key=rows.find(k=>String(k).includes('conversation-consolidation-v10/')&&String(k).endsWith('/slot-1/manifest.json'));if(!key)continue;let read=()=>new Promise((r,j)=>{let q=db.transaction(name).objectStore(name).get(key);q.onsuccess=()=>r(q.result);q.onerror=()=>j(q.error)});let manifest=JSON.parse(new TextDecoder().decode((await read()).contents)),body=JSON.parse(manifest.body);if(!body.previous)throw Error('Need recoverable previous generation');let active=key.replace('manifest.json','gen-'+body.active+'.json');await new Promise((r,j)=>{let tx=db.transaction(name,'readwrite'),os=tx.objectStore(name),q=os.get(active);q.onsuccess=()=>{let value=q.result;value.contents=new TextEncoder().encode('QA deliberate corrupted generation');value.timestamp=new Date();os.put(value,active)};tx.oncomplete=r;tx.onerror=()=>j(tx.error)});db.close();return {database:info.name,store:name,manifest_key:key,slot:1,damaged_generation:body.active,previous:body.previous}}db.close()}throw Error('M5 manifest not found')}""")
  result['persisted_generation_fault']=fault;print('PERSISTED FAULT WRITTEN',flush=True);main();print('OPENED DAMAGED CHECKPOINT MENU',flush=True);tap('load');page.wait_for_function("JSON.parse(window.survivorApp).screen==='SLOTS'");tap('slot1');page.wait_for_function("JSON.parse(window.survivorApp).actions.recover");assert 'damaged' in app()['status'];result['corruption_explicit_not_silent']=True;print('EXPLICIT RECOVERY OFFERED',flush=True)
  tap('recover');page.wait_for_function("window.conversationIsland && JSON.parse(window.survivorApp).screen==='SESSION'");assert island()['build_sha']==a.sha and island()['active'];result['previous_generation_recovered']=True;print('PREVIOUS GENERATION RECOVERED',flush=True)
  parent=page.evaluate("""async info=>{let db=await new Promise((r,j)=>{let q=indexedDB.open(info.database);q.onsuccess=()=>r(q.result);q.onerror=()=>j(q.error)});let read=key=>new Promise((r,j)=>{let q=db.transaction(info.store).objectStore(info.store).get(key);q.onsuccess=()=>r(q.result);q.onerror=()=>j(q.error)});let outer=JSON.parse(new TextDecoder().decode((await read(info.manifest_key)).contents)),body=JSON.parse(outer.body);let entry=await read(info.manifest_key.replace('manifest.json','gen-'+body.previous+'.json'));if(!entry)throw Error('Recovered checkpoint lost its valid parent');let digest=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',entry.contents))).map(x=>x.toString(16).padStart(2,'0')).join('');db.close();return {active:body.active,previous:body.previous,verified:digest===body.files[String(body.previous)].sha256}}""",fault)
  assert parent['verified'] and parent['previous']==fault['previous'],'Repair retained a damaged fallback generation'
  result['durable_verified_recovery_parent']=parent;print('DURABLE VERIFIED RECOVERY PARENT RETAINED',flush=True)
  # Complete backup import is a separate empty slot, preserving the recovered
  # season and its identity. No filesystem or simulation state is injected.
  tap('menu');page.wait_for_function("JSON.parse(window.survivorApp).screen==='MAIN'");tap('load');page.wait_for_function("JSON.parse(window.survivorApp).actions.import_backup")
  with page.expect_file_chooser() as chooser:tap('import_backup')
  chooser.value.set_files(a.backup);print('PRIVATE BACKUP FILE SELECTED',flush=True);page.wait_for_function("JSON.parse(window.survivorApp).status.includes('imported into slot 2')",timeout=60000)
  tap('slot2');page.wait_for_function("window.conversationIsland && JSON.parse(window.survivorApp).screen==='SESSION'");assert island()['active'];backup=json.loads(a.backup.read_text());payload=json.loads(json.loads(backup['archive'])['payload']);expected=payload['slice']['live']['history'];actual=island()['history'];assert actual[-len(expected):]==expected,'Imported live transcript differs';result['complete_import_into_empty_slot']=True
  assert not errors,errors;result.update(candidate=a.sha,errors=errors,physical_iPhone='owner acceptance outstanding');(a.out/'recovery-import.json').write_text(json.dumps(result,indent=2));print('PERSISTED CORRUPTION, EXPLICIT RECOVERY AND COMPLETE IMPORT PASSED',flush=True)
 except Exception:
  (a.out/'failure-state.json').write_text(json.dumps({'app':app(),'island':island(),'errors':errors},indent=2));raise
 finally:c.close()
