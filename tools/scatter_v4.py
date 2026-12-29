"""V0.4 deterministic landscape: preserve route/destination geometry and existing nearby tree anchors.
Scatter dense natural grass and irregular forest stands, bake canopy/wetness/ground-cover mask.
Requires the shipped road mask and original v0.3 tree anchors. No raw downloads."""
from pathlib import Path
import math,json
from math import cos,sin
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
ROOT=Path(__file__).resolve().parents[1];P=ROOT/'project/art';R=np.random.default_rng(445318)
base=ROOT/'tools'/'tree_anchors_v03.json';kinds=['birchA','birchB','pineA','apple','reed']
if not base.exists():
 old=json.loads((P/'instances.json').read_text());base.write_text(json.dumps({k:old[k] for k in kinds},separators=(',',':')))
d=json.loads(base.read_text());d['spruceA']=[]
cols=json.loads((P/'colliders.json').read_text())
routes=json.loads((P/'routes.json').read_text());ps=np.concatenate([np.array(p) for p,w,k in routes])
roadtree=cKDTree(ps);rd=np.asarray(Image.open(P/'road_material_mask.png'))/255.;H,W=rd.shape[:2]
hubs=np.array([[0,0],[-44,-96],[59,-121],[92,-36]],float)
def smooth(t):t=np.clip(t,0.,1.);return t*t*(3-2*t)
def ground(x,z):
 g=.9*np.sin(x*.034+.2)*np.cos(z*.026)+1.55*np.sin(z*.028)+.52*np.cos(x*.068-z*.011)+.41*np.sin(x*.1+z*.035)
 for xx,zz,r,y in [[0,0,17,0],[-44,-96,12,-.4],[59,-121,16,1.1],[90,-38,7,-.4]]:
  g=y+(g-y)*smooth((np.hypot(x-xx,z-zz)-r)/12.)
 el=np.hypot((x-92)/43.,(z-6)/37.);f=smooth((el-.79)/.38);g=np.where(el<1.17,(-3.9+1.6*el)*(1-f)+g*f,g);return g
def tileh(x,z):
 X=4*np.floor(x/4);Z=4*np.floor(z/4);u=(x-X)/4;v=(z-Z)/4
 A,B,C,D=ground(X,Z),ground(X,Z+4),ground(X+4,Z+4),ground(X+4,Z)
 return np.where(v>=u,(1-v)*A+(v-u)*B+u*C,(1-u)*A+v*C+(u-v)*D)
def msk(x,z):
 return rd[np.clip(((z+204)/304*H).astype(int),0,H-1),np.clip(((x+200)/402*W).astype(int),0,W-1)]
def obstacle(x,z,margin=.12):
 fail=np.zeros_like(x,dtype=bool)
 for xx,yy,zz,wx,hy,wz,ang in cols:
  if wx<.18 or wz<.18:continue
  vx=x-xx;vz=z-zz;co,si=np.cos(ang),np.sin(ang)
  fail |= (np.abs(vx*co-vz*si)<wx/2+margin)&(np.abs(vx*si+vz*co)<wz/2+margin)
 return fail
def distances(x,z):
 p=np.c_[x,z];return roadtree.query(p)[0],cKDTree(hubs).query(p)[0]
def climate(x,z):
 return (.49+.22*np.sin(x*.039+z*.024)+.18*np.cos(z*.063-x*.041)+.10*np.sin(x*.155+z*.123))
def place(k,x,z,s,rot=None):
 if rot is None:rot=R.random()*2*np.pi
 d[k].append([round(float(x),2),round(float(tileh(x,z)-.014),3),round(float(z),2),round(float(rot),3),round(float(s),3)])
# Preserve established tree x/z anchors. Re-anchor meshes to terrain triangles,
# replace selected pines by true conical spruce (same collision trunk size).
for k in ['birchA','birchB','pineA','apple']:
 old=d[k];d[k]=[]
 for x,y,z,a,s in old:
  if tileh(x,z)<-1.79 and np.hypot((x-92)/43,(z-6)/37)<1.17:continue
  key=k
  if k=='pineA' and R.random()<.54:key='spruceA'
  near=min(np.hypot(hubs[:,0]-x,hubs[:,1]-z))
  ss=s if near<42 else s*R.uniform(.84,1.20)
  place(key,x,z,ss,a)
