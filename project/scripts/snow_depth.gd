extends RefCounted
## Sparse, deformable snow geometry. The immutable road collision remains the
## rigid substrate; wheel suspension may query the actual committed snow mesh.
const CHUNK=4.0
const STEP=.125
const N=32
const SIDE=N+1
const RADIUS=3
const MAX_STAMPS=55000
const MAX_REBUILDS=3
var level:Node3D
var material:Material
var root:Node3D
var chunks:Dictionary={}
# Global shared grid indices: x = world x / STEP, y = world z / STEP.
# Vector2 stores compression and pushed-up bank, shared at chunk edges.
var stamp:Dictionary={}
var previous:Dictionary={}
var dirty:Dictionary={}
var stamp_count:int=0
var rebuild_count:int=0
var fade_clock:float=0.
var fade_cursor:int=0
var focus_cell=Vector2i(99999,99999)
var enabled:bool=true
var generate_meshes:bool=true # QA may disable graphics allocation for long headless physics scripts
var rebuild_clock:float=0.

func setup(l:Node3D,ground_material:Material)->void:
 level=l;material=ground_material
 root=Node3D.new();root.name="DeformableSnowDepth";level.add_child(root)
func _cell(x:float,z:float)->Vector2i:
 return Vector2i(floori(x/CHUNK),floori(z/CHUNK))
func _global(i:Vector2i,j:int,k:int)->Vector2i:
 return i*N+Vector2i(j,k)
func _ground(x:float,z:float)->float:
 return level.roads_model.height_at(x,z)
func _candidates(cell:Vector2i)->Array:
 var p=Vector2(cell)*CHUNK+Vector2.ONE*CHUNK*.5
 var grid=Vector2i((p/16.).floor())
 var found:Array=[];var seen:Dictionary={}
 for z in range(-1,2):
  for x in range(-1,2):
   for seg in level.roads_model.segments.get(grid+Vector2i(x,z),[]):
    var key=hash(seg)
    if seen.has(key):continue
    seen[key]=true
    var a:Vector2=seg[0];var b:Vector2=seg[1];var v=b-a
    var u=clampf((p-a).dot(v)/maxf(v.length_squared(),.001),0.,1.)
    if p.distance_to(a+v*u)<float(seg[2])+9.:found.append(seg)
 return found
func _base_depth(x:float,z:float,candidates:Array)->float:
 if absf(x)<4.4 and absf(z)<5.4:return 0.
 if x< -199.9 or x>201.9 or z< -203.9 or z>99.9:return 0.
 var m:Vector4=level.snow_surface.sample(x,z)
 var cover=smoothstep(.22,.80,m.x)
 if cover<.008:return 0.
 if _ground(x,z)<-1.94:return 0.
 # Road, shoulders and accessible nearby ground only, not a district-wide mesh.
 var p=Vector2(x,z)
 var distance=100.;var asphalt=false
 for seg in candidates:
  var a:Vector2=seg[0];var b:Vector2=seg[1];var v=b-a
  var u=clampf((p-a).dot(v)/maxf(v.length_squared(),.001),0.,1.)
  var d=p.distance_to(a+v*u)-float(seg[2])
  distance=minf(distance,d)
  asphalt=asphalt or (d<=0. and str(seg[3])=="asphalt")
 var proximity=1.-smoothstep(3.,6.,distance)
 if proximity<.001:return 0.
 if asphalt:
  cover*=smoothstep(.42,.82,m.x)
 # Snow is deeper in old roadside banks and naturally irregular.
 var wave=.92+.08*sin(x*1.72+z*.91)*sin(z*2.15-x*.56)
 var depth=cover*(.105+.094*m.z)*wave*proximity*(1.-.33*m.y)
 return clampf(depth,0.,.20)

func _create_chunk(cell:Vector2i)->void:
 if chunks.has(cell):return
 var mesh_node=MeshInstance3D.new();mesh_node.name="Snow_%d_%d"%[cell.x,cell.y]
 root.add_child(mesh_node);mesh_node.position=Vector3(cell.x*CHUNK,0.,cell.y*CHUNK)
 mesh_node.material_override=material;mesh_node.layers=2
 mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var base=PackedFloat32Array();base.resize(SIDE*SIDE)
 var ground=PackedFloat32Array();ground.resize(SIDE*SIDE)
 var heights=PackedFloat32Array();heights.resize(SIDE*SIDE)
 var candidates=_candidates(cell)
 for z in SIDE:
  for x in SIDE:
   var p=_global(cell,x,z);var wx=p.x*STEP;var wz=p.y*STEP
   var i=z*SIDE+x;base[i]=_base_depth(wx,wz,candidates) if not candidates.is_empty() else 0.;ground[i]=_ground(wx,wz)
 chunks[cell]={"mesh_node":mesh_node,"base":base,"ground":ground,"heights":heights}
 _mark_neighbors(cell)
