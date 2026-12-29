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
 d.reset(g,-20.)
 var first=0.
 for i in 12:
  await physics_frame
  d.step(g,1./60.,0.,0.,false)
  if i==0:first=g.speed
 var coast=g.speed
 assert(first<-19. and coast<-18. and coast>first)
 g.car.position=Vector3(0,.01,0);d.reset(g,0.)
 for i in 180:
  await physics_frame
  d.step(g,1./60.,-1.,0.,false)
 assert(g.speed>=-5.701 and g.speed<-5.6)
 print("reverse inertia PASS initial=-20 first=",first," coast=",coast," powered cap=",g.speed)
 quit()
