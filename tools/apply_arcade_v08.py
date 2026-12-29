"""Apply the v0.8 arcade mode only, preserving all career save and damage code.
Usage: python3 apply_arcade.py /path/to/project
Run after the crash-damage patch; exact replacements fail loudly on mismatch.
"""
from pathlib import Path
import sys
root=Path(sys.argv[1]); gp=root/'scripts/game.gd'; up=root/'scripts/ui.gd'
g=gp.read_text();u=up.read_text()
def repl(s,old,new,name):
 if s.count(old)!=1:raise RuntimeError(f'{name}: expected exactly one matching source block, got {s.count(old)}')
 return s.replace(old,new,1)
if 'var arcade_mode=' in g:raise RuntimeError('Arcade patch already applied')
g=repl(g,'var started=false\n','var started=false\nvar arcade_mode=false # session-only; never stored in the career save\nvar arcade_reset_lock=0. # brief brake after a safe respawn\n','mode field')
g=repl(g,'func start_session(from_save):\n reset_state();started=true','func start_session(from_save):\n arcade_mode=false\n reset_state();started=true\n player.collision_layer=4;player.collision_mask=3','career start')
insert='''func start_arcade():
 arcade_mode=true
 started=true
 _prepare_arcade_vehicle()
 enter_car();in_cab=false;running=true;motor.play();resume_game()
 ui.say("Свободный заезд! R — бесплатно восстановить машину. C — сменить камеру.")
func _prepare_arcade_vehicle():
 # Repair runtime damage/debris first, then rebuild the complete original car.
 # Career assembly and save data are not used in this independent session.
 repair_crash_damage()
 reset_state()
 player.collision_layer=4;player.collision_mask=3
 for k in NUTS:
  var b:RigidBody3D=items[k]
  b.freeze=true;b.linear_velocity=Vector3.ZERO;b.angular_velocity=Vector3.ZERO;b.collision_layer=0;b.collision_mask=1|2
  set_parent(b,visual,SLOT[k]);b.visible=true;fixed[k]=true;bolts[k]=NUTS[k]
 for k in ["oil","cool","fuel","crate"]:
  var b:RigidBody3D=items[k]
  b.freeze=true;b.linear_velocity=Vector3.ZERO;b.angular_velocity=Vector3.ZERO;b.visible=false;b.collision_layer=0
 oil=1.;coolant=1.;fuel=0.;health=100.;money=0;contents={"oil":0,"cool":0,"fuel":0}
 # A straight, open driveway rather than a potentially obstructed garage bay.
 car.position=Vector3(.1,level.wheel_ground_at(.1,-10.)+.10,-10.)
 car.rotation=Vector3.ZERO;visual.rotation=Vector3.ZERO;set_hood(false,true)
 reset_vehicle_motion()
 player.position=Vector3(-1.9,level.ground_at(-1.9,-10.)+.16,-10.)
 player.rotation.y=-PI/2;pivot.rotation.x=-.1;player.velocity=Vector3.ZERO
 timer_save=0.;impact_t=0.;arcade_reset_lock=.35
func restart_arcade():
 if not arcade_mode or not started:return
 var was_driving=driving;var old_cab=in_cab;var old_hour=hour
 _prepare_arcade_vehicle()
 hour=old_hour;level.update_light(hour)
 if was_driving:
  enter_car();in_cab=old_cab;running=true;motor.play();place_drive_cam(1.)
 else:
  eye.make_current()
 resume_game();ui.say("Машина полностью восстановлена. Свободный заезд продолжается.")
func return_to_menu():
 # Switching away from a career writes its own normal save; the arcade
 # session never creates, loads, or overwrites that file.
 if started and not arcade_mode:save_game()
 started=false;paused=false;mapmode=false;arcade_mode=false
 reset_state();player.collision_layer=4;player.collision_mask=3
 cam.make_current();menu_camera();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 ui.showmenu(true)
'''
g=repl(g,'func resume_game():\n',insert+'func resume_game():\n','arcade methods')
g=repl(g,'   KEY_T:\n    if driving:return','   KEY_R:\n    if arcade_mode:restart_arcade()\n   KEY_T:\n    if driving or arcade_mode:return','arcade R')
g=repl(g,'   KEY_F5:save_game();ui.say("Смена сохранена.")\n   KEY_F9:\n    if has_save():load_game();resume_game();ui.say("Загрузка смены.")','   KEY_F5:\n    if arcade_mode:ui.say("Свободный заезд не сохраняется.")\n    elif save_game():ui.say("Смена сохранена.")\n   KEY_F9:\n    if arcade_mode:ui.say("Карьера не затрагивается в свободном заезде.")\n    elif has_save():load_game();resume_game();ui.say("Загрузка смены.")','save keys')
g=repl(g,'if timer_save>40 and not state_test:save_game();timer_save=0','if timer_save>40 and not state_test and not arcade_mode:save_game();timer_save=0','autosave')
g=repl(g,'  update_drive(dt,gas,turn,Input.is_physical_key_pressed(KEY_SPACE))','  var restart_brake=arcade_mode and arcade_reset_lock>0.\n  if restart_brake:\n   arcade_reset_lock=maxf(0.,arcade_reset_lock-dt);gas=0.;turn=0.\n  update_drive(dt,gas,turn,restart_brake or Input.is_physical_key_pressed(KEY_SPACE))','restart input lock')
g=repl(g,'func update_focus():\n beginfocus()','func update_focus():\n beginfocus()\n if arcade_mode:\n  point("door",car.to_global(Vector3(-.91,.99,-.10)),"F / E  ·  Сесть за руль",2.7,.45,.13)\n  if focus_text=="":focus_text="Свободный заезд  ·  R восстановить машину"\n  return','focus')
g=repl(g,'func do_action(id):\n','func do_action(id):\n if arcade_mode:\n  if id=="door":enter_car()\n  return\n','arcade world interactions')
g=repl(g,' if fuel<.01:return "бак пуст"',' if not arcade_mode and fuel<.01:return "бак пуст"','ignition fuel')
g=repl(g,'  fuel=maxf(0,fuel-dt*(.00045+.0038*abs(gas)+abs(speed)*.0004));health=maxf(0,health-abs(speed)*dt*.00045)','  if not arcade_mode:fuel=maxf(0,fuel-dt*(.00045+.0038*abs(gas)+abs(speed)*.0004))\n  health=maxf(0,health-abs(speed)*dt*.00045)','fuel consumption')
g=repl(g,'  if fuel<=0 or health<=0:running=false;motor.stop();ui.say("Мотор заглох.")','  if (not arcade_mode and fuel<=0) or health<=0:running=false;motor.stop();ui.say("Мотор заглох." if not arcade_mode else "Мотор повреждён. R — восстановить машину.")','arcade stall')
g=repl(g,'func recover():\n','func recover():\n if arcade_mode:restart_arcade();return\n','arcade recover')
g=repl(g,'func objective():\n','func objective():\n if arcade_mode:return "СВОБОДНЫЙ ЗАЕЗД   /   R — восстановить машину"\n','arcade objective')
g=repl(g,'func journal():\n','func journal():\n if arcade_mode:\n  return "АРКАДА / БЕРЕГОВОЕ\\n\\nСвободный заезд. Машина собрана; топливо, покупки и сборка не нужны.\\n\\nR — полный ремонт и возврат к гаражу.\\nC — смена камеры.\\nF — выйти из машины.\\n\\nСостояние кузова: %d%%\\n\\n%s"%[roundi(health),damage.report()]\n','arcade map')
g=repl(g,'func save_game():\n if not started:return false','func save_game():\n if not started or arcade_mode:return false','hard save isolation')
g=repl(g,'func load_game():\n','func load_game():\n if arcade_mode:return false\n','hard load isolation')
g=repl(g,' if started:save_game()\n shutdown()',' if started and not arcade_mode:save_game()\n shutdown()','quit isolation')
g=repl(g,'if what==NOTIFICATION_WM_CLOSE_REQUEST and started:save_game()','if what==NOTIFICATION_WM_CLOSE_REQUEST and started and not arcade_mode:save_game()','window close isolation')
# Keep the old start/continue labels and the original profile UI. Replace only title/menu and HUD lines.
a=u.index('func showmenu(initial):');b=u.index('func showgraphics(',a)
menu='''func showmenu(initial):
 settings_open=false;settings_panel=null
 for c in cover.get_children():
  c.hide();c.queue_free()
 cover.visible=true;hud.visible=false;mapwin.visible=false
 page=panel(cover,Vector2(0,0),Vector2(492,720),Color(.032,.065,.060,.94),0)
 page.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE);page.offset_right=492
 panel(page,Vector2(36,33),Vector2(52,5),GOLD,0)
 txt(page,"БЕРЕГОВОЕ   /   АПРЕЛЬ 1998",Vector2(36,43),Vector2(440,40),19,GOLD,true)
 txt(page,"MY SPRING\nCARAR",Vector2(30,85),Vector2(453,146),67,MILK,true)
 txt(page,"СВОБОДНЫЙ ЗАЕЗД  •  ВЫПУСК 08",Vector2(39,233),Vector2(425,26),16,MINT,true)
 if initial:
  txt(page,"01   КАРЬЕРА",Vector2(38,269),Vector2(412,28),16,GOLD,true)
  var has=game.has_save()
  btn(page,"ПРОДОЛЖИТЬ" if has else "НАЧАТЬ СМЕНУ",Vector2(38,305),Vector2(412,45),func():game.start_session(has),true)
  if has:btn(page,"Начать заново…",Vector2(38,356),Vector2(412,31),func():confirm_new())
  else:txt(page,"Собери универсал, заработай на доставках.",Vector2(38,354),Vector2(412,32),15,MILK)
  panel(page,Vector2(38,398),Vector2(412,1),Color("#49645a"),0)
  txt(page,"02   АРКАДА",Vector2(38,409),Vector2(412,26),16,MINT,true)
  var arcade=btn(page,"АРКАДА — СВОБОДНЫЙ ЗАЕЗД",Vector2(38,444),Vector2(412,46),func():game.start_arcade())
  arcade.add_theme_font_size_override("font_size",18)
  txt(page,"Без сборки и бензина. R — полный ремонт.",Vector2(38,494),Vector2(412,29),15,MILK)
 else:
  var mode_title="АРКАДА  /  СВОБОДНЫЙ ЗАЕЗД" if game.arcade_mode else "КАРЬЕРА  /  СМЕНА НА ПАУЗЕ"
  txt(page,mode_title,Vector2(38,273),Vector2(412,38),17,GOLD,true)
  if game.arcade_mode:
   btn(page,"ВЕРНУТЬСЯ В ЗАЕЗД",Vector2(38,319),Vector2(412,47),func():game.resume_game(),true)
   btn(page,"Рестарт машины  [R]",Vector2(38,377),Vector2(412,38),func():game.restart_arcade())
   txt(page,"Ремонт бесплатный. Карьера не меняется.",Vector2(38,421),Vector2(412,34),15,MINT)
   btn(page,"В главное меню",Vector2(38,469),Vector2(412,38),func():game.return_to_menu())
  else:
   btn(page,"ВЕРНУТЬСЯ ЗА РУЛЬ" if game.driving else "ПРОДОЛЖИТЬ СМЕНУ",Vector2(38,319),Vector2(412,47),func():game.resume_game(),true)
   btn(page,"Записать в гаражную книгу",Vector2(38,377),Vector2(412,38),func():game.save_game();game.resume_game();say("Смена записана."))
   btn(page,"Эвакуировать машину домой",Vector2(38,423),Vector2(412,38),func():game.recover();game.resume_game())
   btn(page,"В главное меню",Vector2(38,469),Vector2(412,38),func():game.return_to_menu())
 var yy=540
 btn(page,"Настройки графики",Vector2(38,yy),Vector2(253,39),func():showgraphics(initial))
 btn(page,"Звук: "+("выкл" if game.muted else "вкл"),Vector2(302,yy),Vector2(148,39),func():game.toggle_mute();showmenu(initial))
 btn(page,"Выход",Vector2(38,yy+48),Vector2(412,37),func():game.quit_game())
 txt(page,"БЕРЕГОВОЙ АВТОКЛУБ     •     0.8",Vector2(38,665),Vector2(415,27),13,MINT,true)
'''
menu=menu.replace('"MY SPRING\nCARAR"','"MY SPRING\\nCARAR"')
u=u[:a]+menu+u[b:]
u=repl(u,' top.text="БЕРЕГОВОЕ    /    %02d:%02d" %[int(game.hour),int(fmod(game.hour,1.)*60)]\n status.text="%d ₣     ·     Рейсы: %d     ·     %s" %[game.money,game.jobs,"Ключ 13 мм" if game.tool else "Свободные руки" if game.held=="" else game.partname(game.held)]',' top.text=("АРКАДА" if game.arcade_mode else "БЕРЕГОВОЕ")+"    /    %02d:%02d" %[int(game.hour),int(fmod(game.hour,1.)*60)]\n status.text="Свободный заезд   ·   Ремонт [R]" if game.arcade_mode else "%d ₣     ·     Рейсы: %d     ·     %s" %[game.money,game.jobs,"Ключ 13 мм" if game.tool else "Свободные руки" if game.held=="" else game.partname(game.held)]','arcade HUD')
u=repl(u,' footer.text=mt\n driving.text=("%02d км/ч   %s\\n%.1f л    ·    %d%%" %[roundi(abs(game.speed)*3.6),game.gear(),game.fuel,roundi(game.health)]) if game.driving else ""',' if game.arcade_mode:mt="W/S газ и тормоз / реверс    A/D руль    Space ручник    C камера    R рестарт    F выйти    Tab карта" if game.driving else "WASD ходить    F сесть за руль    R рестарт машины    Tab карта    Esc пауза"\n footer.text=mt\n driving.text=""\n if game.driving:\n  driving.text=("%02d км/ч   %s\\nКУЗОВ %d%%  ·  R РЕМОНТ"%[roundi(abs(game.speed)*3.6),game.gear(),roundi(game.health)]) if game.arcade_mode else ("%02d км/ч   %s\\n%.1f л    ·    %d%%" %[roundi(abs(game.speed)*3.6),game.gear(),game.fuel,roundi(game.health)])','arcade speedometer')
# Commit both only after every exact replacement succeeded.
gp.write_text(g);up.write_text(u)
print('Arcade mode patch applied:',root)
