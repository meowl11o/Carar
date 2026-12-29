extends RefCounted
func frames(n):
 for i in n:await RenderingServer.frame_post_draw
func shot(g,dir,filename,n=3):
 await frames(n)
 var path=dir.path_join(filename);var im=g.get_viewport().get_texture().get_image()
 print("CAPTURE ",filename," ",im.get_size()," viewport_msaa=",g.get_viewport().msaa_3d," result=",im.save_png(path))
func run(g):
 var dir=OS.get_environment("CARAR_SHOTS")
 if dir=="":dir="user://"
 g.graphics.apply_preset("high",false)
 Engine.max_fps=0
 g.ui.showgraphics(true)
 await shot(g,dir,"01-graphics.png",3)
 g.ui.close_graphics()
 g.start_session(false);preload("res://scripts/tester.gd").new().build(g)
 g.set_hood(false,true);g.car.position=Vector3(.1,.010,-10.0);g.car.rotation.y=-.23
 g.paused=true;g.ui.root.hide();g.cam.make_current();g.hour=8.15;g.level.update_light(g.hour)
 g.cam.position=Vector3(-4.4,1.48,-14.48);g.cam.look_at(Vector3(-.08,1.02,-9.6));g.cam.fov=50.
 if g.graphics.supports("taa"):g.graphics.set_value("taa",false,false)
 if g.graphics.supports("screen_aa"):g.graphics.set_value("screen_aa",0,false)
 g.graphics.set_value("scale",1.0,false)
 for mode in ([0,2] if g.graphics.high_renderer else [0,2,3]):
  g.graphics.set_value("msaa",mode,false)
  Engine.max_fps=0
  await shot(g,dir,"aa-"+str([0,2,4,8][mode])+"x.png",3)
 g.graphics.apply_preset("high",false);g.graphics.set_value("mirror",3,false);Engine.max_fps=0
 g.paused=false;g.ui.root.show()
 g.car.position=Vector3(23,g.level.wheel_ground_at(23,-141.4)+.04,-141.4);g.car.rotation.y=-1.87;g.enter_car();g.ignition();g.in_cab=true;g.place_drive_cam(1.)
 g.ui.timer=0.;g.ui.toast.text=""
 await shot(g,dir,"02-live-mirrors.png",4)
 print("MIRROR CENTER ",g.mirror_slots[0].updates," live=",g.mirror_slots[0].active," LEFT ",g.mirror_slots[1].updates," RIGHT ",g.mirror_slots[2].updates)
 # Realtime mirror surfaces are visible in the actual first-person view,
 # independently of the lake reflection settings.
 g.cab_look.x=-.48;g.place_drive_cam(1.)
 await shot(g,dir,"03-side-mirror.png",3)
 print("MIRROR ALL ",g.mirror_slots.map(func(slot):return [slot.side,slot.updates,slot.active]))
 if not g.graphics.high_renderer:
  # A physical takeoff, not a lifted photo prop. Advance the actual chassis
  # and pause at the first positive-height airborne interval.
  var crest=Vector2(-56.,-2.46);var f=Vector2(-.9852,.1714);var approach=crest-f*14.
  g.paused=true;g.ui.root.hide();g.cam.make_current();g.hour=12.1;g.level.update_light(g.hour)
  g.car.position=Vector3(approach.x,g.level.wheel_ground_at(approach.x,approach.y)+.12,approach.y);g.car.rotation=Vector3(0,1.7430471,0);g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035
  g.steering=0.;g.running=true;g.health=98.;g.fuel=10.;g.reset_vehicle_motion(16.)
  await g.get_tree().physics_frame
  for i in 166:
   g.update_drive(1./60.,.15,0.,false)
   var clearance=g.car.position.y-g.level.wheel_ground_at(g.car.position.x,g.car.position.z)
   if g.vehicle.airborne and g.car.position.x<-49. and clearance>.54 and g.vehicle.world_velocity.y>0.:
    print("AIRBORNE CAPTURE actual_gap=",clearance," vy=",g.vehicle.world_velocity.y," time=",g.vehicle.air_time)
    g.update_contact_shadow();g.cam.position=g.car.position+Vector3(5.5,2.1,7.0);g.cam.look_at(g.car.position+Vector3(0,.70,0));g.cam.fov=52.
    await shot(g,dir,"04-crest-airborne.png",3);break
 print("AA CAPTURE OK");await g.shutdown()

