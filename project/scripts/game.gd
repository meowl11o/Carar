extends Node3D
const LV=preload("res://scripts/level.gd")
const UI=preload("res://scripts/ui.gd")
const GRAPHICS=preload("res://scripts/graphics.gd")
const SAVE="user://beregovo_shift_v1.json"
const PARTS=["engine","radiator","battery","wheel","oil","cool","fuel","crate"]
const LABELS={"engine":"Двигатель","radiator":"Радиатор","battery":"Аккумулятор","wheel":"Левое переднее колесо","oil":"Канистра масла","cool":"Канистра тосола","fuel":"Канистра бензина","crate":"Почтовый ящик"}
const NUTS={"engine":3,"radiator":2,"battery":2,"wheel":4}
const SLOT={"engine":Vector3(.04,.525,-1.45),"radiator":Vector3(0,.61,-1.99),"battery":Vector3(-.54,.72,-1.23),"wheel":Vector3(-.88,.397,-1.34)}
const LOOSE={"engine":Vector3(-3.23,1.018,1.68),"radiator":Vector3(-3.23,1.018,-.22),"battery":Vector3(-1.64,.971,4.23),"wheel":Vector3(-2.24,.434,-2.06),"oil":Vector3(-.88,.971,4.24),"cool":Vector3(-.44,.971,4.24),"fuel":Vector3(.02,.971,4.24),"crate":Vector3(-2.78,.14,-6.69)}
const FILL={"oil":Vector3(.13,.965,-1.48),"cool":Vector3(.20,1.03,-1.99),"fuel":Vector3(.90,.92,1.46)}
const LUGS={"engine":[Vector3(-.24,.18,-.21),Vector3(.24,.18,-.21),Vector3(.17,.18,.21)],"radiator":[Vector3(-.235,.34,-.065),Vector3(.235,.34,-.065)],"battery":[Vector3(-.1,.263,0),Vector3(.1,.263,0)],"wheel":[Vector3(-.139,.093,0),Vector3(-.139,0,.093),Vector3(-.139,-.093,0),Vector3(-.139,0,-.093)]}
const SIZE={"engine":Vector3(.62,.44,.60),"radiator":Vector3(.56,.39,.1),"battery":Vector3(.3,.27,.21),"wheel":Vector3(.235,.71,.71),"oil":Vector3(.29,.4,.16),"cool":Vector3(.29,.4,.16),"fuel":Vector3(.29,.4,.16),"crate":Vector3(.72,.33,.50)}
var level
var ui
var graphics
var car:CharacterBody3D
var player:CharacterBody3D
var pivot:Node3D
var eye:Camera3D
var hand:Node3D
var cam:Camera3D
var visual:Node3D
var bonnet:Node3D
var drive_camera:Camera3D
var cap=Vector2.ZERO
var cab_look=Vector2.ZERO
var contact_shadow:MeshInstance3D
var contact_strength=1.
var steering_visual:Node3D
var speed_needle:Node3D
var rpm_needle:Node3D
var mirror_surface:MeshInstance3D
var mirror_view:SubViewport
var mirror_cam:Camera3D
var mirror_timer=0.
var mirror_slots:Array=[]
var mirror_quality:int=2
var mirror_interval:float=.0667
var mirror_width:int=320
var mirror_environment:Environment
var mirror_update_count:int=0
var lamps:Array=[]
var items={}
var fixed={}
var bolts={}
var contents={"oil":1,"cool":1,"fuel":1}
var wheels=[]
var held=""
var tool=false
var hood=true
var driving=false
var running=false
var in_cab=false
var mapmode=false
var paused=false
var started=false
var speed=0.
var vehicle=preload("res://scripts/vehicle_dynamics.gd").new()
var steering=0.
var fuel=0.
var oil=0.
var coolant=0.
var health=98.
var hour=8.15
var money=68
var jobs=0
var job=false
var loaded=false
var muted=false
var focus_id=""
var focus_text=""
var pickbest=99.
var last_floor=0.
var tyre_angle=0.
var road=.85
var sample_t=0.
var ticklight=0.
var timer_save=0.
var impact_t=0.
var menu_t=0.
var checkpoint=0.
var marker:MeshInstance3D
var ambience:AudioStreamPlayer
var motor:AudioStreamPlayer3D
var wheel_audio:AudioStreamPlayer3D
var sfx:AudioStreamPlayer
var tool_visual:Node3D
var debug_flags=[]
var savepath=SAVE
var state_test=false
var sound_cache={}
func obj(k):return level.model(k)
func collision(body,shape,pos):
 var c=CollisionShape3D.new();c.shape=shape;c.position=pos;body.add_child(c)
func bbox(sz):
 var b=BoxShape3D.new();b.size=sz;return b
func mat(col):
 var m=StandardMaterial3D.new();m.albedo_color=col;return m
