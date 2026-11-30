"""Chromium storage evidence for a codec-produced fixture; not Safari acceptance."""
import json
import re
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright

raw = Path(sys.argv[1]).read_text()
source = Path("persistence/local_data_store.gd").read_text()
helper = re.search(r'JavaScriptBridge.eval\("""(.*?)""", true\)', source, re.S).group(1)
with sync_playwright() as p:
    browser = p.chromium.launch(executable_path="/usr/bin/chromium", args=["--no-sandbox"])
    page = browser.new_page()
    page.route("http://phase5d.test/**", lambda route: route.fulfill(body="<!doctype html><title>Storage fixture</title>", content_type="text/html"))
    page.goto("http://phase5d.test/")
    page.evaluate(helper)
    result = page.evaluate("""raw => {
      const store = window.survivorCheckpointStorage;
      const started = performance.now();
      for (let slot=1; slot<=3; slot++) for (let generation=0; generation<2; generation++) {
        const key = `slot-${slot}-${generation}`;
        if (!store.writeCheckpoint(key,raw) || store.readCheckpoint(key)!==raw) throw Error('roundtrip');
      }
      const ms = performance.now()-started;
      let filled=0;
      while (store.writeCheckpoint(`quota-${filled}`, 'x'.repeat(100000))) filled++;
      if (store.writeCheckpoint('failed-generation',raw)) throw Error('quota did not fail');
      for (let slot=1; slot<=3; slot++) for (let generation=0; generation<2; generation++) {
        if (store.readCheckpoint(`slot-${slot}-${generation}`)!==raw) throw Error('prior checkpoint lost');
      }
      return {bytes:raw.length,total_bytes:raw.length*6,six_generation_roundtrip_ms:ms,quota_failure_preserved:true};
    }""", raw)
    print(json.dumps(result, sort_keys=True))
    browser.close()