func _mark_neighbors(cell:Vector2i)->void:
 for dz in range(-1,2):
  for dx in range(-1,2):
   var k=cell+Vector2i(dx,dz)
   if chunks.has(k):dirty[k]=true
func _mark_sample(p:Vector2i)->void:
 var cell=Vector2i(floori(float(p.x)/N),floori(float(p.y)/N))
 dirty[cell]=true
 if posmod(p.x,N)==0:dirty[cell-Vector2i(1,0)]=true
 if posmod(p.y,N)==0:dirty[cell-Vector2i(0,1)]=true
 if posmod(p.x,N)==0 and posmod(p.y,N)==0:dirty[cell-Vector2i(1,1)]=true
# A world-consistent fade at the outermost resident layer. Since all chunks
# evaluate the same global coordinates, shared vertices have identical heights.
func _edge(p:Vector2i)->float:
 var c=Vector2i(floori(float(p.x)/N),floori(float(p.y)/N))
 var dist=1.e6
 for dz in range(-1,2):
  for dx in range(-1,2):
   var q=c+Vector2i(dx,dz)
   if chunks.has(q):continue
   var a=q*N;var b=a+Vector2i(N,N)
   var dd=Vector2(maxf(maxf(a.x-p.x,p.x-b.x),0.),maxf(maxf(a.y-p.y,p.y-b.y),0.))
   dist=minf(dist,dd.length()*STEP)
 return smoothstep(0.,1.1,dist)
func _desired(p:Vector2i,base:float,outer:bool)->float:
 var s:Vector2=stamp.get(p,Vector2.ZERO)
 return clampf(base*(1.-.88*s.x)+minf(.035,base*.28)*s.y*(1.-s.x),0.,.22)*(_edge(p) if outer and base>.001 else 1.)
func _rebuild(cell:Vector2i)->void:
 if not chunks.has(cell):dirty.erase(cell);return
 var ch:Dictionary=chunks[cell]
 var base:PackedFloat32Array=ch.base;var ground:PackedFloat32Array=ch.ground
 var h=PackedFloat32Array();h.resize(SIDE*SIDE)
 var outer=false
 for dz in range(-1,2):
  for dx in range(-1,2):outer=outer or not chunks.has(cell+Vector2i(dx,dz))
 var max_depth=0.
 for z in SIDE:
  for x in SIDE:
   var i=z*SIDE+x;h[i]=_desired(_global(cell,x,z),base[i],outer and (x<=9 or x>=N-9 or z<=9 or z>=N-9));max_depth=maxf(max_depth,h[i])
 ch.heights=h;chunks[cell]=ch;dirty.erase(cell);rebuild_count+=1
 if not generate_meshes or max_depth<=.003:
  var empty_mesh:MeshInstance3D=ch.mesh_node;empty_mesh.mesh=null;return
 var verts=PackedVector3Array();verts.resize(SIDE*SIDE)
 var normals=PackedVector3Array();normals.resize(SIDE*SIDE)
 var tangents=PackedFloat32Array();tangents.resize(SIDE*SIDE*4)
 var uv=PackedVector2Array();uv.resize(SIDE*SIDE)
 var indices=PackedInt32Array()
 for z in SIDE:
  for x in SIDE:
   var i=z*SIDE+x
   verts[i]=Vector3(x*STEP,ground[i]+h[i],z*STEP)
   uv[i]=Vector2(cell.x*CHUNK+x*STEP,cell.y*CHUNK+z*STEP)
 for z in SIDE:
  for x in SIDE:
   var i=z*SIDE+x
   var xl=maxi(x-1,0);var xr=mini(x+1,N);var zl=maxi(z-1,0);var zr=mini(z+1,N)
   var tx=verts[z*SIDE+xr]-verts[z*SIDE+xl]
   var tz=verts[zr*SIDE+x]-verts[zl*SIDE+x]
   normals[i]=tz.cross(tx).normalized()
   var t=tx.normalized();tangents[i*4]=t.x;tangents[i*4+1]=t.y;tangents[i*4+2]=t.z;tangents[i*4+3]=-1.
 for z in N:
  for x in N:
   var a=z*SIDE+x;var b=a+SIDE;var c=b+1;var d=a+1
   # Only triangles with a real snow volume; no coplanar sheets on bare asphalt.
   if maxf(maxf(h[a],h[b]),h[c])>.003:indices.append_array(PackedInt32Array([a,c,b]))
   if maxf(maxf(h[a],h[c]),h[d])>.003:indices.append_array(PackedInt32Array([a,d,c]))
 var mesh_node:MeshInstance3D=ch.mesh_node
 if indices.size()>0:
  var arrays=[];arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=normals
  arrays[Mesh.ARRAY_TANGENT]=tangents;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=indices
  var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);mesh_node.mesh=mesh
 else:mesh_node.mesh=null