func _ready():
 debug_flags=OS.get_cmdline_user_args()
 if "--selftest" in debug_flags or "--capture" in debug_flags or "--compat-save-test" in debug_flags or "--bench-graphics" in debug_flags or "--capture-aa" in debug_flags:savepath="user://spring_autotest_tmp.json";state_test=true
 level=LV.new();add_child(level)
 car=CharacterBody3D.new();car.name="Ladoga_04";add_child(car);car.floor_snap_length=.44;car.floor_max_angle=deg_to_rad(50);car.collision_layer=2;car.collision_mask=1
 collision(car,bbox(Vector3(1.70,1.38,4.06)),Vector3(0,.685,0))
 visual=Node3D.new();car.add_child(visual);visual.position.y=-.035;visual.add_child(obj("wagon")) # visual tyre contact correction, collision body/fit positions untouched
 contact_shadow=MeshInstance3D.new();var sh=PlaneMesh.new();sh.size=Vector2(2.40,4.72);sh.subdivide_width=12;sh.subdivide_depth=24;contact_shadow.mesh=sh;add_child(contact_shadow)
 var occ=ShaderMaterial.new();occ.shader=load("res://art/v04_contact_shadow.gdshader");occ.set_shader_parameter("ao_tex",load("res://art/scans/contact_ao.png"))
 if ResourceLoader.exists("res://art/road_height_v5.png"):occ.set_shader_parameter("road_height",load("res://art/road_height_v5.png"))
 contact_shadow.material_override=occ;contact_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;contact_shadow.layers=2
 visual.add_child(obj("column"))
 steering_visual=obj("steering");visual.add_child(steering_visual);steering_visual.position=Vector3(-.414,1.091,-.327)
 speed_needle=obj("needle");visual.add_child(speed_needle);speed_needle.position=Vector3(-.531,1.127,-.416)
 rpm_needle=obj("needle");visual.add_child(rpm_needle);rpm_needle.position=Vector3(-.342,1.127,-.416);rpm_needle.scale=Vector3(.92,.92,.92)
 # Real local optical viewpoints. The mirror render layer is excluded from
 # every mirror camera, avoiding recursive feedback and unnecessary rendering.
 mirror_environment=level.env.duplicate() as Environment
 mirror_environment.ssao_enabled=false;mirror_environment.ssil_enabled=false;mirror_environment.ssr_enabled=false
 mirror_environment.volumetric_fog_enabled=false;mirror_environment.glow_enabled=false
 for side in [0,-1,1]:create_vehicle_mirror(side)
 mirror_view=mirror_slots[0].view;mirror_cam=mirror_slots[0].cam;mirror_surface=mirror_slots[0].surface
 for lx in [-.60,.60]:
  var lamp=SpotLight3D.new();visual.add_child(lamp);lamp.position=Vector3(lx,.819,-2.27);lamp.rotation.x=-.044;lamp.spot_range=34.;lamp.spot_angle=29.;lamp.spot_attenuation=1.1;lamp.light_color=Color("#ffe3a7");lamp.light_energy=2.2;lamp.visible=false;lamps.append(lamp)
 bonnet=obj("bonnet");visual.add_child(bonnet);bonnet.position=Vector3(0,1.012,-.95)
 for loc in [Vector3(.88,.396,-1.34),Vector3(-.88,.396,1.36),Vector3(.88,.396,1.36)]:
  var wr=obj("wheel");visual.add_child(wr);wr.position=loc;wheels.append(wr)
 drive_camera=Camera3D.new();add_child(drive_camera);drive_camera.near=.04;drive_camera.fov=73
 cam=Camera3D.new();add_child(cam);cam.fov=54;cam.far=580
 player=CharacterBody3D.new();player.name="OnFoot";add_child(player);player.collision_layer=4;player.collision_mask=1|2
 var capsule=CapsuleShape3D.new();capsule.radius=.29;capsule.height=1.63;collision(player,capsule,Vector3(0,.82,0));player.floor_snap_length=.32
 pivot=Node3D.new();player.add_child(pivot);pivot.position.y=1.52
 eye=Camera3D.new();pivot.add_child(eye);eye.near=.035;eye.fov=68
 hand=Node3D.new();eye.add_child(hand);hand.position=Vector3(.34,-.31,-.80)
 tool_visual=obj("spanner");eye.add_child(tool_visual);tool_visual.position=Vector3(.34,-.32,-.53);tool_visual.rotation=Vector3(-.48,.20,.21);tool_visual.visible=false
 for k in PARTS:create_item(k)
 marker=MeshInstance3D.new();var sm=SphereMesh.new();sm.radius=.033;sm.height=.066;sm.radial_segments=9;sm.rings=4;marker.mesh=sm
 var mm=mat(Color("#ffbf55"));mm.emission_enabled=true;mm.emission=Color("#ffb447");mm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mm.no_depth_test=false;marker.material_override=mm;marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(marker);marker.visible=false
 make_audio()
 graphics=GRAPHICS.new();graphics.setup(self)
 ui=UI.new();add_child(ui);ui.setup(self)
 reset_state();cam.make_current();menu_camera();ui.showmenu(true)
 if state_test:call_deferred("testboot")
func src(k):
 if not sound_cache.has(k):
  var w=load("res://art/"+k+".wav")
  if k in ["shore","motor","tyres"]:w.loop_mode=AudioStreamWAV.LOOP_FORWARD;w.loop_end=int(w.data.size()/2)
  sound_cache[k]=w
 return sound_cache[k]
func make_audio():
 ambience=AudioStreamPlayer.new();add_child(ambience);ambience.stream=src("shore");ambience.volume_db=-9;ambience.play()
 motor=AudioStreamPlayer3D.new();car.add_child(motor);motor.stream=src("motor");motor.unit_size=8;motor.volume_db=-7
 wheel_audio=AudioStreamPlayer3D.new();car.add_child(wheel_audio);wheel_audio.stream=src("tyres");wheel_audio.unit_size=8;wheel_audio.volume_db=-20
 sfx=AudioStreamPlayer.new();add_child(sfx);sfx.volume_db=-8
func sound(k):
 if not muted:sfx.stream=src(k);sfx.play()
