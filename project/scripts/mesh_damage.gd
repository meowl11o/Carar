extends RefCounted
# Local permanent damage on the authored visual mesh, not a rigid body scale.
# The dynamics controller supplies collision events; this class only modifies
# visual geometry and retains the original mesh resources for exact repair.
var reference:Node3D
var entries:Array=[]
var history:Array=[]
var last_changed_vertices:int=0
var last_max_shift:float=0.
var total_changed_vertices:int=0
var bonnet_root:Node3D
const MAX_OFFSET:float=.92
const PART_NAMES=["front_bumper","rear_bumper","headlight_left","headlight_right","taillight_left","taillight_right"]
var parts:Dictionary={}
var detached_parts:Dictionary={}
var glass_overrides:Array=[]

func setup(car:Node3D,wagon_model:Node3D,bonnet_model:Node3D)->void:
 entries.clear();history.clear();parts.clear();detached_parts.clear();glass_overrides.clear()
 reference=wagon_model.get_parent() as Node3D
 if reference==null:reference=car
 bonnet_root=bonnet_model
 _collect(wagon_model)
 if bonnet_model!=null:_collect(bonnet_model)
func register_breakaway(part:String,root:Node)->void:
 var mesh=_first_mesh(root)
 if mesh!=null:parts[part]=mesh
func _first_mesh(n:Node)->MeshInstance3D:
 if n is MeshInstance3D and n.mesh!=null:return n
 for c in n.get_children():
  var m=_first_mesh(c)
  if m!=null:return m
 return null
func set_glass_damage(values:Dictionary,centers:Dictionary)->void:
 var packed=Vector4(float(values.get("front",0.)),float(values.get("rear",0.)),float(values.get("left",0.)),float(values.get("right",0.)))
 for g in glass_overrides:
  var mat:ShaderMaterial=g.material
  mat.set_shader_parameter("crash_glass",packed)
  mat.set_shader_parameter("crash_front",centers.get("front",Vector2.ZERO))
  mat.set_shader_parameter("crash_rear",centers.get("rear",Vector2.ZERO))
  mat.set_shader_parameter("crash_left",centers.get("left",Vector2.ZERO))
  mat.set_shader_parameter("crash_right",centers.get("right",Vector2.ZERO))
func _collect(n:Node)->void:
 if n is MeshInstance3D and n.mesh is ArrayMesh:
  var mi:MeshInstance3D=n
  var original:ArrayMesh=mi.mesh
  var part_name=String(mi.name)
  if part_name in PART_NAMES:parts[part_name]=mi
  # Capture the closed authored part pose. The animated bonnet remains a
  # separate pivot; dents move with it when the player opens it afterward.
  var to_reference=reference.global_transform.affine_inverse()*mi.global_transform
  var surfaces:Array=[]
  for i in original.get_surface_count():
   var mat=original.surface_get_material(i)
   if mat is ShaderMaterial and mat.shader!=null and mat.shader.resource_path.ends_with("glass_real.gdshader"):
    var own=mat.duplicate() as ShaderMaterial
    mi.set_surface_override_material(i,own)
    glass_overrides.append({"node":mi,"material":own,"surface":i})
   var arr=original.surface_get_arrays(i)
   var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
   if v.is_empty():continue
   var lo=v[0];var hi=v[0]
   for vertex in v:lo=lo.min(vertex);hi=hi.max(vertex)
   surfaces.append({"original":arr,"current":arr.duplicate(),"bounds":AABB(lo,hi-lo),"index":i})
  if not surfaces.is_empty():
   entries.append({"node":mi,"original_mesh":original,"to_local":to_reference.affine_inverse(),"surfaces":surfaces,"dirty":false})
 for child in n.get_children():_collect(child)
func _array_vec(a)->Vector3:
 if a is Vector3:return a
 if (a is Array or a is PackedFloat32Array) and a.size()>=3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
 return Vector3.ZERO
func _vec_array(v:Vector3)->Array:return [v.x,v.y,v.z]
func reset()->void:
 history.clear();last_changed_vertices=0;last_max_shift=0.;total_changed_vertices=0
 for entry in entries:
  if not is_instance_valid(entry.node):continue
  entry.node.mesh=entry.original_mesh
  entry.dirty=false
  for surface in entry.surfaces:surface.current=surface.original.duplicate()
 if is_instance_valid(bonnet_root):bonnet_root.visible=true
 for k in parts:
  if is_instance_valid(parts[k]):parts[k].visible=true
 detached_parts.clear()
func set_bonnet_detached(on:bool)->void:
 if is_instance_valid(bonnet_root):bonnet_root.visible=not on
func get_part_names()->Array:
 return parts.keys()
func get_part_node(part:String)->MeshInstance3D:
 var node=parts.get(part)
 return node as MeshInstance3D if is_instance_valid(node) else null
