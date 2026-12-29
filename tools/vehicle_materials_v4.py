"""Original My Spring Carar v0.4 period car material textures.
Woven upholstery, headliner, carpet, soft vinyl, tyre inscriptions are authored
procedurally; leather and wood veneers are tonal remaps of the included CC0
Poly Haven scans (see licenses/PolyHaven-CC0.txt). Deterministic and tileable.
"""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'project'/'art'/'scans'
N=1024
Y,X=np.mgrid[0:N,0:N]
rng=np.random.default_rng(41372)

def random_field(sigma):
    z=gaussian_filter(rng.normal(size=(N,N)),sigma,mode='wrap')
    return (z-z.mean())/(z.std()+1.e-9)
def store_jpg(name,arr,quality=91):
    Image.fromarray(np.uint8(np.clip(arr,0,255)),mode='L' if arr.ndim==2 else 'RGB').save(OUT/(name+'.jpg'),quality=quality,subsampling=0)
def img_array(name):
    return np.asarray(Image.open(OUT/(name+'.jpg')).convert('RGB').resize((N,N)),dtype=float)
def normal_from_height(name,h,strength):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))/2
    dy=(np.roll(h,-1,0)-np.roll(h,1,0))/2
    v=np.stack([-dx*strength,dy*strength,np.ones_like(h)],axis=-1)
    v/=np.linalg.norm(v,axis=-1,keepdims=True)
    Image.fromarray(np.uint8(np.clip((v*.5+.5)*255,0,255)),'RGB').save(OUT/(name+'_normal.png'),optimize=True)
def make_material(name,color,tone,h,rough,strength):
    rgb=np.array(color,dtype=float)[None,None,:]*(1+tone[:,:,None])
    store_jpg(name+'_albedo',rgb)
    normal_from_height(name,h,strength)
    store_jpg(name+'_rough',255*rough,quality=88)

