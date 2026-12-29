"""V0.7 thaw-season countryside vegetation; uses existing CC0 Poly Haven-derived leaves.
Generation uses only shipped textures and never needs raw high-poly photogrammetry downloads."""
from art import *
import random, math
from PIL import Image,ImageEnhance
from scipy.ndimage import gaussian_filter
R=random.Random(27491)
SC=OUT/'scans'
# Natural, irregular leaf clump cards. Preserve alpha masks and photo-derived detail,
# avoid hard black transparent-pixel fringes when alpha-tested cards mipmap.
for k,atlas,mul in [('birch_leaf04','birch_cluster_0',1.22),('birch_young04','birch_cluster_1',1.18),('pine_branch04','pine_cluster_0',1.34),('spruce_branch04','fir_cluster_1',1.23),('apple_branch04','birch_cluster_2',1.22)]:
 im=Image.open(SC/(atlas+'.png')).convert('RGBA')
 ar=np.array(im); rgb=ar[:,:,:3].astype(float)*mul
 if 'pine' in k:rgb=rgb*np.array([1.,1.05,.95])+np.array([6,9,3])
 if 'spruce' in k:rgb=rgb*np.array([.92,1.04,.94])
 # Late-winter conifer needles are muted blue/olive rather than summer green.
 luminance=rgb@np.array([.2126,.7152,.0722]);rgb=rgb*.66+luminance[:,:,None]*.34
 if 'pine' in k or 'spruce' in k:
  rgb=rgb*np.array([.88,.96,1.02])+np.array([3,5,4])
  # Patchy surviving drifts on the *upper* branch silhouettes, not an all-white
  # canopy. Preserve the photographed needle edge and transparent silhouette.
  n=ar.shape[0]; yy,xx=np.mgrid[0:n,0:n]/float(n)
  rg=np.random.default_rng(74411 if 'pine' in k else 77993)
  noise=gaussian_filter(rg.normal(size=(n,n)),13);noise/=max(noise.std(),.01)
  snowline=.36+.083*np.sin(xx*17.4)+.055*noise
  q=np.clip((snowline-yy)*9.,0.,1.)
  mottling=np.clip((noise+.75)*.58,.12,1.)
  snow=(q*mottling*(ar[:,:,3]/255.)**.7)*(.80 if 'spruce' in k else .65)
  white=np.array([224.,231.,234.])[None,None,:]+noise[:,:,None]*7.
  rgb=rgb*(1-snow[:,:,None])+white*snow[:,:,None]
 else:
  rgb=rgb*np.array([1.13,.91,.72])+np.array([10,4,0])
 ar[:,:,:3]=np.uint8(np.clip(rgb,0,255));IMG[k]=png(Image.fromarray(ar,'RGBA'));mat(k,'ffffff',.94,0,k,alpha=-1)
mat('early_twig07','786b5d',.94)
mat('branch_snow07','dce5e7',.90)

def tube(m,pts,radii,k,N=6):
 # Frame each tapered segment individually; small branches rarely need full ring smoothing.
 rings=[];normals=[]
 for i,p in enumerate(pts):
  along=unit(va(pts[min(i+1,len(pts)-1)])-va(pts[max(0,i-1)]))
  u=unit(np.cross(along,[0,1,0] if abs(along[1])<.94 else [0,0,1]));v=np.cross(along,u)
  nn=[u*cos(2*pi*j/N)+v*sin(2*pi*j/N) for j in range(N)]
  rings.append([va(p)+radii[i]*a for a in nn]);normals.append(nn)
 alongdist=[0.]
 for i in range(len(pts)-1):
  alongdist.append(alongdist[-1]+np.linalg.norm(va(pts[i+1])-va(pts[i])))
 for i in range(len(pts)-1):
  for j in range(N):
   jj=(j+1)%N
   pts2=[rings[i][j],rings[i][jj],rings[i+1][jj],rings[i+1][j]]
   ns=[normals[i][j],normals[i][jj],normals[i+1][jj],normals[i+1][j]]
   m.face(pts2,k,unit(va(ns).mean(0)),[(j/N,alongdist[i]*.32),((j+1)/N,alongdist[i]*.32),((j+1)/N,alongdist[i+1]*.32),(j/N,alongdist[i+1]*.32)],tint=.94)
   m.geo[k][1][-4:]=[n.tolist() for n in ns]
