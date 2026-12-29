extends CanvasLayer
var game
var settings_open=false
var settings_initial=true
var settings_panel:Control
const GRAPHICS_PANEL=preload("res://scripts/graphics_panel.gd")
var root:Control
var hud:Control
var cover:Control
var mapwin:Control
var page
var map
var fmt=preload("res://art/body.ttf")
var hd=preload("res://art/display.ttf")
var top:Label
var status:Label
var objective:Label
var interact:Label
var interaction_plate:Panel
var toast:Label
var driving:Label
var footer:Label
var logtext:Label
var hint:Label
var cross:Label
var timer=0.
const MILK=Color("#f1e8cf")
const PINE=Color("#142d2b")
const MINT=Color("#b4dbaf")
const GOLD=Color("#f4ba70")
func panel(par,pos,sz,colour,roundness=5):
 var p=Panel.new();var b=StyleBoxFlat.new();b.bg_color=colour;b.set_corner_radius_all(roundness);p.add_theme_stylebox_override("panel",b)
 par.add_child(p);p.position=pos;p.size=sz;p.mouse_filter=Control.MOUSE_FILTER_IGNORE;return p
func txt(par,s,pos,sz,n=18,col=MILK,bold=false):
 var l=Label.new();par.add_child(l);l.position=pos;l.size=sz;l.text=s;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.add_theme_color_override("font_color",col);l.add_theme_font_override("font",hd if bold else fmt);l.add_theme_font_size_override("font_size",n);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func btn(par,s,pos,sz,action,primary=false):
 var b=Button.new();par.add_child(b);b.text=s;b.position=pos;b.size=sz;b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_override("font",hd);b.add_theme_font_size_override("font_size",19)
 for state in ["normal","hover","pressed","disabled"]:
  var st=StyleBoxFlat.new();st.set_corner_radius_all(3);st.content_margin_left=12;st.content_margin_right=12
  st.bg_color=GOLD.darkened(.06) if primary else Color("#385451")
  if state=="hover":st.bg_color=st.bg_color.lightened(.18)
  if state=="disabled":st.bg_color=Color("#263b38")
  b.add_theme_stylebox_override(state,st)
 for nam in ["font_color","font_hover_color","font_pressed_color"]:b.add_theme_color_override(nam,PINE if primary else MILK)
 b.pressed.connect(action);return b
func anchored(c,a:Vector2,off:Vector2):
 var sz=c.size;c.anchor_left=a.x;c.anchor_right=a.x;c.anchor_top=a.y;c.anchor_bottom=a.y;c.position=Vector2.ZERO;c.offset_left=off.x;c.offset_top=off.y;c.offset_right=off.x+sz.x;c.offset_bottom=off.y+sz.y
