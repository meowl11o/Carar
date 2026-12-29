extends RefCounted
func frames(n:int):
 for i in n:await RenderingServer.frame_post_draw
func shot(g,dir,name,n:int=2):
 await frames(n)
 var im=g.get_viewport().get_texture().get_image()
 if im!=null:print("SPRING_CAPTURE ",name," ",im.get_size()," error=",im.save_png(dir.path_join(name))," reflection=",g.level.reflection_active)
func place(g,x:float,z:float,yaw:float):
 g.car.position=Vector3(x,g.level.wheel_ground_at(x,z)+.045,z);g.car.rotation=Vector3(0,yaw,0)
 g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035;g.steering=0.;g.sample_t=0.;g.reset_vehicle_motion()
func car_pose(g,offset:Vector3,target:Vector3,fov:float=52.):
 g.cam.make_current();g.cam.fov=fov;g.cam.position=g.car.to_global(offset);g.cam.look_at(g.car.to_global(target))
func run(g):
 var dir=OS.get_environment("CARAR_SHOTS")
 var forward=g.graphics.high_renderer
 var night_only="--spring-night-only" in g.debug_flags
 g.graphics.apply_preset("high",false)
 # Actual volumetric fog is very slow on software Vulkan. No fake render:
 # use real Forward+ with a moderately sized viewport and light settings.
 if forward:
  g.graphics.set_value("msaa",0,false);g.graphics.set_value("foliage",1,false);g.graphics.set_value("shadows",2,false)
  g.graphics.set_value("effects",2,false);g.graphics.set_value("reflection",1,false)
 else:g.graphics.set_value("msaa",1,false)
 g.graphics.set_value("blur",0,false)
 g.graphics.set_value("scale",1.0,false);g.graphics.set_value("mirror",0,false)
 Engine.max_fps=0
 g.start_session(false)
 var builder=load("res://scripts/tester.gd").new();builder.build(g)
 g.set_hood(false,true);g.paused=true;g.ui.root.hide();g.cam.make_current()
 if not night_only:
  # View of the original garage/roofs in a thawed yard.
  place(g,.1,-10.,-.23);g.hour=8.15;g.level.update_light(g.hour)
  car_pose(g,Vector3(-5.3,2.4,-5.7),Vector3(.1,1.2,.3),52.)
  await shot(g,dir,"01-spring-garage.png")
  # Actual winter drive creates tracks and active wheel emitters.
  place(g,65.,-39.,1.839);g.car.position.y+=.16;g.hour=10.4;g.level.update_light(g.hour);g.running=true;g.driving=true;g.fuel=10.;g.health=100.
  g.level.snow_tracks.clear();g.reset_vehicle_motion(0.)
  await g.get_tree().physics_frame
  for i in range(24):g.update_drive(1./60.,0.,0.,true)
  g.impact_t=0.;g.sample_t=0.;g.reset_vehicle_motion(4.5)
  for i in range(65):
   g.update_drive(1./60.,.45,0.,false);g.level.snow_tracks.tick(1./60.)
  car_pose(g,Vector3(-4.,2.05,4.6),Vector3(0,.35,-.3),52.)
  await shot(g,dir,"02-snow-tracks-powder.png",2)
  print("SPRING TRACK CAPTURE stamps=",g.level.snow_tracks.stamp_count," active=",g.level.snow_tracks.active.size()," emitters=",g.wheel_spray.last_active," contacts=",g.vehicle.contacts)
  g.running=false;g.driving=false;g.wheel_spray.stop_all()
  # Low camera follows the actual wheel paths in the same scene.
  car_pose(g,Vector3(-2.2,1.25,4.),Vector3(0,.15,.7),55.)
  await shot(g,dir,"03-tyre-ruts.png")
 # Actual illuminated early-spring road at twilight.
 g.graphics.set_value("beam",2,false)
 place(g,23.,-141.4,-1.87);g.running=true;g.driving=true;g.hour=18.72;g.headlight_mode=1;g.level.update_light(g.hour)
 await g.get_tree().physics_frame
 g.animate_cabin(.1)
 car_pose(g,Vector3(-3.4,1.85,5.4),Vector3(0,.5,-10.),58.)
 await shot(g,dir,"04-twilight-headlamps.png",3 if forward else 2)
 print("SPRING LIGHT CAPTURE forward=",forward," lamps=",g.lamps[0].visible," fog=",g.level.env.volumetric_fog_enabled," beam=",g.spring_fx.beam_quality)
 if night_only:
  print("NIGHT CAPTURE OK");await g.shutdown();return
 # Lake at sunset; keep real planar reflection and the new exact ice fringe.
 g.running=false;g.driving=false;g.wheel_spray.stop_all();g.animate_cabin(.1)
 g.graphics.set_value("reflection",2,false)
 place(g,87.8,-40.2,-.64);g.hour=17.85;g.level.update_light(g.hour)
 g.cam.position=Vector3(82.1,3.2,-44.3);g.cam.look_at(Vector3(94,-.10,-31));g.cam.fov=58.
 await shot(g,dir,"05-thawing-lake.png",3)
 # A high oblique angle showing the actual irregular ice perimeter.
 g.cam.position=Vector3(88.,5.4,-37.4);g.cam.look_at(Vector3(96,-1.4,-27.));g.cam.fov=64.
 await shot(g,dir,"06-ice-shore.png",2)
 # One ordinary cab view at actual moving speed with the optional post process.
 g.graphics.set_value("reflection",0,false);g.graphics.set_value("blur",2,false)
 g.hour=11.2;g.level.update_light(g.hour);place(g,23.,-141.4,-1.87)
 g.running=true;g.driving=true;g.in_cab=true;g.cab_look=Vector2.ZERO;g.ui.root.show();g.ui.play()
 g.drive_camera.make_current();g.place_drive_cam(1.0)
 g.sample_t=0.;g.reset_vehicle_motion(11.);g.paused=false
 await shot(g,dir,"07-motion-cab.png",3)
 print("SPRING MOTION CAPTURE blur=",g.spring_fx.active_blur," visible=",g.spring_fx.blur_rect.visible," post_layer=",g.spring_fx.blur_layer.layer," ui_layer=",g.ui.layer)
 g.paused=true;g.ui.root.hide()
 print("SPRING CAPTURE OK");await g.shutdown()
