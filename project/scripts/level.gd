extends Node3D
var sun:DirectionalLight3D
var env:Environment
var sky_mat:ShaderMaterial
var forests:Array=[]
var near_trees:Array=[]
var far_trees:Array=[]
var routes=[]
var cols=[]
var low=false
var garage_lamps:Array=[]
var water_material:ShaderMaterial
func data(n:String):
 return JSON.parse_string(FileAccess.get_file_as_string("res://art/"+n+".json"))
func model(k:String)->Node3D:
 return (load("res://art/"+k+".glb") as PackedScene).instantiate()
func firstmesh(root:Node)->MeshInstance3D:
 if root is MeshInstance3D: return root
 for ch in root.get_children():
  var x=firstmesh(ch)
  if x: return x
 return null
func _ready():
 routes=data("routes")
 var terrain=model("ground")
 add_child(terrain)
 firstmesh(terrain).create_trimesh_collision()
 var district=model("district")
 add_child(district)
 var stat=StaticBody3D.new()
 add_child(stat)
 cols=data("colliders")
 for q in cols:
  var s=BoxShape3D.new()
  s.size=Vector3(q[3],q[4],q[5])
  var shape=CollisionShape3D.new()
  shape.shape=s
  shape.position=Vector3(q[0],q[1],q[2])
  shape.rotation.y=q[6]
  stat.add_child(shape)
 var inst=data("instances")
 for k in inst:
  var tree=model(k)
  var mesh=firstmesh(tree).mesh
  tree.free()
  var far:Mesh=null
  if k in ["birchA","birchB","pineA","apple"]:
   var ft=model(k+"_far");far=firstmesh(ft).mesh;ft.free()
  # Spatial buckets let Godot frustum-cull stands rather than drawing the full district.
  var chunks={}
  for a in inst[k]:
   if k in ["birchA","birchB","apple","pineA"] and min(Vector2(a[0],a[2]).length(),Vector2(a[0]+44,a[2]+96).length(),Vector2(a[0]-60,a[2]+122).length(),Vector2(a[0]-92,a[2]+36).length())<52:
    var trunk=CylinderShape3D.new();trunk.height=2.8*a[4];trunk.radius=(.21 if k=="pineA" else .19)*a[4]
    var cc=CollisionShape3D.new();cc.shape=trunk;cc.position=Vector3(a[0],a[1]+trunk.height*.5,a[2]);stat.add_child(cc)
   var b=Vector2i(floori(a[0]/42.),floori(a[2]/42.))
   if not chunks.has(b): chunks[b]=[]
   chunks[b].append(a)
  for b in chunks:
   var arr=chunks[b]
   var mm=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.mesh=mesh
   mm.instance_count=arr.size()
   for i in arr.size():
    var a=arr[i]
    var t=Transform3D(Basis(Vector3.UP,a[3]).scaled(Vector3.ONE*float(a[4])),Vector3(a[0],a[1],a[2]))
    mm.set_instance_transform(i,t)
   var mi=MultiMeshInstance3D.new()
   mi.multimesh=mm
   mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k=="meadow" or k=="reed" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
   mi.visibility_range_end=63 if k=="meadow" else (104 if far!=null else 180)
   mi.visibility_range_end_margin=12
   add_child(mi)
   if k=="meadow": forests.append(mi)
   if far!=null:
    near_trees.append(mi)
    var distant=MultiMesh.new();distant.transform_format=MultiMesh.TRANSFORM_3D;distant.mesh=far;distant.instance_count=arr.size()
    for i in arr.size():distant.set_instance_transform(i,mm.get_instance_transform(i))
    var far_inst=MultiMeshInstance3D.new();far_inst.multimesh=distant;far_inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    far_inst.visibility_range_begin=104;far_inst.visibility_range_begin_margin=12;far_inst.visibility_range_end=350;add_child(far_inst);far_trees.append(far_inst)
 # Lake below the shore; the visible coastline is the actual intersection with terrain.
 var water=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2(103,91)
 water.mesh=plane
 var wm=ShaderMaterial.new()
 wm.shader=load("res://art/lake.gdshader");water_material=wm
 water.material_override=wm;water.position=Vector3(92,-1.98,6)
 add_child(water)
 env=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 sky_mat=ShaderMaterial.new()
 sky_mat.shader=load("res://art/sky.gdshader")
 sky.sky_material=sky_mat
 env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#b4ccd2")
 env.ambient_light_energy=.73
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.background_energy_multiplier=.72
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=.92
 env.fog_enabled=true
 env.fog_density=.00215
 env.fog_light_color=Color("#b1c5ba")
 env.fog_sky_affect=.05
 var we=WorldEnvironment.new()
 we.environment=env
 add_child(we)
 sun=DirectionalLight3D.new()
 sun.light_angular_distance=.7;sun.shadow_enabled=true;sun.directional_shadow_max_distance=88
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 add_child(sun)
 for z in [-2.7,.7]:
  var l=OmniLight3D.new();add_child(l);l.position=Vector3(0,2.72,z);l.light_color=Color("#ffddae");l.omni_range=7.4;l.omni_attenuation=1.4;l.light_energy=.78;garage_lamps.append(l)
 update_light(8.15)
