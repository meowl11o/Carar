extends RefCounted
const DT=1./60.
func settle(g,x:float,z:float,yaw:float):
 g.car.position=Vector3(x,g.level.wheel_ground_at(x,z)+.14,z)
 g.car.rotation=Vector3(0,yaw,0);g.visual.rotation=Vector3.ZERO;g.sample_t=0.;g.impact_t=0.
 g.reset_vehicle_motion()
 for i in 12:g.update_drive(DT,0.,0.,true)
func run(t,g):
 g.start_arcade();g.paused=true;g.started=true;g.running=true;g.driving=true
 g.graphics.set_value("traffic",0,false)
 var tr=g.traffic;tr.test_mode_suspend_spawns=true
 await g.get_tree().physics_frame
 t.check(tr.route_length>500. and g.car.collision_mask&16!=0,"physical two-way asphalt traffic route and car collision")
 t.check(g.graphics.options("traffic").size()==4 and tr.active_count()==0,"traffic Off/4/7/10 independent setting")
 g.graphics.set_value("traffic",2,false);g.graphics.apply_preset("low",false)
 t.check(tr.density==2 and g.graphics.data.traffic==2,"graphic preset preserves traffic density")
 var q=tr.sample(tr.project_progress(Vector3(-65,0,-2.46)),1)
 var auto=tr.spawn_test_car(q.position,q.yaw,8.,true)
 for i in 90:
  tr.tick(DT);await g.get_tree().physics_frame
 t.check(auto.distance_travelled>5.,"autonomous AI physically drives asphalt route")
 tr.reset()
 settle(g,-47.,-2.46,PI*.5)
 var pos:Vector3=g.car.position
 var npc_point=pos+Vector3(-11.,0,0)
 npc_point.y=g.level.wheel_ground_at(npc_point.x,npc_point.z)+.09
 var npc=tr.spawn_test_car(npc_point,-PI*.5,12.)
 var hp:float=g.health
 g.reset_vehicle_motion(15.)
 for i in 75:
  g.update_drive(DT,.0,0.,false);tr.tick(DT)
  if tr.collision_count>0 and npc.impact_count>0:break
  await g.get_tree().physics_frame
 print("TRAFFIC actual player collision health=",g.health," npc=",npc.integrity()," vertices=",npc.visual.last_changed_vertices," fragments=",npc.visual.fragments.size()," count=",tr.collision_count)
 t.check(g.health<hp and npc.integrity()<.99 and npc.impact_count>0,"real player vs NPC collision damages both")
 t.check(npc.visual.last_changed_vertices>0 and npc.visual.last_max_shift>.01,"NPC body vertices physically deform")
 t.check(npc.horizontal_velocity.length()>0.,"NPC retains real collision momentum")
 tr.reset()
 var variants=[]
 for i in 3:
  var x=-68.+float(i)*7.
  var v=tr.spawn_test_car(Vector3(x,g.level.wheel_ground_at(x,2.)+.1,2.),-PI*.5,0.)
  variants.append(v.visual.variant)
  t.check(v.collider.shape.size==v.visual.body_dimensions,"variant %d uses matching physical chassis bounds"%v.visual.variant)
 t.check(variants.has(0) and variants.has(1) and variants.has(2),"traffic pool contains sedan wagon and hatchback")
 tr.reset();g.restart_arcade();g.paused=true
 settle(g,-47.,-2.46,PI*.5)
 g.driving=false;g.vehicle.world_velocity=Vector3.ZERO
 hp=g.health
 npc_point=g.car.position+Vector3(-10.,0,0);npc_point.y=g.level.wheel_ground_at(npc_point.x,npc_point.z)+.08
 npc=tr.spawn_test_car(npc_point,-PI*.5,19.)
 for i in 80:
  tr.tick(DT)
  if npc.impact_count>0:break
  await g.get_tree().physics_frame
 t.check(g.health<hp and g.traffic_parked_motion.length()>1. and npc.integrity()<.99,"moving NPC impacts stationary car and transfers momentum")
 tr.reset()
 var p1=Vector3(-66.,g.level.wheel_ground_at(-66.,-2.46)+.09,-2.46)
 var p2=Vector3(-47.,g.level.wheel_ground_at(-47.,-2.46)+.09,-2.46)
 var a=tr.spawn_test_car(p1,-PI*.5,18.);var b=tr.spawn_test_car(p2,PI*.5,18.)
 # Player is away from the test lane so both NPCs physically contact.
 g.car.position=Vector3(0,.15,-10.)
 for i in 90:
  tr.tick(DT)
  if a.impact_count>0 and b.impact_count>0:break
  await g.get_tree().physics_frame
 print("TRAFFIC actual NPC-NPC ",a.integrity(),"/",b.integrity()," meshes ",a.visual.last_changed_vertices,"/",b.visual.last_changed_vertices)
 t.check(a.integrity()<.99 and b.integrity()<.99,"real NPC vs NPC contact deforms both")
 t.check(a.visual.last_changed_vertices>10 and b.visual.last_changed_vertices>10,"two independent deformation meshes")
 g.graphics.set_value("traffic",0,false)
 t.check(tr.active_count()==0 and a.collision_layer==0 and b.collision_layer==0,"traffic off removes visible and collision-active cars")
 t.check(a.visual.integrity==1. and a.visual.detached.is_empty(),"pooled traffic car repairs before reuse")
 g.restart_arcade();g.graphics.apply_preset("high",false)
 t.check(is_equal_approx(g.health,100.) and g.damage.extra_wheel_losses()==0 and not g.damage.has_damage(),"R repair removes player damage after traffic")
 tr.test_mode_suspend_spawns=false
