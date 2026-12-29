extends Control
# A dedicated graphics page with live/autosaved options supplied by game.graphics.
# Option availability and values come from the manager, never hard-coded guesses.
const MILK=Color("#f1e8cf")
const PINE=Color("#142d2b")
const MINT=Color("#b4dbaf")
const GOLD=Color("#f4ba70")
const SOFT=Color("#9baa99")
const DARK=Color("#102522")
const FRAME=Color("#34534c")
const BODY=preload("res://art/body.ttf")
const HEAD=preload("res://art/display.ttf")

var manager
var preset_buttons:Dictionary={}
var choices:Dictionary={}
var profile_status:Label
var back_action:Callable
var refreshing=false

const PROFILES=[
 ["low","НИЗКИЙ"],["medium","СРЕДНИЙ"],["high","ВЫСОКИЙ"],["ultra","УЛЬТРА"]
]
const PROFILE_DESC={
 "low":"Экономия ресурсов • проще тени и растительность",
 "medium":"Баланс качества и скорости • умеренная нагрузка",
 "high":"Детальная картинка • больше нагрузки на видеокарту",
 "ultra":"Максимум доступного • выше нагрузка на GPU и видеопамять",
 "custom":"Ручная настройка • индивидуальный набор параметров"
}
const PROFILE_NAMES={"low":"НИЗКИЙ","medium":"СРЕДНИЙ","high":"ВЫСОКИЙ","ultra":"УЛЬТРА","custom":"СВОЙ"}
const IMAGE_ROWS=[
 ["msaa","MSAA","Сглаживает края геометрии, не рябь самих текстур."],
 ["screen_aa","Экранное AA","Сглаживание готового кадра."],
 ["taa","TAA","Временное сглаживание: уменьшает рябь в движении."],
 ["scale","Масштаб рендера","Ниже масштаб — легче для GPU."],
 ["filter","Фильтрация","Чёткость текстур под углом; 16× для дорог."],
 ["blur","Размытие в движении","Мягкое приближение по скорости и движению камеры, интерфейс резкий."],
 ["grade","Цветокоррекция","Нейтральные цвета или кинематографическая оттепель."]
]
const WORLD_ROWS=[
 ["traffic","Трафик","Физические машины на дорогах. Выключи для пустой трассы."],
 ["shadows","Тени","Дальность и детализация теней."],
 ["effects","Эффекты","Дымка и доступные эффекты света."],
 ["beam","Лучи фар","Объёмный свет Forward+; мягкая световая имитация OpenGL."],
 ["reflection","Отражения","Качество отражений воды и материалов."],
 ["mirror","Зеркала автомобиля","Частота обновления центрального и боковых зеркал."],
 ["foliage","Растительность","Дальность, плотность и уровень деталей."]
]
const DISPLAY_ROWS=[
 ["window_mode","Режим окна","Окно или полноэкранный режим."],
 ["resolution","Разрешение","Размер вывода изображения."],
 ["vsync","Вертикальная синхронизация","Убирает разрывы; меняет задержку."],
 ["fps","Ограничение FPS","Ограничивает частоту кадров."]
]
func style(color:Color,border:Color=Color.TRANSPARENT,rad:int=5)->StyleBoxFlat:
 var s=StyleBoxFlat.new();s.bg_color=color;s.border_color=border;s.set_border_width_all(1 if border.a>0. else 0);s.set_corner_radius_all(rad)
 s.content_margin_left=12.;s.content_margin_right=12.;s.content_margin_top=8.;s.content_margin_bottom=8.
 return s
func label(s:String,n:int,col:Color,bold:bool=false)->Label:
 var l=Label.new();l.text=s;l.add_theme_font_override("font",HEAD if bold else BODY);l.add_theme_font_size_override("font_size",n);l.add_theme_color_override("font_color",col);return l
func box(par:Node,vertical=true,gap:int=8):
 var b:Container=VBoxContainer.new() if vertical else HBoxContainer.new();b.add_theme_constant_override("separation",gap);par.add_child(b);return b
func stretch(par:Node)->Control:
 var c=Control.new();c.size_flags_horizontal=Control.SIZE_EXPAND_FILL;c.mouse_filter=Control.MOUSE_FILTER_IGNORE;par.add_child(c);return c