# Increased forest density in broad irregular groves, rather than a random sparse lawn.
# Existing driving corridor and destinations remain free: >10 m from actual road samples,
# >30 m from four hubs, >3 m from all authored static footprints.
tree_k=['pineA','spruceA','birchA','birchB'];alltrees=np.array([[a[0],a[2]] for k in tree_k+['apple'] for a in d[k]])
x,z=np.meshgrid(np.arange(-195,197,2.4),np.arange(-199,97,2.4));xx=x.ravel()+R.uniform(-.88,.88,x.size);zz=z.ravel()+R.uniform(-.88,.88,z.size)
rdist,hdist=distances(xx,zz);shade=climate(xx,zz);y=tileh(xx,zz);pix=msk(xx,zz)
lake=np.hypot((xx-92)/43,(zz-6)/37)
dist=cKDTree(alltrees).query(np.c_[xx,zz])[0]
# Preserve clearings, focus on edge belts and deeper wooded stands. Far forest shoulder
# closes the bright barren horizon without affecting road/yard collisions.
edge=((np.abs(xx)>151)|(zz>66)|(zz<-167))
prob=np.clip((shade-.28)*.88+edge*.20,0,.76)
ok=(rdist>10.2)&(hdist>29)&(dist>2.25)&(lake>1.08)&(y>-1.68)&(~obstacle(xx,zz,1.20))&(pix[:,0]<.15)&(pix[:,1]<.2)&(R.random(len(xx))<prob)
inds=np.flatnonzero(ok);R.shuffle(inds);inds=inds[:2400]
# Spatial hash enforces extra minimum separation among the new neighbors.
bins={}
for a in alltrees:
 bins.setdefault((math.floor(a[0]/2.2),math.floor(a[1]/2.2)),[]).append(a)
added=0
for i in inds:
 x,z=xx[i],zz[i];kx,kz=math.floor(x/2.2),math.floor(z/2.2)
 if any(np.hypot(x-p[0],z-p[1])<2.25 for bx in range(kx-1,kx+2) for bz in range(kz-1,kz+2) for p in bins.get((bx,bz),[])):continue
 # Local species mixing. Taller spruce groups intermixed with pale birch.
 moisture=shade[i];r=R.random()
 key='spruceA' if r<.42+.20*moisture else ('pineA' if r<.74 else ('birchA' if r<.89 else 'birchB'))
 scale=R.uniform(.68,1.3)*(1.02 if moisture>.62 else .94)
 place(key,x,z,scale);bins.setdefault((kx,kz),[]).append((x,z));added+=1
print('New dense forest trees:',added,flush=True)
# Canopy density mask: broad overlapping individual tree crowns generate characteristic
# leaf-litter patches and darker fresh growth. Wetness comes from shallow low spots,
# lake edges, and worn drive aprons. RGB conventional data map; no color-space conversion.
MW,MH=1536,1168
can=np.zeros((MH,MW),np.float32)
for k in tree_k+['apple']:
 for x,y,z,a,s in d[k]:
  i=int((z+204)/304*MH);j=int((x+200)/402*MW)
  if 0<=i<MH and 0<=j<MW:can[i,j]+=s*s*1.6
can=gaussian_filter(can,8.5);can=np.clip((can*625)**.68,0,1)
gridx,gridz=np.meshgrid(np.linspace(-200,202,MW),np.linspace(-204,100,MH));hy=tileh(gridx,gridz)
def nfield(sigma):
 a=gaussian_filter(R.normal(size=(MH,MW)).astype(np.float32),sigma,mode='reflect')
 return a/max(a.std(),.00001)
