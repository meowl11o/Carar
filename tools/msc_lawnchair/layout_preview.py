"""Honest design preview of final GDI coordinates, not a Windows screenshot."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import math
S=2
W,H=780,630
im=Image.new("RGB",(W*S,H*S),(18,25,24));d=ImageDraw.Draw(im)
fontdir=Path('/usr/share/fonts/truetype/dejavu')
def ft(size,weight=400):
 return ImageFont.truetype(str(fontdir/('DejaVuSans-Bold.ttf' if weight>=600 else 'DejaVuSans.ttf')),size*S)
p=dict(bg=(18,25,24),panel=(25,34,32),card=(31,43,39),line=(56,74,63),primary=(175,213,147),muted=(144,164,151),white=(233,239,231),accent=(74,114,82),green=(118,198,135))
def box(x,y,w,h,c,outline=None):
 d.rectangle((x*S,y*S,(x+w)*S-1,(y+h)*S-1),fill=c,outline=outline,width=S if outline else 1)
def ellipse(x,y,w,h,c):
 d.ellipse((x*S,y*S,(x+w)*S-1,(y+h)*S-1),fill=c)
def text(x,y,w,h,s,size,weight,c,align="left"):
 f=ft(size,weight)
 # One-line native layout; mimic GDI EndEllipsis.
 while d.textlength(s,font=f)>w*S and len(s)>3:s=s[:-2]+"…"
 bb=d.textbbox((0,0),s,font=f)
 tw,th=bb[2]-bb[0],bb[3]-bb[1]
 xx=x*S if align=="left" else (x+w)*S-tw if align=="right" else (x*S+w*S/2-tw/2)
 yy=y*S+h*S/2-th/2-bb[1]
 d.text((xx,yy),s,font=f,fill=c)
box(0,0,780,6,p['primary'])
box(36,26,38,38,p['accent'])
text(39,26,32,38,"M",24,800,p['white'],"center")
text(86,24,600,18,"G LABS  /  БЕРЕГОВОЕ 1998",12,700,p['primary'])
text(86,43,650,24,"MY SPRING CARAR  ·  ЗАПУСК ИГРЫ",13,400,p['muted'])
text(36,77,708,58,"MSC Lawnchair",40,750,p['white'])
text(38,137,700,25,"Выбор графического API",17,600,p['muted'])
modes=[
 ("DirectX 12","Современный API · основной вариант","РЕКОМЕНДУЕМ"),
 ("Vulkan","Современный API · альтернатива DX12","АЛЬТЕРНАТИВА"),
 ("OpenGL","Совместимый режим · старые видеокарты","СОВМЕСТИМОСТЬ")]
for i,(name,note,tag) in enumerate(modes):
 y=177+i*70;sel=i==0
 bg=(40,59,45) if sel else p['card']
 box(36,y,708,60,bg,p['primary'] if sel else p['line'])
 if sel:box(36,y,4,60,p['primary'])
 ellipse(51,y+19,22,22,p['muted']);ellipse(53,y+21,18,18,bg)
 if sel:ellipse(56,y+24,12,12,p['primary'])
 text(90,y+4,380,28,name,21,700,p['white'])
 text(90,y+31,450,24,note,13,400,p['muted'])
 text(540,y+11,186,38,tag,11,700,p['primary'] if sel else p['muted'],'right')
box(36,397,708,90,p['panel'],p['line'])
ellipse(52,413,10,10,p['primary'])
text(72,403,420,28,"ГОТОВО",13,700,p['primary'])
text(460,403,268,28,"ДРАЙВЕР: НЕ ПОДТВЕРЖДЁН",12,700,p['muted'],'right')
text(52,436,675,43,"Выбери графический API и нажми «Играть».",14,400,p['white'])
for i,(x,y,w,h,s) in enumerate([(36,507,332,56,"ИГРАТЬ  →"),(380,507,224,56,"ОТКРЫТЬ ЛОГ"),(616,507,128,56,"ВЫХОД")]):
 box(x,y,w,h,p['primary'] if i==0 else p['card'],p['white'] if i==0 else p['line'])
 text(x+5,y+4,w-10,h-8,s,16,700,p['bg'] if i==0 else p['white'],'center')
text(36,571,550,22,"1 / 2 / 3 — API     Enter — играть     Tab — фокус",12,400,p['muted'])
text(602,571,142,22,"LAWNCHAIR 1.0",12,700,p['muted'],'right')
box(0,600,780,30,(9,14,13))
text(14,600,750,30,"МАКЕТ ПО КОДУ WIN32 GDI  ·  НЕ СКРИНШОТ WINDOWS",12,700,(175,213,147),'center')
output=Path(__file__).with_name('MSC-Lawnchair-layout.jpg')
im.resize((W,H),Image.Resampling.LANCZOS).save(output,quality=95)
print(output)