func _sample_array(x:float,z:float)->float:
 var c=_cell(x,z)
 if not chunks.has(c):return 0.
 var h:PackedFloat32Array=chunks[c].heights
 var p=Vector2((x-c.x*CHUNK)/STEP,(z-c.y*CHUNK)/STEP)
 var ix=clampi(floori(p.x),0,N-1);var iz=clampi(floori(p.y),0,N-1)
 var u=clampf(p.x-ix,0.,1.);var v=clampf(p.y-iz,0.,1.)
 var a=h[iz*SIDE+ix];var b=h[(iz+1)*SIDE+ix];var c1=h[(iz+1)*SIDE+ix+1];var d=h[iz*SIDE+ix+1]
 if (maxf(maxf(a,b),c1) if v>=u else maxf(maxf(a,c1),d))<=.003:return 0.
 return (1.-v)*a+(v-u)*b+u*c1 if v>=u else (1.-u)*a+v*c1+(u-v)*d
func height_offset_at(x:float,z:float)->float:
 # Exact rendered triangle, not a future/deferred mesh. At most a few
 # dirty chunks wait for the bounded rebuild scheduler.
 return _sample_array(x,z) if enabled else 0.
func rendered_height_offset_at(x:float,z:float)->float:
 # Deliberately independent geometry audit: read actual ArrayMesh vertices,
 # triangle-interpolate in world Y, then subtract the immutable ground.
 # Only the optional headless throughput mode has no mesh to inspect.
 if not generate_meshes:return height_offset_at(x,z)
 var cell=_cell(x,z)
 if not chunks.has(cell):return 0.
 var node:MeshInstance3D=chunks[cell].mesh_node
 if node.mesh==null:return 0.
 var ar=node.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
 var p=Vector2((x-cell.x*CHUNK)/STEP,(z-cell.y*CHUNK)/STEP)
 var ix=clampi(floori(p.x),0,N-1);var iz=clampi(floori(p.y),0,N-1)
 var u=clampf(p.x-ix,0.,1.);var v=clampf(p.y-iz,0.,1.)
 var j=iz*SIDE+ix
 var a=verts[j].y;var b=verts[j+SIDE].y;var c=verts[j+SIDE+1].y;var d=verts[j+1].y
 var ground:PackedFloat32Array=chunks[cell].ground
 var ha=a-ground[j];var hb=b-ground[j+SIDE];var hc=c-ground[j+SIDE+1];var hd=d-ground[j+1]
 if (maxf(maxf(ha,hb),hc) if v>=u else maxf(maxf(ha,hc),hd))<=.003:return 0.
 var h=(1.-v)*a+(v-u)*b+u*c if v>=u else (1.-u)*a+v*c+(u-v)*d
 return maxf(0.,h-_ground(x,z))
func compression_at(x:float,z:float)->float:
 var p=Vector2(x,z)/STEP;var f=p.floor();var u=p-f;var k=Vector2i(f)
 var a:Vector2=stamp.get(k,Vector2.ZERO);var b:Vector2=stamp.get(k+Vector2i(1,0),Vector2.ZERO)
 var c:Vector2=stamp.get(k+Vector2i(0,1),Vector2.ZERO);var d:Vector2=stamp.get(k+Vector2i(1,1),Vector2.ZERO)
 return lerpf(lerpf(a.x,b.x,u.x),lerpf(c.x,d.x,u.x),u.y)
