extends RefCounted
var failures=0
func check(cond,label):
 print(("PASS " if cond else "FAIL ")+label)
 if not cond:failures+=1
func frames(g,n):
 for i in n:await g.get_tree().physics_frame
func build(g):
 for k in ["engine","radiator","battery","wheel"]:
  g.pick(k);check(g.held==k,"carry "+k);check(g.fit(),"fit "+k)
  g.tool=true
  for i in g.NUTS[k]:g.tighten(k)
  check(g.bolts[k]==g.NUTS[k],"tighten "+k)
 for k in ["oil","cool","fuel"]:
  g.pick(k);check(g.pour(),"pour "+k)
func target_build(g):
 for k in ["engine","radiator","battery","wheel"]:
  var origin=g.items[k].global_position
  var approach=Vector3(-1.95,.15,origin.z) if k in ["engine","radiator"] else (Vector3(origin.x,.15,2.96) if k=="battery" else Vector3(-2.39,.15,-3.22))
  look(g,approach,origin+Vector3.UP*(.03 if k=="wheel" else g.SIZE[k].y*.55));g.update_focus()
  check(g.focus_id=="take:"+k,"reachable pickup "+k);g.act()
  var side=Vector3(-1.65,.15,-1.45) if k in ["wheel","battery"] else Vector3(.3,.15,-3.02)
  look(g,side,g.car.to_global(g.SLOT[k]));g.update_focus()
  check(g.focus_id=="fit","aimed socket "+k);g.act()
  g.tool=true
  for i in g.NUTS[k]:
   look(g,side,g.car.to_global(g.SLOT[k]+g.LUGS[k][i]));g.update_focus()
   check(g.focus_id=="bolt:"+k,"reachable fastener "+k+str(i));g.act()
  check(g.bolts[k]==g.NUTS[k],"tightened under cursor "+k)
 for k in ["oil","cool","fuel"]:
  var origin=g.items[k].global_position;look(g,Vector3(origin.x,.15,2.95),origin+Vector3.UP*g.SIZE[k].y*.55);g.update_focus()
  check(g.focus_id=="take:"+k,"reachable can "+k);g.act()
  look(g,Vector3(1.70,.15,1.46) if k=="fuel" else Vector3(.3,.15,-3.02),g.car.to_global(g.FILL[k]));g.update_focus()
  check(g.focus_id=="fill","accessible filler "+k);g.act()
func look(g,p:Vector3,target:Vector3):
 g.player.position=p;g.player.velocity=Vector3.ZERO
 var d=(target-g.eye.global_position).normalized()
 g.player.rotation.y=atan2(-d.x,-d.z);g.pivot.rotation.x=asin(d.y)
func graphics_regression(g):
 var gfx=g.graphics;var vp=g.get_viewport()
 check(gfx!=null and gfx.options("msaa").size()==4,"real graphics settings provide Off 2x 4x 8x")
 gfx.apply_preset("high",false)
 check(vp.msaa_3d==(2 if gfx.high_renderer else 1),"high preset applies actual renderer-specific MSAA")
 for i in [0,1,2,3]:
  gfx.set_value("msaa",i,false)
  check(vp.msaa_3d==i,"viewport MSAA enum really changed to "+str(i))
 gfx.set_value("filter",4,false)
 check(vp.anisotropic_filtering_level==4,"actual viewport 16x anisotropic filtering")
 if gfx.high_renderer:
  gfx.set_value("screen_aa",2,false);check(vp.screen_space_aa==2,"Forward+ SMAA applied to actual viewport")
  gfx.set_value("taa",true,false);check(vp.use_taa and vp.msaa_3d==0 and vp.screen_space_aa==0,"TAA correctly excludes MSAA and screen-space AA")
  gfx.set_value("msaa",2,false);check(not vp.use_taa and vp.msaa_3d==2,"MSAA restores non-temporal rendering")
 else:
  check(not gfx.supports("taa") and not gfx.supports("screen_aa") and gfx.options("screen_aa").is_empty(),"Compatibility hides unsupported TAA and screen AA")
 gfx.set_value("scale",.85,false);check(is_equal_approx(float(vp.scaling_3d_scale),.85),"actual render resolution scale applied")
 gfx.set_value("scale",1.0,false)
 gfx.set_value("msaa",2,false);gfx.set_value("mirror",3,false);gfx.set_value("fps",45,false)
 check(gfx.save_settings() and FileAccess.file_exists(gfx.config_path),"independent graphics settings saved to ConfigFile")
 gfx.set_value("msaa",0,false);gfx.set_value("mirror",0,false)
 check(gfx.load_settings() and vp.msaa_3d==2 and gfx.data.mirror==3 and Engine.max_fps==45,"saved settings reloaded into actual viewport and realtime mirrors")
 gfx.apply_preset("low",false)
 check(g.level.low and not g.level.sun.shadow_enabled and g.mirror_quality==0,"low preset disables expensive shadows/foliage/mirrors")
 gfx.apply_preset("high",false);gfx.set_value("fps",60,false)
 check(not g.level.low and g.level.sun.shadow_enabled and g.mirror_quality==2,"high preset restores detailed graphics and real mirror quality")
 g.ui.showgraphics(true);check(g.ui.graphics_visible(),"graphics panel accessible from live main menu")
 g.ui.close_graphics();check(not g.ui.graphics_visible() and g.ui.cover.visible,"graphics back returns to main menu")