def card(m,ctr,w,h,k,r,N=2,conifer=False):
 for i in range(N):
  a=r.uniform(0,2*pi) if i==0 else aa+i*pi/N
  if i==0:aa=a
  u=va([cos(a),0,sin(a)]);v=unit(va([-sin(a)*r.uniform(-.72,.72),1,cos(a)*r.uniform(-.66,.66)]))
  v=unit(v-u*(v@u))
  # A crossed, softly canted cluster card, lit like the crown rather than a flat board.
  nn=unit(np.cross(u,v));p=va(ctr)+va([r.uniform(-.065,.065),r.uniform(-.045,.045),r.uniform(-.065,.065)])
  m.face([p-u*w/2-v*h/2,p+u*w/2-v*h/2,p+u*w/2+v*h/2,p-u*w/2+v*h/2],k,nn,[(0,1),(1,1),(1,0),(0,0)],tint=r.uniform(.87,1.0))
  nn=unit(nn+va([0,.36,0]));m.geo[k][1][-4:]=[nn.tolist()]*4
def roots(m,k,rad,r,far):
 if far:return
 for i in range(6):
  a=i*2*pi/6+r.uniform(-.35,.35);s=rad*r.uniform(2.0,3.8);d=va([cos(a),0,sin(a)])
  tube(m,[va([0,.15,0])+d*rad*.55,d*s*.54+va([0,.025,0]),d*s-va([0,.035,0])],[rad*.52,rad*.34,.006],k,5)

def twig_ribbon(m,a,b,ra,rb):
 # Thin crossed strips retain the branching silhouette at a fraction of tube
 # faces. Large trunk and load-bearing main boughs are still round meshes.
 a,b=va(a),va(b);d=unit(b-a)
 u=unit(np.cross(d,[0,1,0] if abs(d[1])<.9 else [0,0,1]));v=np.cross(d,u)
 for w in [u,v]:
  pts=[a-w*ra,a+w*ra,b+w*rb,b-w*rb]
  m.face(pts,'early_twig07',None,tint=.91)
def twig_fork(m,base,d,perp,rr,far,t):
 sz=rr.uniform(.29,.57)*(1-t*.58)
 p=base+d*sz*.48+va([0,sz*.24,0])
 tip=base+d*sz+va([0,sz*.68,0])+perp*rr.uniform(-.12,.12)
 rradius=.012 if far else .008
 if far:
  twig_ribbon(m,base,tip,rradius,.0038)
  a=p+perp*sz*rr.uniform(.34,.62)+d*sz*.33+va([0,sz*.32,0])
  twig_ribbon(m,p,a,rradius*.62,.0034)
 else:
  twig_ribbon(m,base,p,rradius,rradius*.68);twig_ribbon(m,p,tip,rradius*.68,.0018)
  for side in (-1,1):
   a=p+perp*side*sz*rr.uniform(.34,.62)+d*sz*.33+va([0,sz*.32,0])
   twig_ribbon(m,p,a,rradius*.62,.0017)

def snow_cap(m,a,b,rr,width=.034):
 # Actual thin top cap above a load-bearing branch segment. No collisions.
 d=unit(va(b)-va(a));side=unit(np.cross(d,[0,1,0]));p=va(a)+(va(b)-va(a))*rr.uniform(.15,.26)
 q=va(a)+(va(b)-va(a))*rr.uniform(.64,.85)
 w=width*rr.uniform(.82,1.28);y=va([0,.039,0])
 lo=p+y;hi=q+y
 m.face([lo-side*w,hi-side*w*.65,hi+side*w*.65,lo+side*w],'branch_snow07',(0,1,0))
