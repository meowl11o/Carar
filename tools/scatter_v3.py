"""Decoration-only vegetation distribution on the same road/house/garage world and collision layout."""
from pathlib import Path
from PIL import Image
import numpy as np,json,math
ROOT=Path(__file__).resolve().parents[1];P=ROOT/'project/art'
R=np.random.default_rng(6309);d=json.loads((P/'instances.json').read_text());cols=json.loads((P/'colliders.json').read_text());road=np.array(Image.open(P/'road_material_mask.png'))/255.;H,W=road.shape[:2]
def sm(t):t=max(0,min(1,t));return t*t*(3-2*t)
def ground(x,z):
 g=.9*math.sin(x*.034+.2)*math.cos(z*.026)+1.55*math.sin(z*.028)+.52*math.cos(x*.068-z*.011)+.41*math.sin(x*.1+z*.035)
 for a in [[0,0,17,0],[-44,-96,12,-.4],[59,-121,16,1.1],[90,-38,7,-.4]]:
  f=sm((math.hypot(x-a[0],z-a[1])-a[2])/12);g=a[3]+(g-a[3])*f
 el=math.hypot((x-92)/43.,(z-6)/37.)
 if el<1.17:g=(-3.9+1.6*el)*(1-sm((el-.79)/.38))+g*sm((el-.79)/.38)
 return g
def tileh(x,z):
 X=4*math.floor(x/4);Z=4*math.floor(z/4);u=(x-X)/4;v=(z-Z)/4
 A,B,C,D=ground(X,Z),ground(X,Z+4),ground(X+4,Z+4),ground(X+4,Z)
 return (1-v)*A+(v-u)*B+u*C if v>=u else (1-u)*A+v*C+(u-v)*D
# Check existing static body footprints conservatively (only ground or building obstacles).
box=[]
for C in cols:
 x,y,z,wx,hy,wz,ang=C
 if wx>.42 and wz>.25:
  box.append((x,z,wx*.5+.09,wz*.5+.09,math.cos(ang),math.sin(ang)))
def inside(x,z):
 for xx,zz,w,l,co,si in box:
  vx=x-xx;vz=z-zz
  if abs(vx*co-vz*si)<w and abs(vx*si+vz*co)<l:return True
 return False
def terrain_ok(x,z):
 if not (-197<x<199 and -202<z<99):return False
 pix=road[int((z+204)/304*H),int((x+200)/402*W)]
 return pix[0]<.16 and pix[1]<.37 and pix[3]<.61 and tileh(x,z)>-1.6 and not inside(x,z)
d['meadow']=[];d['meadowB']=[];d['bush']=[]
# Thick immediate lawn. Patchy long grass on verges (road mask prevents sprouts on asphalt).
routes=json.loads((P/'routes.json').read_text());ps=np.concatenate([np.array(p) for p,w,k in routes])
for j in range(25000):
 if j<14000:
  center=ps[int(R.integers(0,len(ps)))];x,z=center+R.normal(size=2)*R.uniform(2.5,12.)
 elif j<19000:x,z=R.uniform(-25,20),R.uniform(-24,18)
 else:x,z=R.uniform(-130,128),R.uniform(-154,54)
 if not terrain_ok(float(x),float(z)):continue
 macro=.5+.3*math.sin(x*.5+.1)*math.cos(z*.31)+.17*math.sin(x*.24-z*.42)
 if R.random()>.46+macro*.32:continue
 s=float(R.uniform(.75,1.65));k='meadow' if R.random()<.54 else 'meadowB'
 d[k].append([round(float(x),2),round(tileh(float(x),float(z))-.008,3),round(float(z),2),round(float(R.random()*6.283),2),round(s,2)])
# Shrubs in little clumps by field/forest edge, clearing and shoreline.
for j in range(1350):
 if j<1000:
  center=ps[int(R.integers(0,len(ps)))];x,z=center+R.normal(size=2)*R.uniform(5.5,14.)
 else:x,z=R.uniform(-140,140),R.uniform(-165,60)
 if not terrain_ok(float(x),float(z)) or R.random()>.30:continue
 if abs(x)<7 and -8<z<7:continue
 d['bush'].append([round(float(x),2),round(tileh(float(x),float(z))-.03,3),round(float(z),2),round(float(R.random()*6.283),2),round(float(R.uniform(.62,1.38)),2)])
(P/'instances.json').write_text(json.dumps(d,separators=(',',':')))
print('INSTANCES',[(k,len(v))for k,v in d.items()])

