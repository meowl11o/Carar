extends SceneTree
const Solar=preload("res://scripts/solar_clock.gd")
func _initialize():
 assert(absf(sin(Solar.phase(6.)))<.000001 and absf(sin(Solar.phase(19.7)))<.000001)
 var hour=23.998;var prev=Solar.direction(hour);var min_delta=1.;var max_delta=0.
 for i in 60:
  hour=Solar.advance(hour,1./60.)
  var now=Solar.direction(hour);var delta=prev.distance_to(now);min_delta=minf(min_delta,delta);max_delta=maxf(max_delta,delta);prev=now
 assert(hour<.03 and min_delta>.00001 and max_delta<.0002)
 assert(Solar.direction(0.).distance_to(Solar.direction(24.))<.000001)
 assert(Solar.direction(23.999).distance_to(Solar.direction(.001))<.001)
 for start in [5.998,19.698]:
  assert(Solar.direction(start).distance_to(Solar.direction(start+.004))<.003)
 print("CLOCK PASS midpoint hour=",hour," per-frame direction delta min/max=",min_delta,"/",max_delta," 00:00 seam=",Solar.direction(0.).distance_to(Solar.direction(24.)))
 quit()
