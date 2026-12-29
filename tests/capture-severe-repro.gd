extends RefCounted
var hit_body:bool=false
func setup_crash(g,speed=24.0):
 g.repair_crash_damage()
 g.paused=true;g.driving=true;g.running=true;g.health=100.;g.fuel=10.
 g.set_hood(false,true)
 # The orchard apple tree is at (-14,-3). Approach its front-left side
 # across the actual yard with no dummy barrier or scripted mesh damage.
 g.car.position=Vector3(-8.1,g.level.wheel_ground_at(-8.1,-3.62)+.08,-3.62)
 g.car.rotation=Vector3(0,PI/2.,0)
 g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035
 g.steering=0.;g.impact_t=0.;g.reset_vehicle_motion(speed)
func hit_tree(g):
 hit_body=false
 var tree=g.level.tree_collisions.nearest_trunk(Vector3(-14.,0.,-3.),0.,1.)
 for i in range(90):
  g.update_drive(1./60.,0.,0.,false)
  for n in range(g.car.get_slide_collision_count()):
   var c=g.car.get_slide_collision(n)
   if not tree.is_empty() and c.get_collider()==tree.body and absf(c.get_normal().y)<.58:hit_body=true
  if hit_body and g.damage.events.size()>0:break
 print("CRASH_TREE actual=",hit_body," events=",g.damage.events.size()," zone=",g.damage.last_zone," severity=",g.damage.last_severity," point=",g.damage.last_point," impulse_mps=",g.vehicle.last_impact," vertices=",g.damage_mesh.last_changed_vertices," peak_m=",g.damage_mesh.last_max_shift," wheel_detached=",g.damage.detached_wheel," bonnet_detached=",g.damage.detached_bonnet)
 return hit_body
func setup_barrier(g):
 g.repair_crash_damage()
 g.paused=true;g.driving=true;g.running=true;g.health=100.;g.fuel=10.
 g.set_hood(false,true)
 var x=14.;var z=-20.4;var yaw=-1.34
 g.car.position=Vector3(x,g.level.wheel_ground_at(x,z)+.08,z);g.car.rotation=Vector3(0,yaw,0)
 g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035;g.steering=0.;g.impact_t=0.
 var f:Vector3=-g.car.global_basis.z
 var right:Vector3=g.car.global_basis.x
 # Narrow concrete test bollard on actual paved terrain. Test-only scene
 # object; no changes to the released level or the normal route.
 var wall=StaticBody3D.new();wall.name="QAConcreteBollard";g.add_child(wall)
 var p:Vector3=g.car.global_position+f*7.-right*.69
 wall.global_position=Vector3(p.x,g.level.ground_at(p.x,p.z)+.68,p.z);wall.rotation.y=yaw
 var size=Vector3(.44,1.36,.40);g.collision(wall,g.bbox(size),Vector3.ZERO)
 var block=MeshInstance3D.new();var box=BoxMesh.new();box.size=size;block.mesh=box
 var mat=StandardMaterial3D.new();mat.albedo_color=Color("#b2ad9e");mat.roughness=.92;block.material_override=mat;wall.add_child(block)
 g.reset_vehicle_motion(22.)
 return wall
func hit_barrier(g,wall):
 var actual=false
 for i in range(90):
  g.update_drive(1./60.,0.,0.,false)
  for n in range(g.car.get_slide_collision_count()):
   var c=g.car.get_slide_collision(n)
   if c.get_collider()==wall and absf(c.get_normal().y)<.58:actual=true
  if actual and not g.damage.events.is_empty():break
 print("CRASH_BOLLARD actual=",actual," events=",g.damage.events.size()," severity=",g.damage.last_severity," zone=",g.damage.last_zone," point=",g.damage.last_point," inbound_mps=",g.vehicle.last_impact_incoming.length()," impulse_mps=",g.vehicle.last_impact," vertices=",g.damage_mesh.last_changed_vertices," peak_m=",g.damage_mesh.last_max_shift," wheel=",g.damage.detached_wheel," bonnet=",g.damage.detached_bonnet)
 return actual