def tree(kind,far):
 seed={'pineA':101,'spruceA':233,'birchA':389,'birchB':479,'apple':991}[kind]
 r=random.Random(seed);m=Mesh();pine=kind=='pineA';spruce=kind=='spruceA';apple=kind=='apple';conifer=pine or spruce
 ht={'pineA':10.2,'spruceA':9.2,'birchA':8.9,'birchB':7.4,'apple':4.7}[kind]
 rad=ht*(.019 if not apple else .048);trunk='bark' if conifer or apple else 'birch'
 leaf={'pineA':'pine_branch04','spruceA':'spruce_branch04','birchA':'birch_leaf04','birchB':'birch_young04','apple':'apple_branch04'}[kind]
 sway=r.uniform(-.39,.39);swayz=r.uniform(-.23,.23)
 def stem(y):return va([sway*(y/ht)**1.5,y,swayz*(y/ht)**1.65])
 pts=[stem(y*ht) for y in [0,.16,.34,.55,.72,.90,1.0]];pts[0][1]=-.045
 tube(m,pts,[rad,rad*.91,rad*.73,rad*.55,rad*.36,rad*.15,.009],trunk,6 if far else 11)
 roots(m,trunk,rad,r,far)
 # Scotch pine: clear rugged bole; short remnants of lower branches and a loose,
 # uneven umbrella crown. Spruce retains long drooping branches near ground.
 if pine:
  levels=7;start=.38;end=.92;radius=2.52
 elif spruce:
  levels=11;start=.13;end=.93;radius=2.55
 else:
  levels=7 if not apple else 5;start=.41 if not apple else .30;end=.91;radius=2.12 if not apple else 2.0
 for j in range(levels):
  t=j/(levels-1);y=ht*(start+(end-start)*t)
  branchN=5 if conifer else 4
  if pine:width=radius*(.54+.46*sin(pi*t))*(1-.38*t)
  elif spruce:width=radius*(1-t)**.82+.19
  else:width=radius*(.66+.48*sin(pi*t))*(1-.63*t)
  for b in range(branchN):
   a=b*2*pi/branchN+j*1.38+r.uniform(-.30,.30)
   d=va([cos(a),0,sin(a)]);perp=va([-d[2],0,d[0]])
   y0=y+r.uniform(-.30,.30)*(1-t*.55);root=stem(y0)
   L=width*r.uniform(.65,1.25)
   rise= (ht*.048+r.uniform(-.12,.28)) if pine else ((-.19-.35*(1-t)) if spruce else (.60+.40*r.random())*(1-t*.42))
   mid=root+d*L*.51+va([0,rise*.52-.10,0]);endp=root+d*L+va([0,rise,0])+perp*r.uniform(-.19,.19)
   tube(m,[root,mid,endp],[rad*.42*(1-t*.7),.038*(1-t*.5),.004],trunk,4 if far else 6)
   # Snow sits on upper surfaces of selected sturdier conifer boughs, near LOD.
   sr=random.Random(seed+j*191+b*41)
   if conifer and not far and t<.77 and sr.random()<.54:snow_cap(m,root,mid,sr,.035*(1-t*.45))
   # Irregular side branches host small dense volume cards. Far mesh uses the same
   # random positions, dropping alternating inner cards and tiny twigs.
   points=[]
   for q in range(3 if spruce else 4):
    u=.29+q*(.71/(2 if spruce else 3));p=root+d*(L*u)+va([0,rise*u,0])
    for side in [-1,1]:
     so=side*perp*r.uniform(.21,.57)*(1-t*.59)*(1-.29*u)
     p2=p+so+d*r.uniform(.04,.27)+va([0,r.uniform(-.21,.23),0])
     cw=(.93 if conifer else 1.13)*r.uniform(.82,1.48)*(1-t*.47)
     ch=cw*(.70 if conifer else .98)*r.uniform(.82,1.12)
     points.append((p,p2,cw,ch,r.randrange(1<<28)))
   for q,(p,p2,cw,ch,se) in enumerate(points):
    if far and (q%2==0 and q<len(points)-2):continue
    rr=random.Random(se)
    if conifer:
     if not far:tube(m,[p,p2],[.016,.002],trunk,4)
     card(m,p2,cw*(1.22 if far else 1.),ch*(1.19 if far else 1.),leaf,rr,N=2 if far else 3)
    else:
     # Dormant birches/apple trees retain branching wood, not dense leaf balls.
     # Branch tips fork into thin twigs, with only rare little opening buds.
     direction=unit((p2-p)+d*.18);side_dir=unit(np.cross(direction,[0,1,0]))
     twig_ribbon(m,p,p2,.022 if far else .018,.008 if far else .0045)
     twig_fork(m,p2,direction,side_dir,rr,far,t)
     bud_probability=.09 if kind=='birchA' else (.15 if kind=='birchB' else .17)
     if rr.random()<bud_probability:
      card(m,p2+direction*.10,cw*.25,ch*.24,leaf,rr,N=1 if far else 2)
   # Central upper foliage ties adjacent clusters together without a perfect ball.
   er=random.Random(seed+j*131+b*29)
   if conifer:card(m,endp,max(.42,width*.49),max(.34,width*.42),leaf,er,N=2)
   else:twig_fork(m,endp,d,perp,er,far,t)
 for i in range(7):
  a=i*2.39;rr=random.Random(seed+i*111)
  p=stem(ht*(.91+i*.01))+va([cos(a),0,sin(a)])*(.40*(1-i*.1))
  if conifer:card(m,p,.76*(1-i*.06),.82*(1-i*.055),leaf,rr,2)
  else:
   d=va([cos(a),0,sin(a)]);perp=va([-d[2],0,d[0]])
   twig_fork(m,p,d,perp,rr,far,.70)
 m.glb(kind+('_far' if far else ''))

