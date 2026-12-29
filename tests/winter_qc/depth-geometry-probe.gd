extends SceneTree
class ProbeLevel extends Node3D:
 var roads_model=preload("res://scripts/road_surface.gd").new()
 var snow_surface=preload("res://scripts/snow_surface.gd").new()
func _initialize():
 call_deferred("go")
func go():
 var level=ProbeLevel.new();root.add_child(level)
 var mat=StandardMaterial3D.new();mat.albedo_color=Color("#e2e8eb");mat.roughness=.92
 var depth=preload("res://scripts/snow_depth.gd").new();depth.setup(level,mat)
 var p=Vector3(-32,0,-70)
 var begin=Time.get_ticks_msec()
 depth.tick(0.,p)
 var before=depth.height_offset_at(p.x,p.z)
 print("DEPTH INIT ms=",Time.get_ticks_msec()-begin," height=",before," chunks=",depth.chunks.size())
 assert(before>.04 and before<.22)
 var base_count=depth.stamp_count
 var contacts=[{"grounded":false,"coverage":1.,"position":p,"slip":0.}]
 depth.deposit(contacts,Vector3(0,0,6),.02);depth.tick(0.,p);assert(depth.stamp_count==base_count)
 contacts[0].grounded=true;contacts[0].coverage=0.;depth.deposit(contacts,Vector3(0,0,6),.02);assert(depth.stamp_count==base_count)
 contacts[0].coverage=1.
 var first=0.
 for pass_id in 3:
  depth.previous.clear()
  for i in 20:
   var q=p+Vector3(0,0,-1.2+i*.125)
   contacts[0].position=q
   depth.deposit(contacts,Vector3(0,0,6.25),.02);depth.tick(.02,p)
  depth.tick(0.,p)
  var after=depth.height_offset_at(p.x,p.z)
  var c=depth.compression_at(p.x,p.z)
  print("DEPTH PASS ",pass_id," height=",after," compression=",c)
  if pass_id==0:first=after
  else:assert(after<=first+.001)
  assert(after<before-.02)
 var ccell=depth._cell(p.x,p.z)
 var chunk:Dictionary=depth.chunks[ccell]
 var m:MeshInstance3D=chunk.mesh_node
 assert(m.mesh!=null)
 var ar=m.mesh.surface_get_arrays(0);var all:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
 var local=Vector2i((Vector2(p.x,p.z)-Vector2(ccell)*4.)/.125)
 var exact=all[local.y*33+local.x].y-level.roads_model.height_at(p.x,p.z)
 assert(absf(exact-depth.height_offset_at(p.x,p.z))<.00001)
 print("ACTUAL ARRAYMESH vertices=",all.size()," index count=",ar[Mesh.ARRAY_INDEX].size()," vertex offset=",exact," exact=",depth.rendered_height_offset_at(p.x,p.z))
 print("DEPTH QA PASS ",Time.get_ticks_msec()-begin,"ms, rebuilds=",depth.rebuild_count," stamps=",depth.stamp_count)
 if DisplayServer.get_name()!="headless":
  # Render a solid-color material geometry probe, not the full game.
  var ground=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(24,24);ground.mesh=plane;var earth=StandardMaterial3D.new();earth.albedo_color=Color("#554b42");ground.material_override=earth;root.add_child(ground);ground.position=Vector3(p.x,level.roads_model.height_at(p.x,p.z)-.04,p.z)
  var sun=DirectionalLight3D.new();root.add_child(sun);sun.rotation_degrees=Vector3(-20,-75,0);sun.light_energy=1.6
  var world=WorldEnvironment.new();world.environment=Environment.new();world.environment.background_mode=Environment.BG_COLOR;world.environment.background_color=Color("#a3b6cd");world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;world.environment.ambient_light_energy=.42;root.add_child(world)
  var cam=Camera3D.new();root.add_child(cam);cam.position=Vector3(p.x+1.9,level.roads_model.height_at(p.x,p.z)+.55,p.z+2.6);cam.look_at(Vector3(p.x,level.roads_model.height_at(p.x,p.z)+.05,p.z));cam.current=true
  for i in 3:await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_png(OS.get_environment("DEPTH_SHOT"))==OK)
 depth.clear();assert(depth.compression_at(p.x,p.z)==0.);assert(absf(depth.height_offset_at(p.x,p.z)-before)<.002)
 print("CLEAR PASS")
 var dry=Vector3(-56.,0.,-2.46);depth.tick(0.,dry)
 assert(depth.height_offset_at(dry.x,dry.z)<.001)
 contacts[0].position=dry;contacts[0].coverage=1. # even a false coverage report cannot produce a rut on bare asphalt
 depth.previous.clear();depth.deposit(contacts,Vector3(10,0,0),.02);depth.tick(0.,dry)
 assert(depth.compression_at(dry.x,dry.z)==0.)
 print("DRY ASPHALT PASS height=",depth.height_offset_at(dry.x,dry.z))
 quit()