func toggle_mute():
 muted=not muted;AudioServer.set_bus_mute(0,muted)
func create_item(k):
 var b=RigidBody3D.new();add_child(b);b.name="piece_"+k;b.collision_layer=8;b.collision_mask=1|2;b.freeze=true
 var offset=Vector3.ZERO if k=="wheel" else Vector3.UP*SIZE[k].y*.5
 collision(b,bbox(SIZE[k]),offset)
 var m=obj(k);b.add_child(m);items[k]=b
func set_parent(body:Node3D,par:Node3D,p:Vector3):
 if body.get_parent()!=par:body.reparent(par,false)
 body.transform=Transform3D(Basis.IDENTITY,p)
func reset_state():
 cab_look=Vector2.ZERO;held="";tool=false;hood=true;driving=false;running=false;in_cab=false;speed=0.;car.velocity=Vector3.ZERO;steering=0.;tyre_angle=0.;hour=8.15;oil=0.;fuel=0.;coolant=0.;health=98.;money=68;jobs=0;job=false;loaded=false;contents={"oil":1,"cool":1,"fuel":1}
 car.position=Vector3(0,.16,0);car.rotation=Vector3.ZERO;visual.rotation=Vector3.ZERO;visual.position.y=-.035
 reset_vehicle_motion()
 player.position=Vector3(-2.58,.18,-3.39);player.rotation.y=-2.43;pivot.rotation.x=-.14;player.velocity=Vector3.ZERO
 for k in PARTS:
  var b=items[k];b.freeze=true;b.visible=k!="crate";b.collision_layer=8 if k!="crate" else 0
  set_parent(b,self,LOOSE[k]);fixed[k]=false;bolts[k]=0
 set_hood(true,true);motor.stop();wheel_audio.stop();marker.visible=false
 level.update_light(hour)
func has_save():return FileAccess.file_exists(savepath)
func start_session(from_save):
 reset_state();started=true
 if from_save:load_game()
 resume_game();timer_save=0.
 ui.say("TAB: карта и порядок сборки. В багажнике ничего не забыли?" if from_save else "Май 1998. Сначала собери машину. Подсказки и карта: TAB.")
func resume_game():
 paused=false;mapmode=false;ui.play();Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 if driving:drive_camera.make_current()
 else:eye.make_current()
func menu_camera():
 var a=menu_t*.035
 cam.position=Vector3(8.9+sin(a)*.95,3.28+sin(a*.4)*.20,-13.7+cos(a)*.37)
 cam.look_at(Vector3(-.65,1.16,-.1))
func _process(dt):
 update_vehicle_mirrors(dt)
 if not started:menu_t+=dt;menu_camera();update_contact_shadow();return
 if paused:return
 if mapmode:ui.map.queue_redraw();return
 if not driving:update_focus()
 tool_visual.visible=tool and not driving and held==""
 update_contact_shadow()
 ui.tick(dt)
func _unhandled_input(e):
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE and ui!=null and ui.graphics_visible():
  ui.close_graphics();get_viewport().set_input_as_handled();return
 if not started:return
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ESCAPE:
   if mapmode or paused:resume_game()
   else:paused=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;ui.showmenu(false)
   get_viewport().set_input_as_handled();return
  if e.keycode==KEY_TAB and not paused:
   if mapmode:resume_game()
   else:mapmode=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;ui.showjournal()
   get_viewport().set_input_as_handled();return
  if paused or mapmode:return
  match e.physical_keycode:
   KEY_E:
    if not driving:act()
   KEY_F:
    if driving:exit_car()
    elif nearcar():enter_car()
    else:ui.say("Подойди к водительской двери.")
   KEY_I:
    if driving:ignition()
   KEY_C:
    if driving:in_cab=not in_cab;cab_look=Vector2.ZERO;place_drive_cam(1.)
   KEY_T:
    if driving:return
    if held!="":ui.say("Сначала положи предмет клавишей G.");return
    tool=not tool;ui.say("Ключ 13 мм. Наведись на крепёж и нажми ЛКМ." if tool else "Инструмент убран.")
   KEY_G:
    if held!="":drop()
   KEY_F5:save_game();ui.say("Смена сохранена.")
   KEY_F9:
    if has_save():load_game();resume_game();ui.say("Загрузка смены.")
   KEY_SPACE:
    if not driving and player.is_on_floor():player.velocity.y=4.5
 if paused or mapmode:return
 if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not driving:
  player.rotation.y-=e.relative.x*.0024;pivot.rotation.x=clampf(pivot.rotation.x-e.relative.y*.00235,-1.40,1.35)
 if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and driving and in_cab:
  cab_look.x=clampf(cab_look.x-e.relative.x*.0022,-1.34,1.34);cab_look.y=clampf(cab_look.y-e.relative.y*.0022,-.92,.58)
 if e is InputEventMouseButton and e.pressed and not driving:
  if e.button_index==MOUSE_BUTTON_LEFT and tool:act()
