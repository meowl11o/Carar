extends RefCounted
# Live settings. Storage is independent of the world save and the renderer is
# chosen by the executable launchers, not by a pretend runtime renderer switch.
var game
var viewport:Viewport
var level
var data:Dictionary={}
var config_path:String="user://graphics.cfg"
var high_renderer:bool=false
var mirror_enabled:bool=true
var mirror_interval:float=.20
var mirror_width:int=320
var side_mirrors_enabled:bool=true
var mirror_quality:int=2
var _applied_window:Dictionary={}
var _last_level:Dictionary={}
var _last_mirror=-1
func setup(g):
 game=g;viewport=g.get_viewport();level=g.level
 high_renderer=RenderingServer.get_current_rendering_method()=="forward_plus"
 config_path="user://graphics_test.cfg" if g.state_test else "user://graphics.cfg"
 data=_defaults()
 if not g.state_test:
  if not load_settings():apply()
 else:apply()
func _defaults()->Dictionary:
 var d=_preset("high")
 d["traffic"]=0 if game.state_test else 2;d["vsync"]=true;d["fps"]=60;d["window_mode"]=0;d["resolution"]="1280x720"
 return d
func _preset(name:String)->Dictionary:
 var d={"preset":name,"msaa":2 if high_renderer else 1,"screen_aa":0,"taa":false,"scale":1.0,"shadows":2,"effects":2,"reflection":2,"mirror":2,"foliage":2,"filter":4,"blur":1,"grade":1,"beam":2}
 match name:
  "low":
   d.merge({"msaa":0,"screen_aa":0,"scale":.75 if high_renderer else .85,"shadows":0,"effects":0,"reflection":0,"mirror":0,"foliage":0,"filter":0,"blur":0,"grade":1,"beam":0},true)
  "medium":
   d.merge({"msaa":1,"screen_aa":1 if high_renderer else 0,"scale":.85 if high_renderer else .9,"shadows":1,"effects":1,"reflection":1,"mirror":1,"foliage":1,"filter":2,"blur":0,"grade":1,"beam":1},true)
  "high":
   d["screen_aa"]=0
  "ultra":
   d.merge({"msaa":3 if high_renderer else 2,"screen_aa":2 if high_renderer else 0,"scale":1.0,"shadows":3,"effects":3,"reflection":3,"mirror":3,"foliage":3,"filter":4,"blur":2,"grade":1,"beam":3},true)
 return d
func renderer_name()->String:
 var actual=RenderingServer.get_current_rendering_driver_name()
 var method=RenderingServer.get_current_rendering_method()
 var desired=OS.get_environment("CARAR_REQUESTED_RENDERER")
 var name="Forward+" if method=="forward_plus" else "Compatibility" if method=="gl_compatibility" else method
 var result=name+" ("+actual+")"
 if not desired.is_empty() and desired.to_lower()!=actual.to_lower():result+=" · fallback"
 return result
func supports(key:String)->bool:
 if key in ["effects","screen_aa","taa"]:return high_renderer
 if key in ["traffic","preset","msaa","scale","shadows","reflection","mirror","foliage","filter","vsync","fps","window_mode","resolution","blur","grade","beam"]:return true
 return false
func _entries(values:Array, labels:Array)->Array:
 var a=[]
 for i in values.size():a.append({"value":values[i],"label":labels[i]})
 return a
func options(key:String)->Array:
 if not supports(key):return []
 match key:
  "traffic":return _entries([0,1,2,3],["Выкл.","Редкий (4)","Обычный (7)","Плотный (10)"])
  "preset":return _entries(["low","medium","high","ultra","custom"],["Низкие","Средние","Высокие","Ультра","Свои"])
  "msaa":return _entries([0,1,2,3],["Выкл.","2×","4×","8× (если поддерживает GPU)"])
  "screen_aa":return _entries([0,1,2],["Выкл.","FXAA","SMAA"])
  "taa":return _entries([false,true],["Выкл.","Вкл."])
  "scale":return _entries([.5,.67,.75,.85,.9,1.0,1.25,1.5],["50%","67%","75%","85%","90%","100%","125%","150%"])
  "shadows":return _entries([0,1,2,3],["Выкл.","Низкие","Высокие","Ультра"])
  "effects":return _entries([0,1,2,3],["Выкл.","AO","AO + SSIL / SSR / туман","Ультра"])
  "reflection":return _entries([0,1,2,3],["Только небо","Низкие","Высокие","Ультра"])
  "mirror":return _entries([0,1,2,3],["Выкл.","Центральное 8 Гц","Все зеркала 15 Гц","Все зеркала каждый кадр"])
  "foliage":return _entries([0,1,2,3],["Низкая","Средняя","Высокая","Ультра"])
  "blur":return _entries([0,1,2],["Выкл.","Мягкое","Выразительное"])
  "grade":return _entries([0,1,2],["Нейтрально","Оттепель","Холодный вечер"])
  "beam":return _entries([0,1,2,3],["Выкл.","Низкие","Высокие","Ультра"])
  "filter":return _entries([0,1,2,3,4],["Линейная","Анизотропная 2×","Анизотропная 4×","Анизотропная 8×","Анизотропная 16×"])
  "vsync":return _entries([false,true],["Выкл.","Вкл."])
  "fps":return _entries([0,30,45,60,90,120,144,165,240],["Без ограничения","30","45","60","90","120","144","165","240"])
  "window_mode":return _entries([0,1,2],["Оконный","Полный экран","Эксклюзивный полный экран"])
  "resolution":
   var a=["1024x576","1280x720","1366x768","1600x900","1680x1050","1920x1080","2560x1440","3440x1440","3840x2160"]
   return _entries(a,a)
 return []
