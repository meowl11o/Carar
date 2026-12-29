extends RefCounted
## Localized, replayable collision damage for the upright kinematic chassis.
## Energy/force proxy is normal impact speed and impulse per unit mass, not
## fictitious soft-body force in newtons. Mesh dents are separate from collider.
const ZONES=["front","rear","left","right","roof","underbody"]
const MAX_EVENTS=256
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
 zones={}
 for zone in ZONES:zones[zone]=0.
 events.clear();engine_damage=0.;steering_damage=0.;steering_pull=0.;suspension_damage=0.;radiator_damage=0.
 detached_wheel=false;detached_bonnet=false;last_zone="";last_severity=0.;last_point=Vector3.ZERO;last_direction=Vector3.ZERO
func attach_mesh(controller)->void:
 mesh_controller=controller
 _replay_visual()
func clear()->void:
 _clear_data()
 _reset_visual()
func has_damage()->bool:
 return not events.is_empty() or detached_wheel or detached_bonnet or engine_damage>.001 or steering_damage>.001 or suspension_damage>.001 or radiator_damage>.001
func drive_factor()->float:
 return clampf((1.-engine_damage*.74)*(.27 if detached_wheel else 1.),.12,1.)
func grip_factor()->float:
 return clampf((1.-suspension_damage*.52)*(.46 if detached_wheel else 1.),.20,1.)
func steering_factor()->float:
 return clampf(1.-steering_damage*.40,.55,1.)
func pull_bias()->float:return clampf(steering_pull,-.14,.14)
func coolant_leak_rate()->float:return maxf(0.,radiator_damage-.24)*.027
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
 if side or front or ground_impact:
  suspension_damage=clampf(suspension_damage+severity*(.66 if ground_impact else .42),0.,1.)
 # Only the existing mechanically installable wheel becomes a pickup. Other
 # panel breakaway is visual-only and owned by the mesh controller.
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
 return "Отлетели колесо и капот!" if wheel_lost and bonnet_lost else ("Отлетело переднее левое колесо!" if wheel_lost else ("Сорван капот!" if bonnet_lost else "Повреждён "+note))
func state()->Dictionary:
 return {"schema":1,"zones":zones.duplicate(true),"events":events.duplicate(true),"engine":engine_damage,"steering":steering_damage,"pull":steering_pull,"suspension":suspension_damage,"radiator":radiator_damage,"wheel_detached":detached_wheel,"bonnet_detached":detached_bonnet}
func restore(data:Variant)->void:
 _clear_data()
 if data is Dictionary:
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
 if parts.is_empty():return "Повреждён кузов"
 return "АВАРИЯ: "+", ".join(parts)
func _reset_visual()->void:
 if is_instance_valid(mesh_controller) and mesh_controller.has_method("reset_damage"):mesh_controller.reset_damage()
 elif is_instance_valid(mesh_controller) and mesh_controller.has_method("reset"):mesh_controller.reset()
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
