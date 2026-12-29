from pathlib import Path
import sys
p=Path(sys.argv[1])/'scripts'
def edit(name, replacements):
    f=p/name;s=f.read_text()
    for a,b in replacements:
        if b in s: continue
        if s.count(a)!=1: raise RuntimeError(f'{name}: anchor mismatch: {a}')
        s=s.replace(a,b)
    f.write_text(s)
edit("vehicle_dynamics.gd",[
(" g.speed=initial_speed\n"," g.speed=initial_speed\n g.steering=0.\n"),
(" var requested_steer:float=turn*lerpf"," turn=clampf(turn,-1.,1.) if is_finite(turn) else 0.\n if absf(turn)<.0001:turn=0.\n var requested_steer:float=turn*lerpf"),
(" g.steering=move_toward(float(g.steering),clampf(requested_steer,-.58,.58),dt*1.9)"," g.steering=move_toward(float(g.steering) if is_finite(float(g.steering)) else 0.,clampf(requested_steer,-.58,.58),dt*1.9)\n if absf(g.steering)<.000001:g.steering=0."),
])
edit("game.gd",[
("var steering=0.\n","var steering=0.\nvar _steering_damage_warned:bool=false\n"),
(" vehicle.step(self,float(dt),float(gas),float(turn),bool(brake))"," vehicle.step(self,float(dt),float(gas),float(turn),bool(brake))\n var steering_pull:float=absf(vehicle_damage_steering_pull())\n if steering_pull<.004:_steering_damage_warned=false\n elif not _steering_damage_warned and absf(float(turn))<.005 and absf(speed)>3.:\n  _steering_damage_warned=true\n  ui.say(\"Повреждено рулевое: машину уводит. R — ремонт.\" if arcade_mode else \"Повреждено рулевое: машину уводит. Нужен ремонт в мастерской.\")"),
("func _notification(what):\n","func _notification(what):\n if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:\n  # Release stale driving keys without altering momentum or damaged steering.\n  for code in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_SPACE,KEY_SHIFT]:\n   var event:=InputEventKey.new()\n   event.physical_keycode=code;event.keycode=code;event.pressed=false\n   Input.parse_input_event(event)\n  Input.flush_buffered_events()\n"),
])
