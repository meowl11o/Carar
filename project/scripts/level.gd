extends Node3D
const REAL=preload("res://scripts/realism.gd")
var realistic=REAL.new()
var high_renderer=false
var tree_near_distance=80.
var tree_mid_distance=150.
var impostor_trees:Array=[]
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
var water_node:MeshInstance3D
var reflection_view:SubViewport
var reflection_camera:Camera3D
var reflection_env:Environment
var reflection_active=false
var reflection_clock=0.
const LAKE_Y=-1.98
const LAKE_CENTRE=Vector2(92,6)
func data(n:String):
 return JSON.parse_string(FileAccess.get_file_as_string("res://art/"+n+".json"))
func model(k:String)->Node3D:
 var node=(load("res://art/"+k+".glb") as PackedScene).instantiate()
 realistic.process_node(node,k)
 return node
func firstmesh(root:Node)->MeshInstance3D:
 if root is MeshInstance3D: return root
 for ch in root.get_children():
  var x=firstmesh(ch)
  if x: return x
 return null
func _ready():
 high_renderer=RenderingServer.get_rendering_device()!=null
 tree_near_distance=86. if high_renderer else 57.
 tree_mid_distance=216. if high_renderer else 174. # keep modeled crowns all the way across the lake
 if high_renderer:get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
 routes=data("routes")
 var terrain=model("ground")
 add_child(terrain)
 firstmesh(terrain).create_trimesh_collision()
 firstmesh(terrain).layers=2 # hide underwater ground from the reflection-only camera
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
  var impostor:Mesh=null
  if k in ["birchA","birchB","pineA","spruceA","apple"]:
   var ft=model(k+"_far");far=firstmesh(ft).mesh;ft.free()
   var im=model(k+"_impostor");impostor=firstmesh(im).mesh;im.free()
  # Spatial buckets let Godot frustum-cull stands rather than drawing the full district.
  var chunks={}
  for a in inst[k]:
   if k in ["birchA","birchB","apple","pineA","spruceA"] and min(Vector2(a[0],a[2]).length(),Vector2(a[0]+44,a[2]+96).length(),Vector2(a[0]-60,a[2]+122).length(),Vector2(a[0]-92,a[2]+36).length())<52:
    var trunk=CylinderShape3D.new();trunk.height=2.8*a[4];trunk.radius=(.21 if k in ["pineA","spruceA"] else .19)*a[4]
    var cc=CollisionShape3D.new();cc.shape=trunk;cc.position=Vector3(a[0],a[1]+trunk.height*.5,a[2]);stat.add_child(cc)
   var chunk_size=16. if k.begins_with("meadow") or k=="bush" else 32.
   var b=Vector2i(floori(a[0]/chunk_size),floori(a[2]/chunk_size))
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
   mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k.begins_with("meadow") or k=="reed" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
   mi.visibility_range_end=(49 if high_renderer else 31) if k.begins_with("meadow") else (tree_near_distance if far!=null else (95 if k=="bush" else 160))
   mi.visibility_range_end_margin=12
   add_child(mi)
   if k.begins_with("meadow"): forests.append(mi)
   if far!=null:
    near_trees.append(mi)
    var distant=MultiMesh.new();distant.transform_format=MultiMesh.TRANSFORM_3D;distant.mesh=far;distant.instance_count=arr.size()
    for i in arr.size():distant.set_instance_transform(i,mm.get_instance_transform(i))
    var far_inst=MultiMeshInstance3D.new();far_inst.multimesh=distant;far_inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    far_inst.visibility_range_begin=tree_near_distance;far_inst.visibility_range_begin_margin=10;far_inst.visibility_range_end=tree_mid_distance;far_inst.visibility_range_end_margin=14;add_child(far_inst);far_trees.append(far_inst)
    if impostor!=null:
     var ultra=MultiMesh.new();ultra.transform_format=MultiMesh.TRANSFORM_3D;ultra.mesh=impostor;ultra.instance_count=arr.size()
     for i in arr.size():ultra.set_instance_transform(i,mm.get_instance_transform(i))
     var ui=MultiMeshInstance3D.new();ui.multimesh=ultra;ui.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
     ui.visibility_range_begin=tree_mid_distance;ui.visibility_range_begin_margin=14;ui.visibility_range_end=360;add_child(ui);impostor_trees.append(ui)
 # Lake below the shore; the visible coastline is the actual intersection with terrain.
 var water=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2(103,91)
 water.mesh=plane
 var wm=ShaderMaterial.new()
 wm.shader=load("res://art/lake_real.gdshader");water_material=wm;wm.set_shader_parameter("panorama",realistic.panorama())
 water.material_override=wm;water.position=Vector3(92,LAKE_Y,6);water.layers=2
 water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;water_node=water
 add_child(water)
 env=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 sky.radiance_size=Sky.RADIANCE_SIZE_256 if high_renderer else Sky.RADIANCE_SIZE_128
 sky_mat=ShaderMaterial.new();sky_mat.shader=load("res://art/sky_real.gdshader")
 sky_mat.set_shader_parameter("panorama",realistic.panorama())
 sky.sky_material=sky_mat;env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_sky_contribution=.60
 env.ambient_light_color=Color("#b7c3c6");env.ambient_light_energy=.43
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.background_energy_multiplier=1.0
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=1.01;env.tonemap_white=4.0
 env.adjustment_enabled=true;env.adjustment_brightness=1.0;env.adjustment_contrast=1.065;env.adjustment_saturation=.92
 env.fog_enabled=true;env.fog_density=.0021;env.fog_light_color=Color("#aebfc6");env.fog_sky_affect=.018
 if high_renderer:
  env.ssao_enabled=true;env.ssao_radius=1.03;env.ssao_intensity=1.48;env.ssao_power=1.32;env.ssao_sharpness=.92
  env.ssil_enabled=true;env.ssil_radius=2.4;env.ssil_intensity=.53
  env.ssr_enabled=true;env.ssr_max_steps=48
  env.glow_enabled=true;env.glow_intensity=.12;env.glow_bloom=.045;env.glow_hdr_threshold=1.15
  env.volumetric_fog_enabled=true;env.volumetric_fog_density=.0023;env.volumetric_fog_length=78.
 var we=WorldEnvironment.new();we.environment=env;add_child(we)
 sun=DirectionalLight3D.new();sun.light_angular_distance=1.35;sun.shadow_enabled=true
 sun.directional_shadow_max_distance=110. if high_renderer else 82.;sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 sun.shadow_bias=.037;sun.shadow_normal_bias=.48;sun.shadow_blur=1.35
 add_child(sun)
 for z in [-2.7,.7]:
  var l=OmniLight3D.new();add_child(l);l.position=Vector3(0,2.77,z);l.light_color=Color("#ffe6c4");l.omni_range=6.7;l.omni_attenuation=1.65;l.light_energy=.45
  l.shadow_enabled=high_renderer;garage_lamps.append(l)
 var bounced=OmniLight3D.new();add_child(bounced);bounced.position=Vector3(0,2.1,-4.65);bounced.omni_range=7.6;bounced.omni_attenuation=1.45;bounced.light_color=Color("#d2e0eb");bounced.light_energy=.34
 update_light(8.15)
 # The mirror is a separate, real game camera, not an atlas or baked image.
 # Rendering is throttled and disabled far away, in economy mode or headless.
 if DisplayServer.get_name()!="headless":init_reflection()