func _physics_process(dt):
 if not started or paused or mapmode:return
 hour=fmod(hour+dt*.019,24.);ticklight+=dt;timer_save+=dt;impact_t=maxf(0,impact_t-dt)
 if ticklight>.35:level.update_light(hour);ticklight=0.
 if timer_save>40 and not state_test:save_game();timer_save=0
 if driving:
  var gas=float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
  var turn=float(Input.is_physical_key_pressed(KEY_A))-float(Input.is_physical_key_pressed(KEY_D))
  update_drive(dt,gas,turn,Input.is_physical_key_pressed(KEY_SPACE))
  place_drive_cam(dt)
 else:
  var f=float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
  var s=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
  var vec=(player.basis.x*s-player.basis.z*f).normalized()*(5.9 if Input.is_physical_key_pressed(KEY_SHIFT) else 3.65)*( .78 if held=="engine" or held=="wheel" else 1.)
  player.velocity.x=move_toward(player.velocity.x,vec.x,dt*22);player.velocity.z=move_toward(player.velocity.z,vec.z,dt*22)
  player.velocity.y-=dt*16;player.move_and_slide()
  if player.position.y<-2.85 or abs(player.position.x)>195 or player.position.z>98 or player.position.z<-200:
   player.position=Vector3(-2,.4,-6.6);player.velocity=Vector3.ZERO;ui.say("Вернулся на тропу у гаража.")
  if not car.is_on_floor():car.velocity.y-=18*dt;car.move_and_slide()
 bonnet.rotation.x=lerpf(bonnet.rotation.x,1.08 if hood else 0.,minf(1,dt*9))
 animate_cabin(dt)
func partname(k):
 if k in contents and contents[k]<=0:return "Пустая канистра"
 return LABELS.get(k,k)
func nearcar()->bool:return player.global_position.distance_to(car.to_global(Vector3(-.96,.5,0)))<2.6
func frontyard(id):
 if id=="board":return Vector3(-2.96,1.58,-6.05)
 if id=="gas":return Vector3(-46,1.20,-96.30)
 if id=="repair":return Vector3(-54,level.ground_at(-54,-94.5)+1.4,-95.12)
 if id=="shop":return Vector3(59.0,2.50,-121.4)
 return Vector3(90.1,1.27,-36.40)
func beginfocus():
 focus_id="";focus_text="";pickbest=99.;marker.visible=false
func point(id:String,p:Vector3,title:String,r=2.95,allow=.31,bias=0.):
 var vec=p-eye.global_position;var dist=vec.length()
 if dist>r or dist<.03:return
 var u=vec/dist;var angle=u.angle_to(-eye.global_basis.z)
 if angle>allow:return
 var score=angle*3.1+dist*.048+bias
 if score>=pickbest:return
 # Walls and props block use through the back of a building.
 if dist>.4:
  var qp=PhysicsRayQueryParameters3D.create(eye.global_position,p,1)
  var hit=get_world_3d().direct_space_state.intersect_ray(qp)
  if not hit.is_empty() and (hit.position as Vector3).distance_to(p)>.28:return
 pickbest=score;focus_id=id;focus_text=title;marker.visible=true;marker.global_position=p
func update_focus():
 beginfocus()
 if held!="":
  if NUTS.has(held):
   if held=="wheel" or hood:point("fit",car.to_global(SLOT[held]),"E  ·  Установить: "+LABELS[held],3.2,.63)
   if held!="wheel":point("hood",car.to_global(Vector3(-.45,1.0,-2.10)),"E  ·  Открыть капот" if not hood else "E  ·  Закрыть капот",2.4,.30,.8)
  elif contents.has(held):
   if held=="fuel" or hood:point("fill",car.to_global(FILL[held]),"E  ·  Заправить бак" if held=="fuel" else "E  ·  Залить в систему",3.1,.60)
   if not hood and held!="fuel":point("hood",car.to_global(Vector3(0,1.,-2.1)),"E  ·  Открыть капот",2.9,.45)
   if contents[held]==0:
    point("refill",frontyard("gas"),"E  ·  Наполнить канистру  /  12 ₣",3.25,.51)
  elif held=="crate":
   point("stow",car.to_global(Vector3(0,.88,2.08)),"E  ·  Положить почту в багажник",3.,.57)
   var des=destination()
   point("deliver",frontyard(des),"E  ·  Сдать груз  /  +85 ₣",3.25,.62)
  if focus_text=="":focus_text="В руках: "+partname(held)+"     ·     G положить"
  return
 for k in PARTS:
  if not items[k].visible or fixed[k] or (k=="crate" and loaded):continue
  var pt=items[k].global_position+Vector3.UP*(.03 if k=="wheel" else SIZE[k].y*.55)
  point("take:"+k,pt,"E  ·  Взять: "+partname(k),2.85,.30)
 for k in NUTS:
  if not fixed[k] or bolts[k]>=NUTS[k] or (k!="wheel" and not hood):continue
  var p=car.to_global(SLOT[k]+LUGS[k][bolts[k]])
  point("bolt:"+k,p,("ЛКМ  ·  Затянуть" if tool else "T  ·  Достать ключ")+"   /   "+LABELS[k]+"   %d/%d"%[bolts[k],NUTS[k]],3.1,.36,-.045)
 point("hood",car.to_global(Vector3(0,1.02,-2.13)),"E  ·  "+("Закрыть капот" if hood else "Открыть капот"),2.9,.29,.12)
 point("door",car.to_global(Vector3(-.91,.99,-.10)),"F / E  ·  Сесть за руль",2.7,.45,.13)
 if loaded:point("unstow",car.to_global(Vector3(0,.91,2.09)),"E  ·  Забрать почту из багажника",3.,.51)
 point("board",frontyard("board"),"E  ·  Лист заказов",3.0,.38)
 point("gas",frontyard("gas"),"E  ·  5 л бензина  /  14 ₣",3.4,.52)
 point("repair",frontyard("repair"),"E  ·  Обслужить машину  /  24 ₣",3.3,.52)
 point("shop",frontyard("shop"),"E  ·  Купить комплект расходников  /  18 ₣",3.3,.52)
 point("dock",frontyard("dock"),"E  ·  Пристань: приём почты",2.9,.45)
 if focus_text=="":focus_text="Осмотрись. Наводи точку на предметы и крепления."