func settle_at(g,x:float,z:float,yaw:float,velocity:float):
 g.car.position=Vector3(x,g.level.wheel_ground_at(x,z)+.08,z)
 g.car.rotation=Vector3(0,yaw,0);g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035
 g.steering=0.;g.health=98.;g.fuel=10.;g.impact_t=0.;g.running=true;g.driving=true
 g.reset_vehicle_motion(velocity)
func physics_regression(g):
 check(g.level.surface_at(-56.,-2.46)=="asphalt" and g.level.surface_at(0.,-8.)=="gravel" and g.level.surface_at(140.,-4.)=="mud","different physical road materials classified")
 var crest=Vector2(-56.,-2.46);var f=Vector2(-.9852,.1714)
 var before=crest-f*4.;var after=crest+f*4.
 check(g.level.ground_at(crest.x,crest.y)-maxf(g.level.ground_at(before.x,before.y),g.level.ground_at(after.x,after.y))>.45,"actual collision mesh has smooth elevated road crest")
 # Keep this deterministic test separate from the save and the delivery route.
 g.paused=true
 settle_at(g,14.,-20.4,-1.34,13.)
 for i in 12:g.update_drive(1./60.,0.,0.,false)
 var coast_speed=Vector2(g.vehicle.world_velocity.x,g.vehicle.world_velocity.z).length()
 check(coast_speed>7.5 and coast_speed<13.4,"coasting preserves physical momentum rather than instant stop")
 for i in 8:g.update_drive(1./60.,0.,0.,true)
 var braked=Vector2(g.vehicle.world_velocity.x,g.vehicle.world_velocity.z).length()
 check(braked>1.0 and braked<coast_speed,"handbrake slows with inertia over multiple steps")
 settle_at(g,14.,-20.4,-1.34,17.)
 var max_slide=0.
 for i in 28:
  g.update_drive(1./60.,0.,.95,true);max_slide=maxf(max_slide,g.vehicle.slip)
 print("DRIFT max_lateral_mps=",max_slide)
 check(max_slide>.65,"turn plus handbrake develops true lateral tyre slip")
 var approach=crest-f*14.
 settle_at(g,approach.x,approach.y,1.7430471,16.)
 g.car.position.y=g.level.wheel_ground_at(approach.x,approach.y)+.12;g.reset_vehicle_motion(16.)
 var gap=0.;var peak_vertical=0.;var flew=false;var landed=false
 for i in 170:
  g.update_drive(1./60.,.15,0.,false)
  var clearance=g.car.position.y-g.level.wheel_ground_at(g.car.position.x,g.car.position.z)
  if g.vehicle.airborne:
   flew=true;gap=maxf(gap,clearance);peak_vertical=maxf(peak_vertical,g.vehicle.world_velocity.y)
  elif flew and g.vehicle.longest_air_time>.14:
   landed=true;break
 print("CREST air_seconds=",g.vehicle.longest_air_time," max_gap_m=",gap," peak_vertical_mps=",peak_vertical," landing_mps=",g.vehicle.last_landing)
 check(flew and g.vehicle.longest_air_time>.14 and gap>.20 and peak_vertical>.4,"real terrain crest launches car above collision surface under gravity")
 check(landed and g.vehicle.last_landing>.1,"airborne vehicle actually lands")
 settle_at(g,0.,0.,-PI/2.+.27,9.)
 # Garage floor is solid and the angled path hits the east wall.
 for i in 75:
  g.update_drive(1./60.,0.,0.,false)
  if g.vehicle.impact_count>0:break
 var hit=g.vehicle.last_impact
 var inc=g.vehicle.last_impact_incoming
 var out=g.vehicle.last_impact_velocity
 print("IMPACT impulse_mps=",hit," incoming=",inc," outgoing=",out)
 check(hit>1. and g.vehicle.impact_count>0 and g.health<98.,"physical collision transfers an impulse and damages vehicle")
 check(out.length()>.12 and out.length()<inc.length(),"collision retains nonzero glancing momentum and loses energy")
 g.recover();g.paused=false
 check(g.vehicle.world_velocity.length()<.001,"recovery clears physical momentum")
