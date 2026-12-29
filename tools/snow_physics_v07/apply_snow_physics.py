#!/usr/bin/env python3
import pathlib,sys,shutil
root=pathlib.Path(sys.argv[1]);here=pathlib.Path(__file__).parent
p=root/'scripts/vehicle_dynamics.gd';s=p.read_text()
if 'var wheel_contacts:' not in s:
 s=s.replace('var road_mu:float=.80','''var road_mu:float=.80
var wheel_contacts:Array=[]
var surface_type:String="asphalt"
var snow_coverage:float=0.
var ice_coverage:float=0.
const WHEEL_OFFSETS=[Vector3(-TRACK*.5,.396,-1.34),Vector3(TRACK*.5,.396,-1.34),Vector3(-TRACK*.5,.396,1.36),Vector3(TRACK*.5,.396,1.36)]

func _winter_sample(g,p:Vector3)->Vector4:
 if g.level.has_method("snow_sample_at"):return g.level.snow_sample_at(p.x,p.z)
 return Vector4.ZERO

func _surface_info(base:float,mask:Vector4)->Dictionary:
 var cover=smoothstep(.16,.62,mask.x)
 var ice=smoothstep(.43,.75,mask.y)*(1.-cover)
 var wet=smoothstep(.18,.48,mask.y)*(1.-ice)*(1.-cover)
 var base_mu=clampf(lerpf(.43,.97,(base-.62)/.38),.34,.97)
 var mu=lerpf(base_mu,base_mu*.81,wet)
 mu=lerpf(mu,.49,cover)
 mu=lerpf(mu,.235,ice)
 var label="asphalt" if base>.93 else ("gravel" if base>.64 else "mud")
 if cover>.44:label="snow"
 elif ice>.35:label="ice"
 elif wet>.33:label="wet"
 return {"grip":mu,"coverage":cover,"ice":ice,"surface":label}

func _winter_grip(g,base:float)->float:
 var grip=0.;var snow=0.;var ice=0.;var labels={}
 var basis:Basis=g.car.global_basis
 for offset in WHEEL_OFFSETS:
  var p:Vector3=g.car.global_position+basis*offset
  var info=_surface_info(base,_winter_sample(g,p))
  grip+=float(info.grip);snow+=float(info.coverage);ice+=float(info.ice)
  labels[info.surface]=labels.get(info.surface,0)+1
 snow_coverage=snow*.25;ice_coverage=ice*.25
 surface_type="asphalt" if base>.93 else ("gravel" if base>.64 else "mud")
 if snow_coverage>.35:surface_type="snow"
 elif ice_coverage>.28:surface_type="ice"
 elif labels.get("wet",0)>=2:surface_type="wet"
 return grip*.25''')
 s=s.replace('ground_rise=0.;pitch_rate=0.;roll_rate=0.;ride_rate=0.','ground_rise=0.;pitch_rate=0.;roll_rate=0.;ride_rate=0.;wheel_contacts.clear()')
 s=s.replace(''' if grounded:
  # Count independently sampled wheel contact within suspension travel.
  var offsets:Array=[Vector3(-TRACK*.5,.396,-1.34),Vector3(TRACK*.5,.396,-1.34),Vector3(-TRACK*.5,.396,1.36),Vector3(TRACK*.5,.396,1.36)]
  for i in 4:
   var wheel:Vector3=g.visual.to_global(offsets[i])
   if wheel.y-WHEEL_RADIUS-float(h[i])<.24:contacts+=1''',''' wheel_contacts.clear()
 for i in 4:
  var wheel:Vector3=g.visual.to_global(WHEEL_OFFSETS[i])
  var floor_y:float=g.level.wheel_ground_at(wheel.x,wheel.z)
  var pos=Vector3(wheel.x,floor_y,wheel.z)
  var touches=grounded and not airborne and wheel.y-WHEEL_RADIUS-floor_y<.24
  if i==0 and "fixed" in g and not g.fixed.get("wheel",true):touches=false
  if touches:contacts+=1
  var base:float=float(g.level.road_at(pos))
  var info=_surface_info(base,_winter_sample(g,pos))
  wheel_contacts.append({"position":pos,"grounded":touches,"surface":info.surface,"coverage":info.coverage,"ice":info.ice,"slip":slip,"grip":info.grip})''')
 s=s.replace('road_mu=clampf(lerpf(.43,.97,(road_value-.62)/.38),.34,.97)','road_mu=_winter_grip(g,road_value)')
 s=s.replace('if braking:drive_force=gas*minf(13.8,road_mu*GRAVITY*1.50)','''if braking:drive_force=gas*minf(13.8,road_mu*GRAVITY*1.50)
  elif snow_coverage>.05 or ice_coverage>.05:drive_force=clampf(drive_force,-road_mu*GRAVITY*.9,road_mu*GRAVITY*.9)''')
 s=s.replace('if brake:\n   longitudinal=move_toward(longitudinal,0.,(7.5+road_mu*7.0)*dt)','if brake:\n   var winter_brake=lerpf(1.,.48,maxf(ice_coverage,snow_coverage*.65))\n   longitudinal=move_toward(longitudinal,0.,(7.5+road_mu*7.0)*winter_brake*dt)')
 p.write_text(s)
shutil.copy2(here/'snow_tracks.gd',root/'scripts/snow_tracks.gd')
p=root/'scripts/level.gd';s=p.read_text()
if 'func snow_sample_at(' not in s:
 s=s.replace('var roads_model=', 'var snow_surface=preload("res://scripts/snow_surface.gd").new()\nvar snow_tracks=preload("res://scripts/snow_tracks.gd").new()\nvar roads_model=',1)
 s=s.replace(' firstmesh(terrain).layers=2',' snow_tracks.bind(realistic.ground_material)\n firstmesh(terrain).layers=2',1)
 s+='\nfunc snow_sample_at(x:float,z:float)->Vector4:\n return snow_surface.sample(x,z)\n'
 p.write_text(s)
p=root/'scripts/game.gd';s=p.read_text()
if 'level.snow_tracks.deposit(' not in s:
 s=s.replace(' if not started or paused or mapmode:return\n hour=', ' if not started or paused or mapmode:return\n level.snow_tracks.tick(dt)\n hour=',1)
 s=s.replace(' vehicle.step(self,float(dt),float(gas),float(turn),bool(brake))',' vehicle.step(self,float(dt),float(gas),float(turn),bool(brake))\n level.snow_tracks.deposit(vehicle.wheel_contacts,vehicle.world_velocity)',1)
 # Keep footprint continuity off when parked/stepping out and new-game/load.
 s=s.replace('func reset_state():','func reset_state():\n level.snow_tracks.clear()',1)
 s=s.replace('func reset_vehicle_motion(initial_speed:float=0.):','func reset_vehicle_motion(initial_speed:float=0.):\n level.snow_tracks.previous.clear()',1)
 p.write_text(s)
