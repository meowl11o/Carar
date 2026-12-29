extends RefCounted
# Same temporary benchmark harness on the verified 0.4 and 0.5 scenes.
func member(obj,name):
 for p in obj.get_property_list():
  if p.name==name:return true
 return false
func frames(n):
 for i in n:await RenderingServer.frame_post_draw
func median(xs:Array):
 var v=xs.duplicate();v.sort()
 return v[int(v.size()/2)]
func measure(g,name):
 await frames(4)
 var tim=[];var calls=[];var prim=[];var objects=[];var active=[]
 var start_updates=int(g.level.get("reflection_updates")) if member(g.level,"reflection_updates") else -1
 for i in 8:
  var ta=Time.get_ticks_usec()
  await RenderingServer.frame_post_draw
  tim.append(float(Time.get_ticks_usec()-ta)/1000.)
  calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  prim.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
  objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
  active.append(g.level.reflection_active)
 var v=g.get_viewport()
 print("BENCH ",JSON.stringify({"scene":name,"renderer":RenderingServer.get_current_rendering_method(),"size":str(v.get_texture().get_size()),"msaa":v.msaa_3d,"median_ms":median(tim),"draw_calls":median(calls),"primitives":median(prim),"objects":median(objects),"reflection_active_frames":active.count(true),"reflection_updates":int(g.level.get("reflection_updates"))-start_updates if start_updates>=0 else -1,"sample_ms":tim}))
func run(g):
 var gfx=null
 if member(g,"graphics"):gfx=g.get("graphics")
 if gfx!=null:
  gfx.apply_preset("high",false);gfx.set_value("msaa",1,false);gfx.set_value("scale",1.0,false)
 Engine.max_fps=0
 if DisplayServer.get_name()!="headless":DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 g.start_session(false)
 var test=preload("res://scripts/tester.gd").new();test.build(g)
 g.set_hood(false,true);g.car.position=Vector3(.1,.010,-10.0);g.car.rotation.y=-.23
 g.paused=true;g.ui.root.hide();g.cam.make_current();g.hour=8.15;g.level.update_light(g.hour)
 # High detail, 2x MSAA, same pose/resolution/profile apart from version optimizations.
 g.cam.position=Vector3(-4.4,1.48,-14.48);g.cam.look_at(Vector3(-.08,1.02,-9.6));g.cam.fov=50.
 if not "--bench-lake-only" in g.debug_flags:await measure(g,"garage")
 g.car.position=Vector3(87.8,g.level.wheel_ground_at(87.8,-40.2)+.012,-40.2);g.car.rotation.y=-.64
 # Looking inland while standing near the lake: water is BEHIND the camera.
 g.cam.position=Vector3(85.,2.12,-43.);g.cam.look_at(Vector3(80.4,1.05,-56.));g.cam.fov=58.
 await measure(g,"lake_offscreen")
 print("BENCH OK");await g.shutdown()