func set_hood(on,instant=false):
 hood=on
 if instant:bonnet.rotation.x=1.08 if on else 0.
func act():
 update_focus()
 do_action(focus_id)
func do_action(id):
 if id.begins_with("take:"):pick(id.get_slice(":",1));return
 if id.begins_with("bolt:"):tighten(id.get_slice(":",1));return
 match id:
  "hood":set_hood(not hood);sound("thud")
  "fit":fit()
  "fill":pour()
  "refill":
   if money>=12:money-=12;contents[held]=1;sound("thud");ui.say("Канистра наполнена.")
   else:ui.say("Не хватает денег.")
  "door":enter_car()
  "board":
   if job:ui.say("Рейс открыт. Назначение: "+destname()+".")
   else:
    job=true;loaded=false;var it=items.crate;it.freeze=true;it.visible=true;it.collision_layer=8;set_parent(it,self,LOOSE.crate);ui.say("Заказ: забери ящик у доски. Доставка: "+destname()+".");sound("tool")
  "stow":
   if held=="crate":
    set_parent(items.crate,visual,Vector3(0,.66,1.52));items.crate.visible=false;held="";loaded=true;sound("thud");ui.say("Ящик в багажнике. Маршрут в журнале.")
  "unstow":
   if loaded:loaded=false;items.crate.visible=true;pick("crate");ui.say("Почта в руках. Неси до вывески.")
  "deliver":
   if held=="crate" and job:
    held="";items.crate.visible=false;items.crate.collision_layer=0;set_parent(items.crate,self,LOOSE.crate);loaded=false;job=false;jobs+=1;money+=85;sound("tool");ui.say("Рейс закрыт! +85 ₣. Следующий ждёт у гаража.");save_game()
  "gas":
   if car.position.distance_to(frontyard("gas"))>12:ui.say("Подгони автомобиль к колонке.")
   elif money<14:ui.say("Нужно 14 ₣.")
   elif fuel>25.:ui.say("Бак почти полон.")
   else:money-=14;fuel+=5.;sound("thud");ui.say("Заправлено 5 литров.")
  "repair":
   if car.position.distance_to(frontyard("repair"))>15:ui.say("Машина должна быть у мастерской.")
   elif money<24:ui.say("Нужно 24 ₣.")
   elif health>99:ui.say("Ремонт не требуется.")
   else:health=100.;money-=24;ui.say("Подвеска и кузов обслужены.");sound("tool")
  "shop":
   if money<18:ui.say("Нужно 18 ₣.")
   else:money-=18;oil=1.;coolant=1.;contents.oil=1;contents.cool=1;ui.say("Масло и тосол пополнены.");sound("thud")
  "dock":ui.say("Почту принимаем у вывески. Достань ящик из багажника.")
func pick(k):
 if held!="" or fixed[k] or not items[k].visible:return
 var b=items[k];b.freeze=true;b.collision_layer=0;b.linear_velocity=Vector3.ZERO;b.angular_velocity=Vector3.ZERO;set_parent(b,hand,Vector3.ZERO);held=k;tool=false
 if k=="wheel":b.rotation.y=.6
 sound("thud")
func drop():
 var k=held
 if k=="":return
 var b=items[k]
 var p=player.position-eye.global_basis.z*1.04+Vector3.UP*.65;p.y=maxf(p.y,level.ground_at(p.x,p.z)+.49)
 set_parent(b,self,p);held="";b.collision_layer=8;b.freeze=false;b.sleeping=false;b.linear_velocity=Vector3.ZERO
 ui.say("Положено: "+partname(k));sound("thud")
func fit():
 if not NUTS.has(held):return false
 var k=held
 if k!="wheel" and not hood:ui.say("Сначала открой капот.");return false
 if k=="radiator" and not fixed.engine:ui.say("Сначала установи двигатель.");return false
 set_parent(items[k],visual,SLOT[k]);items[k].freeze=true;items[k].collision_layer=0;fixed[k]=true;bolts[k]=0;held="";sound("thud")
 ui.say(LABELS[k]+" на месте. Возьми ключ [T], наведи на метку крепежа.");return true
func tighten(k):
 if not fixed[k] or bolts[k]>=NUTS[k]:return
 if not tool:ui.say("Нажми T, чтобы взять ключ 13 мм.");return
 bolts[k]+=1;sound("tool")
 ui.say(("Готово: " if bolts[k]>=NUTS[k] else "Крепёж %d/%d: "%[bolts[k],NUTS[k]])+LABELS[k])
func pour():
 var k=held
 if not contents.has(k):return false
 if contents[k]<=0:ui.say("Канистра пустая.");return false
 if k=="oil" and not fixed.engine:ui.say("Сначала поставь двигатель.");return false
 if k=="cool" and not fixed.radiator:ui.say("Нет радиатора.");return false
 if k!="fuel" and not hood:return false
 if k=="oil":oil=1.
 if k=="cool":coolant=1.
 if k=="fuel":fuel=minf(30.,fuel+5.)
 contents[k]=0;drop();ui.say("Залито: "+{"oil":"масло","cool":"тосол","fuel":"5 л бензина"}[k]+".");return true
