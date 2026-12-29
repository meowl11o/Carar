extends Node3D
## Static compounds for visible tree trunks, independent of graphical LOD/settings.
## No foliage/branch collider and no streaming pop-through: physics broadphase
## skips distant static shapes without a per-frame script loop.
const TREE_KEYS=["birchA","birchB","pineA","spruceA","apple"]
const CELL_SIZE=24.0
const TRUNK_RADIUS={"birchA":.170,"birchB":.145,"pineA":.195,"spruceA":.176,"apple":.225}
const TRUNK_HEIGHT=2.8
var chunks:Dictionary={}
var trunks:Array[Dictionary]=[]
var _shapes:Dictionary={}
func _cell(p:Vector3)->Vector2i:
 return Vector2i(floori(p.x/CELL_SIZE),floori(p.z/CELL_SIZE))
func rebuild(instances:Dictionary):
 for old in chunks.values():
  remove_child(old)
  old.queue_free()
 chunks.clear();trunks.clear();_shapes.clear()
 for species in TREE_KEYS:
  for a in instances.get(species,[]):
   var base=Vector3(float(a[0]),float(a[1]),float(a[2]))
   var cell=_cell(base)
   # Share resources on a 2%-scale grid; every trunk still has its own exact
   # world transform. 2% radius error is at most a few millimetres.
   var step=maxi(1,roundi(float(a[4])*50.))
   var sc=float(step)/50.
   var shape_key=species+"|"+str(step)
   if not _shapes.has(shape_key):
    var cylinder=CylinderShape3D.new()
    cylinder.height=TRUNK_HEIGHT*sc
    cylinder.radius=float(TRUNK_RADIUS[species])*sc
    _shapes[shape_key]=cylinder
   var shape:CylinderShape3D=_shapes[shape_key]
   if not chunks.has(cell):
    var body=StaticBody3D.new()
    body.name="TreeTrunks_%s_%s"%[cell.x,cell.y]
    body.collision_layer=1
    body.collision_mask=0
    body.position=Vector3(cell.x*CELL_SIZE,0.,cell.y*CELL_SIZE)
    add_child(body)
    chunks[cell]=body
   var chunk:StaticBody3D=chunks[cell]
   # Native shape owners avoid thousands of CollisionShape3D nodes.
   var owner_id=chunk.create_shape_owner(chunk)
   var center=base+Vector3.UP*(shape.height*.5)
   chunk.shape_owner_set_transform(owner_id,Transform3D(Basis.IDENTITY,center-chunk.position))
   chunk.shape_owner_add_shape(owner_id,shape)
   trunks.append({"species":species,"base":base,"height":shape.height,"radius":shape.radius,"body":chunk})
func tree_count()->int:
 return trunks.size()
func chunk_count()->int:
 return chunks.size()
func shape_resource_count()->int:
 return _shapes.size()
func nearest_trunk(p:Vector3,min_distance:float=0.,max_distance:float=INF)->Dictionary:
 var best=max_distance
 var result:Dictionary={}
 for trunk in trunks:
  var base:Vector3=trunk.base
  var dist=Vector2(base.x-p.x,base.z-p.z).length()
  if dist>=min_distance and dist<best:
   best=dist
   result=trunk
 return result

func _exit_tree():
 trunks.clear();chunks.clear();_shapes.clear()
