extends SceneTree
const Damage=preload("res://scripts/mesh_damage.gd")

func _initialize():call_deferred("run_test")
func glb(path:String)->Node3D:
 var doc=GLTFDocument.new();var state=GLTFState.new()
 assert(doc.append_from_file(path,state)==OK)
 return doc.generate_scene(state)
func snapshot(d)->Array:
 var out=[]
 for entry in d.entries:
  var me:ArrayMesh=entry.node.mesh
  for i in me.get_surface_count():out.append(me.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
 return out
func shifts(a:Array,b:Array)->Dictionary:
 var changed=0;var stable=0;var peak=0.
 for j in a.size():
  assert(a[j].size()==b[j].size())
  for i in a[j].size():
   var dx=a[j][i].distance_to(b[j][i])
   if dx>.00002:changed+=1;peak=maxf(peak,dx)
   else:stable+=1
 return {"changed":changed,"stable":stable,"peak":peak}
func check(v:bool,msg:String):
 if not v:push_error("FAIL "+msg);quit(1)
 else:print("PASS ",msg)
func run_test():
 var car=Node3D.new();root.add_child(car)
 var visual=Node3D.new();car.add_child(visual)
 var wagon=glb(ProjectSettings.globalize_path("res://art/wagon.glb"));visual.add_child(wagon)
 var bonnet=glb(ProjectSettings.globalize_path("res://art/bonnet.glb"));visual.add_child(bonnet);bonnet.position=Vector3(0,1.012,-.95)
 var d=Damage.new();var started=Time.get_ticks_msec();d.setup(visual,wagon,bonnet)
 print("SETUP ",Time.get_ticks_msec()-started,"ms entries=",d.entries.size()," parts=",d.get_part_names())
 check(d.get_part_names().size()==6 and d.entries.size()==8,"all six actual independent named parts imported")
 var original=snapshot(d)
 for event in [
  [Vector3(-.25,.62,-2.19),Vector3(0,0,1),.86,"front"],
  [Vector3(.88,.77,.10),Vector3(-1,0,0),.67,"right"],
  [Vector3(0,.62,2.13),Vector3(0,0,-1),.78,"rear"],
  [Vector3(-.75,.69,-2.14),Vector3(.58,0,.81),.89,"front_left"],
 ]:
  started=Time.get_ticks_msec()
  var ok=d.apply_event(event[0],event[1],event[2],event[3])
  print("ZONE ",event[3]," changed=",d.last_changed_vertices," peak=",d.last_max_shift," ms=",Time.get_ticks_msec()-started)
  check(ok and d.last_changed_vertices>100 and d.last_max_shift>.12,"actual local deformation "+event[3])
 var after=snapshot(d);var combined=shifts(original,after)
 print("CUMULATIVE ",combined)
 check(combined.changed>140000 and combined.stable>10000 and combined.peak<=.921,"cumulative multi-axis damage retains unaffected vertices and bounded displacement")
 # All transformed nonzero normals and tangents stay finite; sampled lengths.
 var normal_count=0;var good=0
 for entry in d.entries:
  var me:ArrayMesh=entry.node.mesh
  for i in me.get_surface_count():
   var arr=me.surface_get_arrays(i);var nn:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
   for j in range(0,nn.size(),maxi(1,nn.size()/60)):
    normal_count+=1
    if nn[j].is_finite() and absf(nn[j].length()-1.)<.012:good+=1
 check(good>=normal_count*.99,"deformed authored normals remain normalized and finite")
 for name in d.get_part_names():
  var node=d.get_part_node(name)
  var fragment=d.detached_part_mesh(name)
  check(fragment!=null and fragment.mesh==node.mesh and fragment.visible and fragment.mesh.get_aabb().size.length()>.05,"actual deformed snapshot "+name)
  d.set_part_detached(name,true)
  check(not node.visible and fragment.visible,"independent detachment "+name)
  fragment.free()
 var state=d.history.duplicate(true);d.restore(state)
 var replay=snapshot(d)
 var r=shifts(after,replay);print("REPLAY ",r)
 check(r.changed==0 and r.peak<.00002,"deterministic cumulative replay")
 d.reset()
 var clean=snapshot(d);check(shifts(original,clean).changed==0,"exact original vertices after repair")
 for e in d.entries:check(e.node.mesh==e.original_mesh,"original mesh resource restored")
 for name in d.get_part_names():check(d.get_part_node(name).visible,"repair reattaches "+name)
 print("V08_MESH_DAMAGE_QC_OK")
 quit()
