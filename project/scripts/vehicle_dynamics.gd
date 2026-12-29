extends RefCounted
## Compact, fixed-step bicycle/traction model on the game's existing physical
## CharacterBody3D chassis. Velocity lives in WORLD space; yaw never simply
## rotates momentum. Four ground probes tune grip and the damped visual springs.
## Collision and gravity are resolved by move_and_slide, not terrain snapping.

const GRAVITY=9.81
const WHEELBASE=2.70
const TRACK=1.76
const WHEEL_RADIUS=.355
var world_velocity:Vector3=Vector3.ZERO
var lateral_speed:float=0.
var slip:float=0.
var slip_angle:float=0.
var yaw_rate:float=0.
var airborne:bool=false
var air_time:float=0.
var longest_air_time:float=0.
var contacts:int=0
var last_impact:float=0.
var last_impact_incoming:Vector3=Vector3.ZERO
var last_impact_velocity:Vector3=Vector3.ZERO
var last_impact_normal:Vector3=Vector3.ZERO
var impact_count:int=0
var last_landing:float=0.
var launch_count:int=0
var road_mu:float=.80
var wheel_contacts:Array=[]
var surface_type:String="asphalt"
var snow_coverage:float=0.
var ice_coverage:float=0.
var snow_layer_depth:float=0.
var snow_compression:float=0.
var snow_rolling_resistance:float=0.
var suspension_surface:float=0.

# Snow is a deformable support layer over the immutable hard collision mesh.
# Full chassis collision/gravity stays hard-surface based. Only suspension,
# contact positions, tyre grip and snow resistance use this small layer.
func _snow_depth_at(g,x:float,z:float)->float:
 if "snow_depth" in g.level and g.level.snow_depth!=null:
  return clampf(g.level.snow_depth.height_offset_at(x,z),0.,.24)
 return 0.

func _snow_compaction_at(g,x:float,z:float)->float:
 if "snow_depth" in g.level and g.level.snow_depth!=null:
  return clampf(g.level.snow_depth.compression_at(x,z),0.,1.)
 return 0.

func _wheel_height(g,x:float,z:float,include_snow:bool=true)->float:
 var hard:float=g.level.wheel_ground_at(x,z)
 return hard+_snow_depth_at(g,x,z) if include_snow else hard
const WHEEL_OFFSETS=[Vector3(-TRACK*.5,.396,-1.34),Vector3(TRACK*.5,.396,-1.34),Vector3(-TRACK*.5,.396,1.36),Vector3(TRACK*.5,.396,1.36)]

func _winter_sample(g,p:Vector3)->Vector4:
 if g.level.has_method("snow_sample_at"):return g.level.snow_sample_at(p.x,p.z)
 return Vector4.ZERO

func _surface_info(base:float,mask:Vector4,compression:float=0.)->Dictionary:
 var cover=smoothstep(.16,.62,mask.x)
 var ice=smoothstep(.43,.75,mask.y)*(1.-cover)
 var wet=smoothstep(.18,.48,mask.y)*(1.-ice)*(1.-cover)
 var base_mu=clampf(lerpf(.43,.97,(base-.62)/.38),.34,.97)
 var mu=lerpf(base_mu,base_mu*.81,wet)
 # Compacted snow rolls easier but is marginally slicker than fresh snow.
 mu=lerpf(mu,lerpf(.49,.43,compression),cover)
 mu=lerpf(mu,.235,ice)
 var label="asphalt" if base>.93 else ("gravel" if base>.64 else "mud")
 if cover>.44:label="snow"
 elif ice>.35:label="ice"
 elif wet>.33:label="wet"
 return {"grip":mu,"coverage":cover,"ice":ice,"surface":label}

