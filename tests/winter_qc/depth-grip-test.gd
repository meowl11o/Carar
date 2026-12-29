extends SceneTree
const Dynamics=preload("res://vehicle_dynamics.gd")
class MockSnow:
 extends RefCounted
 var depth=0.
 var comp=0.
 func height_offset_at(_x:float,_z:float)->float:return depth
 func compression_at(_x:float,_z:float)->float:return comp
class FakeLevel:
 extends Node3D
 var snow=Vector4.ZERO
 var snow_depth=MockSnow.new()
 func wheel_ground_at(_x:float,_z:float)->float:return 0.
 func road_at(_p:Vector3)->float:return 1.
 func snow_sample_at(_x:float,_z:float)->Vector4:return snow
class Fixture:
 extends Node3D
 var level=FakeLevel.new()
 var car=CharacterBody3D.new()
 var visual=Node3D.new()
 var fixed={"wheel":true}
 var sample_t=0.
 var speed=0.
 var steering=0.
 var road=1.
 var health=100.
 var running=true
 var impact_t=0.
 var vehicle=Dynamics.new()
 func sound(_s):pass
 func build():
  add_child(level);add_child(car);car.add_child(visual)
  car.collision_layer=2;car.collision_mask=1
  var c=CollisionShape3D.new();var sh=BoxShape3D.new();sh.size=Vector3(1.7,1.38,4.06);c.shape=sh;c.position.y=.685;car.add_child(c)
  var ground=StaticBody3D.new();ground.position.y=-.5;add_child(ground)
  var g=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(1000,1,1000);g.shape=box;ground.add_child(g)
  car.position=Vector3(0,.01,0)
func _initialize():call_deferred("run")
func run():
 var g=Fixture.new();root.add_child(g);g.build()
 for i in 4:await physics_frame
 var d=g.vehicle
 var dry=d._surface_info(1.,Vector4.ZERO)
 var snow=d._surface_info(1.,Vector4(1,0,0,0))
 var ice=d._surface_info(1.,Vector4(0,1,0,0))
 print("grip dry ",dry.grip," snow ",snow.grip," ice ",ice.grip)
 assert(ice.grip<snow.grip and snow.grip<dry.grip)
 var distances=[];var slips=[]
 for mask in [Vector4.ZERO,Vector4(1,0,0,0),Vector4(0,1,0,0)]:
  g.level.snow=mask;g.car.position=Vector3(0,.01,0);g.car.rotation=Vector3.ZERO;g.visual.rotation=Vector3.ZERO
  d.reset(g,12.)
  for i in 30:
   await physics_frame
   d.step(g,1./60.,-1.,0.,false)
  distances.append(-g.car.position.z)
  g.car.position=Vector3(0,.01,0);g.car.rotation=Vector3.ZERO;g.visual.rotation=Vector3.ZERO
  d.reset(g,14.)
  var maxslip=0.
  for i in 30:
   await physics_frame
   d.step(g,1./60.,.5,1.,false)
   maxslip=maxf(maxslip,d.slip)
  slips.append(maxslip)
  print("surface ",d.surface_type," mu ",d.road_mu," distance ",distances[-1]," peak slip ",maxslip," wheels ",d.wheel_contacts.size())
 assert(distances[2]>distances[0] and distances[1]>distances[0]);assert(slips[2]>slips[0])
 print("grip PASS ",distances," ",slips)
 var support=[];var ground=[];var rolling=[];var grip=[]
 for condition in [Vector3(0,0,0),Vector3(.20,0,1),Vector3(.06,.9,1)]:
  g.level.snow_depth.depth=condition.x;g.level.snow_depth.comp=condition.y
  g.level.snow=Vector4(condition.z,0,0,0)
  g.car.position=Vector3(0,.01,0);g.car.rotation=Vector3.ZERO;g.visual.rotation=Vector3.ZERO
  d.reset(g,0.)
  for i in 120:
   await physics_frame
   d.step(g,1./60.,0.,0.,true)
  support.append(g.visual.position.y);ground.append(g.car.position.y);rolling.append(d.snow_rolling_resistance);grip.append(d.road_mu)
  print("support ",support[-1]," base collider ",ground[-1]," contact y ",d.wheel_contacts[0].position.y," spring probe ",d.suspension_surface," drag ",rolling[-1]," mu ",grip[-1])
  assert(absf(d.wheel_contacts[0].position.y-condition.x)<.001 and d.wheel_contacts[0].grounded)
 assert(absf(ground[1]-ground[2])<.001)
 assert(support[1]>support[2]+.1 and support[2]>support[0]+.03)
 assert(rolling[2]<rolling[1] and grip[2]<grip[1])
 # Hard collision remains sole basis of ballistic motion; no winter layer snapping.
 g.level.snow_depth.depth=.2;g.car.position=Vector3(0,2.,0);d.reset(g,6.)
 await physics_frame;d.step(g,1./60.,.5,0.,false)
 assert(d.airborne and d.contacts==0 and g.car.position.y>1.8)
 for contact in d.wheel_contacts:assert(not contact.grounded)
 print("snow support PASS ",support," hard ",ground," rolling ",rolling," grip ",grip)
 quit()
