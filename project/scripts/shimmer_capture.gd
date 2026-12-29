extends RefCounted
func capture(g,dir,name):
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var im=g.get_viewport().get_texture().get_image()
 if im==null or im.is_empty():
  push_error("No frame returned");return false
 var err=im.save_png(dir.path_join(name));print("CAPTURE ",name," size=",im.get_size()," error=",err," filter=",g.get_viewport().anisotropic_filtering_level)
 return err==OK
func run(g):
 var dir=OS.get_environment("CARAR_SHOTS")
 g.graphics.apply_preset("high",false)
 g.graphics.set_value("msaa",1,false)
 if g.graphics.supports("taa"):g.graphics.set_value("taa",false,false)
 if g.graphics.supports("screen_aa"):g.graphics.set_value("screen_aa",0,false)
 g.graphics.set_value("filter",4,false)
 g.graphics.set_value("scale",1.0,false)
 g.graphics.set_value("reflection",0,false)
 g.graphics.set_value("mirror",0,false)
 Engine.max_fps=0
 g.start_session(false)
 preload("res://scripts/tester.gd").new().build(g)
 g.set_hood(false,true)
 g.paused=true;g.ui.root.hide();g.cam.make_current();g.hour=8.15;g.level.update_light(g.hour)
 g.car.position=Vector3(.1,.010,-10.0);g.car.rotation.y=-.23
 g.cam.position=Vector3(-4.4,1.48,-14.48);g.cam.look_at(Vector3(-.08,1.02,-9.6));g.cam.fov=50.
 await capture(g,dir,"garage.png")
 # Same real roadside view and camera movement for both versions; no texture
 # manipulation or screenshots rendered outside the game.
 var base=Vector3(12.,g.level.wheel_ground_at(12.,-143.)+1.64,-143.)
 g.cam.fov=62.
 for i in range(6):
  g.cam.position=base+Vector3(i*.016,0.,0.)
  var forward=Vector3(1.,-.12,.10).rotated(Vector3.UP,i*.0015)
  g.cam.look_at(g.cam.position+forward)
  if not await capture(g,dir,"road-%02d.png"%i):await g.shutdown(1);return
 print("SHIMMER CAPTURE OK");await g.shutdown()