func missing()->String:
 for k in NUTS:
  if not fixed[k]:return "не установлен: "+LABELS[k]
  if bolts[k]<NUTS[k]:return "не затянут крепёж: "+LABELS[k]
 if oil<.15:return "нет масла"
 if coolant<.15:return "нет охлаждающей жидкости"
 if fuel<.01:return "бак пуст"
 if health<=0:return "машине требуется ремонт"
 return ""
func enter_car():
 if held!="":ui.say("Сначала положи предмет или убери груз в багажник.");return
 driving=true;tool=false;in_cab=true;cab_look=Vector2.ZERO;marker.visible=false;player.collision_layer=0;player.collision_mask=0;drive_camera.make_current();place_drive_cam(1.)
 ui.say("I: ключ зажигания. C: вид снаружи.");sound("thud")
func exit_car():
 if maxf(absf(speed),Vector2(vehicle.world_velocity.x,vehicle.world_velocity.z).length())>1.3:ui.say("Сначала остановись.");return
 driving=false;speed=0;player.collision_layer=4;player.collision_mask=3;player.position=car.to_global(Vector3(-1.58,.16,-.12));player.velocity=Vector3.ZERO;player.rotation.y=car.rotation.y-PI/2;pivot.rotation.x=-.10;eye.make_current();wheel_audio.stop();reset_vehicle_motion();sound("thud")
func ignition():
 if running:running=false;motor.stop();ui.say("Зажигание выключено.");return
 var why=missing()
 if why!="":sound("starter");ui.say("Не заводится: "+why+".");return
 running=true;set_hood(false);sound("starter");motor.play();ui.say("Двигатель завёлся. Первая передача!")
func gear():
 if speed<-.2:return "R"
 if abs(speed)<.35:return "N"
 return str(clampi(int(abs(speed)/5.5)+1,1,4))
func update_drive(dt,gas,turn,brake):
 vehicle.step(self,float(dt),float(gas),float(turn),bool(brake))
 tyre_angle-=speed/.355*dt
 for w in wheels:w.rotation.x=tyre_angle
 if not wheels.is_empty():wheels[0].rotation.y=steering
 if fixed.wheel:
  items.wheel.rotation.x=tyre_angle;items.wheel.rotation.y=steering
 if running:
  fuel=maxf(0,fuel-dt*(.00045+.0038*abs(gas)+abs(speed)*.0004));health=maxf(0,health-abs(speed)*dt*.00045)
  motor.pitch_scale=clampf(.76+fmod(abs(speed),5.5)*.24+abs(gas)*.26,.68,2.4)
  if fuel<=0 or health<=0:running=false;motor.stop();ui.say("Мотор заглох.")
 var ground_speed=Vector2(vehicle.world_velocity.x,vehicle.world_velocity.z).length()
 var tyre_contact=ground_speed>2. and not vehicle.airborne
 if tyre_contact and not wheel_audio.playing:wheel_audio.play()
 elif not tyre_contact and wheel_audio.playing:wheel_audio.stop()
 wheel_audio.pitch_scale=clampf(.73+ground_speed*.047+vehicle.slip*.025,.72,2)
 wheel_audio.volume_db=lerpf(-20.,-9.,clampf(vehicle.slip/5.,0.,1.))
 if car.position.y<-2.35 or abs(car.position.x)>192 or car.position.z>96 or car.position.z<-196:recover();ui.say("Эвакуатор вернул машину в гараж.")
 elif absf(car.rotation.x)>1.10 or absf(car.rotation.z)>1.10 or (vehicle.airborne and absf(visual.rotation.z)>1.03):
  recover();ui.say("Машина перевернулась. Эвакуатор вернул её домой.")
func reset_vehicle_motion(initial_speed:float=0.):
 vehicle.reset(self,initial_speed)
 if not wheels.is_empty():wheels[0].rotation.y=0.
 if fixed.get("wheel",false) and items.has("wheel"):items.wheel.rotation.y=0.
func update_contact_shadow():
 var p=car.position
 var y=level.ground_at(p.x,p.z)+.037
 if abs(p.x)<4.03 and abs(p.z)<4.99:y=maxf(y,.119)
 contact_shadow.position=Vector3(p.x,y,p.z);contact_shadow.rotation.y=car.rotation.y
 var gap=maxf(0.,car.global_position.y-level.wheel_ground_at(p.x,p.z))
 var strength=1. if not vehicle.airborne else 1.-smoothstep(.10,.80,gap)
 if absf(strength-contact_strength)>.015:
  contact_strength=strength;contact_shadow.material_override.set_shader_parameter("strength",contact_strength)
 contact_shadow.visible=not level.low and car.position.y>-2. and strength>.01
func animate_cabin(dt):
 var steer_ang=clampf(steering*5.25,-2.25,2.25)
 steering_visual.rotation=Vector3(-.18,0,steer_ang)
 speed_needle.rotation.z=lerpf(speed_needle.rotation.z,deg_to_rad(135.-270.*clampf(abs(speed)*3.6/120.,0,1)),minf(dt*8.,1.))
 var rpm=0. if not running else (850.+abs(speed)*135.+(700. if Input.is_physical_key_pressed(KEY_W) else 0.))
 rpm_needle.rotation.z=lerpf(rpm_needle.rotation.z,deg_to_rad(135.-270.*clampf(rpm/6000.,0,1)),minf(dt*8.,1.))
 var night=hour<5.30 or hour>19.90
 for l in lamps:l.visible=running and night
