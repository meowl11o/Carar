extends RefCounted
## Localized, replayable collision damage for the upright kinematic chassis.
## Energy/force proxy is normal impact speed and impulse per unit mass, not
## fictitious soft-body force in newtons. Mesh dents are separate from collider.
const ZONES=["front","rear","left","right","roof","underbody"]
const MAX_EVENTS=256
const GLASS_ZONES=["front","rear","left","right"]
const EXTRA_WHEELS=["wheel_fr","wheel_rl","wheel_rr"]
const BREAKAWAY=["wheel_fr","wheel_rl","wheel_rr","front_bumper","rear_bumper","headlight_left","headlight_right","taillight_left","taillight_right"]
const CORNERS=["fl","fr","rl","rr"]
const BREAKAWAY_LABEL={"wheel_fr":"переднее правое колесо","wheel_rl":"заднее левое колесо","wheel_rr":"заднее правое колесо","front_bumper":"передний бампер","rear_bumper":"задний бампер","headlight_left":"левая фара","headlight_right":"правая фара","taillight_left":"левый задний фонарь","taillight_right":"правый задний фонарь"}
var glass_damage:Dictionary={}
var glass_centers:Dictionary={}
var glass_peak:Dictionary={}
var detached_parts:Dictionary={}
var corners:Dictionary={}
var part_stress:Dictionary={}
var zones:Dictionary={}
var events:Array=[]
var engine_damage:float=0.
var steering_damage:float=0.
var steering_pull:float=0.
var suspension_damage:float=0.
var radiator_damage:float=0.
var detached_wheel:bool=false
var detached_bonnet:bool=false
var last_zone:String=""
var last_severity:float=0.
var last_point:Vector3=Vector3.ZERO
var last_direction:Vector3=Vector3.ZERO
var mesh_controller=null
func _init()->void:
 _clear_data()
func _clear_data()->void:
 glass_damage.clear();glass_centers.clear();glass_peak.clear()
 for z in GLASS_ZONES:
  glass_damage[z]=0.;glass_centers[z]=Vector2.ZERO;glass_peak[z]=0.
 zones={}
 for zone in ZONES:zones[zone]=0.
 detached_parts.clear();part_stress.clear();corners.clear()
 for part in BREAKAWAY:part_stress[part]=0.
 for corner in CORNERS:corners[corner]=0.
 events.clear();engine_damage=0.;steering_damage=0.;steering_pull=0.;suspension_damage=0.;radiator_damage=0.
 detached_wheel=false;detached_bonnet=false;last_zone="";last_severity=0.;last_point=Vector3.ZERO;last_direction=Vector3.ZERO
func attach_mesh(controller)->void:
 mesh_controller=controller
 _replay_visual()
func clear()->void:
 _clear_data()
 _reset_visual()
func has_damage()->bool:
 return not events.is_empty() or not detached_parts.is_empty() or detached_wheel or detached_bonnet or engine_damage>.001 or steering_damage>.001 or suspension_damage>.001 or radiator_damage>.001
func extra_wheel_losses()->int:
 var n=0
 for part in EXTRA_WHEELS:
  if detached_parts.has(part):n+=1
 return n
func wheel_present(i:int)->bool:
 if i==0:return not detached_wheel
 return i>=1 and i<=3 and not detached_parts.has(EXTRA_WHEELS[i-1])
func light_factor(part:String)->float:
 if detached_parts.has(part):return 0.
 return clampf(1.-float(part_stress.get(part,0.))*.9,.26,1.)
func _sync_glass()->void:
 if is_instance_valid(mesh_controller) and mesh_controller.has_method("set_glass_damage"):
  mesh_controller.set_glass_damage(glass_damage,glass_centers)
func _glass_hit(zone:String,point:Vector3,severity:float)->void:
 var z=zone
 if z=="roof":z="front" if point.z<0. else "rear"
 if not z in GLASS_ZONES:return
 var s=severity*(.82 if z=="front" or z=="rear" else .70)
 glass_damage[z]=clampf(float(glass_damage[z])+s*(1.-float(glass_damage[z])*.23),0.,1.)
 if s>=float(glass_peak[z]):
  glass_peak[z]=s
  glass_centers[z]=Vector2(clampf(point.x,-.55,.55) if z=="front" or z=="rear" else clampf(point.z,-.55,1.30),clampf(point.y,1.12,1.43))
 _sync_glass()
