"""Pinned Godot 4.7.2 persistence completion bridge; no alternate storage."""
import sys
from pathlib import Path
p=Path(sys.argv[1]);s=p.read_text();anchor='Module["initFS"]=GodotFS.init;'
assert s.count(anchor)==1
bridge="""(()=>{const original=GodotFS.sync;let queue=Promise.resolve();GodotFS.sync=function(){queue=queue.catch(()=>{}).then(()=>original.call(GodotFS));return queue};window.survivorM3Flush=function(){return GodotFS.sync().then(error=>{if(error)throw error;if(!GodotFS._idbfs)throw Error('IndexedDB unavailable')})}})();"""
p.write_text(s.replace(anchor,anchor+bridge))