func _winter_grip(g,base:float)->float:
 var grip=0.;var snow=0.;var ice=0.;var depth=0.;var compression=0.;var drag=0.;var labels={}
 var basis:Basis=g.car.global_basis
 for offset in WHEEL_OFFSETS:
  var p:Vector3=g.car.global_position+basis*offset
  var comp=_snow_compaction_at(g,p.x,p.z)
  var layer=_snow_depth_at(g,p.x,p.z)
  var info=_surface_info(base,_winter_sample(g,p),comp)
  depth+=layer;compression+=comp
  # Extra snow resistance only where the actual deformable layer exists.
  drag+=layer*float(info.coverage)*lerpf(2.4,.85,comp)
  grip+=float(info.grip);snow+=float(info.coverage);ice+=float(info.ice)
  labels[info.surface]=labels.get(info.surface,0)+1
 snow_coverage=snow*.25;ice_coverage=ice*.25
 snow_layer_depth=depth*.25;snow_compression=compression*.25;snow_rolling_resistance=drag*.25
 surface_type="asphalt" if base>.93 else ("gravel" if base>.64 else "mud")
 if snow_coverage>.35:surface_type="snow"
 elif ice_coverage>.28:surface_type="ice"
 elif labels.get("wet",0)>=2:surface_type="wet"
 return grip*.25
var ground_rise:float=0.
var pitch_rate:float=0.
var roll_rate:float=0.
var ride_rate:float=0.
var last_position:Vector3=Vector3.ZERO
var last_speed:float=0.
var initialized:bool=false

func reset(g,initial_speed:float=0.) -> void:
 var heading:Vector3=-g.car.global_basis.z
 heading.y=0.;heading=heading.normalized()
 world_velocity=heading*initial_speed
 g.car.velocity=world_velocity
 g.car.floor_snap_length=.16
 g.speed=initial_speed
 g.steering=0.
 lateral_speed=0.;slip=0.;slip_angle=0.;yaw_rate=0.;airborne=false
 air_time=0.;longest_air_time=0.;contacts=0.;last_impact=0.;impact_count=0;last_landing=0.;launch_count=0
 last_impact_incoming=Vector3.ZERO;last_impact_velocity=Vector3.ZERO;last_impact_normal=Vector3.ZERO
 ground_rise=0.;pitch_rate=0.;roll_rate=0.;ride_rate=0.;wheel_contacts.clear();snow_layer_depth=0.;snow_compression=0.;snow_rolling_resistance=0.;suspension_surface=0.
 last_position=g.car.global_position;last_speed=initial_speed;initialized=true

func _probe(g,offset:Vector3=Vector3.ZERO,include_snow:bool=true)->Array:
 var p:Vector3=g.car.global_position+offset
 var basis:Basis=g.car.global_basis
 var fl:Vector3=p+basis*Vector3(-TRACK*.5,0,-1.34)
 var fr:Vector3=p+basis*Vector3(TRACK*.5,0,-1.34)
 var rl:Vector3=p+basis*Vector3(-TRACK*.5,0,1.36)
 var rr:Vector3=p+basis*Vector3(TRACK*.5,0,1.36)
 return [_wheel_height(g,fl.x,fl.z,include_snow),_wheel_height(g,fr.x,fr.z,include_snow),_wheel_height(g,rl.x,rl.z,include_snow),_wheel_height(g,rr.x,rr.z,include_snow)]

func _mean(h:Array)->float:return (float(h[0])+float(h[1])+float(h[2])+float(h[3]))*.25