for k in ['pineA','spruceA','birchA','birchB','apple']:
 for far in [False,True]:tree(k,far)

# Grass blades: shaped ribbons rather than black texture-alpha stems. UV.y is height
# for subtle optional vertex wind. Colors are linear-space gradient from root to tip.
mat('fresh_blade','ffffff',.98)
mat('spring_flower','f8e9c2',.94)
mat('flower_gold','d1a42f',.94)
mat('flower_violet','8675aa',.94)
mat('stone04','807b70',.98)
mat('stone_light04','aaa496',.96)
mat('deadtwig04','75624d',.94)
mat('dry_leaf04','a59563',.95)
def blade(m,base,h,w,d,cl,r):
 p=va(base);u=va([cos(d),0,sin(d)]);v=va([-sin(d),0,cos(d)])
 c0=color(cl[0]);c1=color(cl[1]);bend=h*r.uniform(.28,.92)
 # Width peaks a short way above the root; blade narrows to tip, bends in wind.
 ts=[0.,.28,.68,1.]; widths=[w*.58,w,w*.57,0.]
 rows=[]
 for t,ww in zip(ts,widths):
  c=p+va([0,h*(t-.13*t**4),0])+u*bend*t*t
  rows.append([c-v*ww*.5,c+v*ww*.5])
 for i in range(3):
  pts=[rows[i][0],rows[i][1],rows[i+1][1],rows[i+1][0]] if i<2 else [rows[i][0],rows[i][1],rows[i+1][0]]
  tv=[ts[i],ts[i],ts[i+1],ts[i+1]][:len(pts)]
  # Strong upward-biased normals prevent unnaturally black stalks in direct sunlight.
  normal=unit(va([u[0]*.28,.97,u[2]*.28]))
  m.face(pts,'fresh_blade',normal,[(j%2,vv) for j,vv in enumerate(tv)])
  m.geo['fresh_blade'][1][-len(pts):]=[normal.tolist()]*len(pts)
  m.geo['fresh_blade'][3][-len(pts):]=[(c0*(1-t)+c1*t).tolist() for t in tv]
palette=[('63553d','b19d75'),('706148','c3b28e'),('524c38','9f905e'),('6e644a','b4a57a'),('665f43','b3ae7e'),('4b563a','849063')]
def meadow(kind):
 r=random.Random(18622 if kind=='meadow' else 63186);m=Mesh()
 # 9 dense tufts with individual blades; a single opaque material surface, <400 tris.
 for j in range(9):
  x=r.uniform(-.62,.62);z=r.uniform(-.62,.62)
  pal=palette[r.randrange(len(palette))]
  for q in range(8):
   a=r.uniform(0,2*pi);rad=r.uniform(.02,.16)
   base=(x+sin(a)*rad,-.025,z+cos(a)*rad)
   h=r.uniform(.085,.20) if kind=='meadow' else r.uniform(.12,.29)
   blade(m,base,h,r.uniform(.012,.036),a,pal,r)
 m.glb(kind)
for k in ['meadow','meadowB']:meadow(k)

