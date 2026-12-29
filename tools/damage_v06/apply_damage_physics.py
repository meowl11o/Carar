"""Apply the authored damage mechanics only to a separate Godot project copy.
Run after mesh_damage.gd is placed in scripts. No changes to earlier source.
"""
import sys
from pathlib import Path
from shutil import copy2
HERE=Path(__file__).resolve().parent
PROJECT=Path(sys.argv[1]).resolve()
SCRIPTS=PROJECT/'scripts'
assert (SCRIPTS/'game.gd').is_file() and (SCRIPTS/'vehicle_dynamics.gd').is_file()
copy2(HERE/'damage_state.gd',SCRIPTS/'damage_state.gd')
def replace(s,a,b):
 if a not in s:raise RuntimeError('Missing anchor: '+repr(a[:160]))
 return s.replace(a,b,1)
p=SCRIPTS/'vehicle_dynamics.gd';s=p.read_text()
if 'g.has_method("vehicle_damage_drive_factor")' not in s:
 s=replace(s,' var vmag:float=horizontal.length()\n g.steering=move_toward(float(g.steering),turn*lerpf(.53,.235,clampf(vmag/20.,0.,1.)),dt*1.9)', ''' var vmag:float=horizontal.length()
 var damage_drive:float=g.vehicle_damage_drive_factor() if g.has_method("vehicle_damage_drive_factor") else 1.
 var damage_grip:float=g.vehicle_damage_grip_factor() if g.has_method("vehicle_damage_grip_factor") else 1.
 var steer_integrity:float=g.vehicle_damage_steering_factor() if g.has_method("vehicle_damage_steering_factor") else 1.
 var steer_bias:float=g.vehicle_damage_steering_pull() if g.has_method("vehicle_damage_steering_pull") else 0.
 var requested_steer:float=turn*lerpf(.53,.235,clampf(vmag/20.,0.,1.))*steer_integrity
 if vmag>.35:requested_steer+=steer_bias
 g.steering=move_toward(float(g.steering),clampf(requested_steer,-.58,.58),dt*1.9)''')
 s=replace(s,'var drive_force:float=(gas*(6.4 if gas>=0. else 4.1)*road_value*health_factor) if g.running else 0.', 'var drive_force:float=(gas*(6.4 if gas>=0. else 4.1)*road_value*health_factor*damage_drive) if g.running else 0.')
 s=replace(s,'var grip:float=road_mu*GRAVITY*(.26 if brake and vmag>3.8 else 1.12)','var grip:float=road_mu*GRAVITY*damage_grip*(.26 if brake and vmag>3.8 else 1.12)')
 s=replace(s,'g.health=maxf(0.,float(g.health)-inward*1.8);g.impact_t=1.\n   g.sound("thud");g.ui.say("Удар! Состояние %d%%"%int(g.health))','''g.health=maxf(0.,float(g.health)-inward*1.8);g.impact_t=1.
   var damage_note:String=""
   if g.has_method("on_vehicle_impact"):damage_note=g.on_vehicle_impact(c.get_position(),raw_n,inward,last_impact,v,false)
   g.sound("thud");g.ui.say(("Удар! "+damage_note+" · " if not damage_note.is_empty() else "Удар! ")+"Состояние %d%%"%int(g.health))''')
 s=replace(s,'g.health=maxf(0.,float(g.health)-(last_landing-7.5)*2.5);g.impact_t=.7;g.sound("thud")','''g.health=maxf(0.,float(g.health)-(last_landing-7.5)*2.5);g.impact_t=.7;g.sound("thud")
    if g.has_method("on_vehicle_impact"):
     g.on_vehicle_impact(g.car.global_position+Vector3.DOWN*.02,Vector3.UP,last_landing,last_landing,incoming,true)''')
 p.write_text(s)
