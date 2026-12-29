extends RefCounted
func run(t,g):
 g.start_arcade()
 g.graphics.set_value("traffic",0,false)
 g.hour=23.998
 g.level.update_light(g.hour)
 var previous:Vector3=preload("res://scripts/solar_clock.gd").direction(g.hour)
 var min_delta:float=1.
 var max_delta:float=0.
 var changed:int=0
 for i in 360:
  g.advance_scene_clock(1./120.)
  var dir:Vector3=preload("res://scripts/solar_clock.gd").direction(g.hour)
  var d:float=previous.distance_to(dir)
  if d>.00001:changed+=1
  min_delta=minf(min_delta,d);max_delta=maxf(max_delta,d);previous=dir
 print("CLOCK changes=",changed," direction delta min=",min_delta," max=",max_delta," hour=",g.hour)
 t.check(changed==360 and max_delta<.0002 and g.hour<.10,"smooth light and time cross midnight in render frames")
 var before:float=g.hour
 g.paused=true;g.advance_scene_clock(1.);g.paused=false
 g.mapmode=true;g.advance_scene_clock(1.);g.mapmode=false
 t.check(is_equal_approx(g.hour,before),"clock freezes while paused and map open")
 var sol=preload("res://scripts/solar_clock.gd")
 t.check(sol.direction(24.).distance_to(sol.direction(0.))<.000001,"continuous day/night wrap")