func _valid(key:String,value)->bool:
 if not supports(key):return false
 for e in options(key):
  if e.value==value:return true
 return false
func set_value(key:String,value,persist:bool=true)->void:
 if not _valid(key,value):return
 if key=="preset":
  if value=="custom":data.preset="custom"
  else:apply_preset(value,persist);return
 else:
  data[key]=value
  if key in ["msaa","screen_aa","taa","scale","shadows","effects","reflection","mirror","foliage","filter","blur","grade","beam"]:
   data.preset="custom"
  # Temporal and MSAA are genuine alternatives in this profile. TAA + MSAA
  # would otherwise use enormous memory on an 8 GB card, with little benefit.
  if key=="taa" and value:
   data.msaa=0;data.screen_aa=0
  elif key=="msaa" and value>0:data.taa=false
  elif key=="screen_aa" and value>0:data.taa=false
 apply()
 if persist:save_settings()
func apply_preset(name:String,persist:bool=true)->void:
 if name not in ["low","medium","high","ultra"]:return
 data.merge(_preset(name),true)
 apply()
 if persist:save_settings()
func apply():
 if viewport==null or level==null:return
 viewport.msaa_3d=int(data.msaa)
 viewport.anisotropic_filtering_level=int(data.filter)
 # Compatibility supports bilinear scaling; FSR/TAA are only enabled where supported.
 viewport.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if high_renderer and float(data.scale)<1. else Viewport.SCALING_3D_MODE_BILINEAR
 viewport.scaling_3d_scale=float(data.scale)
 game.level.realistic.set_graphics(int(data.msaa),int(data.filter))
 if high_renderer:
  viewport.screen_space_aa=int(data.screen_aa)
  viewport.use_taa=bool(data.taa)
 if game.spring_fx!=null:game.spring_fx.set_profile(int(data.blur),int(data.beam))
 var level_signature={"preset":data.preset,"shadow":data.shadows,"effects":data.effects,"reflection":data.reflection,"foliage":data.foliage,"grade":data.grade}
 if _last_level!=level_signature:
  level.apply_graphics(data);_last_level=level_signature
 var r=int(data.mirror)
 mirror_quality=r
 mirror_enabled=r>0
 mirror_width=[160,192,320,480][r]
 side_mirrors_enabled=r>=2
 mirror_interval=[1.,.125,1./15.,0.][r]
 if is_instance_valid(game.mirror_view):
  var mv:SubViewport=game.mirror_view
  var sz=Vector2i(mirror_width,maxi(72,roundi(mirror_width*.375)))
  if mv.size!=sz:mv.size=sz
  mv.msaa_3d=Viewport.MSAA_DISABLED
  if not mirror_enabled:mv.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if _last_mirror!=r:
  if game.has_method("apply_mirror_settings"):game.apply_mirror_settings(mirror_quality,mirror_width,mirror_interval)
  _last_mirror=r
 if game.has_method("set_traffic_density"):game.set_traffic_density(int(data.traffic))
 Engine.max_fps=int(data.fps)
 # Automation captures and regression tests must retain the CLI resolution and
 # never become fullscreen or VSync-block the physics tests.
 if game.state_test or DisplayServer.get_name()=="headless":return
 if _applied_window.get("vsync")!=data.vsync:
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED)
 if _applied_window.get("mode")!=data.window_mode:
  var modes=[DisplayServer.WINDOW_MODE_WINDOWED,DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
  DisplayServer.window_set_mode(modes[int(data.window_mode)])
 if data.window_mode==0 and (_applied_window.get("resolution")!=data.resolution or _applied_window.get("mode")!=0):
  var sz=String(data.resolution).split("x")
  if sz.size()==2:DisplayServer.window_set_size(Vector2i(int(sz[0]),int(sz[1])))
 _applied_window={"vsync":data.vsync,"mode":data.window_mode,"resolution":data.resolution}
func save_settings()->bool:
 var c=ConfigFile.new()
 for k in data:
  if k=="traffic":c.set_value("traffic","density",data[k])
  else:c.set_value("graphics",k,data[k])
 return c.save(config_path)==OK
func load_settings()->bool:
 var c=ConfigFile.new()
 if c.load(config_path)!=OK:return false
 var d=_defaults()
 # Keep unsupported preferences from older/different renderers from activating.
 for k in d:
  var v=c.get_value("traffic","density",d[k]) if k=="traffic" else c.get_value("graphics",k,d[k])
  if _valid(k,v):d[k]=v
 if not high_renderer:d["screen_aa"]=0;d["taa"]=false;d["effects"]=0
 if d.taa:d.msaa=0;d.screen_aa=0
 data=d
 apply()
 return true
