extends Node3D
const SOLAR_CLOCK=preload("res://scripts/solar_clock.gd")
const REAL=preload("res://scripts/realism.gd")
const TREE_COLLISIONS=preload("res://scripts/tree_collision.gd")
var tree_collisions
var snow_surface=preload("res://scripts/snow_surface.gd").new()
var snow_tracks=preload("res://scripts/snow_tracks.gd").new()
var snow_depth=preload("res://scripts/snow_depth.gd").new()
var roads_model=preload("res://scripts/road_surface.gd").new()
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
var reflection_interval=.25
var reflection_width=512
var reflection_distance=82.
var reflection_quality=2
var reflection_updates=0
var graphics_profile:Dictionary={}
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
 snow_tracks.bind(realistic.ground_material)
 snow_depth.setup(self,realistic.ground_material)
 firstmesh(terrain).layers=2 # hide underwater ground from the reflection-only camera
 # Gentle terrain only receives shadows. Removing self-casting suppresses
 # repeated shadow acne lines at the low spring sun; trees and houses still
 # cast genuine directional shadows across the snow and road.
 firstmesh(terrain).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
 tree_collisions=TREE_COLLISIONS.new();tree_collisions.name="WorldTreeTrunks";add_child(tree_collisions);tree_collisions.rebuild(inst)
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
   mi.visibility_range_end_margin=10 if far!=null else 12
   # Fine ground cover is below the water-reflection horizon: main and rear-view cameras
   # keep it, but the lake camera draws just architecture and tree crowns.
   if k.begins_with("meadow") or k=="reed":mi.layers=4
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
 wm.shader=load("res://art/lake_real.gdshader");water_material=wm;wm.set_shader_parameter("panorama",realistic.panorama());wm.set_shader_parameter("shore_profile",load("res://art/lake_shore_v7.png"));wm.set_shader_parameter("has_shore_profile",1.0)
 water.material_override=wm;water.position=Vector3(92,LAKE_Y,6);water.layers=2
 water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;water_node=water
 add_child(water)
 env=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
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
 sun=DirectionalLight3D.new();sun.light_angular_distance=2.0;sun.shadow_enabled=true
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
 reflection_width=640 if high_renderer else 512
 reflection_view.size=Vector2i(reflection_width,roundi(reflection_width*9./16.))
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
 var width=reflection_width
 var target_size=Vector2i(width,maxi(96,roundi(width*size.y/maxf(1.,size.x))))
 if reflection_view.size!=target_size:reflection_view.size=target_size
 reflection_env.ambient_light_energy=env.ambient_light_energy
 reflection_env.ambient_light_color=env.ambient_light_color
 reflection_env.fog_light_color=env.fog_light_color
 reflection_env.fog_density=env.fog_density;reflection_env.adjustment_enabled=env.adjustment_enabled;reflection_env.adjustment_brightness=env.adjustment_brightness;reflection_env.adjustment_contrast=env.adjustment_contrast;reflection_env.adjustment_saturation=env.adjustment_saturation
 reflection_view.render_target_update_mode=SubViewport.UPDATE_ONCE
 reflection_updates+=1
func lake_in_view(main:Camera3D,margin:float=0.)->bool:
 # The visible water is an ellipse clipped by the actual terrain. Treating
 # its 103x91 rectangular backing plane as water needlessly renders corners
 # buried below ground when the camera looks inland at the pier.
 var middle=Vector3(LAKE_CENTRE.x,LAKE_Y,LAKE_CENTRE.y)
 var rx=50.5;var rz=43.5
 var forward:Vector3=-main.global_basis.z;forward.y=0.;forward=forward.normalized()
 var ahead=(middle-main.global_position).dot(forward)
 var forward_support=sqrt(pow(forward.x*rx,2.)+pow(forward.z*rz,2.))
 if ahead+forward_support<-.15:return false
 var inside=main.global_position-main.global_basis.z*maxf(main.near+.04,minf(main.far*.5,5.))
 var pad=minf(margin,2.5)
 for plane in main.get_frustum():
  var n:Vector3=plane.normal
  var radius=sqrt(pow(n.x*(rx+pad),2.)+pow(n.z*(rz+pad),2.))+absf(n.y)*.8
  var signed_distance=plane.distance_to(middle)
  if plane.distance_to(inside)>0.:signed_distance=-signed_distance
  if signed_distance>radius:return false
 return true