func drive_factor()->float:
 return clampf((1.-engine_damage*.74)*(1.-maxf(float(corners.rl),float(corners.rr))*.14)*(.27 if detached_wheel else 1.)*pow(.60,extra_wheel_losses()),.12,1.)
func grip_factor()->float:
 return clampf((1.-suspension_damage*.52)*(1.-maxf(maxf(float(corners.fl),float(corners.fr)),maxf(float(corners.rl),float(corners.rr)))*.13)*(.46 if detached_wheel else 1.)*pow(.56,extra_wheel_losses()),.14,1.)
func steering_factor()->float:
 return clampf((1.-steering_damage*.40)*pow(.83,extra_wheel_losses()),.32,1.)
func pull_bias()->float:return clampf(steering_pull+(float(corners.rl)-float(corners.rr))*.035,-.14,.14)
func coolant_leak_rate()->float:return maxf(0.,radiator_damage-.24)*.027
func is_part_detached(part:String)->bool:return detached_parts.has(part)
func _stress_part(g,part:String,severity:float,inward:float,incoming:Vector3,direction:Vector3,factor:float,threshold:float)->bool:
 if part in detached_parts:return false
 part_stress[part]=clampf(float(part_stress[part])+severity*factor,0.,1.5)
 if inward<8.5 or float(part_stress[part])<threshold:return false
 # Only mark a physical panel detached when the authored mesh can actually be cloned.
 if not g.has_method("detach_crash_part"):return false
 if not g.detach_crash_part(part,incoming,direction,severity):return false
 detached_parts[part]=true
 _set_part_visual(part,true)
 return true
func _set_part_visual(part:String,on:bool)->void:
 if is_instance_valid(mesh_controller) and mesh_controller.has_method("set_part_detached"):mesh_controller.set_part_detached(part,on)
func _corner_damage(corner:String,severity:float)->void:
 var old=float(corners[corner]);corners[corner]=clampf(old+severity*(1.-old*.35),0.,1.)
func note_part_fit(k:String)->void:
 if k=="wheel":detached_wheel=false
func _v3(a:Variant,fallback:Vector3)->Vector3:
 if not a is Array or a.size()!=3:return fallback
 if not (a[0] is int or a[0] is float) or not (a[1] is int or a[1] is float) or not (a[2] is int or a[2] is float):return fallback
 var v=Vector3(float(a[0]),float(a[1]),float(a[2]))
 return v if v.is_finite() else fallback
func _arr(v:Vector3)->Array:return [v.x,v.y,v.z]
func _bounded(v:Variant,lo:float,hi:float)->float:
 if not (v is float or v is int):return lo
 var n=float(v)
 return clampf(n,lo,hi) if is_finite(n) else lo
func classify(point:Vector3,direction:Vector3)->String:
 if absf(direction.y)>.68:return "underbody" if direction.y>0. else "roof"
 if absf(direction.z)>=absf(direction.x)*.90:
  return "front" if direction.z>0. else "rear"
 if absf(direction.x)>.15:return "left" if direction.x>0. else "right"
 if absf(point.z)>1.05:return "front" if point.z<0. else "rear"
 return "left" if point.x<0. else "right"