func _spring_pose(g,dt:float,h:Array,grounded:bool,long_force:float,side_force:float)->void:
 var target_y=-.035
 var target_pitch:float=g.visual.rotation.x
 var target_roll:float=g.visual.rotation.z
 if grounded:
  suspension_surface=_mean(h)
  # Retain exactly the old spring travel on hard ground; allow the body
  # to rise over the real small snow thickness without moving its collider.
  target_y=clampf(suspension_surface-g.car.global_position.y-.035,-.27,.065+snow_layer_depth)
  target_pitch=atan2((float(h[0])+float(h[1])-float(h[2])-float(h[3]))*.5,WHEELBASE)
  target_roll=atan2((float(h[1])+float(h[3])-float(h[0])-float(h[2]))*.5,TRACK)
  # Acceleration moves the sprung mass rearwards, braking pitches it forwards.
  if g.has_method("vehicle_wheel_present"):
   var no_fl=0. if g.vehicle_wheel_present(0) else 1.
   var no_fr=0. if g.vehicle_wheel_present(1) else 1.
   var no_rl=0. if g.vehicle_wheel_present(2) else 1.
   var no_rr=0. if g.vehicle_wheel_present(3) else 1.
   target_y-=.052*(no_fl+no_fr+no_rl+no_rr)
   target_pitch+=.095*(no_rl+no_rr-no_fl-no_fr)
   target_roll+=.11*(no_fr+no_rr-no_fl-no_rl)
  target_pitch+=clampf(long_force*.009,-.14,.085)
  target_roll+=clampf(side_force*.012,-.19,.19)
  pitch_rate+=((target_pitch-g.visual.rotation.x)*76.-pitch_rate*13.)*dt
  roll_rate+=((target_roll-g.visual.rotation.z)*72.-roll_rate*12.)*dt
 else:
  # No terrain pose imposed on a flying chassis. Springs extend, existing
  # angular motion decays slowly until tyre contact returns.
  target_y=.035
  pitch_rate*=exp(-dt*1.1);roll_rate*=exp(-dt*1.1)
 ride_rate+=((target_y-g.visual.position.y)*104.-ride_rate*17.)*dt
 g.visual.position.y=clampf(g.visual.position.y+ride_rate*dt,-.36,.10+snow_layer_depth)
 g.visual.rotation.x=clampf(g.visual.rotation.x+pitch_rate*dt,-.82,.82)
 g.visual.rotation.z=clampf(g.visual.rotation.z+roll_rate*dt,-1.10,1.10)
 contacts=0
 wheel_contacts.clear()
 for i in 4:
  var wheel:Vector3=g.visual.to_global(WHEEL_OFFSETS[i])
  var terrain_y:float=g.level.wheel_ground_at(wheel.x,wheel.z)
  var depth:float=_snow_depth_at(g,wheel.x,wheel.z)
  var compression:float=_snow_compaction_at(g,wheel.x,wheel.z)
  var floor_y:float=terrain_y+depth
  var pos=Vector3(wheel.x,floor_y,wheel.z)
  var touches=grounded and not airborne and wheel.y-WHEEL_RADIUS-floor_y<.24
  if g.has_method("vehicle_wheel_present") and not g.vehicle_wheel_present(i):touches=false
  elif i==0 and "fixed" in g and not g.fixed.get("wheel",true):touches=false
  if touches:contacts+=1
  var base:float=float(g.level.road_at(pos))
  var info=_surface_info(base,_winter_sample(g,pos),compression)
  wheel_contacts.append({"position":pos,"grounded":touches,"surface":info.surface,"coverage":info.coverage,"ice":info.ice,"slip":slip,"grip":info.grip,"terrain_y":terrain_y,"snow_depth":depth,"compression":compression})

