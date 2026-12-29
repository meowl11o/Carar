#!/usr/bin/env python3
"""Reconstructed player damage patch for v0.8; apply before NPC integration."""
from pathlib import Path
import sys
root=Path(sys.argv[1])
def patch(path, changes):
 p=root/path
 s=p.read_text()
 for old,new in changes:
  if old not in s: raise RuntimeError(f'{path}: missing {old[:120]}')
  s=s.replace(old,new,1)
 p.write_text(s)

patch('scripts/damage_state.gd',[
('const BREAKAWAY=[','const GLASS_ZONES=["front","rear","left","right"]\nconst EXTRA_WHEELS=["wheel_fr","wheel_rl","wheel_rr"]\nconst BREAKAWAY=["wheel_fr","wheel_rl","wheel_rr",'),
('const BREAKAWAY_LABEL={','const BREAKAWAY_LABEL={"wheel_fr":"переднее правое колесо","wheel_rl":"заднее левое колесо","wheel_rr":"заднее правое колесо",'),
('var detached_parts:Dictionary={}','var glass_damage:Dictionary={}\nvar glass_centers:Dictionary={}\nvar glass_peak:Dictionary={}\nvar detached_parts:Dictionary={}'),
(' zones={}\n for zone',' glass_damage.clear();glass_centers.clear();glass_peak.clear()\n for z in GLASS_ZONES:\n  glass_damage[z]=0.;glass_centers[z]=Vector2.ZERO;glass_peak[z]=0.\n zones={}\n for zone'),
('func drive_factor()->float:', '''func extra_wheel_losses()->int:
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
func drive_factor()->float:'''),
('*(.27 if detached_wheel else 1.),.12,1.)','*(.27 if detached_wheel else 1.)*pow(.60,extra_wheel_losses()),.12,1.)'),
('*(.46 if detached_wheel else 1.),.20,1.)','*(.46 if detached_wheel else 1.)*pow(.56,extra_wheel_losses()),.14,1.)'),
('1.-steering_damage*.40,.55,1.)','(1.-steering_damage*.40)*pow(.83,extra_wheel_losses()),.32,1.)'),
(' var lost:Array=[]',' _glass_hit(zone,physical_point,severity)\n var lost:Array=[]'),
(' # Only the existing mechanically installable wheel becomes a pickup. Other\n # panel breakaway is visual-only and owned by the mesh controller.',''' # Corner selection is based on the rigid collider, independent of body roll.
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
 # The existing mechanically installable FL wheel remains a pickup.'''),
(' return {"schema":1,"zones":',' var centers={}\n for z in GLASS_ZONES:centers[z]=[glass_centers[z].x,glass_centers[z].y]\n return {"schema":1,"glass":glass_damage.duplicate(true),"glass_centers":centers,"glass_peak":glass_peak.duplicate(true),"zones":'),
('  var source_zones=data.get("zones",{})','''  var glass=data.get("glass",{})
  var centers=data.get("glass_centers",{})
  var peaks=data.get("glass_peak",{})
  for z in GLASS_ZONES:
   if glass is Dictionary:glass_damage[z]=_bounded(glass.get(z,0.),0.,1.)
   if peaks is Dictionary:glass_peak[z]=_bounded(peaks.get(z,0.),0.,1.)
   if centers is Dictionary:
    var c=centers.get(z,[])
    if c is Array and c.size()==2:glass_centers[z]=Vector2(_bounded(c[0],-2.5,2.5),_bounded(c[1],0.,2.))
  var source_zones=data.get("zones",{})'''),
(' if parts.is_empty():return "Повреждён кузов"',' for z in GLASS_ZONES:\n  if float(glass_damage[z])>.20:\n   parts.append("повреждены стёкла");break\n if parts.is_empty():return "Повреждён кузов"'),
(' for part in BREAKAWAY:_set_part_visual(part,false)',' for part in BREAKAWAY:_set_part_visual(part,false)\n _sync_glass()'),
(' for part in BREAKAWAY:_set_part_visual(part,detached_parts.has(part))',' for part in BREAKAWAY:_set_part_visual(part,detached_parts.has(part))\n _sync_glass()')
])
patch('scripts/mesh_damage.gd',[
('var detached_parts:Dictionary={}','var detached_parts:Dictionary={}\nvar glass_overrides:Array=[]'),
(' entries.clear();history.clear();parts.clear();detached_parts.clear()',' entries.clear();history.clear();parts.clear();detached_parts.clear();glass_overrides.clear()'),
(' if bonnet_model!=null:_collect(bonnet_model)',''' if bonnet_model!=null:_collect(bonnet_model)
func register_breakaway(part:String,root:Node)->void:
 var mesh=_first_mesh(root)
 if mesh!=null:parts[part]=mesh
func _first_mesh(n:Node)->MeshInstance3D:
 if n is MeshInstance3D and n.mesh!=null:return n
 for c in n.get_children():
  var m=_first_mesh(c)
  if m!=null:return m
 return null
func set_glass_damage(values:Dictionary,centers:Dictionary)->void:
 var packed=Vector4(float(values.get("front",0.)),float(values.get("rear",0.)),float(values.get("left",0.)),float(values.get("right",0.)))
 for g in glass_overrides:
  var mat:ShaderMaterial=g.material
  mat.set_shader_parameter("crash_glass",packed)
  mat.set_shader_parameter("crash_front",centers.get("front",Vector2.ZERO))
  mat.set_shader_parameter("crash_rear",centers.get("rear",Vector2.ZERO))
  mat.set_shader_parameter("crash_left",centers.get("left",Vector2.ZERO))
  mat.set_shader_parameter("crash_right",centers.get("right",Vector2.ZERO))'''),
('   var arr=original.surface_get_arrays(i)','''   var mat=original.surface_get_material(i)
   if mat is ShaderMaterial and mat.shader!=null and mat.shader.resource_path.ends_with("glass_real.gdshader"):
    var own=mat.duplicate() as ShaderMaterial
    mi.set_surface_override_material(i,own)
    glass_overrides.append({"node":mi,"material":own,"surface":i})
   var arr=original.surface_get_arrays(i)''')
])
patch('scripts/game.gd',[
('  var wr=obj("wheel");visual.add_child(wr);wr.position=loc;wheels.append(wr)','  var wr=obj("wheel");visual.add_child(wr);wr.position=loc;wheels.append(wr)\n  damage_mesh.register_breakaway(["wheel_fr","wheel_rl","wheel_rr"][wheels.size()-1],wr)'),
('func vehicle_damage_drive_factor()->float:','func vehicle_wheel_present(i:int)->bool:\n return fixed.get("wheel",true) if i==0 else damage.wheel_present(i)\nfunc vehicle_damage_drive_factor()->float:'),
(' b.mass=7. if part.ends_with("bumper") else 1.8',' b.mass=13. if part.begins_with("wheel_") else (7. if part.ends_with("bumper") else 1.8)'),
('  lamps[i].visible=not damage.is_part_detached(part)','  var light_factor=damage.light_factor(part)\n  lamps[i].light_energy=2.2*light_factor;lamps[i].spot_range=34.*lerpf(.52,1.,light_factor)\n  lamps[i].visible=not damage.is_part_detached(part)')
])
patch('scripts/vehicle_dynamics.gd',[
('  target_pitch+=clampf(long_force*.009,-.14,.085)','''  if g.has_method("vehicle_wheel_present"):
   var no_fl=0. if g.vehicle_wheel_present(0) else 1.
   var no_fr=0. if g.vehicle_wheel_present(1) else 1.
   var no_rl=0. if g.vehicle_wheel_present(2) else 1.
   var no_rr=0. if g.vehicle_wheel_present(3) else 1.
   target_y-=.052*(no_fl+no_fr+no_rl+no_rr)
   target_pitch+=.095*(no_rl+no_rr-no_fl-no_fr)
   target_roll+=.11*(no_fr+no_rr-no_fl-no_rl)
  target_pitch+=clampf(long_force*.009,-.14,.085)'''),
('  if i==0 and "fixed" in g and not g.fixed.get("wheel",true):touches=false','  if g.has_method("vehicle_wheel_present") and not g.vehicle_wheel_present(i):touches=false\n  elif i==0 and "fixed" in g and not g.fixed.get("wheel",true):touches=false')
])
patch('art/glass_real.gdshader',[
('varying vec3 glass_pos;','''uniform vec4 crash_glass=vec4(0.);
uniform vec2 crash_front=vec2(0.,1.26);
uniform vec2 crash_rear=vec2(0.,1.26);
uniform vec2 crash_left=vec2(0.,1.26);
uniform vec2 crash_right=vec2(0.,1.26);
varying vec3 glass_pos;'''),
(' NORMAL_MAP_DEPTH=.018*(1.-.75*smoothstep(.003,.024,footprint));',''' NORMAL_MAP_DEPTH=.018*(1.-.75*smoothstep(.003,.024,footprint));
 // Local body coordinates preserve independent front/rear/side crack fields.
 bool side=abs(glass_normal.x)>abs(glass_normal.z);
 bool left=glass_pos.x<0.;
 bool front=glass_pos.z<.05;
 float damage=side?(left?crash_glass.z:crash_glass.w):(front?crash_glass.x:crash_glass.y);
 if(damage>.07){
  vec2 origin=side?(left?crash_left:crash_right):(front?crash_front:crash_rear);
  vec2 q=vec2(side?glass_pos.z:glass_pos.x,glass_pos.y)-origin;
  float r=length(q);
  float a=atan(q.y,q.x);
  float spoke=abs(sin(a*7.+.4*sin(a*3.)+r*2.7))*r;
  float ring=abs(sin(r*43.+.32*cos(a*9.)))/43.;
  float antialias=max(.0014,length(fwidth(q))*1.1);
  float fracture=max((1.-smoothstep(.0008,.0016+antialias,spoke)),(1.-smoothstep(.00055,.0014+antialias,ring))*.82);
  fracture*=1.-smoothstep(damage*.38,damage*.78,r);
  float core=(1.-smoothstep(.01,.045,r))*damage;
  ALBEDO=mix(ALBEDO,vec3(.76,.87,.85),clamp(fracture*.94+core,0.,1.));
  ALPHA=max(ALPHA,clamp(fracture*.88+core,0.,.94));
  ROUGHNESS=max(ROUGHNESS,fracture*.52);
  // Laminated windscreen keeps its sheet; other tempered windows shed shards.
  if((side||!front)&&damage>.88 && r<damage*.23 && n(q*26.)>.56)ALPHA=0.;
 }''')
])