func run(g):
 await frames(g,5)
 check(g.ui.cover.visible and not g.started,"main menu is visible")
 graphics_regression(g)
 preload("res://scripts/texture_tree_regression.gd").new().run(self,g)
 preload("res://scripts/winter_regression.gd").new().visuals(self,g)
 check(g.level.realistic.ground_material!=null and g.level.realistic.panorama()!=null,"photographic PBR terrain and licensed HDR sky loaded")
 check(g.level.water_material!=null and g.level.water_material.get_shader_parameter("panorama")!=null,"reflective lake material uses real environment")
 var ecology=g.level.data("instances")
 var tree_count=ecology.birchA.size()+ecology.birchB.size()+ecology.pineA.size()+ecology.spruceA.size()+ecology.apple.size()
 check(tree_count>=3800 and ecology.meadow.size()+ecology.meadowB.size()>8000,"diverse woodland and surviving early-spring meadow data imported")
 check(g.level.realistic.ground_material.get_shader_parameter("landscape_mask")!=null,"canopy and spring moisture terrain atlas imported")
 check(g.level.water_node.layers==2 and g.level.water_material.shader!=null,"lake is excluded from its own mirror camera")
 check(g.contact_shadow.material_override is ShaderMaterial and g.contact_shadow.mesh.subdivide_width>0,"contact shadow conforms to physical ground")
 var spring_day=g.level.sun.light_energy;g.level.update_light(17.0);check(g.level.sun.light_energy>spring_day*.85,"April still has full afternoon light");g.level.update_light(8.15)
 check(g.contact_shadow!=null and g.contact_shadow.mesh!=null,"contact occlusion plane follows original chassis")
 var before_day=g.level.sun.light_energy;g.level.update_light(1.0);check(g.level.sun.light_energy<before_day*.4,"day/night lighting remains dynamic");g.level.update_light(8.15)
 check(g.level.near_trees.size()>0 and g.level.far_trees.size()==g.level.near_trees.size(),"near/far tree instance LOD pairs")
 check(g.level.impostor_trees.size()==g.level.far_trees.size() and g.level.impostor_trees[0].multimesh.mesh.get_surface_count()==1,"third distant LOD uses compact baked tree silhouettes")
 g.level.quality(true);check(not g.level.sun.shadow_enabled and not g.level.near_trees[0].visible and g.level.far_trees[0].visibility_range_begin==0.,"economy replaces nearby foliage and disables shadows")
 g.level.quality(false);check(g.level.sun.shadow_enabled and g.level.near_trees[0].visible,"normal quality restores near models and shadows")
 var button=find_button(g.ui.page,"НАЧАТЬ СМЕНУ")
 if not button:button=find_button(g.ui.page,"ПРОДОЛЖИТЬ")
 check(button!=null,"start button connected")
 if button:button.pressed.emit()
 else:g.start_session(false)
 g.reset_state();g.resume_game();await frames(g,8)
 check(g.eye.current and g.ui.hud.visible,"first-person entry")
 var start=g.player.position
 var key=InputEventKey.new();key.physical_keycode=KEY_W;key.pressed=true;Input.parse_input_event(key);await frames(g,10);key=key.duplicate();key.pressed=false;Input.parse_input_event(key);await frames(g,3)
 check(g.player.position.distance_to(start)>.12,"WASD physically moves player")
 # Exercise actual targeting geometry / interaction, not only direct state changes.
 var engine=g.items.engine;look(g,Vector3(-1.95,.15,1.58),engine.position+Vector3.UP*.23)
 g.update_focus();print("LOOK_TARGET ",g.focus_id);check(g.focus_id=="take:engine","crosshair targets workbench engine")
 if g.focus_id=="take:engine":g.act();check(g.held=="engine","E interaction takes physical engine");g.drop()
 g.enter_car();g.ignition();check(not g.running,"incomplete car refuses ignition");g.exit_car()
 g.reset_state();g.resume_game()
 g.pick("radiator");check(not g.fit(),"radiator requires engine");g.drop()
 target_build(g);check(g.missing()=="","car ready after all mechanical dependencies")
 g.do_action("board");g.pick("crate");g.do_action("stow");check(g.job and g.loaded and g.held=="","job and physical trunk cargo")
 g.enter_car();g.ignition();check(g.running,"ignition after building")
 check(g.steering_visual!=null and g.speed_needle!=null and g.rpm_needle!=null,"separate dashboard graphics exist")
 g.steering=.25;g.animate_cabin(.25);check(abs(g.steering_visual.rotation.z)>.4,"steering rim follows front steering state")
 g.speed=12.;g.animate_cabin(.5);var needle_angle=g.speed_needle.rotation.z
 g.speed=0.;g.animate_cabin(.5);check(abs(g.speed_needle.rotation.z-needle_angle)>.3,"physical speedometer needle follows vehicle speed")
 g.speed=0.;g.steering=0.;g.cab_look=Vector2(.5,.2);g.place_drive_cam(1.0)
 check(g.drive_camera.current and abs(g.drive_camera.global_basis.z.x)>.15,"cabin mouse-look rotates driving camera");g.cab_look=Vector2.ZERO;g.place_drive_cam(1.0)
 check(g.mirror_slots.size()==3 and g.mirror_slots[0].cam.cull_mask==7 and g.mirror_slots[1].surface.layers==8,"three real mirror cameras exclude recursive mirror surfaces")
 if DisplayServer.get_name()!="headless":
  g.graphics.set_value("reflection",0,false);g.graphics.set_value("mirror",3,false)
  await frames(g,3);await RenderingServer.frame_post_draw
  check(g.mirror_slots[0].active and g.mirror_slots[0].view.render_target_update_mode==SubViewport.UPDATE_ALWAYS and g.mirror_slots[0].updates>0,"realtime central mirror updates every rendered frame independently of lake")
  check(g.mirror_slots[1].updates>0 or g.mirror_slots[2].updates>0,"visible side mirror uses its own live camera")
  g.graphics.set_value("mirror",0,false)
  check(g.mirror_slots[0].view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"mirror quality off disables extra viewports")
  g.graphics.apply_preset("high",false)
 # RenderingServer.frame_post_draw resumes in idle context. CharacterBody3D
 # uses the active frame delta, so deterministic manual stepping must begin
 # inside the physics frame, not the very slow software GPU render tick.
 await frames(g,1)
 check(Engine.is_in_physics_frame(),"manual driving regression uses actual fixed physics frame")
 var pos=g.car.position;var oldfuel=g.fuel
 # Deterministic chassis throttle integrated at fixed steps; includes slide collisions through garage opening.
 for i in 150:g.update_drive(1./60.,1.,0.,false)
 check(g.car.position.distance_to(pos)>4.,"garage exit under engine power")
 check(g.fuel<oldfuel,"fuel consumed")
 for i in 100:g.update_drive(1./60.,0.,0.,true)
 check(abs(g.speed)<.25,"handbrake stops car")
 var rr=g.car.rotation.y
 for i in 70:g.update_drive(1./60.,1.,.6,false)
 check(abs(g.car.rotation.y-rr)>.03,"steering changes heading")
 route_test(g)
 var wheel_bottom=g.visual.to_global(Vector3(-.88,.396,1.36))
 check(abs(wheel_bottom.y-.355-g.level.wheel_ground_at(wheel_bottom.x,wheel_bottom.z))<.14,"visual tyre suspension follows the unchanged road collider")
 if g.level.reflection_view!=null:
  g.cam.make_current();g.cam.position=Vector3(82.1,3.2,-44.3);g.cam.look_at(Vector3(94,-.10,-31));await frames(g,5);await RenderingServer.frame_post_draw
  check(g.level.reflection_active and g.level.reflection_camera.cull_mask==1,"actual lake mirror camera enabled near pier")
  var main=get_viewport_camera(g)
  check(main!=null and abs(main.global_position.y+g.level.reflection_camera.global_position.y-2.*g.level.LAKE_Y)<.25,"mirror camera reflected over the lake plane")
  g.level.quality(true);check(not g.level.reflection_active and g.level.water_material.get_shader_parameter("has_planar")==0.,"economy disables extra lake render")
  g.level.quality(false)
  g.cam.position=Vector3(85.,2.12,-43.);g.cam.look_at(Vector3(80.4,1.05,-56.));await frames(g,3);await RenderingServer.frame_post_draw
  check(not g.level.reflection_active and g.level.reflection_view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"offscreen lake culling actually stops reflection render")
 else:
  check(DisplayServer.get_name()=="headless","headless run skips graphical mirror workload")
 # Exercise an actual handoff/purchase at each destination using player positions to skip the long drive.
 g.speed=0.;g.car.position=Vector3(-44,.16,-97.8);g.reset_vehicle_motion();g.exit_car()
 var initial=g.money;g.do_action("gas");check(g.money==initial-14 and g.fuel>8.,"service-station exchange")
 g.car.position=Vector3(88,1,-37);g.do_action("unstow");check(g.held=="crate","unload parcel")
 g.do_action("deliver");check(g.jobs==1 and not g.job and g.money==initial-14+85,"paid complete delivery")
 check(g.save_game(),"save complete")
 var prev=g.money;g.money=-8;g.fuel=0.;check(g.load_game(),"load valid slot")
 check(g.money==prev and g.jobs==1 and g.fuel>8. and g.fixed.engine,"economy, vehicle and job persist")
 g.graphics.set_value("msaa",0,false);check(g.load_game() and g.get_viewport().msaa_3d==0,"loading an old-format game save does not replace graphics preferences")
 g.graphics.apply_preset("high",false)
 g.ui.showjournal();check(g.ui.mapwin.visible,"interactive journal")
 g.recover();check(g.car.position.distance_to(Vector3.ZERO)<1.,"stranded-car recovery")
 await frames(g,1)
 physics_regression(g)
 await preload("res://scripts/crash_regression.gd").new().run(self,g)
 await preload("res://scripts/winter_regression.gd").new().run(self,g)
 await preload("res://scripts/snow_depth_regression.gd").new().run(self,g)
 await preload("res://scripts/arcade_regression.gd").new().run(self,g)
 await preload("res://scripts/traffic_regression.gd").new().run(self,g)
 await preload("res://scripts/straight_regression.gd").new().run(self,g)
 await preload("res://scripts/clock_regression.gd").new().run(self,g)
 await preload("res://scripts/orbit_regression.gd").new().run(self,g)
 print("RESULT failures=",failures);await g.shutdown(0 if failures==0 else 1)
