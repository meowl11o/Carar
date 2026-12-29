extends RefCounted
# Real game rendering of a physically driven snowy section. No manually drawn
# tracks and no manually positioned deformation. The camera alone is staged.
const START=Vector2(65.,-39.)
const YAW=1.839
func _warm(g,focus:Vector3,steps:int=12):
 for i in steps:g.level.snow_depth.tick(0.,focus)
func _shot(g,dir:String,name:String):
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var im=g.get_viewport().get_texture().get_image()
 if im!=null:print("SNOW_DEPTH_CAPTURE ",name," error=",im.save_png(dir.path_join(name)))
func _rear_camera(g):
 g.cam.make_current();g.cam.fov=52.
 var p=g.car.to_global(Vector3(-3.0,.0,3.65))
 p.y=g.level.snow_wheel_ground_at(p.x,p.z)+.68
 var target=g.car.to_global(Vector3(-.17,.36,-.18))
 g.cam.position=p;g.cam.look_at(target)
func run(g):
 var dir=OS.get_environment("CARAR_SHOTS")
 if dir.is_empty():dir="user://"
 g.graphics.apply_preset("high",false);g.graphics.set_value("reflection",0,false);g.graphics.set_value("mirror",0,false);g.graphics.set_value("blur",0,false);g.graphics.set_value("msaa",1,false)
 Engine.max_fps=0
 g.start_session(false)
 var builder=load("res://scripts/tester.gd").new();builder.build(g)
 g.ui.root.hide();g.hour=9.6;g.level.update_light(g.hour)
 g.paused=true;g.driving=true;g.running=true;g.health=100.;g.fuel=10.;g.set_hood(false,true)
 g.level.snow_depth.clear();g.level.snow_tracks.clear();g.wheel_spray.clear_surface_coating()
 g.car.position=Vector3(START.x,g.level.snow_wheel_ground_at(START.x,START.y)+.20,START.y);g.car.rotation=Vector3(0,YAW,0)
 g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035;g.steering=0.;g.sample_t=0.
 _warm(g,g.car.position)
 g.reset_vehicle_motion(0.)
 await g.get_tree().physics_frame
 for i in 24:g.update_drive(1./60.,0.,0.,true)
 # The same low world camera is used for 01 and 02; the car then travels
 # away naturally (no reposition, no artificial grooves).
 _rear_camera(g)
 var fixed_camera:Transform3D=g.cam.global_transform
 var before_contacts:Array=g.vehicle.wheel_contacts.duplicate(true)
 var samples:Array=[]
 for c in before_contacts:
  var cp:Vector3=c.position
  samples.append({"point":cp,"before":g.level.snow_depth.height_offset_at(cp.x,cp.z)})
 await _shot(g,dir,"01-snow-depth-before.png")
 await g.get_tree().physics_frame
 g.sample_t=0.;g.impact_t=0.;g.reset_vehicle_motion(4.5)
 var route=g.level.routes[1][0];var index=162;var travel=0.;var prev:Vector3=g.car.position
 var trail:Array=[]
 for ticks in range(520):
  var at=Vector2(g.car.position.x,g.car.position.z)
  var target=Vector2(route[index][0],route[index][1])
  if at.distance_to(target)<1.9:
   index+=1
   if index>=171:break
   target=Vector2(route[index][0],route[index][1])
  var d=(target-at).normalized();var error=wrapf(atan2(-d.x,-d.y)-g.car.rotation.y,-PI,PI)
  var desired=4.5 if absf(error)>.48 else 5.7
  # The integrated update_drive deposits from actual vehicle.wheel_contacts.
  g.update_drive(1./60.,1. if g.speed<desired else 0.,clampf(error*2.25,-1.,1.),false)
  g.level.snow_tracks.tick(1./60.)
  travel+=prev.distance_to(g.car.position);prev=g.car.position
  if ticks%6==0 and g.vehicle.wheel_contacts.size()==4:
   var left:Dictionary=g.vehicle.wheel_contacts[0];var right:Dictionary=g.vehicle.wheel_contacts[1]
   if left.grounded and right.grounded and float(left.get("coverage",0.))>.35:
    trail.append({"left":left.position,"right":right.position,"heading":Vector3(g.vehicle.world_velocity.x,0.,g.vehicle.world_velocity.z).normalized(),"distance":travel})
 g.running=false;g.wheel_spray.stop_all()
 # Stop only camera QA, not deposition. Complete pending dirty geometry
 # updates in the same actual world near both endpoints and the observed rut.
 _warm(g,g.car.position)
 # The old section has left the resident mesh window; rebuild it from retained
 # sparse tyre state before measuring the exact geometric heights.
 _warm(g,fixed_camera.origin)
 for s in samples:
  var cp:Vector3=s.point
  print("SNOW_DEPTH_SAMPLE ",cp," before=",s.before," after=",g.level.snow_depth.height_offset_at(cp.x,cp.z)," compression=",g.level.snow_depth.compression_at(cp.x,cp.z))
 print("SNOW_DEPTH_ROUTE distance=",travel," way=",index," contacts=",trail.size()," actual_vehicle=",g.car.position)
 g.cam.global_transform=fixed_camera
 _warm(g,fixed_camera.origin)
 await _shot(g,dir,"02-snow-depth-after-same-camera.png")
 _warm(g,g.car.position)
 _rear_camera(g);await _shot(g,dir,"03-snow-depth-car-ruts.png")
 # Macro view aims along the actual measured left tyre path, at a shallow
 # cross-angle so the snowy shoulder and depressed centre can be seen.
 var best:Dictionary={};var best_score=-1.
 for s in trail:
  if s.distance<4. or s.distance>travel-3. or s.heading.length_squared()<.2:continue
  var cp:Vector3=s.left
  var score=float(g.level.snow_depth.compression_at(cp.x,cp.z))
  if score>best_score:best_score=score;best=s
 if best.is_empty() and not trail.is_empty():best=trail[trail.size()/2]
 if not best.is_empty():
  var cp:Vector3=best.left;var heading:Vector3=best.heading;var side=Vector3(heading.z,0.,-heading.x)
  _warm(g,cp)
  var cam_pos=cp-heading*1.65+side*.52
  cam_pos.y=g.level.snow_wheel_ground_at(cam_pos.x,cam_pos.z)+.24
  var target_pos=cp+heading*.95
  target_pos.y=g.level.snow_wheel_ground_at(target_pos.x,target_pos.z)+.06
  g.cam.position=cam_pos;g.cam.fov=55.;g.cam.near=.035;g.cam.look_at(target_pos)
  _warm(g,cp)
  print("SNOW_DEPTH_MACRO point=",cp," compression=",g.level.snow_depth.compression_at(cp.x,cp.z)," cpu=",g.level.snow_depth.height_offset_at(cp.x,cp.z)," rendered=",g.level.snow_depth.rendered_height_offset_at(cp.x,cp.z))
  await _shot(g,dir,"04-snow-depth-macro-rut.png")
 print("SNOW DEPTH CAPTURE OK");await g.shutdown()
