"""Inject all-world chunked trunk collisions into a COPY of the game.
Usage: python patch.py /path/to/project"""
from pathlib import Path
import sys
p=Path(sys.argv[1]).resolve();s=p/'scripts/level.gd'
src=s.read_text()
if 'const TREE_COLLISIONS=' in src:
 print('Tree collision module already integrated');sys.exit(0)
src=src.replace('const REAL=preload("res://scripts/realism.gd")','const REAL=preload("res://scripts/realism.gd")\nconst TREE_COLLISIONS=preload("res://scripts/tree_collision.gd")\nvar tree_collisions:Node3D')
old='''   if k in ["birchA","birchB","apple","pineA","spruceA"] and min(Vector2(a[0],a[2]).length(),Vector2(a[0]+44,a[2]+96).length(),Vector2(a[0]-60,a[2]+122).length(),Vector2(a[0]-92,a[2]+36).length())<52:
    var trunk=CylinderShape3D.new();trunk.height=2.8*a[4];trunk.radius=(.21 if k in ["pineA","spruceA"] else .19)*a[4]
    var cc=CollisionShape3D.new();cc.shape=trunk;cc.position=Vector3(a[0],a[1]+trunk.height*.5,a[2]);stat.add_child(cc)
'''
assert old in src, 'Expected legacy collider block missing; manually remove only old tree block.'
assert ' var inst=data("instances")\n' in src
src=src.replace(old,'')
src=src.replace(' var inst=data("instances")\n',' var inst=data("instances")\n tree_collisions=TREE_COLLISIONS.new();tree_collisions.name="WorldTreeTrunks";add_child(tree_collisions);tree_collisions.rebuild(inst)\n')
# Untyped Node is fine in game and dynamically typed script API.
src=src.replace('var tree_collisions:Node3D','var tree_collisions')
(p/'scripts/tree_collision.gd').write_text(Path(__file__).with_name('tree_collision.gd').read_text())
s.write_text(src)
print('Integrated all-tree chunks; no game.gd change or per-frame activation needed.')
