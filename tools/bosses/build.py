"""python3 build.py <chefe> [peca,...]: refaz as pecas em assets/bosses/<chefe>."""
import importlib, json, os, sys
import bpy
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here); mod = importlib.import_module(sys.argv[1]); out = os.path.join(here, "..", "..", "assets", "bosses", sys.argv[1]); os.makedirs(out, exist_ok=True)
json.dump(mod.JOINTS, open(os.path.join(out, "juntas.json"), "w"))
for fn in mod.ALL:
    if len(sys.argv) < 3 or fn.__name__ in sys.argv[2].split(","): s = fn(); s.name = fn.__name__; s.build(out)