func separator(par:Node):
 var s=HSeparator.new();s.add_theme_stylebox_override("separator",style(Color("#34534c"),Color.TRANSPARENT,0));par.add_child(s)
func theme_button(b:Button,active=false):
 b.add_theme_font_override("font",HEAD);b.add_theme_font_size_override("font_size",16)
 b.add_theme_stylebox_override("normal",style(GOLD if active else Color("#294640"),GOLD if active else FRAME))
 b.add_theme_stylebox_override("hover",style(GOLD.lightened(.13) if active else Color("#3d5d50"),GOLD if active else MINT))
 b.add_theme_stylebox_override("pressed",style(GOLD.darkened(.13) if active else Color("#537161"),GOLD if active else MINT))
 b.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,GOLD,4))
 b.add_theme_stylebox_override("disabled",style(Color("#20352e"),FRAME))
 for n in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
  b.add_theme_color_override(n,PINE if active else MILK)
 b.add_theme_color_override("font_disabled_color",SOFT)
func setup(m,back:Callable):
 manager=m;back_action=back
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_STOP
 var dim=ColorRect.new();add_child(dim);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);dim.color=Color(.023,.042,.034,.77);dim.mouse_filter=Control.MOUSE_FILTER_STOP
 var frame=PanelContainer.new();add_child(frame);frame.anchor_left=.055;frame.anchor_top=.045;frame.anchor_right=.945;frame.anchor_bottom=.955
 frame.offset_left=0.;frame.offset_top=0.;frame.offset_right=0.;frame.offset_bottom=0.
 var outer=style(Color("#152e29"),Color("#729183"),9);outer.content_margin_left=22.;outer.content_margin_right=22.;outer.content_margin_top=16.;outer.content_margin_bottom=14.;frame.add_theme_stylebox_override("panel",outer)
 var theme=Theme.new();theme.default_font=BODY;theme.default_font_size=15
 theme.set_stylebox("panel","PopupMenu",style(Color("#233e37"),MINT,4));theme.set_stylebox("hover","PopupMenu",style(Color("#44634e"),Color.TRANSPARENT,3));theme.set_color("font_color","PopupMenu",MILK);theme.set_color("font_hover_color","PopupMenu",GOLD);theme.set_color("font_disabled_color","PopupMenu",SOFT)
 frame.theme=theme
 var col=box(frame,true,8)
 var header=box(col,false,14)
 var tag=ColorRect.new();tag.color=GOLD;tag.custom_minimum_size=Vector2(5,62);header.add_child(tag)
 var titles=box(header,true,0);titles.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 titles.add_child(label("БЕРЕГОВОЙ АВТОКЛУБ   /   ПАРАМЕТРЫ 10",13,GOLD,true))
 titles.add_child(label("ГРАФИКА",34,MILK,true))
 var badge=PanelContainer.new();badge.add_theme_stylebox_override("panel",style(Color("#203a34"),FRAME));header.add_child(badge)
 var badges=box(badge,true,1);var rb=label("РЕНДЕРЕР",12,SOFT,true);rb.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;badges.add_child(rb)
 var rv=label(str(manager.renderer_name()),17,MINT,true);rv.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;badges.add_child(rv)
 separator(col)
 var profiles=box(col,false,8)
 var heading=label("ПРОФИЛЬ  /",14,SOFT,true);profiles.add_child(heading)
 for p in PROFILES:
  var btn=Button.new();btn.text=p[1];btn.custom_minimum_size=Vector2(113,38);btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL;profiles.add_child(btn);preset_buttons[p[0]]=btn;theme_button(btn)
  btn.pressed.connect(_preset.bind(p[0]))
 var statusrow=box(col,false,8);profile_status=label("",14,GOLD,true);profile_status.size_flags_horizontal=Control.SIZE_EXPAND_FILL;statusrow.add_child(profile_status)
 var live=label("●   ПРИМЕНЯЕТСЯ СРАЗУ",12,MINT,true);statusrow.add_child(live)
 var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO;scroll.follow_focus=true;col.add_child(scroll)
 var columns=box(scroll,false,12);columns.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var left=box(columns,true,8);left.size_flags_horizontal=Control.SIZE_EXPAND_FILL;left.size_flags_stretch_ratio=1.
 var right=box(columns,true,8);right.size_flags_horizontal=Control.SIZE_EXPAND_FILL;right.size_flags_stretch_ratio=1.
 group(left,"01   ИЗОБРАЖЕНИЕ",IMAGE_ROWS)
 group(right,"02   МИР И СВЕТ",WORLD_ROWS)
 group(left,"03   ЭКРАН",DISPLAY_ROWS)
 var help=PanelContainer.new();help.add_theme_stylebox_override("panel",style(Color("#233e34"),FRAME));right.add_child(help)
 var hp=box(help,true,5)
 hp.add_child(label("ПАМЯТКА ВОДИТЕЛЯ",14,GOLD,true))
 var h=label("MSAA и высокое разрешение увеличивают нагрузку на GPU. Тени, отражения и густой лес тоже снижают FPS. Если игра тормозит, сначала уменьши масштаб и эффекты.",14,MILK)
 h.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;h.custom_minimum_size=Vector2(0,0);hp.add_child(h)
 var note=label("Forward+ и Compatibility используют разные эффекты; недоступные параметры отключены. Для смены рендерера закрой игру и используй соответствующий EXE / .sh.",14,SOFT)
 note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;hp.add_child(note)
 separator(col)
 var bottom=box(col,false,12)
 var notes=box(bottom,true,2);notes.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 notes.add_child(label("НАСТРОЙКИ СОХРАНЯЮТСЯ АВТОМАТИЧЕСКИ",12,MINT,true))
 var save_desc=label("Они действуют и после перезапуска; сохранённая смена не меняется.",13,SOFT);save_desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;notes.add_child(save_desc)
 var backbtn=Button.new();backbtn.text="НАЗАД   /   ESC";backbtn.custom_minimum_size=Vector2(188,41);bottom.add_child(backbtn);theme_button(backbtn,true);backbtn.pressed.connect(back_action)
 _refresh()