func step(g,dt:float,gas:float,turn:float,brake:bool)->void:
 if not initialized or g.car.global_position.distance_to(last_position)>2.0 or absf(float(g.speed)-last_speed)>.06:
  reset(g,float(g.speed))
 g.sample_t-=dt
 if g.sample_t<=0.:
  g.sample_t=.12;g.road=g.level.road_at(g.car.global_position)
 # Legacy road_at values: asphalt 1.0, gravel .85, grass/dirt .62.
 var road_value:float=clampf(float(g.road),.45,1.0)
 road_mu=_winter_grip(g,road_value)
 var h0:Array=_probe(g)
 # Hard collider controls launch/contact classification. Snow can alter
 # wheel support and attitude but cannot falsely launch from a stamp edge.
 var hard_h0:Array=_probe(g,Vector3.ZERO,false)
 var avg0:float=_mean(hard_h0)
 var at_ground:bool=g.car.is_on_floor()
 if not airborne and not at_ground and absf(g.car.global_position.y-avg0)<.14 and world_velocity.y<=.1:
  at_ground=true
 var horizontal:Vector3=Vector3(world_velocity.x,0.,world_velocity.z)
 var forward:Vector3=-g.car.global_basis.z;forward.y=0.;forward=forward.normalized()
 var right:Vector3=g.car.global_basis.x;right.y=0.;right=right.normalized()
 var longitudinal:float=horizontal.dot(forward)
 var side:float=horizontal.dot(right)
 var old_long:float=longitudinal
 var old_horizontal:Vector3=horizontal
 var vmag:float=horizontal.length()
 var damage_drive:float=g.vehicle_damage_drive_factor() if g.has_method("vehicle_damage_drive_factor") else 1.
 var damage_grip:float=g.vehicle_damage_grip_factor() if g.has_method("vehicle_damage_grip_factor") else 1.
 var steer_integrity:float=g.vehicle_damage_steering_factor() if g.has_method("vehicle_damage_steering_factor") else 1.
 var steer_bias:float=g.vehicle_damage_steering_pull() if g.has_method("vehicle_damage_steering_pull") else 0.
 turn=clampf(turn,-1.,1.) if is_finite(turn) else 0.
 if absf(turn)<.0001:turn=0.
 var requested_steer:float=turn*lerpf(.53,.235,clampf(vmag/20.,0.,1.))*steer_integrity
 if vmag>.35:requested_steer+=steer_bias
 g.steering=move_toward(float(g.steering) if is_finite(float(g.steering)) else 0.,clampf(requested_steer,-.58,.58),dt*1.9)
 if absf(g.steering)<.000001:g.steering=0.
 if at_ground:
  var health_factor:float=.4+.6*float(g.health)/100.
  var drive_force:float=(gas*(6.4 if gas>=0. else 4.1)*road_value*health_factor*damage_drive) if g.running else 0.
  var braking:bool=gas*longitudinal<-.06
  if braking:drive_force=gas*minf(13.8,road_mu*GRAVITY*1.50)
  elif snow_coverage>.05 or ice_coverage>.05:drive_force=clampf(drive_force,-road_mu*GRAVITY*.9,road_mu*GRAVITY*.9)
  # Reverse gear cannot propel faster than its normal cap, but a rotating
  # or rebounding chassis may already carry faster backwards momentum.
  # Such momentum coasts down by the same physical drag/braking, never snaps.
  if longitudinal<-5.7 and gas<0. and not braking:drive_force=0.
  # Tire rolling resistance is small under load; neutral coasts naturally.
  var resistance:float=(.40+absf(longitudinal)*.043) if absf(gas)>.01 and g.running else (1.30+absf(longitudinal)*.10)
  resistance+=snow_rolling_resistance
  longitudinal+=drive_force*dt
  longitudinal=move_toward(longitudinal,0.,resistance*dt)
  # Gravity acting along the local road grade; no height correction of chassis.
  var grade:float=(float(h0[0])+float(h0[1])-float(h0[2])-float(h0[3]))*.5/WHEELBASE
  if vmag>.30 or absf(gas)>.01:
   longitudinal+=clampf(-GRAVITY*grade,-3.3,3.3)*dt
  if brake:
   var winter_brake=lerpf(1.,.48,maxf(ice_coverage,snow_coverage*.65))
   longitudinal=move_toward(longitudinal,0.,(7.5+road_mu*7.0)*winter_brake*dt)
  longitudinal=clampf(longitudinal,minf(-5.7,old_long),22.5*road_value)
  horizontal=forward*longitudinal+right*side
  # Bicycle yaw target, limited by available tyre friction at speed. Rear
  # handbrake lowers lateral traction and promotes oversteer instead of a snap.
  var target_yaw:float=longitudinal/WHEELBASE*tan(float(g.steering))
  if brake and vmag>4.0:target_yaw*=1.24
  var yaw_cap:float=3.0 if vmag<4. else maxf(.64,road_mu*GRAVITY/maxf(vmag,3.)*1.45)
  if brake and vmag>4.:yaw_cap=maxf(yaw_cap,1.25)
  target_yaw=clampf(target_yaw,-yaw_cap,yaw_cap)
  yaw_rate=lerpf(yaw_rate,target_yaw,minf(1.,dt*(15. if vmag<7. else 7.5)))
 else:
  # No powered acceleration or artificial steering in the air.
  horizontal*=exp(-dt*.035)
  yaw_rate*=exp(-dt*.7)
 g.car.rotate_y(yaw_rate*dt)
 forward=-g.car.global_basis.z;forward.y=0.;forward=forward.normalized()
 right=g.car.global_basis.x;right.y=0.;right=right.normalized()
 longitudinal=horizontal.dot(forward);side=horizontal.dot(right)
 if at_ground:
  # Finite lateral impulse means momentum can exceed tyre grip. A high-speed
  # turn, loose gravel, or locked rear wheels thus develops measurable slip.
  var grip:float=road_mu*GRAVITY*damage_grip*(.26 if brake and vmag>3.8 else 1.12)
  if vmag<3.0 and not brake:grip*=1.35
  var side_target:float=move_toward(side,0.,grip*dt)
  var decay:float=lerpf(7.,13.,road_mu)*(0.50 if brake and vmag>3.8 else 1.)
  side=lerpf(side,side_target,minf(1.,dt*decay*5.))
  horizontal=forward*longitudinal+right*side
 # Vertical velocity is independent of planar yaw and is carried off crests.
 # Probe ahead to decide when the road falls away faster than the body rises.
 # move_and_slide resolves contact; never assign car.position.y from the road.
 var vertical:float=world_velocity.y
 var takeoff:bool=false
 if at_ground:
  var ahead_sec:float=.085
  var next_h:Array=_probe(g,horizontal*ahead_sec,false)
  var next_rise:float=(_mean(next_h)-avg0)/ahead_sec
  takeoff=vmag>5.5 and ground_rise>.65 and next_rise<ground_rise-.65
  if takeoff:
   vertical=clampf(ground_rise,.70,7.0)-GRAVITY*dt
   g.car.floor_snap_length=0.
  else:
   # Small contact preload permits driving up real slopes; low-speed snap
   # helps garage floor seams, but is deliberately absent during launches.
   vertical=-maxf(.42,GRAVITY*dt)
   g.car.floor_snap_length=.15 if vmag<4. else .055
 else:
  vertical-=GRAVITY*dt
  g.car.floor_snap_length=0.
 var incoming:Vector3=Vector3(horizontal.x,vertical,horizontal.z)
 var old_y:float=g.car.global_position.y
 g.car.velocity=incoming
 g.car.move_and_slide()
 var on_floor:bool=g.car.is_on_floor()
 var measured_rise:float=(g.car.global_position.y-old_y)/maxf(dt,.0001)
 var post:Vector3=Vector3(g.car.velocity.x,0.,g.car.velocity.z)
 # CharacterBody may slide vertically along an incline. Preserve that
 # movement's planar direction; vertical motion stores actual ballistic speed.
 var wall_hit:bool=false
 for i in g.car.get_slide_collision_count():
  var c:KinematicCollision3D=g.car.get_slide_collision(i)
  var raw_n:Vector3=c.get_normal()
  if absf(raw_n.y)>.58:continue
  var normal:Vector3=Vector3(raw_n.x,0.,raw_n.z).normalized()
  if normal.length_squared()<.2:continue
  var v:Vector3=horizontal if not wall_hit else post
  var collider=c.get_collider()
  if collider!=null and collider.has_method("receive_player_impact") and g.traffic!=null:
   post=g.traffic.player_collision(collider,c.get_position(),normal,v)
   wall_hit=true
   continue
  var inward:float=maxf(0.,-v.dot(normal))
  if inward<.16:continue
  wall_hit=true
  # Impulse per unit mass with a small restitution and tangential loss. The
  # glancing component deliberately survives; no speed=0 shortcut on impact.
  var restitution:float=.12 if inward>1.8 else 0.
  var tangent:Vector3=v+normal*inward
  post=tangent*(1.-clampf(inward*.025,.045,.30))+normal*inward*restitution
  var arm:Vector3=c.get_position()-g.car.global_position;arm.y=0.
  yaw_rate+=clampf(arm.cross(normal*inward).y*.13,-1.25,1.25)
  roll_rate+=clampf(normal.dot(right)*inward*.095,-1.25,1.25)
  pitch_rate+=clampf(-normal.dot(forward)*inward*.070,-1.1,1.1)
  last_impact=inward*(1.+restitution);last_impact_incoming=v
  last_impact_velocity=post;last_impact_normal=normal;impact_count+=1
  if inward>3.8 and g.impact_t<=0.:
   g.health=maxf(0.,float(g.health)-inward*1.8);g.impact_t=1.
   var damage_note:String=""
   if g.has_method("on_vehicle_impact"):damage_note=g.on_vehicle_impact(c.get_position(),raw_n,inward,last_impact,v,false)
   g.sound("thud");g.ui.say(("Удар! "+damage_note+" · " if not damage_note.is_empty() else "Удар! ")+"Состояние %d%%"%int(g.health))
 # Avoid microscopic slope-slide creep after the handbrake at rest.
 if on_floor and brake and post.length()<.22:post=Vector3.ZERO
 if on_floor and not airborne:
  ground_rise=lerpf(ground_rise,clampf(measured_rise,-7.,7.),minf(1.,dt*12.))
 if not on_floor:
  if not airborne:
   launch_count+=1;air_time=0.
  airborne=true;air_time+=dt;longest_air_time=maxf(longest_air_time,air_time)
  vertical=g.car.velocity.y
  # Some slope collisions can alter the y component while not classified as
  # floor. Use actual resulting motion, not a fabricated ground height.
 else:
  if airborne:
   # The rise estimate belonged to the previous terrain contact. Discard
   # it on touchdown to prevent a false second launch on a flat road.
   ground_rise=0.
   last_landing=maxf(0.,-incoming.y)
   longest_air_time=maxf(longest_air_time,air_time)
   ride_rate-=clampf(last_landing*.085,0.,.70)
   if last_landing>7.5 and g.impact_t<=0.:
    g.health=maxf(0.,float(g.health)-(last_landing-7.5)*2.5);g.impact_t=.7;g.sound("thud")
    if g.has_method("on_vehicle_impact"):
     g.on_vehicle_impact(g.car.global_position+Vector3.DOWN*.02,Vector3.UP,last_landing,last_landing,incoming,true)
  airborne=false;air_time=0.
  vertical=0.
  if takeoff:ground_rise=maxf(ground_rise,measured_rise)
 world_velocity=Vector3(post.x,vertical,post.z)
 g.car.velocity=world_velocity
 forward=-g.car.global_basis.z;forward.y=0.;forward=forward.normalized()
 right=g.car.global_basis.x;right.y=0.;right=right.normalized()
 g.speed=post.dot(forward);lateral_speed=post.dot(right)
 slip=absf(lateral_speed);slip_angle=atan2(lateral_speed,maxf(absf(float(g.speed)),.2))
 var h1:Array=_probe(g)
 var drive_acc:float=(float(g.speed)-old_long)/maxf(dt,.0001)
 var lateral_acc:float=(post-old_horizontal).dot(right)/maxf(dt,.0001)
 _spring_pose(g,dt,h1,on_floor,clampf(drive_acc,-18.,10.),clampf(lateral_acc,-16.,16.))
 last_position=g.car.global_position;last_speed=float(g.speed)
