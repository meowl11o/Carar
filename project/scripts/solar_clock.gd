extends RefCounted
## Continuous 24-hour solar loop, spring sunrise at 06:00, sunset at 19:42.
const SUNRISE=6.0
const SUNSET=19.7
const RATE=.019
static func phase(hour:float)->float:
 var t=fposmod(hour-SUNRISE,24.)*TAU/24.
 var sunset_t=(SUNSET-SUNRISE)*TAU/24.
 # Smooth time warp. Exactly maps sunrise to 0 and sunset to PI, remains
 # strictly increasing, and has matching derivatives across the daily seam.
 var k=(PI-sunset_t)/(1.-cos(sunset_t))
 return t+k*(1.-cos(t))
static func advance(hour:float,delta:float)->float:
 return fposmod(hour+maxf(delta,0.)*RATE,24.)
static func direction(hour:float)->Vector3:
 var a=phase(hour)
 return Vector3(-cos(a)*.95,sin(a)*.92,-.42).normalized()