func group(par:Node,title:String,rows:Array):
 var card=PanelContainer.new();card.add_theme_stylebox_override("panel",style(Color("#1b362f"),FRAME));par.add_child(card)
 var body=box(card,true,4);body.add_child(label(title,15,GOLD,true))
 for row in rows:
  var key:String=row[0]
  var holder=box(body,false,10)
  var info=box(holder,true,1);info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var main=label(row[1],16,MILK,true);main.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;info.add_child(main)
  var desc=label(row[2],12,SOFT);desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;info.add_child(desc)
  holder.custom_minimum_size.y=42.
  var option=OptionButton.new();option.custom_minimum_size=Vector2(154,36);option.size_flags_vertical=Control.SIZE_SHRINK_CENTER;option.clip_text=true;holder.add_child(option);theme_button(option);option.add_theme_font_override("font",BODY);option.add_theme_font_size_override("font_size",15)
  var opts:Array=manager.options(key)
  if manager.supports(key) and opts.size()>0:
   for item in opts:option.add_item(str(item["label"]))
   choices[key]={"button":option,"options":opts}
   option.item_selected.connect(_option.bind(key))
  else:
   option.add_item("Недоступно");option.select(0);option.disabled=true;option.tooltip_text="Этот параметр не поддерживается текущим рендерером."
   main.add_theme_color_override("font_color",SOFT)
func _preset(name:String):
 if refreshing:return
 manager.apply_preset(name,true);_refresh()
func _option(index:int,key:String):
 if refreshing or not choices.has(key):return
 var opts:Array=choices[key]["options"]
 if index<0 or index>=opts.size():return
 manager.set_value(key,opts[index]["value"],true);_refresh()
func _refresh():
 refreshing=true
 for key in choices:
  var b:OptionButton=choices[key]["button"];var opts:Array=choices[key]["options"];var current=manager.data.get(key)
  for i in opts.size():
   var v=opts[i]["value"]
   if v==current or (typeof(v)==TYPE_FLOAT and typeof(current)==TYPE_FLOAT and is_equal_approx(v,current)):
    b.select(i);break
 var profile=str(manager.data.get("preset","custom"))
 for name in preset_buttons:theme_button(preset_buttons[name],name==profile)
 profile_status.text="%s   ·   %s" %[PROFILE_NAMES.get(profile,"СВОЙ"),PROFILE_DESC.get(profile,PROFILE_DESC["custom"])]
 refreshing=false

