extends RefCounted
func run(t,g):
 # Real asphalt, no steering input, same physics entrypoint as live driving.
 g.start_arcade();g.paused=true;g.started=true;g.driving=true;g.running=true
 await g.get_tree().physics_frame
 for direction in [-1,1]:
  var yaw:float=PI*.5*float(direction)
  var x:float=-47. if direction==1 else -66.
  g.car.position=Vector3(x,g.level.wheel_ground_at(x,-2.46)+.1,-2.46)
  g.car.rotation=Vector3(0,yaw,0)
  g.visual.rotation=Vector3.ZERO;g.sample_t=0.;g.impact_t=0.;g.steering=.40
  g.reset_vehicle_motion(0.)
  t.check(absf(g.steering)<.000001,"reset clears stale steering")
  for i in 12:g.update_drive(1./60.,0.,0.,true)
  g.reset_vehicle_motion(6.)
  var p:Vector3=g.car.position
  var heading:Vector3=-g.car.global_basis.z
  var right:Vector3=g.car.global_basis.x
  var y0:float=g.car.rotation.y
  var max_yaw:float=0.
  var max_steer:float=0.
  for i in 120:
   g.update_drive(1./60.,.2,0.,false)
   max_yaw=maxf(max_yaw,absf(wrapf(g.car.rotation.y-y0,-PI,PI)))
   max_steer=maxf(max_steer,absf(g.steering))
  var delta:Vector3=g.car.position-p
  print("STRAIGHT real asphalt heading=",direction," distance=",delta.dot(heading)," lateral=",delta.dot(right)," yaw_deg=",rad_to_deg(max_yaw)," steer=",max_steer)
  t.check(max_yaw<.015 and absf(delta.dot(right))<.17 and delta.dot(heading)>7. and max_steer<.00001,"no artificial steering pull with neutral input, intact asphalt")
 # Focus loss releases stale keys, independently of damage.
 var event:=InputEventKey.new();event.physical_keycode=KEY_D;event.keycode=KEY_D;event.pressed=true
 Input.parse_input_event(event);Input.flush_buffered_events()
 var was:bool=Input.is_physical_key_pressed(KEY_D)
 g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 t.check(was and not Input.is_physical_key_pressed(KEY_D),"focus-loss clears stale physical steering input")
 g.restart_arcade();g.paused=true