func update_light(hour:float):
 var a=(hour-6.)*TAU/24.
 var elev=sin(a)
 var sd=Vector3(-cos(a)*.95,elev*.92,-.42).normalized()
 var b=clampf((elev+.10)/.60,0,1)
 var sunon=clampf((elev+.06)/.32,0,1)
 sun.look_at_from_position(Vector3.ZERO,-sd,Vector3.UP)
 sun.light_color=Color("#ffbc7c").lerp(Color("#fff0d6"),b*.88)
 sun.light_energy=lerpf(.042,.86,sunon)
 env.ambient_light_energy=lerpf(.22,.40,b)
 env.ambient_light_color=Color("#687ea5").lerp(Color("#bcc9ca"),b)
 env.fog_light_color=Color("#56647c").lerp(Color("#b8c5bc"),b)
 water_material.set_shader_parameter("daylight",b);water_material.set_shader_parameter("sun_dir",sd);water_material.set_shader_parameter("sky_tint",Color("#254056").lerp(Color("#9bbfc9"),b))
 sky_mat.set_shader_parameter("zen",Color("#172442").lerp(Color("#628ca8"),b))
 sky_mat.set_shader_parameter("hor",Color("#49516c").lerp(Color("#e2d9bf"),b))
 sky_mat.set_shader_parameter("suncol",Color("#4f5c80").lerp(Color("#ffcb89"),sunon))
 sky_mat.set_shader_parameter("south",sd)
 sky_mat.set_shader_parameter("clock",hour)
func quality(on:bool):
 low=on
 sun.shadow_enabled=not on
 for f in forests: f.visible=not on
 for t in near_trees:t.visible=not on
 for t in far_trees:t.visibility_range_begin=0. if on else 104.
func ground_at(x:float,z:float)->float:
 var g=.9*sin(x*.034+.2)*cos(z*.026)+1.55*sin(z*.028)+.52*cos(x*.068-z*.011)+.41*sin(x*.1+z*.035)
 for a in [[0,0,17,0],[-44,-96,12,-.4],[59,-121,16,1.1],[90,-38,7,-.4]]:
  var f=smoothstep(0.,1.,(Vector2(x-a[0],z-a[1]).length()-float(a[2]))/12.)
  g=lerpf(float(a[3]),g,f)
 var el=Vector2((x-92)/43.,(z-6)/37.).length()
 if el<1.17: g=lerpf(-3.9+1.6*el,g,smoothstep(0.,1.,(el-.79)/.38))
 return g
func road_at(p:Vector3)->float:
 var best=10000.
 var kind="earth"
 for line in routes:
  for i in range(0,line[0].size(),2):
   var a=line[0][i];var d=Vector2(p.x-a[0],p.z-a[1]).length_squared()
   if d<best: best=d;kind=line[2]
 if best>24.:return .62
 return 1. if kind=="asphalt" else .85

