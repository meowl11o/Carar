extends SceneTree
class Level:
 extends Node3D
 var routes=[[],[[[-120,0],[0,0],[120,0]],6.8,"asphalt"]]
 func wheel_ground_at(_x:float,_z:float)->float:return 0.
 func surface_at(_x:float,_z:float)->String:return "asphalt"
class Vehicle:
 var world_velocity=Vector3.ZERO
class Game:
 extends Node3D
 var level=Level.new()
 var vehicle=Vehicle.new()
 var car=CharacterBody3D.new()
 var player=Node3D.new()
 var driving=false
 var traffic_parked_motion=Vector3.ZERO
 var hp=100.
 func traffic_player_impact(_p,_d,c,_i,_v,post):
  hp-=c;traffic_parked_motion=post
var g
var traffic
var failures=0
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 g=Game.new();root.add_child(g);current_scene=g
 g.add_child(g.level);g.add_child(g.car);g.add_child(g.player)
 g.car.position=Vector3(0,.1,10);g.player.position=Vector3(0,0,10)
 g.car.collision_layer=2;g.car.collision_mask=1|16
 var cs=CollisionShape3D.new();var sh=BoxShape3D.new();sh.size=Vector3(1.7,1.3,4.0);cs.shape=sh;cs.position.y=.65;g.car.add_child(cs)
 var floor=StaticBody3D.new();g.add_child(floor)
 var fs=CollisionShape3D.new();var floor_shape=BoxShape3D.new();floor_shape.size=Vector3(300,1.,35);fs.shape=floor_shape;fs.position.y=-.5;floor.add_child(fs)
 traffic=preload("res://scripts/traffic_manager.gd").new();g.add_child(traffic);traffic.setup(g)
 traffic.test_mode_suspend_spawns=true
 check(absf(traffic.route_length-240.)<.1,"route length")
 var q=traffic.sample(80.,1)
 var npc=traffic.spawn_test_car(q.position,q.yaw,9.,true)
 for i in 120:
  await physics_frame;traffic.tick(1./60)
 print("distance ",npc.distance_travelled)
 check(npc.distance_travelled>10.,"autonomous route movement")
 traffic.reset()
 var p=Vector3(-8,.09,10);npc=traffic.spawn_test_car(p,-PI/2,19.)
 for i in 40:
  await physics_frame;traffic.tick(1./60)
  if g.hp<100.:break
 print("HP ",g.hp," NPC ",npc.integrity()," impulse ",g.traffic_parked_motion)
 check(g.hp<99. and npc.integrity()<.99 and g.traffic_parked_motion.length()>1.,"moving NPC hits parked player")
 traffic.reset()
 var a=traffic.spawn_test_car(Vector3(-7,.09,0),-PI/2,13.)
 var b=traffic.spawn_test_car(Vector3(7,.09,0),PI/2,13.)
 for i in 70:
  await physics_frame;traffic.tick(1./60)
  if a.impact_count>0:break
 print("NPC pair ",a.integrity()," ",b.integrity())
 check(a.integrity()<.99 and b.integrity()<.99,"NPC vs NPC damage both")
 traffic.set_density(0)
 check(traffic.active_count()==0 and a.collision_layer==0,"off clears pool collision")
 print("RECOVERY TRAFFIC FAILURES ",failures)
 quit(failures)