# Narrow warp-and-weft on a restrained grey/oatmeal cloth with period woven stripe.
# 128 threads across each 1k repeat; two-over/two-under construction.
warp=np.sin(2*np.pi*X/8)
weft=np.sin(2*np.pi*Y/8)
interlace=np.sign(np.cos(np.pi*(X//4+Y//4)))
cross=np.where(interlace>0,warp,weft)
fine=random_field(.56)
mottling=random_field(18)
dye=np.sin(2*np.pi*X/256)+.24*np.sin(2*np.pi*X/64)
weave=.60*cross+.25*(warp+weft)
tone=.045*weave+.035*fine+.022*mottling+.036*dye
make_material('carcloth',[126,117,101],tone,weave+.16*fine,
              np.clip(.83+.024*fine+.044*weave,0,1),.29)

# Woven light beige headliner; smooth, tiny grain, lightly yellowed by age.
a=np.sin(2*np.pi*X/6.4);b=np.sin(2*np.pi*Y/6.4)
h=.43*a+.43*b+.13*random_field(.7)
tone=.014*h+.015*random_field(.7)+.018*random_field(40)
make_material('carheadliner',[159,153,140],tone,h,
              np.clip(.92+.025*h,0,1),.18)

# Short-pile neutral-charcoal carpet; small fiber clumps, no huge cloud noise.
h=.53*random_field(.66)+.24*random_field(1.7)
tone=.09*h+.035*random_field(9)+.035*random_field(1.5)
make_material('carpetfine',[52,51,46],tone,h,
              np.clip(.94+.025*h,0,1),.37)

# Grain of injection-moulded dash vinyl. Independent of old rubber/plastic stripe maps.
grain=.36*np.tanh(random_field(.95)*1.6)+.19*random_field(.43)
h=grain+.12*random_field(2.6)
tone=.04*grain+.022*random_field(14)+.008*random_field(60)
make_material('carvinyl',[54,55,50],tone,h,
              np.clip(.62+.065*grain+.025*random_field(14),0,1),.28)

# Existing photograph-based leather. Preserve embossed-grain image and its actual
# scan normal. Re-tone only pigment: subdued aged tobacco and near-black seam/wheel.
orig=img_array('leather_albedo')
lum=orig@np.array([.2126,.7152,.0722])
contrast=(lum-lum.mean())/(lum.std()+1.e-6)
for name,base,rough in [('carleather',[132,108,84],.65),('carleatherdark',[70,59,48],.58)]:
    tone=np.clip(contrast*.062,-.25,.25)
    store_jpg(name+'_albedo',np.array(base)[None,None,:]*(1+tone[:,:,None]))
    # Include the actual CC0 normal as-is, with the original scan relief.
    Image.open(OUT/'leather_normal.jpg').save(OUT/(name+'_normal.jpg'),quality=92,subsampling=0)
    store_jpg(name+'_rough',255*np.clip(rough+.035*contrast+.024*random_field(10),.35,.86),quality=89)

# Tonally cleaned walnut. Preserve longitudinal grain and real scans; reject orange-red veneer.
orig=img_array('dashwood_albedo')
lum=orig@np.array([.2126,.7152,.0722])
contrast=(lum-lum.mean())/(lum.std()+1.e-6)
tone=np.clip(contrast*.105,-.36,.40)
store_jpg('carwalnut_albedo',np.array([103,81,62])[None,None,:]*(1+tone[:,:,None]))
Image.open(OUT/'dashwood_normal.jpg').save(OUT/'carwalnut_normal.jpg',quality=92,subsampling=0)
store_jpg('carwalnut_rough',255*np.clip(.48+.035*contrast+.028*random_field(18),.33,.68),quality=89)

# Sidewall inscription: a continuous grey-height mask projected onto the tyre in its
# own object coordinates, both tyre faces. No copied trademark or company graphics.
S=1024;cx=cy=S/2
mask=Image.new('L',(S,S),0)
draw=ImageDraw.Draw(mask)
def ring(rad,value,width):
    draw.ellipse((cx-rad,cy-rad,cx+rad,cy+rad),outline=value,width=width)
ring(350,112,3);ring(446,85,3);ring(441,47,1);ring(358,68,1)
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def lettering(txt,center_deg,rad,pt,reverse=False,fill=235):
    font=ImageFont.truetype(FONT,pt)
    widths=[font.getlength(c)+2 for c in txt]
    total=sum(widths);offset=-total/2
    for ch,w in zip(txt,widths):
        angle=math.radians(center_deg)+(offset+w/2)/rad*(-1 if reverse else 1);offset+=w
        if ch==' ':continue
        tile=Image.new('L',(pt*3,pt*3),0)
        td=ImageDraw.Draw(tile);td.text((pt*1.5,pt*1.5),ch,font=font,fill=fill,anchor='mm')
        rot=math.degrees(-angle+(math.pi/2 if reverse else -math.pi/2))
        tile=tile.rotate(rot,resample=Image.Resampling.BICUBIC)
        px=int(cx+rad*math.cos(angle)-tile.width/2)
        py=int(cy+rad*math.sin(angle)-tile.height/2)
        mask.paste(tile,(px,py),tile)
lettering('ЛАДОГА • РАДИАЛ',-90,395,39,False,230)
lettering('165 / 80 R13    79T',90,397,32,True,226)
lettering('ТУ 98   /   026',-5,393,17,False,180)
lettering('МОДЕЛЬ Б-013',185,393,16,False,173)
for a in np.linspace(0,2*np.pi,36,endpoint=False):
    x=cx+425*np.cos(a);y=cy+425*np.sin(a)
    draw.ellipse((x-2,y-2,x+2,y+2),fill=83)
mask=mask.filter(ImageFilter.GaussianBlur(.42))
mask.save(OUT/'tyreletter.png',optimize=True)
print('Vehicle surfaces generated in',OUT)
