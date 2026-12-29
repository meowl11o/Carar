extends RefCounted
const QA=preload("res://scripts/arcade_regression.gd")
func shot(g,dir:String,name:String,n:int=2):
 for i in n:await RenderingServer.frame_post_draw
 var image=g.get_viewport().get_texture().get_image()
 if image!=null:print("ARCADE_CAPTURE ",name," ",image.get_size()," error=",image.save_png(dir.path_join(name)))
func pose(g,offset:Vector3,target:Vector3,fov:float=51.):
 g.cam.make_current();g.cam.fov=fov
 g.cam.position=g.car.to_global(offset);g.cam.look_at(g.car.to_global(target))
func run(g):
 var qa=QA.new()
 var dir=OS.get_environment("CARAR_SHOTS")
 if dir.is_empty():dir="user://"
 g.graphics.apply_preset("high",false);g.graphics.set_value("reflection",0,false);g.graphics.set_value("mirror",0,false);g.graphics.set_value("msaa",1,false);g.graphics.set_value("blur",0,false)
 if g.graphics.high_renderer:g.graphics.set_value("foliage",1,false)
 Engine.max_fps=0
 g.hour=9.7;g.level.update_light(g.hour)
 # Real title/menu UI showing the new mode, not a reconstruction.
 await shot(g,dir,"01-arcade-main-menu.png")
 var clicked=await qa.click_button(g,qa.ARCADE_LABEL)
 if not clicked or not g.arcade_mode:
  print("ARCADE CAPTURE FAILED: arcade entry");await g.shutdown(1);return
 g.paused=true;g.hour=10.4;g.level.update_light(g.hour)
 await g.get_tree().physics_frame
 var tree=qa.orchard_impact(g)
 var side=await qa.side_impact(g)
 var rear=await qa.rear_impact(g)
 if rear:
  for i in 8:await g.get_tree().physics_frame
  g.ui.root.hide()
  pose(g,Vector3(4.5,2.1,5.3),Vector3(0.,.60,.55),51.)
  await shot(g,dir,"02-arcade-rear-impact.png")
 await g.get_tree().physics_frame
 var front=await qa.front_impact(g)
 if not tree or not side or not rear or not front:
  print("ARCADE CAPTURE FAILED impacts=",tree,"/",side,"/",rear,"/",front);await g.shutdown(1);return
 for i in 12:await g.get_tree().physics_frame
 # First angle emphasizes the crushed front and cumulative flank damage,
 # with real roadside test bollard and resulting fragments in the same scene.
 g.ui.root.hide()
 pose(g,Vector3(-5.0,2.15,-5.7),Vector3(0.,.52,-.30),51.)
 await shot(g,dir,"03-arcade-after-four-impacts.png")
 var pieces=qa.physical_debris(g)
 if not pieces.is_empty():
  # Choose the closest actual detached fragment to frame alongside the damage.
  var closest:RigidBody3D=pieces[0]
  for b in pieces:
   if b.global_position.distance_to(g.car.global_position)<closest.global_position.distance_to(g.car.global_position):closest=b
  var target:Vector3=g.car.global_position.lerp(closest.global_position,.39)+Vector3.UP*.38
  var outward:Vector3=(g.car.global_basis.x*-1.-g.car.global_basis.z*.85)
  g.cam.position=target+outward.normalized()*5.4+Vector3.UP*2.35;g.cam.look_at(target);g.cam.fov=52.
  await shot(g,dir,"04-arcade-physical-debris.png")
 else:
  pose(g,Vector3(-2.8,1.45,-4.2),Vector3(-.2,.72,-1.2),48.)
  await shot(g,dir,"04-arcade-local-damage.png")
 g.paused=false;qa.key(g,KEY_R);g.paused=true
 qa.cleanup_barriers()
 # Same car-relative hero angle after the genuine keyboard reset.
 g.ui.root.show();g.ui.play();g.ui.tick(0.)
 pose(g,Vector3(-5.0,2.15,-5.7),Vector3(0.,.52,-.30),51.)
 await shot(g,dir,"05-arcade-after-R-reset.png")
 print("ARCADE CAPTURE OK physical impacts=",tree,"/",side,"/",rear,"/",front," debris=",pieces.size()," repaired=",not g.damage.has_damage())
 await g.shutdown(0)
