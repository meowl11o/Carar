extends RefCounted
# Small world-space spray puffs from the actual four wheel-ground contacts.
# CPU particles work on the game's OpenGL Compatibility path and Forward+.
var game
var emitters:Array[CPUParticles3D]=[]
var profile:int=-1
var last_active:Array[bool]=[false,false,false,false]
var last_surface:Array[String]=["","","",""]
var wetness:float=.15
var salt:float=.29
var material_clock:float=0.
# FL, FR, RL, RR independently accumulate actual wet snow and dirty slush.
var snow_load:PackedFloat32Array=PackedFloat32Array([0.,0.,0.,0.])
var slush_load:PackedFloat32Array=PackedFloat32Array([0.,0.,0.,0.])
const PARTICLES=[6,11,23,34]
func setup(g)->void:
 game=g
 var mesh=QuadMesh.new();mesh.size=Vector2(.24,.24)
 var m=StandardMaterial3D.new()
 m.resource_name="Spring slush • soft particle"
 m.albedo_texture=_texture()
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
 m.billboard_keep_scale=true
 m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 m.roughness=1.;m.metallic_specular=.0
 mesh.material=m
 var fade=Gradient.new()
 fade.offsets=PackedFloat32Array([0.,.10,.42,.78,1.])
 fade.colors=PackedColorArray([Color(1.,1.,1.,.04),Color(1.,1.,1.,.63),Color(1.,1.,1.,.46),Color(1.,1.,1.,.13),Color(1.,1.,1.,0.)])
 var grow=Curve.new()
 grow.add_point(Vector2(0.,.38));grow.add_point(Vector2(.25,.78));grow.add_point(Vector2(.68,1.));grow.add_point(Vector2(1.,.92))
 for i in 4:
  var e=CPUParticles3D.new()
  e.name=["SnowSpray_FL","SnowSpray_FR","SnowSpray_RL","SnowSpray_RR"][i]
  e.emitting=false;e.amount=23;e.lifetime=.55;e.lifetime_randomness=.28
  e.local_coords=false;e.draw_order=CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
  e.mesh=mesh;e.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  e.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;e.emission_box_extents=Vector3(.06,.018,.08)
  e.direction=Vector3(0,.35,1).normalized();e.spread=32.
  e.gravity=Vector3(0,-3.6,0)
  e.initial_velocity_min=.6;e.initial_velocity_max=2.4
  e.scale_amount_min=.36;e.scale_amount_max=1.28;e.scale_amount_curve=grow
  e.color_ramp=fade;e.angular_velocity_min=-48.;e.angular_velocity_max=48.
  game.add_child(e);e.top_level=true;e.global_basis=Basis.IDENTITY
  emitters.append(e)
func _texture()->ImageTexture:
 # Authored irregular, translucent plume sprite. No imported artwork and no
 # razor-edged point sprites; transparent edges are prefiltered in mipmaps.
 var im=Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
 for y in 64:
  for x in 64:
   var p=Vector2((float(x)-31.5)/31.5,(float(y)-31.5)/31.5)
   var r=p.length()
   var angle=atan2(p.y,p.x)
   var edge=.79+.078*sin(angle*7.+.8)+.054*sin(angle*11.-.5)
   var shape=1.-smoothstep(edge*.30,edge,r)
   var lobes=.72+.20*sin(p.x*11.+p.y*6.)*cos(p.y*9.-p.x*3.)
   var alpha=clampf(shape*shape*lobes,0.,.92)
   im.set_pixel(x,y,Color(.94,.95,.94,alpha))
 im.generate_mipmaps()
 return ImageTexture.create_from_image(im)
func stop_all()->void:
 for i in emitters.size():
  if is_instance_valid(emitters[i]):emitters[i].emitting=false
  last_active[i]=false;last_surface[i]=""
func _surface(raw)->String:
 var s=String(raw).to_lower()
 if s.contains("slush") or s.contains("mud") or s.contains("гряз"):return "slush"
 if s.contains("snow") or s.contains("снег"):return "snow"
 if s.contains("ice") or s.contains("лед") or s.contains("лёд"):return "ice"
 if s.contains("wet") or s.contains("water") or s.contains("мокр") or s.contains("damp"):return "wet"
 return ""