func _process(delta):
 if reflection_view==null:return
 var main=get_viewport().get_camera_3d()
 var active=false
 if main!=null and not low and reflection_quality>0:
  var cp=main.global_position
  var linger=7. if reflection_active else 0.
  active=Vector2(cp.x,cp.z).distance_to(LAKE_CENTRE)<reflection_distance+linger and cp.y>LAKE_Y+.35 and lake_in_view(main,linger)
 if not active:
  if reflection_active:
   water_material.set_shader_parameter("has_planar",0.0)
   reflection_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
  reflection_active=false
  return
 reflection_clock-=delta
 if not reflection_active or reflection_clock<=0.:
  refresh_reflection(main);reflection_clock=reflection_interval
  reflection_active=true
  water_material.set_shader_parameter("has_planar",1.0)
func solar_phase(hour:float)->float:return SOLAR_CLOCK.phase(hour)
func update_light(hour:float):
 var a=solar_phase(hour);var elev=sin(a)
 var sd=SOLAR_CLOCK.direction(hour)
 var b=smoothstep(-.10,.45,elev);var sunon=smoothstep(-.055,.27,elev)
 sun.look_at_from_position(Vector3.ZERO,-sd,Vector3.UP)
 sun.light_color=Color("#ffb67a").lerp(Color("#f7f0e2"),smoothstep(.17,.72,elev))
 sun.light_energy=lerpf(.012,1.24,sunon) if high_renderer else lerpf(.015,1.03,sunon)
 env.ambient_light_energy=lerpf(.115,.47,b)
 env.ambient_light_color=Color("#607e98").lerp(Color("#cad8e2"),b)
 env.fog_light_color=Color("#3a5369").lerp(Color("#b3c9d2"),b)
 env.fog_density=lerpf(.0054,.0025,b)
 if high_renderer:
  env.volumetric_fog_density=lerpf(.011,.005,b);env.volumetric_fog_albedo=Color("#d3e2e8");env.volumetric_fog_anisotropy=.32;env.volumetric_fog_ambient_inject=.14;env.volumetric_fog_sky_affect=.10
 var az=.6259-atan2(sd.x,sd.z) # sun location measured in the licensed HDRI
 water_material.set_shader_parameter("daylight",b);water_material.set_shader_parameter("sun_dir",sd);water_material.set_shader_parameter("azimuth",az)
 sky_mat.set_shader_parameter("daylight",b);sky_mat.set_shader_parameter("night_amount",1.-sunon);sky_mat.set_shader_parameter("sun_dir",sd);sky_mat.set_shader_parameter("azimuth",az)
 for l in garage_lamps:l.light_energy=lerpf(1.30,.57,b)
func apply_graphics(profile:Dictionary):
 graphics_profile=profile.duplicate(true)
 _apply_graphics(graphics_profile)