func impact(g,world_point:Vector3,world_direction:Vector3,inward:float,impulse:float,incoming:Vector3,ground_impact:bool=false)->String:
 if inward<5.2 or not is_finite(inward) or not is_finite(impulse):return ""
 var p:Vector3=g.visual.to_local(world_point)
 var d:Vector3=(g.visual.global_basis.inverse()*world_direction).normalized()
 if not p.is_finite() or not d.is_finite() or d.length_squared()<.2:return ""
 p=Vector3(clampf(p.x,-1.25,1.25),clampf(p.y,-.35,1.8),clampf(p.z,-2.5,2.5))
 var zone="underbody" if ground_impact else classify(p,d)
 var physical_point=p
 if zone=="front":p.y=clampf(p.y,.30,1.04)
 elif zone=="rear" or zone=="left" or zone=="right":p.y=clampf(p.y,.32,1.20)
 # Inward kinetic severity increases faster than speed; normal impulse captures
 # restitution. Low-speed taps remain small and repeatable.
 var severity=clampf(pow(maxf(0.,inward-3.5)/17.5,1.25)*.88+clampf(impulse/24.,0.,1.)*.12,.025,1.)
 var e={"point":_arr(p),"contact_point":_arr(physical_point),"direction":_arr(d),"severity":severity,"zone":zone,"speed":inward,"impulse":impulse}
 if events.size()<MAX_EVENTS:
  events.append(e);_apply_visual(e)
 zones[zone]=clampf(float(zones[zone])+severity*(1.-float(zones[zone])*.35),0.,1.)
 last_zone=zone;last_severity=severity;last_point=physical_point;last_direction=d
 var front=(zone=="front")
 var side=(zone=="left" or zone=="right")
 var front_wheel_zone=front or (side and p.z<-.38)
 if front:
  engine_damage=clampf(engine_damage+severity*.64,0.,1.)
  radiator_damage=clampf(radiator_damage+severity*.94,0.,1.)
 if front_wheel_zone:
  steering_damage=clampf(steering_damage+severity*.51,0.,1.)
  # Positive steering angle turns toward driver's left.
  var hit_left=zone=="left" or (zone=="front" and p.x<-.14)
  var hit_right=zone=="right" or (zone=="front" and p.x>.14)
  if hit_left or hit_right:steering_pull=clampf(steering_pull+severity*(.11 if hit_left else -.11),-.14,.14)
 if side or front or zone=="rear" or ground_impact:
  suspension_damage=clampf(suspension_damage+severity*(.66 if ground_impact else (.28 if zone=="rear" else .42)),0.,1.)
 # Cumulative localized corner wear: central front/rear hits affect both
 # adjacent axles; a side hit nearer one wheel loads that corner most.
 if ground_impact:
  for corner in CORNERS:_corner_damage(corner,severity*.24)
 elif front or zone=="rear":
  var axle="f" if front else "r"
  _corner_damage(axle+"l",severity*lerpf(.18,.65,clampf(.5-p.x*.75,0.,1.)))
  _corner_damage(axle+"r",severity*lerpf(.18,.65,clampf(.5+p.x*.75,0.,1.)))
 elif side:
  var side_id="l" if zone=="left" else "r"
  _corner_damage("f"+side_id,severity*lerpf(.14,.66,clampf(.5-p.z*.38,0.,1.)))
  _corner_damage("r"+side_id,severity*lerpf(.14,.66,clampf(.5+p.z*.38,0.,1.)))
 _glass_hit(zone,physical_point,severity)
 var lost:Array=[]
 if front:
  if _stress_part(g,"front_bumper",severity,inward,incoming,world_direction,1.,.51):lost.append(BREAKAWAY_LABEL.front_bumper)
  if p.x<.18 and _stress_part(g,"headlight_left",severity,inward,incoming,world_direction,1.,.63):lost.append(BREAKAWAY_LABEL.headlight_left)
  if p.x>-.18 and _stress_part(g,"headlight_right",severity,inward,incoming,world_direction,1.,.63):lost.append(BREAKAWAY_LABEL.headlight_right)
 elif zone=="rear":
  if _stress_part(g,"rear_bumper",severity,inward,incoming,world_direction,1.,.51):lost.append(BREAKAWAY_LABEL.rear_bumper)
  if p.x<.18 and _stress_part(g,"taillight_left",severity,inward,incoming,world_direction,1.,.63):lost.append(BREAKAWAY_LABEL.taillight_left)
  if p.x>-.18 and _stress_part(g,"taillight_right",severity,inward,incoming,world_direction,1.,.63):lost.append(BREAKAWAY_LABEL.taillight_right)
 elif side:
  var part=""
  if p.z<-1.28:
   part="headlight_left" if zone=="left" else "headlight_right"
   if _stress_part(g,part,severity,inward,incoming,world_direction,.82,.63):lost.append(BREAKAWAY_LABEL[part])
  if p.z>1.28:
   part="taillight_left" if zone=="left" else "taillight_right"
   if _stress_part(g,part,severity,inward,incoming,world_direction,.82,.63):lost.append(BREAKAWAY_LABEL[part])
   if _stress_part(g,"rear_bumper",severity,inward,incoming,world_direction,.78,.51):lost.append(BREAKAWAY_LABEL.rear_bumper)
 # Corner selection is based on the rigid collider, independent of body roll.
 var cp:Vector3=g.car.to_local(world_point)
 if not ground_impact and inward>=14.8 and severity>=.57:
  var corner=""
  if front and cp.x>.30:corner="fr"
  elif zone=="rear" and cp.x>.30:corner="rr"
  elif zone=="rear" and cp.x<-.30:corner="rl"
  elif zone=="right" and cp.z<-.30:corner="fr"
  elif zone=="right" and cp.z>.34:corner="rr"
  elif zone=="left" and cp.z>.34:corner="rl"
  if not corner.is_empty():
   var wheel_part="wheel_"+corner
   if _stress_part(g,wheel_part,severity,inward,incoming,world_direction,1.5,.67):lost.append(BREAKAWAY_LABEL[wheel_part])
 # The existing mechanically installable FL wheel remains a pickup.
 var near_left_front=(zone=="left" and p.z<-.22) or (front and p.x<-.32)
 var wheel_lost=false
 if near_left_front and inward>=14.8 and severity>=.57 and not detached_wheel and g.fixed.get("wheel",false):
  detached_wheel=true;wheel_lost=true
  if g.has_method("detach_crash_wheel"):g.detach_crash_wheel(incoming,severity)
 var bonnet_lost=false
 if front and inward>=18.5 and severity>=.76 and not detached_bonnet:
  detached_bonnet=true;bonnet_lost=true
  if g.has_method("detach_crash_bonnet"):g.detach_crash_bonnet(incoming,severity)
  _set_bonnet_visual()
 if engine_damage>=.84 and g.running:
  g.running=false;g.motor.stop()
 var note={"front":"передок","rear":"корпус сзади","left":"левый борт","right":"правый борт","roof":"крыша","underbody":"подвеска"}.get(zone,zone)
 if wheel_lost:lost.append("переднее левое колесо")
 if bonnet_lost:lost.append("капот")
 return "Оторвано: "+", ".join(lost) if not lost.is_empty() else "Повреждён "+note