func route_test(g):
 g.repair_crash_damage()
 # Reference driver: the vehicle is reset only at the garage. No destination teleport.
 g.speed=0.;g.car.position=Vector3(0,.12,0);g.car.rotation=Vector3.ZERO;g.car.velocity=Vector3.ZERO;g.visual.rotation=Vector3.ZERO;g.health=98.;g.steering=0.;g.sample_t=0.;g.reset_vehicle_motion()
 var paths=g.level.routes
 var way=[Vector2(0,-5),Vector2(-1,-10),Vector2(-1.3,-13),Vector2(.6,-16.3),Vector2(4.5,-18.5),Vector2(9.,-19.4)]
 for n in range(184,148,-3):
  var xy=paths[1][0][n];way.append(Vector2(xy[0],xy[1]))
 way.append(Vector2(90.5,-40.3))
 var j=0;var travel=0.;var prev=g.car.position
 var stuck_ticks=0;var first_stuck=false
 for ticks in 4200:
  var cp=Vector2(g.car.position.x,g.car.position.z)
  if cp.distance_to(way[j])<2.8:
   j+=1
   if j>=way.size():break
  var direction=(way[j]-cp).normalized()
  var error=wrapf(atan2(-direction.x,-direction.y)-g.car.rotation.y,-PI,PI)
  # Keep real momentum up the thawing approach. On a slippery uphill,
  # coasting too early may stall the reference driver; steer gently on ice.
  var desired=3.0 if abs(error)>.53 else (7.5 if j>=14 else 6.0)
  var steer_gain=1.75 if j>=14 else 2.35
  g.update_drive(1./60.,1. if g.speed<desired else 0.,clampf(error*steer_gain,-1.,1.),false)
  var moved:float=prev.distance_to(g.car.position)
  travel+=moved;prev=g.car.position
  stuck_ticks=stuck_ticks+1 if moved<.003 else 0
  if stuck_ticks==120 and not first_stuck:
   first_stuck=true;print("ROUTE_STALL target=",j," p=",g.car.position," speed=",g.speed," yaw=",g.car.rotation.y," running=",g.running," fuel=",g.fuel," grip=",g.vehicle.road_mu," air=",g.vehicle.airborne," floor=",g.car.is_on_floor())
 for n in 100:g.update_drive(1./60.,0.,0.,true)
 print("ROUTE actual=",g.car.position," metres=",travel," targets=",j,"/",way.size()," health=",g.health)
 check(j==way.size() and travel>85. and g.health>88.,"uninterrupted drive from garage to pier via road")