func get_part_mesh(part:String)->Mesh:
 var node=get_part_node(part)
 return node.mesh if node!=null else null
func get_part_transform(part:String)->Transform3D:
 var node=get_part_node(part)
 return node.global_transform if node!=null else Transform3D.IDENTITY
func set_part_detached(part:String,on:bool)->void:
 var node=get_part_node(part)
 if node==null:return
 node.visible=not on
 if on:detached_parts[part]=true
 else:detached_parts.erase(part)
func detached_part_mesh(part:String)->Node3D:
 # Snapshot the independently sourced, currently deformed mesh. Since every
 # subsequent impact creates a new ArrayMesh, thrown debris retains its own
 # shape even while the remaining wagon continues to accumulate damage.
 var node=get_part_node(part)
 if node==null or reference==null:return null
 var fragment=MeshInstance3D.new()
 fragment.name=part+"_fragment"
 fragment.mesh=node.mesh
 fragment.material_override=node.material_override
 fragment.cast_shadow=node.cast_shadow
 fragment.layers=node.layers
 fragment.transform=reference.global_transform.affine_inverse()*node.global_transform
 fragment.visible=true
 return fragment
func apply_event(point:Vector3,direction:Vector3,severity:float,zone:String="")->bool:
 return _event(point,direction,severity,zone,true)
func apply_impact(point:Vector3,inward:Vector3,severity:float)->bool:
 return apply_event(point,inward,severity,"")
func restore(events:Array)->void:
 reset()
 for e in events:
  if not e is Dictionary:continue
  var point=_array_vec(e.get("point",[]))
  var inward=_array_vec(e.get("normal",e.get("direction",[])))
  _event(point,inward,float(e.get("severity",0.)),String(e.get("zone","")),false)
 _rebuild()