func state()->Dictionary:
 var centers={}
 for z in GLASS_ZONES:centers[z]=[glass_centers[z].x,glass_centers[z].y]
 return {"schema":1,"glass":glass_damage.duplicate(true),"glass_centers":centers,"glass_peak":glass_peak.duplicate(true),"zones":zones.duplicate(true),"events":events.duplicate(true),"engine":engine_damage,"steering":steering_damage,"pull":steering_pull,"suspension":suspension_damage,"radiator":radiator_damage,"wheel_detached":detached_wheel,"bonnet_detached":detached_bonnet,"detached_parts":detached_parts.keys(),"part_stress":part_stress.duplicate(true),"corners":corners.duplicate(true)}
func restore(data:Variant)->void:
 _clear_data()
 if data is Dictionary:
  var glass=data.get("glass",{})
  var centers=data.get("glass_centers",{})
  var peaks=data.get("glass_peak",{})
  for z in GLASS_ZONES:
   if glass is Dictionary:glass_damage[z]=_bounded(glass.get(z,0.),0.,1.)
   if peaks is Dictionary:glass_peak[z]=_bounded(peaks.get(z,0.),0.,1.)
   if centers is Dictionary:
    var c=centers.get(z,[])
    if c is Array and c.size()==2:glass_centers[z]=Vector2(_bounded(c[0],-2.5,2.5),_bounded(c[1],0.,2.))
  var source_zones=data.get("zones",{})
  if source_zones is Dictionary:
   for z in ZONES:zones[z]=_bounded(source_zones.get(z,0.),0.,1.)
  engine_damage=_bounded(data.get("engine",0.),0.,1.)
  steering_damage=_bounded(data.get("steering",0.),0.,1.)
  steering_pull=_bounded(data.get("pull",0.),-.14,.14)
  suspension_damage=_bounded(data.get("suspension",0.),0.,1.)
  radiator_damage=_bounded(data.get("radiator",0.),0.,1.)
  detached_wheel=bool(data.get("wheel_detached",false))
  detached_bonnet=bool(data.get("bonnet_detached",false))
  var saved_parts=data.get("detached_parts",[])
  if saved_parts is Array:
   for part in saved_parts:
    if part is String and part in BREAKAWAY:detached_parts[part]=true
  var saved_stress=data.get("part_stress",{})
  if saved_stress is Dictionary:
   for part in BREAKAWAY:part_stress[part]=_bounded(saved_stress.get(part,0.),0.,1.5)
  var saved_corners=data.get("corners",{})
  if saved_corners is Dictionary:
   for corner in CORNERS:corners[corner]=_bounded(saved_corners.get(corner,0.),0.,1.)
  var source_events=data.get("events",[])
  if source_events is Array:
   for item in source_events:
    if not item is Dictionary or events.size()>=MAX_EVENTS:continue
    var z=String(item.get("zone",""))
    if not z in ZONES:continue
    var p=_v3(item.get("point",[]),Vector3.ZERO)
    var d=_v3(item.get("direction",[]),Vector3.ZERO).normalized()
    if d.length_squared()<.2:continue
    p=Vector3(clampf(p.x,-1.25,1.25),clampf(p.y,-.35,1.8),clampf(p.z,-2.5,2.5))
    var physical=_v3(item.get("contact_point",[]),p)
    var e={"point":_arr(p),"contact_point":_arr(physical),"direction":_arr(d),"severity":_bounded(item.get("severity",0.),0.,1.),"zone":z,"speed":_bounded(item.get("speed",0.),0.,60.),"impulse":_bounded(item.get("impulse",0.),0.,90.)}
    events.append(e);last_zone=z;last_severity=e.severity;last_point=physical;last_direction=d
 _replay_visual()