func init_reflection():
 reflection_view=SubViewport.new();reflection_view.name="LakeMirror"
 reflection_view.size=Vector2i(640,360) if high_renderer else Vector2i(512,288)
 reflection_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
 reflection_view.transparent_bg=false
 add_child(reflection_view)
 reflection_view.world_3d=get_world_3d()
 reflection_camera=Camera3D.new();reflection_view.add_child(reflection_camera)
 reflection_camera.current=true;reflection_camera.cull_mask=1
 reflection_camera.near=.04;reflection_camera.far=350.
 reflection_env=env.duplicate() as Environment
 reflection_env.ssao_enabled=false;reflection_env.ssil_enabled=false;reflection_env.ssr_enabled=false
 reflection_env.volumetric_fog_enabled=false;reflection_env.glow_enabled=false
 reflection_camera.environment=reflection_env
 water_material.set_shader_parameter("planar_tex",reflection_view.get_texture())
func refresh_reflection(main:Camera3D):
 if reflection_camera==null:return
 var p=main.global_position
 var f=-main.global_basis.z;f.y=-f.y
 var u=-main.global_basis.y;u.y=-u.y
 var mirrored=Vector3(p.x,2.*LAKE_Y-p.y,p.z)
 reflection_camera.look_at_from_position(mirrored,mirrored+f,u)
 reflection_camera.fov=main.fov;reflection_camera.near=maxf(.035,main.near)
 reflection_camera.keep_aspect=main.keep_aspect
 var size=get_viewport().get_visible_rect().size
 var width=640 if high_renderer else 512
 reflection_view.size=Vector2i(width,maxi(120,roundi(width*size.y/maxf(1.,size.x))))
 reflection_env.ambient_light_energy=env.ambient_light_energy
 reflection_env.ambient_light_color=env.ambient_light_color
 reflection_env.fog_light_color=env.fog_light_color
 reflection_view.render_target_update_mode=SubViewport.UPDATE_ONCE