func _stamp_segment(a:Vector2,b:Vector2,coverage:float,slip:float,travel:float)->void:
 var radius=.17+clampf(slip*.003,0.,.025)
 var border=radius+.11
 var lo=Vector2i(((a.min(b)-Vector2.ONE*border)/STEP).floor())
 var hi=Vector2i(((a.max(b)+Vector2.ONE*border)/STEP).ceil())
 var axis=b-a;var ll=maxf(axis.length_squared(),.000001)
 var hit=false
 for z in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   var g=Vector2i(x,z);var p=Vector2(g)*STEP
   var t=clampf((p-a).dot(axis)/ll,0.,1.);var dist=p.distance_to(a+axis*t)
   if dist>border:continue
   var cell=_cell(p.x,p.y)
   if not chunks.has(cell):continue
   var local=g-cell*N
   var base:PackedFloat32Array=chunks[cell].base
   if base[local.y*SIDE+local.x]<.012:continue
   var s:Vector2=stamp.get(g,Vector2.ZERO)
   if not stamp.has(g) and stamp.size()>=MAX_STAMPS:continue
   var wheel_weight=1.-smoothstep(radius*.52,radius,dist)
   var shoulder=smoothstep(radius*.82,radius,dist)*(1.-smoothstep(radius+.04,border,dist))
   var strength=clampf(travel*2.8,.015,.44)*coverage
   var next=Vector2(clampf(s.x+strength*wheel_weight*(1.-s.x*.55),0.,1.),clampf(s.y+strength*shoulder*(1.-s.y*.4),0.,1.))
   if next.distance_squared_to(s)<.000001:continue
   stamp[g]=next;_mark_sample(g);hit=true
 if hit:stamp_count+=1
func deposit(contacts:Array,velocity:Vector3,dt:float)->void:
 var speed=Vector2(velocity.x,velocity.z).length()
 if not enabled or speed<.65:
  previous.clear();return
 for i in contacts.size():
  var wheel:Dictionary=contacts[i]
  var coverage=float(wheel.get("coverage",0.))
  if not wheel.get("grounded",false) or coverage<.22:
   previous.erase(i);continue
  var pos:Vector3=wheel.position;var b=Vector2(pos.x,pos.z)
  var a:Vector2=previous.get(i,b);var length=a.distance_to(b)
  if length>maxf(.75,speed*maxf(0.,dt)*2.5):
   # First contact after a teleport: no fabricated segment.
   a=b;length=0.
  var travel=minf(maxf(length,speed*maxf(0.,dt)),.22)
  if travel>.005:_stamp_segment(a,b,coverage,float(wheel.get("slip",0.)),travel)
  previous[i]=b
func _fade(dt:float)->void:
 fade_clock+=dt
 if fade_clock<2.:return
 fade_clock=0.
 var keys=stamp.keys();var n=keys.size()
 if n==0:return
 var count=mini(n,2000);var start=fade_cursor%n
 var amount=.012*float(n)/float(count)
 for j in count:
  var k:Vector2i=keys[(start+j)%n];var s:Vector2=stamp[k]
  var next=Vector2(maxf(0.,s.x-amount),maxf(0.,s.y-amount*.8))
  if next.length_squared()<.0001:stamp.erase(k)
  else:stamp[k]=next
  _mark_sample(k)
 fade_cursor=start+count
func tick(dt:float,focus:Vector3)->void:
 if root==null:return
 if not enabled:root.visible=false;return
 root.visible=true
 var c=_cell(focus.x,focus.z);var jumped=(Vector2(c-focus_cell).length()>3.)
 focus_cell=c
 if jumped:previous.clear()
 for k in chunks.keys():
  var d:Vector2i=k-c
  if maxi(absi(d.x),absi(d.y))>RADIUS:
   var m:MeshInstance3D=chunks[k].mesh_node;m.queue_free()
   chunks.erase(k);dirty.erase(k);_mark_neighbors(k)
 var budget=9 if jumped or dt==0. else 2
 var created=0
 for ring in range(RADIUS+1):
  for z in range(-ring,ring+1):
   for x in range(-ring,ring+1):
    if maxi(absi(x),absi(z))!=ring or created>=budget:continue
    var k=c+Vector2i(x,z)
    if not chunks.has(k):_create_chunk(k);created+=1
 _fade(maxf(dt,0.))
 # Prioritize the wheel's immediate neighborhood; cull dirty nonresident cells.
 var tasks:Array=[]
 for k in dirty.keys():
  if not chunks.has(k):dirty.erase(k);continue
  tasks.append(k)
 tasks.sort_custom(func(a,b):return Vector2(a-c).length_squared()<Vector2(b-c).length_squared())
 rebuild_clock+=maxf(dt,0.)
 if jumped or dt==0. or rebuild_clock>=.12:
  rebuild_clock=0.
  var rebuild_budget=9 if jumped or dt==0. else MAX_REBUILDS
  for i in mini(tasks.size(),rebuild_budget):_rebuild(tasks[i])
func clear()->void:
 for k in stamp:_mark_sample(k)
 stamp.clear();previous.clear();fade_clock=0.;fade_cursor=0
 # Immediate exact blank state in the loaded neighborhood.
 for k in dirty.keys():_rebuild(k)
