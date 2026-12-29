#!/usr/bin/env python3
import pathlib,sys,shutil
root=pathlib.Path(sys.argv[1]);here=pathlib.Path(__file__).parent
shutil.copy2(here/'solar_clock.gd',root/'scripts/solar_clock.gd')
p=root/'scripts/level.gd';s=p.read_text()
if 'const SOLAR_CLOCK=' not in s:
 s=s.replace('extends Node3D','extends Node3D\nconst SOLAR_CLOCK=preload("res://scripts/solar_clock.gd")',1)
 old=' var sky=Sky.new()';assert old in s;s=s.replace(old,old+'\n sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL',1)
 old='func update_light(hour:float):\n var a=(hour-6.0)*PI/13.7;var elev=sin(a) # April sunrise 06:00, sunset 19:42\n var sd=Vector3(-cos(a)*.95,elev*.92,-.42).normalized()';assert old in s
 s=s.replace(old,'''func solar_phase(hour:float)->float:return SOLAR_CLOCK.phase(hour)
func update_light(hour:float):
 var a=solar_phase(hour);var elev=sin(a)
 var sd=SOLAR_CLOCK.direction(hour)''',1);p.write_text(s)
p=root/'scripts/game.gd';s=p.read_text()
if 'const SCENE_CLOCK=' not in s:
 s=s.replace('extends Node3D','extends Node3D\nconst SCENE_CLOCK=preload("res://scripts/solar_clock.gd")',1)
 s=s.replace('var ticklight=0.\n','',1)
 old=' if mapmode:ui.map.queue_redraw();return\n if not driving:update_focus()';assert old in s
 s=s.replace(old,' if mapmode:ui.map.queue_redraw();return\n advance_scene_clock(dt)\n if not driving:update_focus()',1)
 old=' hour=fmod(hour+dt*.019,24.);ticklight+=dt;timer_save+=dt;impact_t=maxf(0,impact_t-dt)\n if ticklight>.35:level.update_light(hour);ticklight=0.';assert old in s
 s=s.replace(old,' timer_save+=dt;impact_t=maxf(0,impact_t-dt)',1)
 old='func _unhandled_input(e):';assert old in s
 s=s.replace(old,'''func advance_scene_clock(dt:float)->void:
 if not started or paused or mapmode:return
 hour=SCENE_CLOCK.advance(hour,dt)
 level.update_light(hour)
func _unhandled_input(e):''',1)
 p.write_text(s)
p=root/'art/sky_real.gdshader';s=p.read_text()
old='hash(floor(uv*vec2(2400.,1200.)))'
if old in s:s=s.replace(old,'hash(floor(vec2(fract(uv.x),uv.y)*vec2(2400.,1200.)))',1);p.write_text(s)
print('Clock recovery applied',root)