func _process(delta):
 if reflection_view==null:return
 var main=get_viewport().get_camera_3d()
 var active=false
 if main!=null and not low:
  var cp=main.global_position
  active=Vector2(cp.x,cp.z).distance_to(LAKE_CENTRE)<82. and cp.y>LAKE_Y+.35
 if not active:
  if reflection_active:
   water_material.set_shader_parameter("has_planar",0.0)
   reflection_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
  reflection_active=false
  return
 reflection_clock-=delta
 if not reflection_active or reflection_clock<=0.:
  refresh_reflection(main);reflection_clock=.19 if high_renderer else .26
  reflection_active=true
  water_material.set_shader_parameter("has_planar",1.0)
func update_light(hour:float):
 var a=(hour-4.85)*PI/15.4;var elev=sin(a) # longer May daylight, sunrise 04:51 / sunset 20:15
 var sd=Vector3(-cos(a)*.95,elev*.92,-.42).normalized()
 var b=smoothstep(-.10,.45,elev);var sunon=smoothstep(-.055,.27,elev)
 sun.look_at_from_position(Vector3.ZERO,-sd,Vector3.UP)
 sun.light_color=Color("#ffb67d").lerp(Color("#fff0df"),b*.87)
 sun.light_energy=lerpf(.012,1.24,sunon) if high_renderer else lerpf(.015,1.03,sunon)
 env.ambient_light_energy=lerpf(.085,.44,b)
 env.ambient_light_color=Color("#536887").lerp(Color("#cbd7dc"),b)
 env.fog_light_color=Color("#263951").lerp(Color("#afc3cd"),b)
 var az=.6259-atan2(sd.x,sd.z) # sun location measured in the licensed HDRI
 water_material.set_shader_parameter("daylight",b);water_material.set_shader_parameter("sun_dir",sd);water_material.set_shader_parameter("azimuth",az)
 sky_mat.set_shader_parameter("daylight",b);sky_mat.set_shader_parameter("night_amount",1.-sunon);sky_mat.set_shader_parameter("sun_dir",sd);sky_mat.set_shader_parameter("azimuth",az)
 for l in garage_lamps:l.light_energy=lerpf(1.30,.57,b)
func quality(on:bool):
 low=on
 if on and reflection_view!=null:
  reflection_active=false;reflection_view.render_target_update_mode=SubViewport.UPDATE_DISABLED;water_material.set_shader_parameter("has_planar",0.0)
 sun.shadow_enabled=not on
 if high_renderer:
  env.ssao_enabled=not on;env.ssil_enabled=not on;env.ssr_enabled=not on;env.volumetric_fog_enabled=not on
 for f in forests:f.visible=not on
 for t in near_trees:t.visible=not on
 for t in far_trees:
  t.visibility_range_begin=0. if on else tree_near_distance
  t.visibility_range_end=tree_mid_distance*.76 if on else tree_mid_distance
 for t in impostor_trees:t.visibility_range_begin=tree_mid_distance*.76 if on else tree_mid_distance
func ground_at(x:float,z:float)->float:
 var g=.9*sin(x*.034+.2)*cos(z*.026)+1.55*sin(z*.028)+.52*cos(x*.068-z*.011)+.41*sin(x*.1+z*.035)
 for a in [[0,0,17,0],[-44,-96,12,-.4],[59,-121,16,1.1],[90,-38,7,-.4]]:
  var f=smoothstep(0.,1.,(Vector2(x-a[0],z-a[1]).length()-float(a[2]))/12.)
  g=lerpf(float(a[3]),g,f)
 var el=Vector2((x-92)/43.,(z-6)/37.).length()
 if el<1.17: g=lerpf(-3.9+1.6*el,g,smoothstep(0.,1.,(el-.79)/.38))
 return g
func ground_tile_at(x:float,z:float)->float:
 # Exact same interpolation as the immutable 4m collision terrain.
 var xx=floorf(x*.25)*4.;var zz=floorf(z*.25)*4.
 var u=(x-xx)*.25;var v=(z-zz)*.25
 var a=ground_at(xx,zz);var b=ground_at(xx,zz+4.);var c=ground_at(xx+4.,zz+4.);var d=ground_at(xx+4.,zz)
 return (1.-v)*a+(v-u)*b+u*c if v>=u else (1.-u)*a+v*c+(u-v)*d
func wheel_ground_at(x:float,z:float)->float:
 var y=ground_tile_at(x,z)
 if abs(x)<4.03 and abs(z)<4.99:y=maxf(y,.108)
 return y
func road_at(p:Vector3)->float:
 var best=10000.
 var kind="earth"
 for line in routes:
  for i in range(0,line[0].size(),2):
   var a=line[0][i];var d=Vector2(p.x-a[0],p.z-a[1]).length_squared()
   if d<best: best=d;kind=line[2]
 if best>24.:return .62
 return 1. if kind=="asphalt" else .85

