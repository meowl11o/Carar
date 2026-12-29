extends Node3D
const NPC=preload("res://scripts/traffic_car.gd")
var game
var density=0
var cars:Array=[]
var pool:Array=[]
var model_sequence:int=0
var spawn_count=0
var despawn_count=0
var collision_count=0
var route_length=0.
var route:Array[Vector3]=[]
var lengths:Array[float]=[]
var test_mode_suspend_spawns=false
var spawn_timer=.8
var pair_frames={}
func setup(g)->void:
 game=g
 for p in game.level.routes[1][0]:
  var v:Vector3
  if p is Array:
   v=Vector3(float(p[0]),0.,float(p[1] if p.size()==2 else p[2]))
  elif p is Vector3:v=p
  elif p is Dictionary:v=Vector3(float(p.get("x",0)),0.,float(p.get("z",0)))
  else:continue
  if not route.is_empty():route_length+=route.back().distance_to(v)
  route.append(v);lengths.append(route_length)
func sample(s:float,direction:int)->Dictionary:
 if route.size()<2:return {"position":Vector3.ZERO,"forward":Vector3.FORWARD,"yaw":0.}
 s=clampf(s,0.,route_length)
 var i=0
 while i<route.size()-2 and lengths[i+1]<s:i+=1
 var a=route[i];var b=route[i+1]
 var f=(b-a).normalized()*float(direction)
 var pos=a.lerp(b,clampf((s-lengths[i])/maxf(.001,lengths[i+1]-lengths[i]),0.,1.))
 pos+=f.cross(Vector3.UP)*1.368
 pos.y=game.level.wheel_ground_at(pos.x,pos.z)+.09
 return {"position":pos,"forward":f,"yaw":atan2(-f.x,-f.z)}
func project_progress(p:Vector3,_hint:float=-1.)->float:
 p.y=0.
 var best=INF
 var s=0.
 for i in route.size()-1:
  var a=route[i];var b=route[i+1];var v=b-a
  var t=clampf((p-a).dot(v)/maxf(v.length_squared(),.001),0.,1.)
  var d=p.distance_squared_to(a+v*t)
  if d<best:best=d;s=lerpf(lengths[i],lengths[i+1],t)
 return s
func active_count()->int:return cars.size()
func reset()->void:
 for c in cars:
  c.deactivate();pool.append(c)
 cars.clear();pair_frames.clear();spawn_timer=.8
func set_density(n:int)->void:
 n=clampi(n,0,3)
 if n==density:
  if n==0 and not cars.is_empty():reset()
  return
 density=n
 if n==0:reset()
func _focus()->Vector3:return game.car.global_position if game.driving else game.player.global_position
func _visible(p:Vector3)->bool:
 var camera=get_viewport().get_camera_3d()
 return camera!=null and not camera.is_position_behind(p) and camera.is_position_in_frustum(p)
func _spawn(p:Vector3,yaw:float,speed:float,follow:bool,s:float,d:int,owned:bool):
 var c
 if pool.is_empty():
  c=NPC.new();add_child(c);c.setup(self)
 else:c=pool.pop_back()
 c.activate(p,yaw,speed,follow,s,d,owned);cars.append(c);spawn_count+=1
 return c
func spawn_test_car(p:Vector3,yaw:float=0.,speed:float=0.,autonomous:bool=false):
 return _spawn(p,yaw,speed,autonomous,project_progress(p),1,true)
func _remove(c)->void:
 cars.erase(c);c.deactivate();pool.append(c);despawn_count+=1
func _safe(p:Vector3,yaw:float)->bool:
 var focus=_focus()
 var dist=p.distance_to(focus)
 if dist<35. or dist>155. or p.distance_to(game.car.global_position)<25.:return false
 if dist<120. and _visible(p+Vector3.UP):return false
 for c in cars:
  if p.distance_to(c.global_position)<11.:return false
 var shape=BoxShape3D.new();shape.size=Vector3(1.84,1.12,4.3)
 var query=PhysicsShapeQueryParameters3D.new();query.shape=shape;query.transform=Transform3D(Basis(Vector3.UP,yaw),p+Vector3.UP*.82);query.collision_mask=1|2|4|16
 return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func _spawn_one()->bool:
 if route_length<10.:return false
 var center=project_progress(_focus())
 for i in 28:
  var s=clampf(center+randf_range(-155.,155.),5.,route_length-5.)
  var d=1 if randf()<.5 else -1
  var q=sample(s,d)
  if _safe(q.position,q.yaw):
   _spawn(q.position,q.yaw,randf_range(6.,9.),true,s,d,false)
   return true
 return false
func tick(dt:float)->void:
 for c in cars.duplicate():
  if not is_instance_valid(c):cars.erase(c);continue
  var far=c.global_position.distance_to(_focus())
  if not c.qa_owned and (far>235. or (far>95. and not _visible(c.global_position) and (cars.size()>[0,4,7,10][density] or c.integrity()<.16 or c.progress<3.1 or c.progress>route_length-3.1))):
   _remove(c);continue
  c.tick_ai(dt)
 spawn_timer-=dt
 if density>0 and not test_mode_suspend_spawns and spawn_timer<=0. and cars.size()<[0,4,7,10][density]:
  spawn_timer=.65
  _spawn_one()
func _claim(a,b)->bool:
 var key=str(mini(a.get_instance_id(),b.get_instance_id()))+":"+str(maxi(a.get_instance_id(),b.get_instance_id()))
 var frame=Engine.get_physics_frames()
 if pair_frames.get(key,-1)==frame:return false
 if pair_frames.size()>100:pair_frames.clear()
 pair_frames[key]=frame;return true
func player_velocity()->Vector3:
 return game.vehicle.world_velocity if game.driving else game.traffic_parked_motion
func player_collision(npc,point:Vector3,normal:Vector3,incoming:Vector3)->Vector3:
 normal.y=0.;normal=normal.normalized() # NPC toward player
 var nv:Vector3=npc.horizontal_velocity
 var closing=maxf(0.,(nv-incoming).dot(normal))
 if closing<.3:return incoming
 if not _claim(npc,game.car):return player_velocity()
 var impulse=closing*.56
 npc.horizontal_velocity=nv-normal*impulse
 var post=incoming+normal*impulse
 if closing>3.8:
  npc.damage_at(point,-normal,closing,incoming)
  game.traffic_player_impact(point,normal,closing,impulse,nv,post)
  collision_count+=1
 return post
func npc_collision(a,b,point:Vector3,n:Vector3,incoming:Vector3)->void:
 var bv:Vector3=b.horizontal_velocity
 var closing=maxf(0.,(bv-incoming).dot(n))
 if closing<.3 or not _claim(a,b):return
 var impulse=closing*.56
 a.horizontal_velocity=incoming+n*impulse;b.horizontal_velocity=bv-n*impulse
 if closing>3.8:
  a.damage_at(point,-n,closing,bv);b.damage_at(point,n,closing,incoming);collision_count+=1
