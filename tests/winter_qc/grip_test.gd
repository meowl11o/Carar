extends SceneTree
const Dynamics=preload("res://vehicle_dynamics.gd")
class FakeLevel:
 extends Node3D
 var snow=Vector4.ZERO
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
 quit()