func _event(point:Vector3,inward:Vector3,severity:float,zone:String,rebuild:bool)->bool:
 last_changed_vertices=0;last_max_shift=0.
 if entries.is_empty() or not point.is_finite() or not inward.is_finite() or not is_finite(severity):return false
 var amount=clampf(severity,0.,1.)
 if amount<.018 or inward.length_squared()<.0001:return false
 # Contact is the actual car-local collision point. Clamp only implausible
 # vertical/longitudinal offsets from collision shape margins, not the zone.
 point=Vector3(clampf(point.x,-1.23,1.23),clampf(point.y,.28,1.77),clampf(point.z,-2.36,2.31))
 inward=inward.normalized()
 var radius=.35+1.23*sqrt(amount)
 var axial_zone="front" in zone or "rear" in zone
 if axial_zone:radius*=.94 if absf(point.x)>.43 else 1.10
 var depth=(.11+.56*amount)*amount
 depth=minf(depth,radius*.35)
 for entry in entries:
  if not is_instance_valid(entry.node):continue
  var to_local:Transform3D=entry.to_local
  var center:Vector3=to_local*point
  var force:Vector3=(to_local.basis*inward).normalized()
  var up:Vector3=(to_local.basis*Vector3.UP).normalized()
  var fold_axis:Vector3=force.cross(up).normalized()
  if fold_axis.length_squared()<.1:fold_axis=force.cross(Vector3.RIGHT).normalized()
  var vertical=(up-force*up.dot(force)).normalized()
  if vertical.length_squared()<.1:vertical=fold_axis.cross(force).normalized()
  var bend_dir=(vertical*.90+fold_axis*(.34 if point.x>=0. else -.34)).normalized()
  var displacement=force*depth
  # The second perpendicular field produces the bowed bonnet/lifted bumper
  # and kinked door/fender fold instead of simple inward rubber movement.
  var bend=bend_dir*(depth*(.12+.20*amount))
  var crease_axis=fold_axis*8.6+vertical*3.1
  var twist_axis=fold_axis*7.2-vertical*4.8
  var radius_sq=radius*radius
  var cutoff=radius+MAX_OFFSET
  var changed_entry=false
  for surface in entry.surfaces:
   var bounds:AABB=surface.bounds
   if not bounds.grow(cutoff).has_point(center):continue
   var arr:Array=surface.current
   var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX].duplicate()
   var origin_vertices:PackedVector3Array=surface.original[Mesh.ARRAY_VERTEX]
   var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL].duplicate() if arr[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
   var tangents:PackedFloat32Array=arr[Mesh.ARRAY_TANGENT].duplicate() if arr[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
   var changed_surface=false
   for i in vertices.size():
    var v:Vector3=vertices[i]
    var off=v-center
    var d2=off.length_squared()
    if d2>=radius_sq:continue
    # Positive axial metric compresses along the actual impact direction,
    # leaving distant panels, rear wheels and the rest of the car intact.
    var axial=off.dot(force)
    var upright=off.dot(up)
    var dist=sqrt(d2+.35*axial*axial+.16*upright*upright)
    if dist>=radius:continue
    var t=1.-dist/radius
    var w=t*t*(3.-2.*t)
    var phase=off.dot(crease_axis)+amount*1.3
    var fold=.82+.18*cos(phase)
    var phase_b=off.dot(twist_axis)-amount*.72
    # Nose/tail panels predominantly buckle up; sides get a twisted crease.
    var bend_wave=(.68+.32*cos(phase_b)) if axial_zone else sin(phase_b)
    var bend_derivative=(-.32*sin(phase_b)) if axial_zone else cos(phase_b)
    # Continuous local panel displacement; adjacent surfaces use precisely
    # the same world-local field and therefore do not tear at UV seams.
    var scalar=w*fold
    var bend_scalar=w*w*bend_wave
    var step_vec=displacement*scalar+bend*bend_scalar
    var target=origin_vertices[i]+(v+step_vec-origin_vertices[i]).limit_length(MAX_OFFSET)
    var shift=target-v
    if shift.length_squared()<.0000000025:continue
    vertices[i]=target
    changed_surface=true;changed_entry=true
    last_changed_vertices+=1
    last_max_shift=maxf(last_max_shift,shift.length())
    # Analytic differential of the combined dent and perpendicular crease:
    # J = I + displacement ⊗ grad(primary) + bend ⊗ grad(buckle).
    # Cofactor columns are determinant*inverse-transpose, keeping authored
    # smooth normals and tangents on the actual distorted panel.
    if normals.size()==vertices.size():
     var grad_r=(off+force*(.35*axial)+up*(.16*upright))/maxf(dist,.00001)
     var grad_w=grad_r*(-6.*t*(1.-t)/radius)
     var gradient=grad_w*fold+crease_axis*(-.18*w*sin(phase))
     var gradient_b=grad_w*(2.*w*bend_wave)+twist_axis*(w*w*bend_derivative)
     var step_fraction=clampf(shift.length()/maxf(step_vec.length(),.00001),0.,1.)
     var actual=displacement*step_fraction
     var actual_bend=bend*step_fraction
     var jx=Vector3.RIGHT+actual*gradient.x+actual_bend*gradient_b.x
     var jy=Vector3.UP+actual*gradient.y+actual_bend*gradient_b.y
     var jz=Vector3.BACK+actual*gradient.z+actual_bend*gradient_b.z
     var cyz=jy.cross(jz);var czx=jz.cross(jx);var cxy=jx.cross(jy)
     var old_n=normals[i]
     var new_n=(cyz*old_n.x+czx*old_n.y+cxy*old_n.z).normalized()
     if jx.dot(cyz)<0.:new_n=-new_n
     if new_n.length_squared()>.1:normals[i]=new_n
     if tangents.size()==vertices.size()*4:
      var k=i*4
      var tangent=Vector3(tangents[k],tangents[k+1],tangents[k+2])
      tangent+=actual*gradient.dot(tangent)+actual_bend*gradient_b.dot(tangent)
      tangent=(tangent-new_n*tangent.dot(new_n)).normalized()
      if tangent.length_squared()>.1:
       tangents[k]=tangent.x;tangents[k+1]=tangent.y;tangents[k+2]=tangent.z
   if changed_surface:
    arr[Mesh.ARRAY_VERTEX]=vertices
    if not normals.is_empty():arr[Mesh.ARRAY_NORMAL]=normals
    if not tangents.is_empty():arr[Mesh.ARRAY_TANGENT]=tangents
    surface.current=arr
  if changed_entry:entry.dirty=true
 if last_changed_vertices<=0:return false
 total_changed_vertices+=last_changed_vertices
 history.append({"point":_vec_array(point),"normal":_vec_array(inward),"severity":amount,"zone":zone})
 if rebuild:_rebuild()
 return true
func _rebuild()->void:
 for entry in entries:
  if not entry.dirty or not is_instance_valid(entry.node):continue
  var original:ArrayMesh=entry.original_mesh
  var mesh=ArrayMesh.new()
  mesh.resource_name=original.resource_name+" | deformed"
  mesh.lightmap_size_hint=original.lightmap_size_hint
  for surface in entry.surfaces:
   var i:int=surface.index
   # Unchanged index/UV/color streams and original PBR material assignments.
   # ArrayMesh has no public surface_get_lods API in Godot 4.8. The
   # damaged private instance keeps authored indices; exact original LODs
   # remain in original_mesh for reset.
   mesh.add_surface_from_arrays(original.surface_get_primitive_type(i),surface.current)
   var index=mesh.get_surface_count()-1
   mesh.surface_set_material(index,original.surface_get_material(i))
   mesh.surface_set_name(index,original.surface_get_name(i))
  entry.node.mesh=mesh
  entry.dirty=false
