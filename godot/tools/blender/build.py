"""Rebuild every model:  python3 tools/blender/build.py [names...]   (needs `pip install bpy==4.2.0`)."""
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import export
import characters

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models")
os.makedirs(OUT, exist_ok=True)
jobs = dict(characters.ALL)
try:
    import kit
    jobs["kit"] = kit.build
except ImportError:
    pass
for name in (sys.argv[1:] or jobs):
    t = time.time()
    jobs[name]()
    export(os.path.join(OUT, name + ".glb"))
    print("BUILT", name, round(time.time() - t, 1), "s")