func run(t,g):
 await g.get_tree().physics_frame
 setup_crash(g)
 hit_tree(g)
 t.check(hit_body and g.vehicle.impact_count>0,"actual collision against existing orchard tree")
 t.check(not g.damage.events.is_empty() and g.damage.last_severity>.25,"tree impact creates localized persistent damage event")
 t.check(g.damage_mesh.last_changed_vertices>100 and g.damage_mesh.last_max_shift>.075,"real locally deformed body vertices after tree collision")
 t.check(g.damage.engine_damage>.2 and g.damage.drive_factor()<.88 and g.damage.radiator_damage>.24,"front crash damages engine and cooling")
 t.check(g.damage.suspension_damage>.1 and g.damage.steering_factor()<.95,"crash changes suspension and steering")
 # Off-road speed is grip-limited: the normal tree impact dents the car
 # without arbitrary breakaway. A second high-speed paved-road test proves
 # the actual severe collision/physical detachment thresholds.
 var wall=setup_barrier(g)
 await g.get_tree().physics_frame
 g.reset_vehicle_motion(22.)
 var severe=hit_barrier(g,wall)
 t.check(severe and g.damage.last_severity>.70 and g.damage_mesh.last_max_shift>.20,"high-speed real bollard impact produces substantial deformation")
 t.check(g.damage.detached_bonnet and is_instance_valid(g.bonnet_debris) and not g.bonnet.visible,"severe crash detaches physical bonnet")
 t.check(g.damage.detached_wheel and not g.fixed.wheel and not g.items.wheel.freeze,"front-left collision detaches the existing installable wheel")
 var data:Dictionary=g.damage.state()
 var prev:int=g.damage_mesh.total_changed_vertices
 t.check(g.save_game(),"save deformed crash state")
 t.check(g.load_game(),"reload crash state")
 t.check(g.damage.events.size()==data.events.size() and absf(g.damage.engine_damage-float(data.engine))<.0001 and absf(g.damage.zones.front-float(data.zones.front))<.0001 and g.damage_mesh.total_changed_vertices==prev,"crash zones/events and mesh deformation are replayed")
 t.check(g.damage.detached_bonnet and is_instance_valid(g.bonnet_debris) and not g.bonnet.visible and not g.fixed.wheel,"crash-detached parts survive save reload")
 g.car.position=g.frontyard("repair")
 g.money=100
 var before=g.money
 g.do_action("repair")
 var clean:bool=true
 for entry in g.damage_mesh.entries:
  if entry.node.mesh!=entry.original_mesh:clean=false
 t.check(g.money==before-24 and g.health==100. and not g.damage.has_damage(),"workshop payment restores functional condition")
 t.check(clean and g.damage_mesh.total_changed_vertices==0 and g.bonnet.visible and g.fixed.wheel and g.bolts.wheel==g.NUTS.wheel,"workshop restores original body, bonnet and wheel")
 t.check(is_equal_approx(g.damage.drive_factor(),1.) and is_equal_approx(g.damage.steering_factor(),1.) and not is_instance_valid(g.bonnet_debris),"workshop restores handling and clears debris")
 wall.collision_layer=0;wall.queue_free();g.paused=false
func frame(g,dir,name):
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var im=g.get_viewport().get_texture().get_image()
 if im!=null:print("CRASH_CAPTURE ",name," error=",im.save_png(dir.path_join(name)))
func pose(g):
 g.cam.make_current();g.cam.fov=52.
 g.cam.position=g.car.to_global(Vector3(-5.1,2.1,-5.3));g.cam.look_at(g.car.to_global(Vector3(0,.70,-.35)))
func capture(g):
 var dir=OS.get_environment("CARAR_SHOTS")
 g.graphics.apply_preset("high",false);g.graphics.set_value("reflection",0,false);g.graphics.set_value("mirror",0,false);g.graphics.set_value("msaa",1,false)
 Engine.max_fps=0
 g.start_session(false)
 var tt=load("res://scripts/tester.gd").new();tt.build(g)
 g.ui.root.hide();g.hour=9.8;g.level.update_light(g.hour)
 var wall=setup_barrier(g)
 g.sample_t=0.;g.road=g.level.road_at(g.car.global_position)
 g.cam.make_current();g.cam.fov=50.
 g.cam.position=g.car.to_global(Vector3(-4.8,2.3,-4.4));g.cam.look_at(g.car.to_global(Vector3(0,.70,-.35)))
 await frame(g,dir,"01-intact.png")
 await g.get_tree().physics_frame
 # Explicitly refresh surface classification after the test rig teleport;
 # the same gameplay dynamics and mesh runtime are unchanged.
 g.sample_t=0.;g.road=g.level.road_at(g.car.global_position)
 g.impact_t=0.;g.reset_vehicle_motion(22.)
 hit_barrier(g,wall)
 if not (g.damage.detached_wheel and g.damage.detached_bonnet):
  push_error("Capture fixture did not reproduce severe crash");await g.shutdown(1);return
 for i in 5:await g.get_tree().physics_frame
 g.cam.position=g.car.to_global(Vector3(-4.8,2.3,-4.4));g.cam.look_at(g.car.to_global(Vector3(0,.70,-.35)));g.cam.fov=50.
 await frame(g,dir,"02-severe-crash.png")
 g.cam.position=g.car.to_global(Vector3(3.4,2.5,-4.8));g.cam.look_at(g.car.to_global(Vector3(-.2,.75,-1.25)));g.cam.fov=43.
 await frame(g,dir,"03-engine-bay.png")
 print("SEVERE CRASH CAPTURE OK");await g.shutdown()
