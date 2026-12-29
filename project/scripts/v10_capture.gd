extends RefCounted
var output:String
func capture(g,file:String):
 for i in 3:await g.get_tree().process_frame
 await RenderingServer.frame_post_draw
 var shot=g.get_viewport().get_texture().get_image()
 if not shot.is_empty():
  var err=shot.save_jpg(output.path_join(file),.93)
  print("V10 CAPTURE ",file," ",shot.get_size()," error=",err)
func orient(g,angle:float,pitch:float,dist:float):
 g.in_cab=false;g.orbit.yaw=angle;g.orbit.pitch=pitch;g.orbit.distance=dist
 g.orbit.initialized=false;g.place_drive_cam(1.)
func settle(g,x:float,z:float,yaw:float):
 g.car.position=Vector3(x,g.level.wheel_ground_at(x,z)+.15,z)
 g.car.rotation=Vector3(0,yaw,0);g.visual.rotation=Vector3.ZERO
 g.sample_t=0.;g.impact_t=0.;g.reset_vehicle_motion()
 for i in 12:g.update_drive(1./60.,0.,0.,true)
func run(g):
 output=OS.get_environment("CARAR_SHOTS")
 if output.is_empty():output="user://v10_gallery"
 DirAccess.make_dir_recursive_absolute(output)
 # Software renderer uses moderate quality; all frames remain actual gameplay.
 g.graphics.apply_preset("medium",false)
 g.graphics.set_value("scale",1.0,false)
 g.graphics.set_value("msaa",0,false)
 g.graphics.set_value("reflection",0,false)
 g.graphics.set_value("mirror",0,false)
 g.graphics.set_value("blur",0,false)
 g.graphics.set_value("traffic",2,false)
 g.start_arcade();g.paused=true;g.started=true;g.driving=true;g.running=true
 g.traffic.test_mode_suspend_spawns=true
 await g.get_tree().physics_frame
 settle(g,-47.,-2.46,PI*.5)
 g.hour=9.6;g.level.update_light(g.hour)
 var tr=g.traffic
 var p=Vector3(-56.,g.level.wheel_ground_at(-56.,-.0)+.10,-.0)
 var q=Vector3(-64.,g.level.wheel_ground_at(-64.,-2.46)+.10,-2.46)
 var a=tr.spawn_test_car(p,-PI*.5,0.)
 var b=tr.spawn_test_car(q,PI*.5,0.)
 var r=Vector3(-53.,g.level.wheel_ground_at(-53.,-2.46)+.1,-2.46)
 var c=tr.spawn_test_car(r,-PI*.5,0.)
 # Let rigid vehicle collision bodies settle against the physical road.
 for i in 18:
  tr.tick(1./60.)
  await g.get_tree().physics_frame
 orient(g,-.72,.24,10.5)
 g.ui.play();g.ui.tick(.016);await capture(g,"01-v10-two-way-traffic.jpg")
 # Actual on-foot camera at roadside, then detailed views of each NPC.
 g.driving=false;g.eye.make_current();g.player.global_position=Vector3(-58.,g.level.ground_at(-58.,11.5)+.07,11.5)
 g.eye.look_at(Vector3(-58.,.80,-1.1))
 await capture(g,"00-v10-three-models.jpg")
 var names=["00a-v10-sedan.jpg","00b-v10-wagon.jpg","00c-v10-hatchback.jpg"]
 for v in [a,b,c]:
  var pos:Vector3=v.global_position+v.global_basis*Vector3(3.9,0.,-4.1)
  pos.y=g.level.ground_at(pos.x,pos.z)+.07
  g.player.global_position=pos;g.eye.look_at(v.global_position+Vector3.UP*.81)
  await capture(g,names[v.visual.variant])
 g.driving=true;g.drive_camera.make_current();orient(g,-.72,.24,10.5)
 # Genuine orbit mouse event, not alternate render.
 var e=InputEventMouseMotion.new();e.relative=Vector2(350.,-15.)
 g.paused=false;g._unhandled_input(e);g.paused=true;g.place_drive_cam(1.)
 await capture(g,"02-v10-orbit.jpg")
 tr.reset()
 settle(g,-47.,-2.46,PI*.5)
 var n=g.car.position+Vector3(-11.,0,0);n.y=g.level.wheel_ground_at(n.x,n.z)+.09
 var target=tr.spawn_test_car(n,-PI*.5,16.)
 g.reset_vehicle_motion(17.)
 for i in 85:
  g.update_drive(1./60.,0.,0.,false);tr.tick(1./60.)
  if target.impact_count>0:break
  await g.get_tree().physics_frame
 print("V10 REAL CRASH player=",g.health," npc=",target.integrity()," vertices=",target.visual.last_changed_vertices," fragments=",target.visual.fragments.size())
 orient(g,1.05,.34,7.1);g.ui.tick(.016);await capture(g,"03-v10-two-car-crash.jpg")
 orient(g,2.1,.38,5.6);await capture(g,"04-v10-crash-detail.jpg")
 g.graphics.set_value("traffic",0,false)
 g.restart_arcade();g.paused=true;g.hour=9.6;g.level.update_light(g.hour)
 orient(g,1.9,.26,6.1);g.ui.tick(.016);await capture(g,"05-v10-arcade-R.jpg")
 g.ui.showgraphics(false)
 await capture(g,"06-v10-traffic-options.jpg")
 print("V10 CAPTURE FINISHED repaired=",g.health==100.)
 await g.shutdown(0)
