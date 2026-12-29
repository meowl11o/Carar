from pathlib import Path
import sys
p=Path(sys.argv[1]); scripts=p/'scripts'
f=scripts/'graphics.gd';s=f.read_text()
def repl(a,b):
 global s
 assert a in s,a
 s=s.replace(a,b,1)
repl('d["vsync"]=true;','d["traffic"]=0 if game.state_test else 2;d["vsync"]=true;')
repl(' return "Forward+ (Vulkan)" if high_renderer else "Compatibility (OpenGL)"',''' var actual=RenderingServer.get_current_rendering_driver_name()
 var method=RenderingServer.get_current_rendering_method()
 var desired=OS.get_environment("CARAR_REQUESTED_RENDERER")
 var name="Forward+" if method=="forward_plus" else "Compatibility" if method=="gl_compatibility" else method
 var result=name+" ("+actual+")"
 if not desired.is_empty() and desired.to_lower()!=actual.to_lower():result+=" · fallback"
 return result''')
repl('if key in ["preset","msaa"','if key in ["traffic","preset","msaa"')
repl('  "preset":return _entries', '  "traffic":return _entries([0,1,2,3],["Выкл.","Редкий (4)","Обычный (7)","Плотный (10)"])\n  "preset":return _entries')
repl(' Engine.max_fps=int(data.fps)',' if game.has_method("set_traffic_density"):game.set_traffic_density(int(data.traffic))\n Engine.max_fps=int(data.fps)')
repl('  c.set_value("graphics",k,data[k])','  if k=="traffic":c.set_value("traffic","density",data[k])\n  else:c.set_value("graphics",k,data[k])')
repl('  var v=c.get_value("graphics",k,d[k])','  var v=c.get_value("traffic","density",d[k]) if k=="traffic" else c.get_value("graphics",k,d[k])')
f.write_text(s)
f=scripts/'graphics_panel.gd';s=f.read_text()
repl('const WORLD_ROWS=[','const WORLD_ROWS=[\n ["traffic","Трафик","Физические машины на дорогах. Выключи для пустой трассы."],')
repl('ПАРАМЕТРЫ 05','ПАРАМЕТРЫ 10')
repl('соответствующий .bat / .sh','соответствующий EXE / .sh')
f.write_text(s)
f=scripts/'ui.gd';s=f.read_text()
repl('БЕРЕГОВОЙ АВТОКЛУБ     •     0.8','БЕРЕГОВОЙ АВТОКЛУБ     •     1.0')
repl('Space ручник    C камера    R рестарт','Space ручник    Мышь обзор    Колесо зум    H сброс    C камера    R рестарт')
repl('Мышь обзор    C камера    I зажигание','Мышь обзор    H сброс    C камера    I зажигание')
f.write_text(s)
f=p/'project.godot';s=f.read_text();repl('config/version="0.8"','config/version="1.0"');f.write_text(s)
