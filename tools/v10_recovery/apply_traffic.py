import sys,pathlib,shutil
root=pathlib.Path(sys.argv[1]); scripts=root/'scripts'; here=pathlib.Path(__file__).parent
for name in ['traffic_manager.gd','traffic_car.gd']:shutil.copy2(here/name,scripts/name)
def replace_once(s,a,b):
 if s.count(a)!=1:raise RuntimeError('anchor mismatch: '+a[:120])
 return s.replace(a,b,1)
p=scripts/'game.gd';s=p.read_text()
if 'var traffic_parked_motion' not in s:
 s=s.replace('car.collision_mask=1\n','car.collision_mask=1|16\n')
 s=replace_once(s,'var graphics\n','var graphics\nvar traffic\nvar traffic_parked_motion=Vector3.ZERO\n')
 s=replace_once(s,' graphics=GRAPHICS.new();graphics.setup(self)',' traffic=preload("res://scripts/traffic_manager.gd").new();add_child(traffic);traffic.setup(self)\n graphics=GRAPHICS.new();graphics.setup(self)\n if graphics.has_method("apply_traffic"):graphics.apply_traffic()')
 s=replace_once(s,'func reset_state():\n','func reset_state():\n traffic_parked_motion=Vector3.ZERO\n if traffic!=null:traffic.reset()\n')
 s=replace_once(s,'  if not car.is_on_floor():car.velocity.y-=18*dt;car.move_and_slide()','''  if traffic_parked_motion.length_squared()>.01:
   car.velocity=traffic_parked_motion+Vector3.UP*(-1. if car.is_on_floor() else car.velocity.y-18.*dt)
   car.move_and_slide()
   traffic_parked_motion=Vector3(car.velocity.x,0.,car.velocity.z).move_toward(Vector3.ZERO,dt*3.)
  elif not car.is_on_floor():car.velocity.y-=18*dt;car.move_and_slide()''')
 s=replace_once(s,' animate_cabin(dt)\nfunc partname',' animate_cabin(dt)\n if traffic!=null:traffic.tick(dt)\nfunc partname')
 anchor='func on_vehicle_impact('
 i=s.index(anchor)
 s=s[:i]+'''func set_traffic_density(n:int)->void:
 if traffic!=null:traffic.set_density(n)
func traffic_player_impact(point:Vector3,direction:Vector3,closing:float,impulse:float,incoming:Vector3,post:Vector3)->void:
 if driving:
  vehicle.world_velocity=Vector3(post.x,vehicle.world_velocity.y,post.z)
  car.velocity=vehicle.world_velocity
  speed=post.dot(-car.global_basis.z)
  vehicle.last_speed=speed;vehicle.last_position=car.global_position
 else:traffic_parked_motion=Vector3(post.x,0.,post.z)
 if impact_t<=0. and closing>3.8:
  impact_t=1.;health=maxf(0.,health-closing*1.65)
  var note=on_vehicle_impact(point,direction,closing,impulse,incoming,false)
  sound("thud")
  if ui!=null:ui.say("Столкновение! "+note+" · "+str(int(health))+"%")
'''+s[i:]
 p.write_text(s)
p=scripts/'vehicle_dynamics.gd';s=p.read_text()
if 'g.traffic.player_collision' not in s:
 anchor='  var inward:float=maxf(0.,-v.dot(normal))'
 s=replace_once(s,anchor,'''  var collider=c.get_collider()
  if collider!=null and collider.has_method("receive_player_impact") and g.traffic!=null:
   post=g.traffic.player_collision(collider,c.get_position(),normal,v)
   wall_hit=true
   continue
'''+anchor)
 p.write_text(s)
print('Traffic integrated:',root)