# Reeds in natural clumps, distinctive bulrushes with seed heads (few per cluster).
r=random.Random(12876);m=Mesh()
for i in range(31):
 x,z=r.uniform(-.56,.56),r.uniform(-.56,.56);h=r.uniform(.5,1.18);a=r.uniform(0,2*pi)
 blade(m,(x,-.08,z),h,r.uniform(.019,.046),a,('66553b','b4a17b'),r)
 if i%6==0:
  tip=va([x+cos(a)*.11,h*1.03,z+sin(a)*.11]);base=va([x,-.08,z])
  tube(m,[base,base*.42+tip*.58,tip],[.012,.007,.004],'deadtwig04',5)
  tube(m,[tip-va([0,.15,0]),tip+va([0,.035,0])],[.025,.018],'deadtwig04',8)
m.glb('reed')

# Small broadleaf forest understory. Clustered shrubs have branching through the crown.
r=random.Random(86701);m=Mesh()
for j in range(19):
 a=j*2.399+r.uniform(-.2,.2);rr=r.uniform(.22,.62);h=r.uniform(.28,.90)*(1-.25*rr)
 root=va([0,-.045,0]);end=va([cos(a)*rr,h,sin(a)*rr]);p=root*.43+end*.57
 tube(m,[root,p,end],[.016,.008,.003],'bark',5)
 d=unit(end-p);perp=unit(np.cross(d,[0,1,0]));twig_fork(m,end,d,perp,r,False,.15)
 if j%5==0:card(m,p,.23,.21,'birch_young04',r,2)
m.glb('bush')
# Dandelions, low clover, little meadow blossoms and fern-like leaf shapes as one
# supplementary patch asset. Much rarer than generic grass.
r=random.Random(55218);m=Mesh()
for j in range(12):
 x,z=r.uniform(-.47,.47),r.uniform(-.47,.47);h=r.uniform(.11,.23)
 for q in range(5):blade(m,(x,0,z),r.uniform(.10,.18),r.uniform(.027,.051),q*2.39,('515d3d','9a9f68'),r)
 if j%4==0:
  tip=va([x+r.uniform(-.018,.018),h,z+r.uniform(-.018,.018)])
  tube(m,[va([x,0,z]),tip],[.004,.003],'fresh_blade',4)
  flower='spring_flower'
  for b in range(5):
   a=b*2*pi/5;u=va([cos(a),.18,sin(a)]);v=va([-sin(a),0,cos(a)]);rad=r.uniform(.018,.026)
   m.face([tip,tip+u*rad*.63-v*rad*.36,tip+u*rad,tip+u*rad*.63+v*rad*.36],flower,(0,1,0))
  m.tube(tip,tip+va([0,.007,0]),.008,.007,'flower_gold',6)
m.glb('meadowWild')

# Little coarse stones, broken twig fragments and fallen leaves as non-colliding
# insignificant ground decoration; all below ankle height, no obstacles to wheels.
r=random.Random(68842);m=Mesh()
for j in range(7):
 x,z=r.uniform(-.49,.49),r.uniform(-.49,.49);rad=r.uniform(.026,.11);yy=r.uniform(.035,.075)
 n=r.randint(5,8);ring=[]
 for i in range(n):
  a=i*2*pi/n;rr=rad*r.uniform(.7,1.35);ring.append(va([x+cos(a)*rr,yy*r.uniform(.08,.38),z+sin(a)*rr]))
 top=va([x+r.uniform(-.02,.02),yy,z+r.uniform(-.025,.025)])
 for i in range(n):m.face([ring[i],ring[(i+1)%n],top],'stone04' if i%3 else 'stone_light04',None,tint=r.uniform(.70,1.0))
for j in range(3):
 x,z=r.uniform(-.43,.43),r.uniform(-.43,.43);a=r.uniform(0,2*pi);d=va([cos(a),0,sin(a)]);p=va([x,.024,z]);q=p+d*r.uniform(.14,.37)
 tube(m,[p,p+(q-p)*.51+va([0,.023,0]),q],[.015,.009,.003],'deadtwig04',5)
for j in range(7):
 x,z=r.uniform(-.55,.55),r.uniform(-.55,.55);a=r.uniform(0,2*pi);d=va([cos(a),0,sin(a)]);v=va([-d[2],0,d[0]]);p=va([x,.018,z]);ll=r.uniform(.025,.065)
 m.face([p-d*ll,p+v*ll*.32,p+d*ll,p-v*ll*.36],'dry_leaf04',(0,1,0),tint=r.uniform(.68,1.0))
m.glb('meadowLitter')

