extends RefCounted
func shot(g,dir,name):
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var im=g.get_viewport().get_texture().get_image()
 if im!=null:print("COATING_CAPTURE ",name," error=",im.save_png(dir.path_join(name))," state=",g.wheel_spray.get_coating_state())
func camera(g):
 g.cam.make_current();g.cam.fov=49.
 g.cam.position=g.car.to_global(Vector3(-3.5,1.30,-4.1));g.cam.look_at(g.car.to_global(Vector3(-.25,.68,-.46)))
func run(g):
 var dir=OS.get_environment("CARAR_SHOTS")
 g.graphics.apply_preset("high",false);g.graphics.set_value("reflection",0,false);g.graphics.set_value("mirror",0,false);g.graphics.set_value("blur",0,false);g.graphics.set_value("msaa",1,false)
 Engine.max_fps=0
 g.start_session(false)
 var builder=load("res://scripts/tester.gd").new();builder.build(g)
 g.ui.root.hide();g.hour=10.4;g.level.update_light(g.hour)
 g.paused=true;g.driving=true;g.running=true;g.health=100.;g.fuel=10.;g.set_hood(false,true)
 g.car.position=Vector3(65.,g.level.wheel_ground_at(65.,-39.)+.20,-39.);g.car.rotation=Vector3(0,1.839,0)
 g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035;g.steering=0.;g.sample_t=0.
 g.reset_vehicle_motion(0.);g.wheel_spray.clear_surface_coating()
 await g.get_tree().physics_frame
 for i in 24:g.update_drive(1./60.,0.,0.,true)
 g.wheel_spray.clear_surface_coating()
 var initial:Transform3D=g.car.global_transform
 camera(g);await shot(g,dir,"01-clean-car.png")
 await g.get_tree().physics_frame
 g.sample_t=0.;g.impact_t=0.;g.reset_vehicle_motion(4.5)
 var route=g.level.routes[1][0];var index=162;var travel=0.;var prev:Vector3=g.car.position
 # Actual 22m snow-covered asphalt section of the authored world. A test
 # vehicle follows physical route nodes; there is no scripted buildup.
 for ticks in range(520):
  var at=Vector2(g.car.position.x,g.car.position.z)
  var target=Vector2(route[index][0],route[index][1])
  if at.distance_to(target)<1.9:
   index+=1
   if index>=171:break
   target=Vector2(route[index][0],route[index][1])
  var d=(target-at).normalized();var error=wrapf(atan2(-d.x,-d.y)-g.car.rotation.y,-PI,PI)
  var desired=4.5 if absf(error)>.48 else 5.7
  g.update_drive(1./60.,1. if g.speed<desired else 0.,clampf(error*2.25,-1.,1.),false)
  g.level.snow_tracks.tick(1./60.);travel+=prev.distance_to(g.car.position);prev=g.car.position
 var actual:Dictionary=g.wheel_spray.get_coating_state()
 print("COATING_ROUTE actual=",travel," way=",index," coating=",actual)
 g.running=false;g.wheel_spray.stop_all()
 # Return to exactly the original QA camera pose only AFTER the actual
 # physical drive, keeping the real accumulated state for clear comparison.
 g.car.global_transform=initial;g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035
 g.reset_vehicle_motion(0.);g.wheel_spray.restore_coating(actual)
 camera(g);await shot(g,dir,"02-snow-coated-car.png")
 g.cam.position=g.car.to_global(Vector3(-2.8,1.15,3.8));g.cam.look_at(g.car.to_global(Vector3(-.15,.55,1.0)));g.cam.fov=48.
 await shot(g,dir,"03-snow-coated-rear.png")
 print("COATING CAPTURE OK");await g.shutdown()