func _profile(next:int)->void:
 next=clampi(next,0,3)
 if profile==next:return
 profile=next
 for e in emitters:
  e.emitting=false;e.amount=PARTICLES[profile]
func update(dt:float)->void:
 if emitters.size()!=4 or game==null:return
 if game.graphics!=null:_profile(int(game.graphics.data.get("foliage",2)))
 else:_profile(2)
 if not game.driving or game.vehicle==null or game.vehicle.airborne:
  stop_all();_idle_coating(dt);_material_tick(dt,false,false);return
 var velocity:Vector3=game.vehicle.world_velocity
 var horizontal=Vector3(velocity.x,0.,velocity.z)
 var speed=horizontal.length()
 if speed<.65:
  stop_all();_idle_coating(dt);_material_tick(dt,false,false);return
 var contacts:Array=game.vehicle.wheel_contacts
 _accumulate_coating(dt,contacts,speed)
 var any_wet=false;var any_salt=false
 for i in 4:
  var e=emitters[i]
  var contact:Dictionary=contacts[i] if i<contacts.size() and contacts[i] is Dictionary else {}
  var kind=_surface(contact.get("surface",""))
  var slip=absf(float(contact.get("slip",0.)))
  var grounded=bool(contact.get("grounded",false))
  var pos=contact.get("position",Vector3.ZERO)
  var active=grounded and pos is Vector3 and pos.is_finite()
  # Powder from moving snowy wheels; ice only throws tiny chips during slip.
  # Dry pavement and parked/airborne wheels never generate an effect.
  match kind:
   "snow":active=active and speed>1.0
   "slush":active=active and speed>1.65
   "ice":active=active and speed>3.1 and slip>.55 and profile>0
   "wet":active=active and speed>4.8 and profile>0
   _:active=false
  if profile==0:active=active and speed>2.65 and kind in ["snow","slush"]
  if not active:
   e.emitting=false;last_active[i]=false;last_surface[i]="";continue
  # Direction is world-space because emitters are top-level and local_coords
  # is false: already emitted particles stay on the ground behind the car.
  var behind=-horizontal.normalized()
  var side=game.car.global_basis.x*(-1. if i%2==0 else 1.)
  side.y=0.;side=side.normalized()
  e.global_position=pos+Vector3.UP*.075+behind*.085
  var kick=clampf(speed*.12+slip*.11,.45,3.8)
  e.direction=(behind*.83+side*.22+Vector3.UP*(.33 if kind=="snow" else .23)).normalized()
  e.spread=32. if kind=="snow" else 23.
  e.initial_velocity_min=.38+kick*.22
  e.initial_velocity_max=1.0+kick*.69
  e.scale_amount_min=.48 if kind=="snow" else .20
  e.scale_amount_max=clampf(.78+speed*.034+slip*.027,.75,1.52) if kind=="snow" else clampf(.43+speed*.025,.42,.98)
  e.gravity=Vector3(0,-2.8 if kind=="snow" else (-5.9 if kind=="slush" else -7.2),0)
  e.color=Color(.87,.90,.91,.72) if kind=="snow" else (Color(.64,.62,.56,.63) if kind=="slush" else (Color(.79,.86,.89,.45) if kind=="ice" else Color(.70,.77,.79,.43)))
  if e.emitting==false:e.emitting=true
  last_active[i]=true;last_surface[i]=kind
  any_wet=true;any_salt=any_salt or kind in ["slush","snow"]
 _material_tick(dt,any_wet,any_salt)
