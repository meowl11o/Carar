extends SceneTree
var failures=0
var checks=0
func _initialize():
 call_deferred("run")
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1
 print("DAMAGE_V10 ","PASS " if ok else "FAIL ",label)
func hit(g,qa,part:String,front:bool,right_side:bool)->bool:
 qa.settle(g,65.,-39.,1.839)
 var dir:Vector3=-g.car.global_basis.z if front else g.car.global_basis.z
 var right:Vector3=g.car.global_basis.x
 var p:Vector3=g.car.global_position+dir*7.+right*(.69 if right_side else -.69)
 var wall=qa.make_barrier(g,p,1.839,Vector3(.44,1.36,.40),"QA_"+part)
 await physics_frame
 g.impact_t=0.;g.sample_t=0.;g.reset_vehicle_motion(22. if front else -22.)
 var actual:bool=qa.collision_with(g,wall,105)
 wall.collision_layer=0;wall.queue_free()
 print("WHEEL_HIT ",part," ",g.damage.last_point," -> ",g.damage.detached_parts.keys())
 return actual
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 await physics_frame
 g.savepath="user://damage_v10_recovery_test.json"
 g.start_arcade()
 g.paused=true
 var qa=preload("res://scripts/arcade_regression.gd").new()
 var names=["wheel_fr","wheel_rl","wheel_rr"]
 check(names.all(func(n):return g.damage_mesh.get_part_names().has(n)),"original wheel GLB breakaway nodes registered")
 check(not g.damage_mesh.glass_overrides.is_empty(),"original glass shader found, instance material")
 for i in [0,2,1]:
  var part:String=names[i]
  var actual=await hit(g,qa,part,i==0,i!=1)
  check(actual,"real collision "+part)
  check(g.damage.detached_parts.has(part) and is_instance_valid(g.crash_debris.get(part)) and not g.damage_mesh.get_part_node(part).visible,"physical hidden originals and loose body "+part)
 check(g.damage.extra_wheel_losses()==3 and g.damage.grip_factor()<.5,"accumulated three wheel losses")
 qa.settle(g,65.,-39.,1.839)
 check(g.vehicle.contacts<=1,"missing wheels produce no contact")
 check(float(g.damage.glass_damage.front)>.3 and float(g.damage.glass_damage.rear)>.3,"front and rear glass damage")
 if not g.damage_mesh.glass_overrides.is_empty():
  var m:ShaderMaterial=g.damage_mesh.glass_overrides[0].material
  var v:Vector4=m.get_shader_parameter("crash_glass")
  check(v.x>.3 and v.y>.3,"actual runtime shader uniforms")
 var data:Dictionary=g.damage.state()
 g.damage.restore(data)
 check(g.damage.extra_wheel_losses()==3 and g.damage.glass_damage.front>.3,"damage/corner state restore")
 g.repair_crash_damage()
 check(g.damage.extra_wheel_losses()==0 and g.crash_debris.is_empty() and not g.damage.has_damage(),"repair clears wheels debris and damage")
 for part in names:check(g.damage_mesh.get_part_node(part).visible,"restored "+part)
 check(g.damage.light_factor("headlight_right")==1. and g.damage.glass_damage.front==0.,"light and glass restore")
 g.damage.restore({"schema":1,"engine":.1})
 check(g.damage.extra_wheel_losses()==0 and g.damage.glass_damage.front==0.,"legacy schema safe defaults")
 qa.cleanup_barriers()
 print("DAMAGE_V10_RESULT ",checks-failures,"/",checks," failures=",failures)
 g.shutdown(1 if failures>0 else 0)
