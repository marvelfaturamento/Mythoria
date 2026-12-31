"""python3 build.py [weapons|shoulders] [filtro,...]: refaz os GLB em assets/gear.

Sem filtro gera so o que falta. Com filtro refaz as pecas cujo nome combina.
"""
import importlib, os, sys
import bpy  # precisa vir antes de mathutils
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
out = os.path.join(here, "..", "..", "assets", "gear"); os.makedirs(out, exist_ok=True)
for piece in importlib.import_module(sys.argv[1]).ALL:
    if any(k in piece.name for k in sys.argv[2].split(",")) if len(sys.argv) > 2 else not os.path.exists(os.path.join(out, piece.name + ".glb")):
        piece.build(out)