p=SCRIPTS/'game.gd';s=p.read_text()
if 'var damage=preload("res://scripts/damage_state.gd")' not in s:
 s=replace(s,'var vehicle=preload("res://scripts/vehicle_dynamics.gd").new()','''var vehicle=preload("res://scripts/vehicle_dynamics.gd").new()
var damage=preload("res://scripts/damage_state.gd").new()
var damage_mesh
var wagon_model:Node3D
var bonnet_debris:RigidBody3D''')
 s=replace(s,'visual=Node3D.new();car.add_child(visual);visual.position.y=-.035;visual.add_child(obj("wagon"))','visual=Node3D.new();car.add_child(visual);visual.position.y=-.035;wagon_model=obj("wagon");visual.add_child(wagon_model)')
 s=replace(s,'bonnet=obj("bonnet");visual.add_child(bonnet);bonnet.position=Vector3(0,1.012,-.95)','''bonnet=obj("bonnet");visual.add_child(bonnet);bonnet.position=Vector3(0,1.012,-.95)
 damage_mesh=preload("res://scripts/mesh_damage.gd").new();damage_mesh.setup(visual,wagon_model,bonnet);damage.attach_mesh(damage_mesh)''')
 s=replace(s,'func reset_state():\n','''func reset_state():
 damage.clear();clear_bonnet_debris();bonnet.visible=true
''')
 s=replace(s,'func set_hood(on,instant=false):\n hood=on','''func set_hood(on,instant=false):
 if damage.detached_bonnet:hood=true;return
 hood=on''')
 s=replace(s,'elif health>99:ui.say("Ремонт не требуется.")\n   else:health=100.;money-=24;ui.say("Подвеска и кузов обслужены.");sound("tool")','''elif health>99 and not damage.has_damage():ui.say("Ремонт не требуется.")
   else:repair_crash_damage();money-=24;ui.say("Кузов, рулевое и агрегаты восстановлены.");sound("tool")''')
 s=replace(s,'set_parent(items[k],visual,SLOT[k]);items[k].freeze=true;items[k].collision_layer=0;fixed[k]=true;bolts[k]=0;held="";sound("thud")','set_parent(items[k],visual,SLOT[k]);items[k].freeze=true;items[k].collision_layer=0;fixed[k]=true;bolts[k]=0;damage.note_part_fit(k);held="";sound("thud")')
 s=replace(s,'if health<=0:return "машине требуется ремонт"\n return ""','''if health<=0:return "машине требуется ремонт"
 if damage.engine_damage>=.84:return "серьёзно повреждён двигатель"
 return ""''')
 s=replace(s,' if running:\n  fuel=maxf(0,fuel-dt*',''' if running:
  coolant=maxf(0.,coolant-damage.coolant_leak_rate()*dt)
  if coolant<.1:
   running=false;motor.stop();ui.say("Перегрев: повреждён радиатор.")
  fuel=maxf(0,fuel-dt*''')
 s=replace(s,'func reset_vehicle_motion(initial_speed:float=0.):', '''func vehicle_damage_drive_factor()->float:return damage.drive_factor()
func vehicle_damage_grip_factor()->float:return damage.grip_factor()
func vehicle_damage_steering_factor()->float:return damage.steering_factor()
func vehicle_damage_steering_pull()->float:return damage.pull_bias()
func on_vehicle_impact(point:Vector3,direction:Vector3,inward:float,impulse:float,incoming:Vector3,ground_impact=false)->String:
 return damage.impact(self,point,direction,inward,impulse,incoming,ground_impact)
func detach_crash_wheel(incoming:Vector3,severity:float)->void:
 if not fixed.get("wheel",false):return
 var b:RigidBody3D=items.wheel
 var tr:Transform3D=b.global_transform
 b.reparent(self,true);b.global_transform=tr
 b.global_position-=visual.global_basis.x*.38
 fixed.wheel=false;bolts.wheel=0;b.visible=true;b.collision_layer=8;b.collision_mask=1|2
 b.freeze=false;b.sleeping=false
 b.linear_velocity=incoming*.46-visual.global_basis.x*(2.1+severity*2.)+Vector3.UP*(1.2+severity)
 b.angular_velocity=visual.global_basis.z*(3.+severity*4.)
func clear_bonnet_debris()->void:
 if is_instance_valid(bonnet_debris):
  bonnet_debris.collision_layer=0;bonnet_debris.collision_mask=0;bonnet_debris.queue_free()
 bonnet_debris=null
func spawn_bonnet_debris(tr:Transform3D)->RigidBody3D:
 clear_bonnet_debris()
 var b=RigidBody3D.new();b.name="DetachedBonnet";b.mass=18.;b.collision_layer=8;b.collision_mask=1
 add_child(b);b.global_transform=tr
 b.add_child(obj("bonnet"));collision(b,bbox(Vector3(1.59,.13,1.12)),Vector3(0,-.015,-.58))
 bonnet_debris=b;return b
func detach_crash_bonnet(incoming:Vector3,severity:float)->void:
 var tr:Transform3D=bonnet.global_transform
 tr.origin+=Vector3.UP*.15
 var b=spawn_bonnet_debris(tr)
 b.linear_velocity=incoming*.30-visual.global_basis.z*(1.4+severity)+Vector3.UP*(2.1+severity)
 b.angular_velocity=visual.global_basis.x*(2.6+severity)
 bonnet.visible=false;hood=true
func repair_crash_damage()->void:
 if damage.detached_wheel:
  if held=="wheel":held=""
  var b:RigidBody3D=items.wheel
  b.freeze=true;b.linear_velocity=Vector3.ZERO;b.angular_velocity=Vector3.ZERO;b.collision_layer=0
  set_parent(b,visual,SLOT.wheel);b.visible=true;fixed.wheel=true;bolts.wheel=NUTS.wheel
 var hood_was_detached:bool=damage.detached_bonnet
 var refill_coolant:bool=damage.radiator_damage>.24 and fixed.get("radiator",false)
 damage.clear();clear_bonnet_debris();bonnet.visible=true
 if hood_was_detached:set_hood(false,true)
 health=100.
 if refill_coolant:coolant=1.
func reset_vehicle_motion(initial_speed:float=0.):''')
 s=replace(s,'s+="\\nРейсов закрыто: "+str(jobs);return s','s+="\\nРейсов закрыто: "+str(jobs)+"\\n\\n"+damage.report();return s') if 's+="\\nРейсов закрыто: "+str(jobs);return s' in s else replace(s,'+"\\nРейсов закрыто: "+str(jobs);return s','+"\\nРейсов закрыто: "+str(jobs)+"\\n\\n"+damage.report();return s')
 s=replace(s,' var f=FileAccess.open(savepath,FileAccess.WRITE);if not f:return false',''' dat["damage"]=damage.state()
 if is_instance_valid(bonnet_debris):dat["bonnet_debris"]={"p":arr3(bonnet_debris.global_position),"r":arr3(bonnet_debris.global_rotation)}
 var f=FileAccess.open(savepath,FileAccess.WRITE);if not f:return false''')
 s=replace(s,' set_hood(hood,true);muted=dat.muted;AudioServer.set_bus_mute(0,muted)',''' damage.restore(dat.get("damage",{}))
 if fixed.get("wheel",false):damage.detached_wheel=false
 if damage.detached_bonnet:
  var debris=dat.get("bonnet_debris",{})
  var tr:Transform3D=bonnet.global_transform
  if debris is Dictionary and debris.has("p") and debris.has("r"):tr=Transform3D(Basis.from_euler(v3(debris.r)),v3(debris.p))
  else:tr.origin=car.global_position+visual.global_basis.x*1.7+Vector3.UP*.35
  var b=spawn_bonnet_debris(tr);b.freeze=true
  bonnet.visible=false;hood=true
 set_hood(hood,true);muted=dat.muted;AudioServer.set_bus_mute(0,muted)''')
 p.write_text(s)
print('Damage mechanics integrated in',PROJECT)