func _material_tick(dt:float,wet:bool,salty:bool):
 # Visual feedback only. The car's real materials are reused by the localized
 # damage meshes; don't duplicate/replace surfaces after a collision.
 wetness=move_toward(wetness,.72 if wet else .10,dt*(.24 if wet else .012))
 salt=move_toward(salt,.70 if salty else .28,dt*(.065 if salty else .004))
 material_clock-=dt
 if material_clock>0. or game.level==null:return
 material_clock=.28
 var mats:Dictionary=game.level.realistic.mats
 for key in ["wagon|paint","wagon|paint2"]:
  var m=mats.get(key)
  if m is ShaderMaterial:
   m.set_shader_parameter("spring_wetness",wetness)
   m.set_shader_parameter("spring_salt",salt)
   m.set_shader_parameter("snow_cake",Vector4(snow_load[0],snow_load[1],snow_load[2],snow_load[3]))
   m.set_shader_parameter("slush_cake",Vector4(slush_load[0],slush_load[1],slush_load[2],slush_load[3]))
 # Tyre materials are shared by all four authored wheel meshes: use their
 # honest average, while the actual body caking remains four independent zones.
 var average_snow=(snow_load[0]+snow_load[1]+snow_load[2]+snow_load[3])*.25
 var average_slush=(slush_load[0]+slush_load[1]+slush_load[2]+slush_load[3])*.25
 for key in ["wheel|rubber","wheel|tyretread"]:
  var m=mats.get(key)
  if m is ShaderMaterial:
   m.set_shader_parameter("winter_snow",average_snow)
   m.set_shader_parameter("winter_slush",average_slush)

func _idle_coating(dt:float)->void:
 for i in 4:
  snow_load[i]=move_toward(snow_load[i],0.,dt*.009)
  slush_load[i]=move_toward(slush_load[i],0.,dt*.0035)
func idle_tick(dt:float)->void:
 # Walking or parking still lets the coating thaw very gradually.
 stop_all();_idle_coating(dt);_material_tick(dt,false,false)
func _accumulate_coating(dt:float,contacts:Array,speed:float)->void:
 for i in 4:
  var c:Dictionary=contacts[i] if i<contacts.size() and contacts[i] is Dictionary else {}
  var kind=_surface(c.get("surface",""))
  var grounded=bool(c.get("grounded",false))
  var slip=absf(float(c.get("slip",0.)))
  var coverage=clampf(float(c.get("coverage",1. if kind=="snow" else 0.)),0.,1.)
  var agitation=clampf(speed*.068+slip*.095,.10,1.35)
  if not grounded:
   snow_load[i]=move_toward(snow_load[i],0.,dt*.012)
   slush_load[i]=move_toward(slush_load[i],0.,dt*.006)
   continue
  if kind=="snow" and speed>1.0:
   snow_load[i]=move_toward(snow_load[i],1.,dt*(.105+.15*agitation)*maxf(.62,coverage))
   slush_load[i]=move_toward(slush_load[i],.34,dt*(.018+.035*agitation))
  elif kind=="slush" and speed>1.5:
   # Thawing dirty snow builds a darker lower layer; ordinary mud has no
   # unrealistically white coating unless actual snow coverage is present.
   snow_load[i]=move_toward(snow_load[i],.66*coverage,dt*(.045+.08*agitation))
   slush_load[i]=move_toward(slush_load[i],.93,dt*(.055+.10*agitation))
  elif kind=="ice" and speed>3.1 and slip>.55:
   snow_load[i]=move_toward(snow_load[i],.30,dt*.033*agitation)
   slush_load[i]=move_toward(slush_load[i],.15,dt*.024)
  elif kind=="wet":
   snow_load[i]=move_toward(snow_load[i],0.,dt*(.055+.065*agitation))
   slush_load[i]=move_toward(slush_load[i],.12,dt*.032)
  else:
   # Dry moving tyres shed clumps and warm the arches; parked snow decays
   # much more slowly. No detached or airborne wheel can deposit anything.
   snow_load[i]=move_toward(snow_load[i],0.,dt*(.035+.058*agitation))
   slush_load[i]=move_toward(slush_load[i],0.,dt*(.012+.022*agitation))
func get_coating_state()->Dictionary:
 return {"snow":Array(snow_load),"slush":Array(slush_load),"wetness":wetness,"salt":salt}
func restore_coating(state:Dictionary)->void:
 var a=state.get("snow",[]);var b=state.get("slush",[])
 for i in 4:
  snow_load[i]=clampf(float(a[i]),0.,1.) if (a is Array or a is PackedFloat32Array) and i<a.size() else 0.
  slush_load[i]=clampf(float(b[i]),0.,1.) if (b is Array or b is PackedFloat32Array) and i<b.size() else 0.
 wetness=clampf(float(state.get("wetness",.15)),0.,1.);salt=clampf(float(state.get("salt",.29)),0.,1.)
 material_clock=0.;_material_tick(0.,false,false)
func clear_surface_coating()->void:
 restore_coating({})
