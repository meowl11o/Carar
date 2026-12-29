"""Town and workshop revision 02. Keep routes/collision footprints from first release."""
from detail import *
from pathlib import Path
src=(Path(__file__).parent/'world.py').read_text()
src=src.replace('from art import *','from detail import *\nfrom workshop import *')
src=src.replace("clear();sites.append((x,z,max(w,ln)*.8))","decorate_house(sc,w,ln,ht,cl,ro)\n clear();sites.append((x,z,max(w,ln)*.8))")
src=src.replace("sc.glb('district')","decorate_district(sc,loc,clear,tileh,paths)\nsc.glb('district')")
# Existing instance JSON is kept. The same seeds and baked colliders are preserved.
src=src.split('# Reusable tree, blossom & meadow clump meshes. Godot places with MultiMesh GPU instancing.')[0]
exec(compile(src,'world.py','exec'))

