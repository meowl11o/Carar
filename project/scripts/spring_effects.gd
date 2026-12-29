extends Node
## Cross-renderer camera-motion approximation, isolated behind the player's HUD.
## Forward+ uses native fog; Compatibility gets soft, distance-clipped cone
## geometry only when the actual headlamps are lit. No collision or UI changes.
var game
var blur_layer:CanvasLayer
var blur_rect:ColorRect
var blur_material:ShaderMaterial
var beams:Array[MeshInstance3D]=[]
var beam_material:ShaderMaterial
var high_renderer:bool=false
var blur_quality:int=1
var beam_quality:int=2
var last_camera:Camera3D
var last_forward:Vector3=Vector3.ZERO
var smooth_camera:Vector2=Vector2.ZERO
var smooth_speed:float=0.
var active_blur:float=0.
var beam_lengths:Array[float]=[]
func setup(g):
 game=g;high_renderer=RenderingServer.get_rendering_device()!=null
 blur_layer=CanvasLayer.new();blur_layer.name="WorldMotionPost";blur_layer.layer=0;add_child(blur_layer)
 blur_rect=ColorRect.new();blur_layer.add_child(blur_rect);blur_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);blur_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
 blur_material=ShaderMaterial.new();blur_material.shader=preload("res://art/spring_motion_blur.gdshader");blur_rect.material=blur_material;blur_rect.hide()
 if not high_renderer:
  beam_material=ShaderMaterial.new();beam_material.shader=preload("res://art/spring_beam_gl.gdshader")
 for l in game.lamps:
  l.light_volumetric_fog_energy=3.0
  l.light_energy=3.1;l.spot_range=36.;l.spot_angle=28.
  if not high_renderer:
   var mesh=CylinderMesh.new();mesh.top_radius=.025;mesh.bottom_radius=1.;mesh.height=1.;mesh.radial_segments=24;mesh.rings=1
   var cone=MeshInstance3D.new();cone.name="SoftBeamFallback";cone.mesh=mesh;cone.material_override=beam_material
   cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;cone.rotation.x=PI*.5;cone.visible=false
   # Only main camera layer, mirrors/water reflection deliberately skip this
   # added screen-like fog approximation. Real SpotLight still illuminates.
   cone.layers=16
   l.add_child(cone);beams.append(cone);beam_lengths.append(0.)
 # Existing main cameras draw all layers; auxiliary mirrors use masks 1/7.
func set_profile(blur:int,beam:int):
 blur_quality=clampi(blur,0,2);beam_quality=clampi(beam,0,3)
 if blur_quality==0:blur_rect.hide();active_blur=0.
 for l in game.lamps:
  l.light_volumetric_fog_energy=[0.,1.4,3.,4.0][beam_quality]
  l.shadow_enabled=high_renderer and beam_quality>=2
 if beam_quality==0:
  for cone in beams:cone.hide()
func update_beams():
 if high_renderer:return
 if beams.is_empty():return
 var dark=1.-smoothstep(.0,.44,absf(sin((float(game.hour)-6.)*PI/13.7)))
 var strength=[0.,.045,.105,.135][beam_quality]*(.50+dark*.50)
 if game.hour<6.0 or game.hour>19.70:strength=[0.,.055,.115,.145][beam_quality]
 beam_material.set_shader_parameter("strength",strength)
 for i in beams.size():
  var cone:MeshInstance3D=beams[i]
  var lamp:SpotLight3D=game.lamps[i]
  var enable=lamp.visible and beam_quality>0
  cone.visible=enable
  if not enable:continue
  var origin=lamp.global_position
  var forward=-lamp.global_basis.z
  var max_length=[0.,14.,22.,28.][beam_quality]
  # Test against physical world/stems, never draw an artificial cone through
  # the nearest wall or tree. The car is layer 2 and excluded by mask 1.
  var hit=game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+forward*max_length,1))
  var len=max_length if hit.is_empty() else maxf(.2,origin.distance_to(hit.position)-.10)
  beam_lengths[i]=len
  cone.position=Vector3(0.,0.,-len*.5)
  cone.scale=Vector3(maxf(.075,len*.205),len,maxf(.075,len*.205))
func update_motion(dt:float):
 var camera=game.get_viewport().get_camera_3d()
 if camera==null:return
 var fw=-camera.global_basis.z
 var valid=game.started and game.driving and not game.paused and not game.mapmode and blur_quality>0 and DisplayServer.get_name()!="headless"
 if not valid or camera!=last_camera:
  blur_rect.hide();smooth_camera=Vector2.ZERO;smooth_speed=0.;active_blur=0.;last_camera=camera;last_forward=fw
  return
 var d=last_forward-fw
 var angular=Vector2(d.dot(camera.global_basis.x),-d.dot(camera.global_basis.y))*minf(1.,.016/maxf(dt,.001))
 last_forward=fw
 var factor=[0.,.58,1.][blur_quality]
 var v=absf(float(game.speed))
 var target=clampf((v-3.)/20.,0.,1.)*.027*factor
 smooth_speed=lerpf(smooth_speed,target,minf(1.,dt*7.))
 smooth_camera=smooth_camera.lerp((angular*.42*factor).limit_length(.017),minf(1.,dt*9.))
 active_blur=smooth_speed+smooth_camera.length()
 blur_rect.visible=active_blur>.0013
 if blur_rect.visible:
  blur_material.set_shader_parameter("speed_blur",smooth_speed)
  blur_material.set_shader_parameter("camera_blur",smooth_camera)
