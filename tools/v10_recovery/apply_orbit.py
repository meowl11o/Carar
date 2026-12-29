from pathlib import Path
import sys, shutil
p=Path(sys.argv[1]); scripts=p/'scripts'
f=scripts/'game.gd';s=f.read_text()
def repl(a,b):
 global s
 assert a in s, a
 s=s.replace(a,b,1)
if 'var orbit=' in s:raise SystemExit('already patched orbit')
repl('var cab_look=Vector2.ZERO','var cab_look=Vector2.ZERO\nvar orbit=preload("res://scripts/orbit_camera.gd").new()')
repl('func reset_state():\n','func reset_state():\n orbit.reset()\n')
repl('if not driving:update_focus()','if not driving:update_focus()\n elif not in_cab:place_drive_cam(dt)')
repl('if driving:in_cab=not in_cab;cab_look=Vector2.ZERO;place_drive_cam(1.)','if driving:in_cab=not in_cab;cab_look=Vector2.ZERO;orbit.initialized=false;place_drive_cam(1.)\n   KEY_H,KEY_HOME:\n    if driving and not in_cab:orbit.reset();place_drive_cam(1.)')
repl('if e is InputEventMouseButton and e.pressed and not driving:', '''if driving and not in_cab and (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or (state_test and DisplayServer.get_name()=="headless")):
  if e is InputEventMouseMotion:orbit.mouse_motion(e.relative)
  if e is InputEventMouseButton and e.pressed:
   if e.button_index==MOUSE_BUTTON_WHEEL_UP:orbit.zoom(-1.)
   if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:orbit.zoom(1.)
 if e is InputEventMouseButton and e.pressed and not driving:''')
repl('  place_drive_cam(dt)\n else:', '  if in_cab:place_drive_cam(dt)\n else:')
repl('driving=true;tool=false;in_cab=true','orbit.reset();driving=true;tool=false;in_cab=true')
repl('driving=false;speed=0;player.collision_layer=4','orbit.reset();driving=false;speed=0;player.collision_layer=4')
a=s.index(' else:\n  var at=car.to_global(Vector3(0,1.1,-.4))',s.index('func place_drive_cam('))
b=s.index('\nfunc recover():',a)
s=s[:a]+' else:orbit.update(self,dt,dt>=.99)'+s[b:]
repl('func recover():\n','func recover():\n orbit.reset()\n')
f.write_text(s)
shutil.copyfile(Path(__file__).with_name('orbit_camera.gd'),scripts/'orbit_camera.gd')