func setup(g):
 game=g;root=Control.new();add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 hud=Control.new();root.add_child(hud);hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var p=panel(hud,Vector2(24,22),Vector2(382,77),Color(.04,.071,.066,.78),4)
 panel(p,Vector2.ZERO,Vector2(4,77),GOLD,0)
 top=txt(p,"",Vector2(16,6),Vector2(354,27),18,GOLD,true)
 status=txt(p,"",Vector2(16,33),Vector2(354,34),15,MILK)
 objective=txt(hud,"",Vector2(25,106),Vector2(570,38),17,MILK,true)
 objective.add_theme_constant_override("outline_size",4);objective.add_theme_color_override("font_outline_color",Color("#28362f"))
 var plate=panel(hud,Vector2.ZERO,Vector2(736,44),Color(.040,.075,.069,.78))
 anchored(plate,Vector2(.5,1),Vector2(-368,-98));interaction_plate=plate
 interact=txt(plate,"",Vector2(12,1),Vector2(712,42),18,MILK,true);interact.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 footer=txt(hud,"",Vector2.ZERO,Vector2(1050,38),15,Color("#eee9d9"));anchored(footer,Vector2(.5,1),Vector2(-525,-45));footer.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 footer.add_theme_constant_override("outline_size",4);footer.add_theme_color_override("font_outline_color",Color("#27312f"))
 cross=txt(hud,"·",Vector2.ZERO,Vector2(36,36),30,MILK,true);anchored(cross,Vector2(.5,.5),Vector2(-18,-18));cross.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 driving=txt(hud,"",Vector2.ZERO,Vector2(395,84),28,MILK,true);anchored(driving,Vector2(1,1),Vector2(-420,-170));driving.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 driving.add_theme_constant_override("outline_size",6);driving.add_theme_color_override("font_outline_color",PINE)
 toast=txt(hud,"",Vector2.ZERO,Vector2(1200,45),20,GOLD,true);anchored(toast,Vector2(.5,1),Vector2(-600,-159));toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 toast.add_theme_constant_override("outline_size",5);toast.add_theme_color_override("font_outline_color",Color("#27312f"))
 cover=Control.new();root.add_child(cover);cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mapwin=Control.new();root.add_child(mapwin);mapwin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mapwin.visible=false
 var sheet=panel(mapwin,Vector2.ZERO,Vector2(940,534),Color("#182f2c"));anchored(sheet,Vector2(.5,.5),Vector2(-470,-267))
 txt(sheet,"БОРТОВОЙ ЖУРНАЛ   /   БЕРЕГОВОЕ",Vector2(25,15),Vector2(870,39),25,GOLD,true)
 map=preload("res://scripts/map.gd").new();map.game=g;sheet.add_child(map);map.position=Vector2(25,75);map.size=Vector2(515,380)
 logtext=txt(sheet,"",Vector2(560,70),Vector2(360,390),16,MILK);logtext.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;logtext.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 txt(sheet,"TAB / ESC   ЗАКРЫТЬ                    ●  ТЫ    ◯  АВТОМОБИЛЬ",Vector2(25,465),Vector2(848,46),15,MINT,true)
func showmenu(initial):
 settings_open=false;settings_panel=null
 for c in cover.get_children():
  c.hide();c.queue_free()
 cover.visible=true;hud.visible=false;mapwin.visible=false
 page=panel(cover,Vector2(0,0),Vector2(492,720),Color(.032,.065,.060,.91),0)
 page.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE);page.offset_right=492
 panel(page,Vector2(36,47),Vector2(52,5),GOLD,0)
 txt(page,"БЕРЕГОВОЕ   /   МАЙ 1998",Vector2(36,54),Vector2(440,50),20,GOLD,true)
 txt(page,"MY SPRING\nCARAR",Vector2(30,111),Vector2(453,146),67,MILK,true)
 txt(page,"ПОДОРОЖНАЯ  •  ВЫПУСК 05",Vector2(39,263),Vector2(425,26),16,MINT,true)
 var blurb=txt(page,"За воротами пахнет сырой землёй.\nВ гараже ждёт недособранный универсал.\nДо пристани всего один хороший запуск.",Vector2(39,309),Vector2(430,89),17,MILK)
 if not initial:blurb.text="Смена приостановлена.\nМир и автомобиль ждут тебя."
 var y=426
 if initial:
  var has=game.has_save()
  btn(page,"ПРОДОЛЖИТЬ" if has else "НАЧАТЬ СМЕНУ",Vector2(38,y),Vector2(412,48),func():game.start_session(has),true)
  if has:btn(page,"Начать заново…",Vector2(38,y+57),Vector2(412,40),func():confirm_new())
 else:
  btn(page,"ВЕРНУТЬСЯ ЗА РУЛЬ" if game.driving else "ПРОДОЛЖИТЬ СМЕНУ",Vector2(38,y),Vector2(412,48),func():game.resume_game(),true)
  btn(page,"Записать в гаражную книгу",Vector2(38,y+59),Vector2(412,38),func():game.save_game();game.resume_game();say("Смена записана."))
  btn(page,"Эвакуировать машину домой",Vector2(38,y+105),Vector2(412,38),func():game.recover();game.resume_game())
 var yy=582 if not initial else 540
 btn(page,"Настройки графики",Vector2(38,yy),Vector2(253,39),func():showgraphics(initial))
 btn(page,"Звук: "+("выкл" if game.muted else "вкл"),Vector2(302,yy),Vector2(148,39),func():game.toggle_mute();showmenu(initial))
 btn(page,"Выход",Vector2(38,yy+48),Vector2(412,37),func():game.quit_game())
 txt(page,"БЕРЕГОВОЙ АВТОКЛУБ     •     0.5",Vector2(38,665),Vector2(415,27),13,MINT,true)