func _apply_graphics(profile:Dictionary):
 low=String(profile.get("preset","high"))=="low"
 var shadow=int(profile.get("shadows",2))
 var effects=int(profile.get("effects",2))
 var refl=int(profile.get("reflection",2))
 var foliage=int(profile.get("foliage",2))
 var grade=clampi(int(profile.get("grade",1)),0,2)
 env.adjustment_enabled=grade>0
 env.adjustment_brightness=[1.,1.015,.97][grade]
 env.adjustment_contrast=[1.,1.07,1.105][grade]
 env.adjustment_saturation=[1.,.91,.80][grade]
 reflection_quality=refl
 reflection_width=([128,320,640,896] if high_renderer else [128,256,512,768])[refl]
 reflection_interval=([1.,.52,.25,.13] if high_renderer else [1.,.64,.32,.18])[refl]
 reflection_distance=[0.,69.,82.,114.][refl]
 if refl==0 and reflection_view!=null:
  reflection_active=false
  reflection_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
  water_material.set_shader_parameter("has_planar",0.0)
 elif reflection_view!=null:reflection_clock=0.
 sun.shadow_enabled=shadow>0
 sun.directional_shadow_max_distance=([24.,58.,110.,145.] if high_renderer else [24.,42.,82.,115.])[shadow]
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if shadow<2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 RenderingServer.directional_shadow_atlas_set_size([1024,2048,4096,8192][shadow],shadow<2)
 get_viewport().positional_shadow_atlas_size=[0,1024,2048,4096][shadow]
 for l in garage_lamps:l.shadow_enabled=high_renderer and shadow>=2
 if high_renderer:
  env.ssao_enabled=effects>=1
  env.ssil_enabled=effects>=2
  env.ssr_enabled=effects>=2
  env.volumetric_fog_enabled=effects>=2
  RenderingServer.sub_surface_scattering_set_quality([0,1,2,3][effects])
  RenderingServer.sub_surface_scattering_set_scale(.075,.018)
  env.ssr_max_steps=96 if effects==3 else 48
  env.volumetric_fog_length=96. if effects==3 else 78.
  RenderingServer.environment_set_ssao_quality(3 if effects==3 else (1 if effects==1 else 2),effects<3,.5,2,50.,300.)
  RenderingServer.environment_set_ssil_quality(3 if effects==3 else 2,effects<3,.5,2,50.,300.)
  RenderingServer.environment_set_ssr_half_size(effects<3)
  RenderingServer.environment_set_volumetric_fog_volume_size(128 if effects==3 else 64,96 if effects==3 else 64)
 tree_near_distance=([0.,53.,86.,113.] if high_renderer else [0.,36.,57.,79.])[foliage]
 tree_mid_distance=([140.,170.,216.,255.] if high_renderer else [117.,145.,174.,213.])[foliage]
 for f in forests:
  f.visible=foliage>0
  f.visibility_range_end=([12.,36.,49.,66.] if high_renderer else [12.,24.,31.,45.])[foliage]
  f.multimesh.visible_instance_count=-1 if foliage>=2 else maxi(1,roundi(f.multimesh.instance_count*.63))
 for t in near_trees:
  t.visible=foliage>0
  t.visibility_range_end=tree_near_distance
 for t in far_trees:
  t.visibility_range_begin=tree_near_distance
  t.visibility_range_end=tree_mid_distance
 for t in impostor_trees:t.visibility_range_begin=tree_mid_distance
func quality(on:bool):
 # v0.1–0.4 test and legacy callers retain the economy toggle semantics;
 # the full graphics profile is restored when the temporary toggle ends.
 if on:
  _apply_graphics({"preset":"low","shadows":0,"effects":0,"reflection":0,"foliage":0})
 else:
  if graphics_profile.is_empty():
   _apply_graphics({"preset":"high","shadows":2,"effects":2,"reflection":2,"foliage":2})
  else:_apply_graphics(graphics_profile)
func ground_at(x:float,z:float)->float:
 return roads_model.height_at(x,z)
func ground_tile_at(x:float,z:float)->float:
 return roads_model.height_at(x,z)
func wheel_ground_at(x:float,z:float)->float:
 var y=roads_model.height_at(x,z)
 if abs(x)<4.03 and abs(z)<4.99:y=maxf(y,.108)
 return y
func snow_wheel_ground_at(x:float,z:float)->float:
 return wheel_ground_at(x,z)+snow_depth.height_offset_at(x,z)
func road_at(p:Vector3)->float:
 return roads_model.grip_at(p.x,p.z)
func surface_at(x:float,z:float)->String:
 return roads_model.surface_at(x,z)

func snow_sample_at(x:float,z:float)->Vector4:
 return snow_surface.sample(x,z)