func get_viewport_camera(g):return g.get_viewport().get_camera_3d()
func find_button(parent,txt):
 for c in parent.get_children():
  if c is Button and c.text==txt:return c
  var b=find_button(c,txt);if b:return b
 return null
func screenshot(g,path):
 for j in 3:await RenderingServer.frame_post_draw
 var im=g.get_viewport().get_texture().get_image();print("SCREEN ",path," ",im.get_size()," err=",im.save_jpg(path,.92))
func capture(g):
 var dir=OS.get_environment("CARAR_SHOTS")
 if dir=="":dir="user://"
 await frames(g,5)
 if "--capture-shore-only" in g.debug_flags:
  g.start_session(false);build(g);g.set_hood(false,true);g.car.position=Vector3(87.8,g.level.ground_at(87.8,-40.2)+.012,-40.2);g.car.rotation.y=-.64
  g.enter_car();g.ignition();g.in_cab=false
  for i in 45:g.update_drive(1./60.,0.,0.,true)
  g.hour=16.95;g.level.update_light(g.hour)
  g.ui.root.visible=false;g.cam.make_current();g.cam.fov=58;g.cam.position=Vector3(82.1,3.2,-44.3);g.cam.look_at(Vector3(94,-.10,-31))
  await frames(g,3);await screenshot(g,dir.path_join("05-shore.jpg"))
  if g.level.reflection_view!=null and OS.get_environment("CARAR_MIRROR_DEBUG")!="":
   var im=g.level.reflection_view.get_texture().get_image();print("REFLECTION FRAME ",im.get_size()," active=",g.level.reflection_active," save=",im.save_jpg(OS.get_environment("CARAR_MIRROR_DEBUG"),.90))
  print("CAPTURE SHORE OK");await g.shutdown();return
 var brief="--capture-brief" in g.debug_flags
 var compact="--capture-compact" in g.debug_flags
 if not brief and not compact:await screenshot(g,dir.path_join("01-title.jpg"))
 g.start_session(false);await frames(g,4)
 look(g,Vector3(-2.17,.17,-2.61),Vector3(-.2,.95,-.47));await frames(g,3)
 if not brief:await screenshot(g,dir.path_join("02-garage.jpg"))
 build(g);g.do_action("board");g.pick("crate");g.do_action("stow")
 g.set_hood(false,true);g.car.position=Vector3(.1,.010,-10.0);g.car.rotation.y=-.23
 g.ui.root.visible=false;g.cam.make_current();g.cam.position=Vector3(-4.4,1.48,-14.48);g.cam.look_at(Vector3(-.08,1.02,-9.6));g.cam.fov=50;await screenshot(g,dir.path_join("03-universal.jpg"))
 g.ui.root.visible=true;g.car.position=Vector3(23,g.level.ground_at(23,-141.4)+.09,-141.4);g.car.rotation.y=-1.87;g.enter_car();g.ignition();g.in_cab=true;g.place_drive_cam(1);g.ui.timer=0.;g.ui.toast.text="";await frames(g,4);await screenshot(g,dir.path_join("04-cockpit.jpg"))
 g.car.position=Vector3(87.8,g.level.ground_at(87.8,-40.2)+.012,-40.2);g.car.rotation.y=-.64;g.in_cab=false;g.place_drive_cam(1.);g.hour=16.95;g.level.update_light(g.hour)
 g.ui.root.visible=false;g.cam.make_current();g.cam.fov=58;g.cam.position=Vector3(82.1,3.2,-44.3);g.cam.look_at(Vector3(94,-.10,-31));await frames(g,3);await screenshot(g,dir.path_join("05-shore.jpg"))
 if g.level.reflection_view!=null and OS.get_environment("CARAR_MIRROR_DEBUG")!="":
  var im=g.level.reflection_view.get_texture().get_image();print("REFLECTION FRAME ",im.get_size()," active=",g.level.reflection_active," save=",im.save_jpg(OS.get_environment("CARAR_MIRROR_DEBUG"),.90))
 if brief:
  print("CAPTURE FORWARD+ OK");await g.shutdown();return
 g.car.position=Vector3(.15,.010,-10.0);g.car.rotation.y=0.;g.car.velocity=Vector3.ZERO;g.visual.rotation=Vector3.ZERO;g.hour=8.15;g.level.update_light(g.hour)
 g.speed=0.;g.set_hood(false,true);g.cam.make_current();g.cam.fov=83
 g.cam.global_transform=g.visual.global_transform*Transform3D(Basis(Vector3.UP,.44)*Basis(Vector3.RIGHT,-.43),Vector3(.36,1.305,.084))
 if not compact:await frames(g,3);await screenshot(g,dir.path_join("06-interior.jpg"))
 # A separate, ordinary gameplay camera view along the settlement road.
 g.speed=0.;g.car.position=Vector3(34,g.level.ground_at(34,-141.8)+.012,-141.8);g.car.rotation.y=-1.60
 g.car.velocity=Vector3.ZERO;g.visual.rotation=Vector3.ZERO
 for i in 45:g.update_drive(1./60.,0.,0.,true)
 g.hour=9.8;g.level.update_light(g.hour);g.in_cab=true;g.place_drive_cam(1.);g.ui.root.visible=false
 g.cam.make_current();g.cam.fov=52;g.cam.position=Vector3(40.9,g.level.ground_at(40.9,-136.0)+1.62,-136.0);g.cam.look_at(Vector3(35.6,1.10,-144.7));await frames(g,3);await screenshot(g,dir.path_join("07-country-house.jpg"))
 if not compact:
  g.exit_car();g.ui.root.visible=true;g.eye.make_current();look(g,Vector3(31,g.level.ground_at(31,-135.7)+.08,-135.7),Vector3(40,.78,-149.0));await frames(g,3);await screenshot(g,dir.path_join("08-country-walk.jpg"))
 print("CAPTURE OK");await g.shutdown()