broad=nfield(20);medium=nfield(6);small=nfield(1.7)
road=np.asarray(Image.fromarray(np.uint8(rd*255),'RGBA').resize((MW,MH),Image.Resampling.BILINEAR))/255.
# A handful of realistic thin wet patches in dirt and near shore. Low-frequency source
# suppresses repetitive pepper-noise; discrete damp spots mostly away from asphalt.
wet=smooth((broad*.45+medium*.33+(1.0-hy)*.10-.57)/.68)
wet*=.22+.78*np.maximum(road[:,:,2],road[:,:,3]);wet*=1-road[:,:,0]*.85
wet=np.maximum(wet,smooth((1.03-np.hypot((gridx-92)/43,(gridz-6)/37))/.15)*.64)
coverage=np.clip(.68+.17*broad+.10*medium+.08*small-.30*can,0.,1)
cover=coverage*(1-np.maximum(road[:,:,0],road[:,:,1])*.94)*(1-road[:,:,3]*.56)
out=np.uint8(np.stack([can,wet,cover,np.ones_like(can)],-1)*255)
Image.fromarray(out,'RGBA').save(P/'landscape_mask.png',optimize=True)
# Dense, economical 1.25m grass patches across the playable corridor and hero spaces;
# variable coverage, low tufts on road edge, lush tall patches farther from roads.
d['meadow']=[];d['meadowB']=[];d['meadowWild']=[];d['meadowLitter']=[];d['bush']=[]
x,z=np.meshgrid(np.arange(-188,193,.87),np.arange(-193,93,.87));xx=x.ravel()+R.uniform(-.38,.38,x.size);zz=z.ravel()+R.uniform(-.38,.38,z.size)
rdist,hdist=distances(xx,zz);pix=msk(xx,zz);height=tileh(xx,zz)
gx=np.clip(((xx+200)/402*MW).astype(int),0,MW-1);gz=np.clip(((zz+204)/304*MH).astype(int),0,MH-1)
canopy=can[gz,gx];cov=cover[gz,gx]
# Roadside and plot visibility concentration: density where player normally walks/drives.
corridor=np.clip((27-rdist)/15,0,1);yards=np.clip((45-hdist)/16,0,1)
zone=np.maximum(corridor,yards)
# No vegetation growing through workshop pavement, building slabs, roads or water.
# Grass starts after softened road shoulder; sparse broken ground in yard tracks.
valid=(pix[:,0]<.14)&(pix[:,1]<.33)&(pix[:,3]<.53)&(height>-1.78)&(~obstacle(xx,zz,.20))
chance=np.clip((cov*.89+.12)*(zone*.72+.16)-canopy*.11,0.,.92)
sel=np.flatnonzero(valid&(R.random(len(xx))<chance));R.shuffle(sel);sel=sel[:22500]
for i in sel:
 short=(rdist[i]<6.3 or pix[i,1]>.11 or pix[i,3]>.14 or R.random()<.36)
 key='meadow' if short else 'meadowB'
 s=R.uniform(.93,1.36) if not short else R.uniform(.80,1.19)
 place(key,xx[i],zz[i],s)
 # Rare golden/white small flowers, concentrated in light grassy clumps.
 if canopy[i]<.56 and cov[i]>.60 and R.random()<.032:place('meadowWild',xx[i]+R.uniform(-.18,.18),zz[i]+R.uniform(-.18,.18),R.uniform(.63,.99))
# Low forest-edge shrubs and ground litter. Avoid all road access and yard center.
for i in np.flatnonzero(valid&(zone>.25)&(R.random(len(xx))<.026)):
 if rdist[i]>6 and hdist[i]>11 and height[i]>-1.6:
  if canopy[i]>.22 or R.random()<.11:place('bush',xx[i],zz[i],R.uniform(.57,1.16))
 if (canopy[i]>.25 or pix[i,1]>.08 or rdist[i]<7.5) and R.random()<.53:
  place('meadowLitter',xx[i],zz[i],R.uniform(.72,1.21))
# A denser, organically broken band of reeds where shoreline intersects ground.
d['reed']=[]
for j in range(520):
 a=R.uniform(0,2*np.pi);r=R.uniform(.90,1.11)
 x=92+43*cos(a)*r;z=6+37*sin(a)*r
 h=float(tileh(x,z))
 if -2.35<h<-1.42 and math.hypot(x-92,z+32)>5 and not obstacle(np.array([x]),np.array([z]),.5)[0]:
  if R.random()>.43+.20*sin(a*7):continue
  place('reed',x,z,R.uniform(.69,1.28))
(P/'instances.json').write_text(json.dumps(d,separators=(',',':')))
print('INSTANCES v0.4:',[(k,len(v)) for k,v in d.items()],flush=True)