func showgraphics(initial=true):
 if settings_open:return
 settings_initial=initial;settings_open=true;cover.visible=true;hud.visible=false;mapwin.visible=false
 if page:page.hide()
 settings_panel=GRAPHICS_PANEL.new();cover.add_child(settings_panel);settings_panel.setup(game.graphics,func():close_graphics())
func graphics_visible()->bool:
 return settings_open and is_instance_valid(settings_panel) and settings_panel.visible
func close_graphics():
 if not settings_open:return
 settings_open=false
 if is_instance_valid(settings_panel):settings_panel.hide();settings_panel.queue_free()
 settings_panel=null;showmenu(settings_initial)
func confirm_new():
 for c in page.get_children():c.queue_free()
 txt(page,"НАЧАТЬ СНАЧАЛА?",Vector2(38,142),Vector2(420,85),32,GOLD,true)
 txt(page,"Предыдущая записанная смена будет заменена.",Vector2(38,235),Vector2(440,50),15,MILK)
 btn(page,"Да, новая смена",Vector2(38,332),Vector2(412,49),func():game.start_session(false),true)
 btn(page,"Назад",Vector2(38,399),Vector2(412,42),func():showmenu(true))
func play():
 settings_open=false
 if is_instance_valid(settings_panel):settings_panel.hide();settings_panel.queue_free();settings_panel=null
 cover.visible=false;hud.visible=true;mapwin.visible=false
func showjournal():
 cover.visible=false;hud.visible=false;mapwin.visible=true
 map.queue_redraw();logtext.text=game.journal()
func say(s:String):
 timer=3.0
 if toast: toast.text=s
func tick(dt):
 if not hud.visible:return
 timer=maxf(0,timer-dt);if timer<=0:toast.text=""
 top.text="БЕРЕГОВОЕ    /    %02d:%02d" %[int(game.hour),int(fmod(game.hour,1.)*60)]
 status.text="%d ₣     ·     Рейсы: %d     ·     %s" %[game.money,game.jobs,"Ключ 13 мм" if game.tool else "Свободные руки" if game.held=="" else game.partname(game.held)]
 objective.text=game.objective()
 interact.text=game.focus_text if not game.driving else ("I  ·  Зажигание" if not game.running else "Двигатель работает")
 cross.visible=not game.driving
 interaction_plate.visible=not game.driving or not game.running
 var top_toast=toast.anchor_top<.5
 if game.driving and not top_toast:anchored(toast,Vector2(.5,0),Vector2(-600,10))
 elif not game.driving and top_toast:anchored(toast,Vector2(.5,1),Vector2(-600,-159))
 var mt="WASD ходить    E взаимодействие    ЛКМ ключ    T инструмент    G положить    Tab журнал    Esc пауза"
 if game.driving:mt="W/S газ и тормоз / реверс    A/D руль    Space ручник    Мышь обзор    C камера    I зажигание    F выйти    Tab карта"
 footer.text=mt
 driving.text=("%02d км/ч   %s\n%.1f л    ·    %d%%" %[roundi(abs(game.speed)*3.6),game.gear(),game.fuel,roundi(game.health)]) if game.driving else ""