func create_vehicle_mirror(side:int):
 var central=side==0
 var view=SubViewport.new();view.name="RearviewCenter" if central else ("RearviewLeft" if side<0 else "RearviewRight")
 view.size=Vector2i(320,120) if central else Vector2i(224,112)
 view.render_target_update_mode=SubViewport.UPDATE_DISABLED;view.transparent_bg=false
 view.msaa_3d=Viewport.MSAA_DISABLED
 add_child(view);view.world_3d=get_world_3d()
 var camera=Camera3D.new();view.add_child(camera);camera.current=true
 camera.fov=52. if central else 63.;camera.near=.045;camera.far=170.;camera.cull_mask=7
 camera.environment=mirror_environment
 var surface=MeshInstance3D.new();var quad=QuadMesh.new()
 quad.size=Vector2(.192,.067) if central else Vector2(.146,.075);surface.mesh=quad
 var material=StandardMaterial3D.new();material.albedo_texture=view.get_texture();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.uv1_scale=Vector3(-1.,1.,1.);material.uv1_offset=Vector3(1.,0.,0.)
 surface.material_override=material;surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;surface.layers=8
 visual.add_child(surface)
 surface.position=Vector3(0,1.469,-.352) if central else Vector3(float(side)*1.021,1.147,-.610)
 # Glass faces the driver's rearward-facing field of view, not the front bumper.
 surface.visible=false
 mirror_slots.append({"side":side,"view":view,"cam":camera,"surface":surface,"timer":0.,"active":false,"updates":0})
func apply_mirror_settings(quality:int,width:int,interval:float):
 mirror_quality=clampi(quality,0,3);mirror_width=width;mirror_interval=interval
 for slot in mirror_slots:
  var centre=int(slot.side)==0
  var w=width if centre else maxi(112,roundi(width*.70))
  var target_size=Vector2i(w,maxi(56,roundi(w*(.375 if centre else .51))))
  if slot.view.size!=target_size:slot.view.size=target_size
  slot.timer=0.;slot.active=false
  slot.view.render_target_update_mode=SubViewport.UPDATE_DISABLED
  slot.surface.visible=false
func mirror_is_in_view(surface:MeshInstance3D,main:Camera3D)->bool:
 if main==null or main.is_position_behind(surface.global_position):return false
 var pt=main.unproject_position(surface.global_position)
 var bounds=Rect2(Vector2(-55,-55),get_viewport().get_visible_rect().size+Vector2(110,110))
 return bounds.has_point(pt)
func update_vehicle_mirrors(dt):
 if mirror_slots.is_empty():return
 var live=started and driving and in_cab and not paused and not mapmode and not level.low and mirror_quality>0 and DisplayServer.get_name()!="headless"
 var main=get_viewport().get_camera_3d()
 var update_light_env=false
 for slot in mirror_slots:
  var side=int(slot.side)
  var enabled=live and (side==0 or mirror_quality>=2)
  slot.surface.visible=enabled
  var visible_now=enabled and mirror_is_in_view(slot.surface,main)
  if not visible_now:
   if slot.active:slot.view.render_target_update_mode=SubViewport.UPDATE_DISABLED
   slot.active=false
   continue
  slot.timer+=dt
  var due=not slot.active or mirror_quality==3 or slot.timer>=mirror_interval
  if due:
   slot.timer=0.;slot.active=true
   var optical=Vector3(0,1.394,2.19) if side==0 else Vector3(float(side)*1.095,1.14,-.534)
   slot.cam.global_transform=visual.global_transform*Transform3D(Basis(Vector3.UP,PI+float(side)*.20),optical)
   var next_mode=SubViewport.UPDATE_ALWAYS if mirror_quality==3 else SubViewport.UPDATE_ONCE
   if slot.view.render_target_update_mode!=next_mode:slot.view.render_target_update_mode=next_mode
   slot.updates+=1;mirror_update_count+=1;update_light_env=true
 if update_light_env:
  mirror_environment.ambient_light_energy=level.env.ambient_light_energy
  mirror_environment.ambient_light_color=level.env.ambient_light_color
  mirror_environment.fog_light_color=level.env.fog_light_color
func place_drive_cam(dt):
 if in_cab:
  var b=Basis(Vector3.UP,cab_look.x)*Basis(Vector3.RIGHT,-.092+cab_look.y)
  drive_camera.global_transform=visual.global_transform*Transform3D(b,Vector3(-.405,1.36,.073));drive_camera.fov=69.
 else:
  var at=car.to_global(Vector3(0,1.1,-.4));var dest=car.to_global(Vector3(0,2.65,5.75));dest.y=maxf(dest.y,level.ground_at(dest.x,dest.z)+1.)
  var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at,dest,1))
  if not hit.is_empty():dest=hit.position+(hit.normal as Vector3)*.21
  drive_camera.position=drive_camera.position.lerp(dest,minf(1.,dt*7.5));drive_camera.look_at(at);drive_camera.fov=68
func recover():
 if held!="":drop()
 running=false;motor.stop();wheel_audio.stop();speed=0;car.velocity=Vector3.ZERO;car.position=Vector3(0,.16,0);car.rotation=Vector3.ZERO;visual.rotation=Vector3.ZERO;visual.position.y=-.035;player.position=Vector3(-2.55,.2,-3.35);player.rotation.y=-2.43;player.velocity=Vector3.ZERO;driving=false;player.collision_mask=3;player.collision_layer=4;eye.make_current()
 reset_vehicle_motion()
 if health<=0:health=18
 if fuel<=0 and money<14:fuel=.7
 for k in PARTS:
  if not fixed[k] and k!=held and items[k].visible and (items[k].position.y<-2.3 or items[k].position.distance_to(Vector3.ZERO)>4.8):
   items[k].freeze=true;set_parent(items[k],self,LOOSE[k])
 ui.say("Машина у дома. Эвакуация бесплатная.")
