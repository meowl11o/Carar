extends RefCounted
# Additional actual world/vehicle regression. Called after the original
# winter tests, sharing tester.check() but not altering the other regressions.
const START=Vector2(65.,-39.)
const YAW=1.839
func _flush(g,focus:Vector3):
 for i in 14:g.level.snow_depth.tick(0.,focus)
func _settle(g,pos:Vector3,yaw:float):
 g.car.position=pos;g.car.rotation=Vector3(0,yaw,0)
 g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035;g.steering=0.;g.sample_t=0.;g.impact_t=0.
 g.reset_vehicle_motion(0.)
 for i in 24:
  g.update_drive(1./60.,0.,0.,true)
func _drive(g,ticks:int)->float:
 g.impact_t=0.;g.sample_t=0.;g.reset_vehicle_motion(4.5)
 var start:Vector3=g.car.position
 for i in ticks:
  g.update_drive(1./60.,.35,0.,false)
  g.level.snow_tracks.tick(1./60.)
 return start.distance_to(g.car.position)
func run(t,g):
 await g.get_tree().physics_frame
 g.repair_crash_damage();g.paused=true;g.driving=true;g.running=true;g.health=100.;g.fuel=10.;g.set_hood(false,true)
 var depth=g.level.snow_depth
 depth.clear();g.level.snow_tracks.clear()
 var pos=Vector3(START.x,g.level.snow_wheel_ground_at(START.x,START.y)+.20,START.y)
 _flush(g,pos);_settle(g,pos,YAW)
 var start_pos:Vector3=g.car.position
 var before:Array=[]
 for c in g.vehicle.wheel_contacts:
  if c.grounded and float(c.get("coverage",0.))>.30:
   var p:Vector3=c.position
   before.append({"p":p,"height":depth.height_offset_at(p.x,p.z),"comp":depth.compression_at(p.x,p.z)})
 t.check(before.size()>=3,"snow depth test uses actual loaded wheels on snowy authored road")
 var baseline_max=0.
 for s in before:baseline_max=maxf(baseline_max,float(s.height))
 t.check(baseline_max>.015 and baseline_max<=.22,"uncompressed snow has real bounded thickness above terrain")
 var traveled=_drive(g,95)
 _flush(g,start_pos)
 var largest_drop=0.;var chosen:Dictionary={};var max_comp=0.
 for s in before:
  var p:Vector3=s.p
  var off:float=depth.height_offset_at(p.x,p.z)
  var comp:float=depth.compression_at(p.x,p.z)
  var drop:float=float(s.height)-off
  if drop>largest_drop:largest_drop=drop;chosen=s
  max_comp=maxf(max_comp,comp)
 print("DEPTH_FIRST_PASS travel=",traveled," sample_before=",before," max_drop=",largest_drop," max_comp=",max_comp)
 t.check(traveled>3. and g.vehicle.surface_type=="snow","real moving car creates depth change on snowy road")
 t.check(largest_drop>.004 and max_comp>.04 and not chosen.is_empty(),"loaded wheel depresses actual snow height, not only a texture")
 if chosen.is_empty():
  if before.is_empty():
   depth.clear();g.recover();g.paused=false;return
  chosen=before[0]
 var point:Vector3=chosen.p
 var first_height:float=depth.height_offset_at(point.x,point.z);var first_comp:float=depth.compression_at(point.x,point.z)
 var rendered:float=depth.rendered_height_offset_at(point.x,point.z)
 print("DEPTH_RENDER_MATCH point=",point," cpu=",first_height," mesh=",rendered)
 t.check(absf(first_height-rendered)<.015,"uploaded snow mesh triangle height matches CPU depth probe")
 var effective:float=g.level.snow_wheel_ground_at(point.x,point.z)
 var base:float=g.level.wheel_ground_at(point.x,point.z)
 t.check(absf(effective-base-first_height)<.003,"wheel query samples the same geometric snow surface, rigid terrain untouched")
 # Actual second pass over the route; reset only the vehicle pose (no snow
 # reset), use the same physical drive commands rather than painting more tracks.
 _settle(g,pos,YAW)
 var second_travel=_drive(g,95)
 _flush(g,start_pos)
 var second_height:float=depth.height_offset_at(point.x,point.z)
 var second_comp:float=depth.compression_at(point.x,point.z)
 print("DEPTH_REPEAT first_h=",first_height," second_h=",second_height," first_comp=",first_comp," second_comp=",second_comp," travel=",second_travel)
 t.check(second_travel>3. and second_comp>=first_comp-.015 and second_height<=first_height+.009,"repeated physical wheel pass accumulates or saturates the same rut")
 t.check(second_height>=-.001 and second_comp>=0. and second_comp<=1.001 and second_height<=.221,"repeated compression remains bounded above hard terrain")
 # Existing valid contacts reveal when parked/airborne; no synthetic driving
 # geometry is generated for these negative test cases.
 var current_contacts:Array=g.vehicle.wheel_contacts.duplicate(true)
 var test_pt:Vector3=current_contacts[0].position if not current_contacts.is_empty() else point
 var old:float=depth.compression_at(test_pt.x,test_pt.z)
 depth.deposit(current_contacts,Vector3.ZERO,1./60.)
 t.check(absf(depth.compression_at(test_pt.x,test_pt.z)-old)<.00001,"parked tyres do not deepen snow")
 var airborne:Array=current_contacts.duplicate(true)
 for c in airborne:c.grounded=false
 depth.deposit(airborne,Vector3(0,0,-8.),1./60.)
 t.check(absf(depth.compression_at(test_pt.x,test_pt.z)-old)<.00001,"airborne wheels do not deepen snow")
 var dry=Vector3(0.,g.level.wheel_ground_at(0.,0.),0.)
 var dry_before:float=depth.height_offset_at(dry.x,dry.z);var dry_comp:float=depth.compression_at(dry.x,dry.z)
 for i in 8:depth.deposit([{"position":dry,"grounded":true,"coverage":0.,"surface":"asphalt","slip":0.}],Vector3(6,0,0),1./60.)
 t.check(absf(depth.height_offset_at(dry.x,dry.z)-dry_before)<.00001 and absf(depth.compression_at(dry.x,dry.z)-dry_comp)<.00001,"bare dry garage cannot acquire a snow rut")
 # Check exported contact records if provided; position is sampled before
 # newest stamp, thus allow one physical tick's small depth change.
 var matched=0
 for c in current_contacts:
  var p:Vector3=c.position
  if c.has("terrain_y") and c.has("snow_depth") and absf(p.y-float(c.terrain_y)-float(c.snow_depth))<.045:matched+=1
 t.check(matched>=3,"four-wheel contacts report terrain plus effective snow depth")
 depth.clear();g.level.snow_tracks.clear();g.wheel_spray.clear_surface_coating()
 _flush(g,start_pos)
 t.check(depth.compression_at(point.x,point.z)<.001 and absf(depth.height_offset_at(point.x,point.z)-float(chosen.height))<.015,"clearing session restores undisturbed snow thickness")
 g.recover();g.paused=false
