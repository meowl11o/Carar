extends RefCounted
func key(g,k:int):
 var e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;g._unhandled_input(e)
func mouse(g,x:float,y:float):
 var e=InputEventMouseMotion.new();e.relative=Vector2(x,y);g._unhandled_input(e)
func wheel(g,button:int):
 var e=InputEventMouseButton.new();e.button_index=button;e.pressed=true;g._unhandled_input(e)
func run(t,g):
 g.start_arcade()
 g.graphics.set_value("traffic",0,false)
 await g.get_tree().physics_frame
 t.check(not g.in_cab and g.driving,"arcade begins in orbit")
 g.place_drive_cam(1.)
 var from:Vector3=g.drive_camera.global_position
 var yaw:float=g.orbit.yaw
 mouse(g,TAU/.004,0.)
 t.check(absf(wrapf(g.orbit.yaw-yaw,-PI,PI))<.001,"free 360 degree mouse orbit")
 mouse(g,PI/.004,0.)
 g.place_drive_cam(1.)
 t.check(g.drive_camera.global_position.distance_to(from)>4.,"mouse moves camera to opposite side")
 mouse(g,0.,3000.)
 t.check(is_equal_approx(g.orbit.pitch,g.orbit.MAX_PITCH),"orbit upper pitch limit")
 mouse(g,0.,-6000.)
 t.check(is_equal_approx(g.orbit.pitch,g.orbit.MIN_PITCH),"orbit lower pitch limit")
 for i in 30:wheel(g,MOUSE_BUTTON_WHEEL_UP)
 t.check(is_equal_approx(g.orbit.distance,3.2),"mouse wheel minimum zoom")
 for i in 30:wheel(g,MOUSE_BUTTON_WHEEL_DOWN)
 t.check(is_equal_approx(g.orbit.distance,12.5),"mouse wheel maximum zoom")
 key(g,KEY_H)
 t.check(is_zero_approx(g.orbit.yaw) and is_equal_approx(g.orbit.distance,g.orbit.DEFAULT_DISTANCE),"H restores default orbit")
 mouse(g,222.,65.)
 var remembered:float=g.orbit.yaw
 key(g,KEY_C)
 t.check(g.in_cab and g.drive_camera.current,"C switches to cabin camera")
 key(g,KEY_C)
 t.check(not g.in_cab and is_equal_approx(g.orbit.yaw,remembered),"C returns to remembered orbit")
 # Obstruction is a real physics body on the traffic layer.
 key(g,KEY_H)
 var body=StaticBody3D.new();body.collision_layer=16;body.collision_mask=0;g.add_child(body)
 var anchor:Vector3=g.orbit.anchor
 var toward:Vector3=(g.drive_camera.global_position-anchor).normalized()
 body.global_position=anchor+toward*2.7
 var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(1.6,2.,1.35);shape.shape=box;body.add_child(shape)
 await g.get_tree().physics_frame
 g.place_drive_cam(1.)
 var near:float=g.orbit.boom
 t.check(g.orbit.obstructed and near<4.2,"camera retracts at real traffic obstacle")
 body.queue_free();await g.get_tree().physics_frame;await g.get_tree().physics_frame
 g.place_drive_cam(.016)
 t.check(g.orbit.boom>near and g.orbit.boom<g.orbit.distance,"camera smooth extension after obstacle cleared")
 key(g,KEY_R)
 t.check(is_zero_approx(g.orbit.yaw) and g.driving,"arcade R resets orbit to safe respawn")
 g.speed=0.;g.reset_vehicle_motion()
 key(g,KEY_F)
 t.check(not g.driving and g.eye.current and is_zero_approx(g.orbit.yaw),"F exits and resets orbit")
