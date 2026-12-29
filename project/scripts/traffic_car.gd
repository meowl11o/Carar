extends CharacterBody3D
var manager
var visual
var horizontal_velocity=Vector3.ZERO
var autonomous=true
var progress=0.
var lane=1
var target_speed=0.
var obstacle_distance=999.
var cruise_speed=10.
var qa_owned=false
var active=false
var distance_travelled=0.
var impact_count=0
var last_impact_zone=""
var last_impact_speed=0.
var impact_lock=0.
var probe_t=0.
var pair_frames={}
var collider:CollisionShape3D
func setup(owner_manager)->void:
 manager=owner_manager
 floor_snap_length=.40
 floor_max_angle=deg_to_rad(50.)
 collider=CollisionShape3D.new()
 var shape=BoxShape3D.new();shape.size=Vector3(1.66,1.30,4.18)
 collider.shape=shape;collider.position.y=.66;add_child(collider)
 visual=preload("res://scripts/traffic_visual.gd").new();add_child(visual)
 var colors=[Color("#72766b"),Color("#385d75"),Color("#9a553b"),Color("#b9b4a1"),Color("#514f58")]
 visual.setup(colors[randi_range(0,colors.size()-1)],owner_manager.model_sequence%3)
 owner_manager.model_sequence+=1
 shape.size=visual.body_dimensions;collider.position=visual.collision_center
 deactivate()
func activate(p:Vector3,yaw:float,v:float,follow:bool,s:float,d:int,owned:bool)->void:
 position=p;rotation=Vector3(0,yaw,0)
 visual.reset();horizontal_velocity=-global_basis.z*v;velocity=horizontal_velocity
 autonomous=follow;progress=s;lane=d;qa_owned=owned
 cruise_speed=randf_range(8.,12.6)
 impact_lock=0.;probe_t=0.;obstacle_distance=999.;target_speed=v;distance_travelled=0.
 impact_count=0;last_impact_zone="";last_impact_speed=0.;pair_frames.clear()
 collision_layer=1|16;collision_mask=1|2|4|16;visible=true;active=true
func deactivate()->void:
 active=false;visible=false;collision_layer=0;collision_mask=0;velocity=Vector3.ZERO;horizontal_velocity=Vector3.ZERO
 if visual!=null:visual.reset()
func integrity()->float:return float(visual.integrity)
func _forward()->Vector3:return -global_basis.z
func _probe()->float:
 var best=999.
 var forward=_forward()
 for off in [-.60,0.,.60]:
  var origin=global_position+forward*2.15+global_basis.x*off+Vector3.UP*.72
  var q=PhysicsRayQueryParameters3D.create(origin,origin+forward*22.,1|2|4|16,[get_rid()])
  var hit=get_world_3d().direct_space_state.intersect_ray(q)
  if not hit.is_empty():best=minf(best,origin.distance_to(hit.position))
 return best
func receive_player_impact(point:Vector3,direction:Vector3,inward:float,impulse:float,incoming:Vector3)->void:
 if not active:return
 manager.player_collision(self,point,-direction,incoming)
func damage_at(point:Vector3,direction:Vector3,closing:float,incoming:Vector3)->void:
 if closing<3.8 or impact_lock>.42:return
 var severity=clampf((closing-3.8)/25.,.04,1.)
 var r:Dictionary=visual.impact(point,direction,severity,incoming)
 last_impact_zone=str(r.get("zone",""));last_impact_speed=closing
 impact_count+=1;impact_lock=.9
func tick_ai(dt:float)->void:
 if not active:return
 impact_lock=maxf(0.,impact_lock-dt)
 var steer=0.
 var v=horizontal_velocity.length()
 if autonomous:
  progress=manager.project_progress(global_position,progress)
  var next=manager.sample(progress+float(lane)*maxf(5.,v*.8),lane)
  var aim:Vector3=next.position-global_position;aim.y=0.
  var desired=atan2(-aim.x,-aim.z) if aim.length_squared()>.01 else rotation.y
  steer=clampf(wrapf(desired-rotation.y,-PI,PI),-.65,.65)
  if impact_lock<=.4:rotation.y+=steer*minf(1.,dt*2.3)
  probe_t-=dt
  if probe_t<=0.:probe_t=.083;obstacle_distance=_probe()
  var remaining=manager.route_length-progress if lane==1 else progress
  target_speed=cruise_speed*lerpf(.25,1.,integrity())*(1.-absf(steer)*.45)
  var surface=manager.game.level.surface_at(global_position.x,global_position.z)
  if surface in ["snow","ice"]:target_speed*=.75
  target_speed=minf(target_speed,minf(sqrt(maxf(0.,obstacle_distance-5.8)*4.),sqrt(maxf(0.,remaining-3.)*4.)))
  if integrity()<.16:target_speed=0.
  var wanted=_forward()*target_speed
  if impact_lock<.4:
   horizontal_velocity=horizontal_velocity.move_toward(wanted,dt*(5. if wanted.length()<v else 2.5))
  else:horizontal_velocity=horizontal_velocity.move_toward(Vector3.ZERO,dt*1.1)
 else:horizontal_velocity=horizontal_velocity.move_toward(Vector3.ZERO,dt*.35)
 var incoming=horizontal_velocity
 velocity=horizontal_velocity+Vector3.UP*(velocity.y-18.*dt if not is_on_floor() else -1.0)
 var old=global_position
 move_and_slide()
 distance_travelled+=Vector2(global_position.x-old.x,global_position.z-old.z).length()
 horizontal_velocity=Vector3(velocity.x,0.,velocity.z)
 for i in get_slide_collision_count():
  var c=get_slide_collision(i)
  var n=c.get_normal()
  if absf(n.y)>.58:continue
  n.y=0.;n=n.normalized()
  var other=c.get_collider()
  if other==manager.game.car:
   horizontal_velocity=incoming
   manager.player_collision(self,c.get_position(),-n,manager.player_velocity())
  elif other!=null and other.has_method("tick_ai"):
   manager.npc_collision(self,other,c.get_position(),n,incoming)
  else:
   var inward=maxf(0.,-incoming.dot(n))
   if inward>1.5:horizontal_velocity=(incoming+n*inward)*.8+n*inward*.12
   if inward>3.8:
    damage_at(c.get_position(),-n,inward,incoming);manager.collision_count+=1
 visual.animate_motion(horizontal_velocity.length(),steer,dt)
