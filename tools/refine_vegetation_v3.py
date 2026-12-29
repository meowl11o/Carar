from pathlib import Path
import math,random
import numpy as np
from PIL import Image,ImageDraw
ROOT=Path(__file__).resolve().parents[1];SC=ROOT/'project/art/scans'
# Build an airy, tapered needle cluster rather than dense round billboard blobs.
N=1024;R=random.Random(57319);mask=Image.new('L',(N,N),0);d=ImageDraw.Draw(mask)
def ln(a,b,w):d.line([tuple(a),tuple(b)],fill=255,width=max(1,int(w)))
base=np.array([512.,904.]);tip=np.array([515.,76.]);ln(base,tip,8)
for j in range(19):
 t=.12+.83*j/18.;p=base*(1-t)+tip*t+np.array([R.uniform(-11,11),R.uniform(-13,13)])
 for s in [-1,1]:
  length=(1-t)*332+R.uniform(4,38);ang=-math.pi/2+s*R.uniform(.49,.94)
  q=p+np.array([math.cos(ang),math.sin(ang)])*length;ln(p,q,4)
  direction=(q-p)/max(1,np.linalg.norm(q-p))
  for k in range(18):
   u=.08+.90*k/17;pt=p+(q-p)*u
   for side in [-1,1]:
    a=ang+side*R.uniform(.38,.93);l=R.uniform(24,62)*(1-u*.48)*(1-t*.37)
    end=pt+np.array([math.cos(a),math.sin(a)])*l;ln(pt,end,R.uniform(2,4.2))
 for k in range(9):
  ang=-math.pi/2+R.uniform(-.72,.72);sz=R.uniform(21,58);q=p+np.array([math.cos(ang),math.sin(ang)])*sz;ln(p,q,R.uniform(2,3.8))
mask=mask.resize((512,512),Image.Resampling.LANCZOS)
orig=np.array(Image.open(SC/'fir_cluster_0.png').convert('RGBA'));col=orig[:,:,:3].astype(float);med=np.median(col[orig[:,:,3]>100],axis=0)
# Actual photo/model-derived needle color and fine surface structure; fill clear pixels with neutral conifer color.
col[orig[:,:,3]<50]=med
col=np.clip(col*np.array([1.00,1.10,.99])+np.array([4,7,3]),0,255)
rgba=np.dstack([col.astype(np.uint8),np.array(mask)]);Image.fromarray(rgba,'RGBA').save(SC/'spruce_needle_atlas.png')
# Regenerate only the compact tree/bush meshes. Source cutouts already produced, so no high-poly processing.
from detail import *
src=(ROOT/'tools'/'foliage_v2.py').read_text();src=src[src.index('from detail import *'):src.index("mat('springgrass'")]
a=src.index("atlas('birchleaf'");b=src.index('# Spherical silhouettes',a)
src=src[:a]+'''def atlas_photo(k,base):
 im=Image.open(ROOT/'project'/'art'/'scans'/(base+'.png')).convert('RGBA')
 arr=np.array(im);arr[:,:,:3]=np.uint8(np.clip(arr[:,:,:3]*1.09,0,255));im=Image.fromarray(arr,'RGBA')
 IMG[k]=png(im);mat(k,'ffffff',.92,0,k,alpha=-1)
atlas_photo('birchleaf','birch_cluster_0');atlas_photo('appleleaf','birch_cluster_1')
atlas_photo('pineleaf','spruce_needle_atlas')
''' + src[b:]
src=src.replace('levels=6 if pine else 4','levels=8 if pine else 4').replace('branchN=3 if far else (7 if pine else 6)','branchN=4 if far else (8 if pine else 7)').replace("((.24 if pine else .46)+j*(.103 if pine else .123))","((.23 if pine else .46)+j*(.094 if pine else .123))").replace("(2.26-j*.315) if pine","(max(.22,2.25*(1-j/8.2))) if pine")
src=src.replace("sz=(2.52 if far else 1.23)*R.uniform(.83,1.17)*(1-j*.055)","sz=(2.20 if far else 1.18)*R.uniform(.78,1.16)*(1-j*.066)")
src=src.replace("sprig(m,(sway,ht*.90,-.05),b,1.75 if far else 1.21,leaf,N=2 if far else 3)","sprig(m,(sway,ht*.91,-.05),b,(.82 if far else .66) if pine else (1.36 if far else .94),leaf,N=2 if far else 3)")
src=src.replace('tint=R.uniform(.74,1)','tint=R.uniform(.86,1.01)')
exec(compile(src,'foliage_v2.py','exec'))
# Small bush clumps with less perfect roundness; branches start near the ground.
m=Mesh()
for j in range(27):
 a=j*2.39;rad=.24+.39*((j%9)/9);h=.11+.57*(1-(rad/.85)**2);p=va([cos(a)*rad,h,sin(a)*rad]);di=unit([cos(a),.31,sin(a)])
 path_tube(m,[(0,0,0),p*.68,p],[.014,.007,.003],'bark',5);sprig(m,p,di,.68+(j%4)*.1,'birchleaf',N=3,tilt=j*.39)
m.glb('bush')

