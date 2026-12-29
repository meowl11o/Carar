"""Bake exact existing road network into soft PBR material weights, not height/collision.
The map remains unchanged, with natural crumbling edges, wheel ruts and muddy shoulders."""
from pathlib import Path
import math,json
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import gaussian_filter
ROOT=Path(__file__).resolve().parents[1];ART=ROOT/'project'/'art'
W,H=3072,2335;XMIN,ZMIN=-200.,-204.;XS,ZS=402.,304.;PX=W/XS;PZ=H/ZS
def c(x,z):return ((x-XMIN)*PX,(z-ZMIN)*PZ)
def line(img,coords,width):
 d=ImageDraw.Draw(img);pts=[c(p[0],p[1]) for p in coords];r=width*PX/2
 d.line(pts,fill=255,width=max(1,int(round(r*2))),joint='curve')
 for pt in pts[::4]+[pts[-1]]:d.ellipse((pt[0]-r,pt[1]-r,pt[0]+r,pt[1]+r),fill=255)
def ellipse(img,x,z,w,l,fill=255):
 d=ImageDraw.Draw(img);a,b=c(x,z);d.ellipse((a-w*PX/2,b-l*PZ/2,a+w*PX/2,b+l*PZ/2),fill=fill)
def poly(img,coords,fill=255):ImageDraw.Draw(img).polygon([c(x,z) for x,z in coords],fill=fill)
roads=json.loads((ART/'routes.json').read_text())
asph=Image.new('L',(W,H),0);gravel=asph.copy();ruts=asph.copy();yard=asph.copy();mud=asph.copy()
for p,w,k in roads:
 line(gravel,p,w+1.65)
 if k=='asphalt':line(asph,p,w*.965)
 else:
  pp=np.array(p)
  for s in [-1,1]:
   dir=np.zeros_like(pp)
   for i in range(len(pp)):
    d=pp[min(i+1,len(pp)-1)]-pp[max(i-1,0)];d/=max(np.linalg.norm(d),.001);dir[i]=(-d[1],d[0])
   line(ruts,pp+dir*s*.88,.44)
# Garbage-free workshop apron, patchy gravel driveway, dirt in the yards.
poly(yard,[(-4.3,-4.75),(4.36,-4.73),(4.7,-6.14),(3.4,-9.6),(1.6,-13.7),(-2.87,-13.8),(-4.8,-8.7)])
line(gravel,[(0,-4.5),(0,-9.2),(-1.1,-13.)],5.2)
line(ruts,[(-.95,-5.02),(-1.01,-9.3),(-1.68,-13.4)],.48)
line(ruts,[(.95,-5.02),(.88,-9.0),(.15,-13.4)],.48)
ellipse(yard,-43.8,-96,14.4,11.4);ellipse(yard,59,-122,10.3,5.3);ellipse(yard,91.8,-35.7,8.7,7.8);ellipse(yard,-10.0,2.7,7.8,5.2)
line(yard,[(-8.,3.2),(-8.,.3),(-3.9,-4.5)],1.8)
# Sparse muddy patches and wet hollows near gravel and lakeside.
R=np.random.default_rng(88512)
for cx,cz,count,rx,rz in [(0,-9,24,7,9),(-44,-95,17,8,7),(91,-38,17,8,8),(60,-123,21,9,6)]:
 for j in range(count):
  x=cx+R.uniform(-rx,rx);z=cz+R.uniform(-rz,rz)
  ellipse(mud,x,z,R.uniform(.3,1.8),R.uniform(.5,2.8),int(R.uniform(80,210)))
# RGBA masks: R=asphalt, G=gravel, B=compressed rut, A=ground/dirt apron.
noise=R.normal(size=(H,W)).astype(np.float32)
n=(gaussian_filter(noise,3))/max(gaussian_filter(noise,3).std(),.001)
def softened(im,rad,amount):
 a=np.asarray(im.filter(ImageFilter.GaussianBlur(rad)),dtype=np.float32)/255
 a=np.clip(a+(n*.085)*amount*(1.-abs(a*2-1.)),0,1)
 return a
a=softened(asph,2.2,1.);g=softened(gravel,3.8,1.2);r=softened(ruts,2.2,1.0);y=softened(yard,9.0,1.1)
y=np.maximum(y,softened(mud,4.0,1.)*.72)
im=np.uint8(np.stack([a,g,r,y],-1)*255);Image.fromarray(im,'RGBA').save(ART/'road_material_mask.png',optimize=True)
print('ROAD MASK',W,H,'m/px',XS/W,ZS/H,(ART/'road_material_mask.png').stat().st_size)