func report()->String:
 if not has_damage():return "Кузов и агрегаты без аварийных повреждений"
 var parts=[]
 if engine_damage>.035:parts.append("двигатель %d%%"%roundi(engine_damage*100.))
 if steering_damage>.035:parts.append("рулевое %d%%"%roundi(steering_damage*100.))
 if suspension_damage>.035:parts.append("подвеска %d%%"%roundi(suspension_damage*100.))
 if radiator_damage>.24:parts.append("течь радиатора")
 if detached_wheel:parts.append("колесо оторвано")
 if detached_bonnet:parts.append("капот сорван")
 for part in detached_parts:parts.append(BREAKAWAY_LABEL[part]+" оторван")
 for z in GLASS_ZONES:
  if float(glass_damage[z])>.20:
   parts.append("повреждены стёкла");break
 if parts.is_empty():return "Повреждён кузов"
 return "АВАРИЯ: "+", ".join(parts)
func _reset_visual()->void:
 if is_instance_valid(mesh_controller) and mesh_controller.has_method("reset_damage"):mesh_controller.reset_damage()
 elif is_instance_valid(mesh_controller) and mesh_controller.has_method("reset"):mesh_controller.reset()
 for part in BREAKAWAY:_set_part_visual(part,false)
 _sync_glass()
func _apply_visual(e:Dictionary)->void:
 if not is_instance_valid(mesh_controller):return
 var p=_v3(e.point,Vector3.ZERO);var d=_v3(e.direction,Vector3.FORWARD)
 if mesh_controller.has_method("apply_event"):mesh_controller.apply_event(p,d,float(e.severity),String(e.zone))
func _set_bonnet_visual()->void:
 if is_instance_valid(mesh_controller) and mesh_controller.has_method("set_bonnet_detached"):mesh_controller.set_bonnet_detached(detached_bonnet)
func _replay_visual()->void:
 # Geometry backend batches all retained crash events and rebuilds once.
 if is_instance_valid(mesh_controller) and mesh_controller.has_method("restore"):
  mesh_controller.restore(events)
 else:
  _reset_visual()
  for e in events:_apply_visual(e)
 _set_bonnet_visual()
 for part in BREAKAWAY:_set_part_visual(part,detached_parts.has(part))
 _sync_glass()