func destination():return "dock" if jobs%2==0 else "shop"
func destname():return "Пристань 04" if destination()=="dock" else "Сельпо"
func objective():
 if job:
  if held=="crate":return "ПОЧТА   /   Уложи ящик в багажник или сдай у вывески"
  if loaded:return "В ПУТИ   /   "+destname()+"   ·   карта [Tab]"
  return "РЕЙС 04   /   Забери ящик у доски заказов"
 if missing()!="":return "ГАРАЖ 07   /   "+missing().capitalize()
 return "СМЕНА   /   Возьми заказ на доске у ворот гаража"
func journal():
 var s="КАРТА РАЙОНА / 04\n\n"
 for k in NUTS:s+=("● " if fixed[k] and bolts[k]>=NUTS[k] else "○ ")+LABELS[k]+("   %d/%d"%[bolts[k],NUTS[k]])+"\n"
 s+="\nМасло: "+("есть" if oil>.1 else "долить")+"   Тосол: "+("есть" if coolant>.1 else "долить")+"\nБензин: %.1f л    Кузов: %d%%\n\n"%[fuel,int(health)]
 s+="Деталь [E] → гнездо [E] → ключ [T] → подсвеченные болты [ЛКМ]. Залей жидкости под капотом, бензин справа сзади.\n\n"
 s+="Заказ: "+(destname()+" / +85 ₣" if job else "доска у ворот")+"\nРейсов закрыто: "+str(jobs);return s
func arr3(v:Vector3):return [v.x,v.y,v.z]
func v3(a):return Vector3(a[0],a[1],a[2])
func save_game():
 if not started:return false
 var xx={}
 for k in PARTS:
  var b=items[k];xx[k]={"p":arr3(b.global_position),"r":arr3(b.global_rotation),"fr":b.freeze}
 var dat={"v":1,"hour":hour,"money":money,"jobs":jobs,"job":job,"loaded":loaded,"held":held,"hood":hood,"fuel":fuel,"oil":oil,"coolant":coolant,"health":health,"fixed":fixed,"bolts":bolts,"contents":contents,"parts":xx,"car":arr3(car.position),"yaw":car.rotation.y,"player":arr3(player.position),"look":[player.rotation.y,pivot.rotation.x],"driving":driving,"cab":in_cab,"quality":level.low,"muted":muted}
 var f=FileAccess.open(savepath,FileAccess.WRITE);if not f:return false
 f.store_string(JSON.stringify(dat));f.close();return true
func load_game():
 var dat=JSON.parse_string(FileAccess.get_file_as_string(savepath))
 if not dat is Dictionary or dat.get("v",0)!=1:return false
 reset_state()
 hour=dat.hour;money=int(dat.money);jobs=int(dat.jobs);job=dat.job;loaded=dat.loaded;hood=dat.hood;fuel=dat.fuel;oil=dat.oil;coolant=dat.coolant;health=dat.health;fixed=dat.fixed;bolts=dat.bolts;contents=dat.contents
 for k in NUTS:bolts[k]=int(bolts[k])
 car.position=v3(dat.car);car.rotation.y=dat.yaw;player.position=v3(dat.player);player.rotation.y=dat.look[0];pivot.rotation.x=dat.look[1]
 for k in PARTS:
  var b=items[k];b.freeze=true
  if fixed[k]:set_parent(b,visual,SLOT[k]);b.collision_layer=0
  else:
   set_parent(b,self,v3(dat.parts[k].p));b.rotation=v3(dat.parts[k].r);b.freeze=dat.parts[k].fr;b.collision_layer=8
  if k=="crate":b.visible=job and not loaded;b.collision_layer=8 if b.visible else 0
 if dat.held!="":items[dat.held].visible=true;pick(dat.held)
 if loaded:set_parent(items.crate,visual,Vector3(0,.66,1.52));items.crate.visible=false
 set_hood(hood,true);muted=dat.muted;AudioServer.set_bus_mute(0,muted) # graphics now belong to their independent config
 if dat.driving:enter_car();in_cab=dat.cab
 level.update_light(hour);return true
func shutdown(code=0):
 set_process(false);set_physics_process(false)
 for p in [ambience,motor,wheel_audio,sfx]:
  if is_instance_valid(p):p.stop();p.stream=null
 sound_cache.clear()
 await get_tree().create_timer(.65,true,false,true).timeout
 get_tree().quit(code)
func quit_game():
 if started:save_game()
 shutdown()
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST and started:save_game()
func _exit_tree():
 for p in [ambience,motor,wheel_audio,sfx]:
  if is_instance_valid(p):p.stop();p.stream=null
 sound_cache.clear()
func testboot():
 if "--compat-save-test" in debug_flags:
  var ok=has_save() and load_game() and money==139 and jobs==1 and fixed.engine and missing()=="";print("V01 SAVE COMPAT ", "PASS" if ok else "FAIL", " money=",money," jobs=",jobs)
  await shutdown(0 if ok else 1)
 elif "--bench-graphics" in debug_flags:await preload("res://scripts/graphics_bench.gd").new().run(self)
 elif "--capture-aa" in debug_flags:await preload("res://scripts/graphics_capture.gd").new().run(self)
 elif "--capture" in debug_flags:await preload("res://scripts/tester.gd").new().capture(self)
 else:await preload("res://scripts/tester.gd").new().run(self)

