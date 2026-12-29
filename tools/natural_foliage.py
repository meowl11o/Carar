"""Lightweight original vegetation meshes with CC0 photo/model-derived needle and leaf cutouts.
This build samples selected parts of the Poly Haven CC0 trees, not the gigantic source models in-game.
Assets: tree_small_02, fir_tree_01, pine_tree_01, grass_medium_01 (https://polyhaven.com).
All alpha cutouts assembled from their actual textured geometry. High/low LOD remains in Godot."""
import json,struct,math
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter
ROOT=Path(__file__).resolve().parents[1];RAW=ROOT/'sys'/'model_cc0';OUT=ROOT/'project'/'art'/'scans';OUT.mkdir(exist_ok=True)
R=np.random.default_rng(83256)
def open_model(name):
 f=next((RAW/name).glob('*.gltf'));q=json.loads(f.read_text());binfile=f.parent/q['buffers'][0]['uri'];mm=np.memmap(binfile,dtype=np.uint8,mode='r');return f,q,mm
def attr(q,mm,i):
 a=q['accessors'][i];b=q['bufferViews'][a['bufferView']];ct={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']])
 arr=np.ndarray((a['count'],ct),dtype=dt,buffer=mm,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',ct*dt.itemsize),dt.itemsize));return arr
def sample_cluster(name,outname,needle=False):
 f,q,mm=open_model(name);mesh=q['meshes'][0 if name in ['fir','smalltree'] else 1]
 prim=next(p for p in mesh['primitives'] if ('twig' if needle else 'leaves') in q['materials'][p['material']]['name'])
 pos=attr(q,mm,prim['attributes']['POSITION']);ind=attr(q,mm,prim['indices']).reshape(-1,3)
 # Choose high-density branch segment well away from the stem.
 co=pos[ind[::max(1,len(ind)//90000)]].mean(1);lo=co.min(0);hi=co.max(0);span=hi-lo
 # Pick candidate dense patch on a natural leaf-bearing branch, then crop an ellipsoidal crown clump.
 candidates=co[R.choice(len(co),min(110,len(co)),replace=False)]
 rad=.80 if needle else .43
 best=None
 for p in candidates:
  if p[1]<lo[1]+span[1]*.25 or p[1]>hi[1]-span[1]*.04:continue
  # avoid central trunk
  dist=((co-p)/np.array([rad,rad*.66,rad]))**2;cnt=int((dist.sum(1)<1.).sum())
  score=min(cnt,2400)-max(cnt-2400,0)*.05
  if best is None or score>best[0]:best=(score,p)
 ctr=best[1] if best else (hi+lo)/2
 # Memory-bounded triangle selection keeps original normals and UVs.
 scale=np.array([rad,rad*.73,rad]);parts=[]
 for start in range(0,len(ind),180000):
  ij=ind[start:start+180000];cc=pos[ij].mean(1);keep=(((cc-ctr)/scale)**2).sum(1)<1.
  if keep.any():parts.append(ij[keep].copy())
 ix=np.concatenate(parts,axis=0)
 # Use all of the local silhouette up to 140k faces.
 if len(ix)>140000:
  ix=ix[::math.ceil(len(ix)/140000)]
 vp=pos[ix].astype(float);uv=attr(q,mm,prim['attributes']['TEXCOORD_0'])[ix].mean(1);nr=attr(q,mm,prim['attributes']['NORMAL'])[ix].mean(1)
 nr/=np.maximum(1e-8,np.linalg.norm(nr,axis=1,keepdims=True))
 m=q['materials'][prim['material']]['pbrMetallicRoughness']['baseColorTexture']['index'];image=q['images'][q['textures'][m]['source']]['uri'];tex=np.array(Image.open(f.parent/image).convert('RGB'))
 ih,iw=tex.shape[:2];color=tex[np.int32(np.mod(uv[:,1],1.)*(ih-1)),np.int32(np.mod(uv[:,0],1.)*(iw-1))].astype(float)
 # Neutral simulated diffuse lighting on a tiny branch micro-asset, for believable cards under in-game lighting.
 shade=.68+.32*np.clip(nr[:,1]*.5+.5,0,1);color*=shade[:,None]
 if needle:color=color*np.array([.80,.92,.79])
 else:color=color*np.array([.96,.98,.85])
 color=np.uint8(np.clip(color,0,255))
 N=1024
 angles=[np.array([1.,.26,.77]),np.array([.30,.65,1.]),np.array([-.65,.30,1.])]
 for j,d in enumerate(angles):
  d/=np.linalg.norm(d);u=np.cross([0,1,0],d);u/=np.linalg.norm(u);v=np.cross(d,u)
  xy=np.stack([(vp-ctr)@u,(vp-ctr)@v],-1);z=(vp-ctr)@d
  k=np.max(np.abs(xy))*1.12;xy=xy/(2*k)*(N*.92)+N*.5;xy[:,:,1]=N-xy[:,:,1]
  order=np.argsort(z.mean(1))
  im=Image.new('RGBA',(N,N),(66,100,46,0));draw=ImageDraw.Draw(im)
  # Painter's algorithm sorted by tiny triangles, antialias to 512px for transparent cutout.
  for i in order:
   tri=xy[i];draw.polygon([tuple(pt) for pt in tri],fill=(*color[i].tolist(),255))
  im=im.resize((512,512),Image.Resampling.LANCZOS)
  arr=np.array(im);mask=arr[:,:,3]==0;arr[mask,:3]=np.median(color,axis=0).astype(np.uint8)
  Image.fromarray(arr,'RGBA').save(OUT/(outname+str(j)+'.png'),optimize=True)
 print('FOLIAGE CLUSTER',name,outname,len(ix),flush=True)
sample_cluster('smalltree','birch_cluster_',False);sample_cluster('fir','fir_cluster_',True);sample_cluster('pine','pine_cluster_',True)
# Extract authentic CC0 grass-shaped meshes from low/medium clump variants and build an economical patch mesh.
from detail import *
f,q,mm=open_model('grassmodel')
p=q['meshes'][4]['primitives'][0];matindex=q['materials'][p['material']]['pbrMetallicRoughness']['baseColorTexture']['index'];uri=q['images'][q['textures'][matindex]['source']]['uri'];im=Image.open(f.parent/uri).convert('RGB');IMG['ph_grass']=png(im);mat('ph_grass','ffffff',.9,0,'ph_grass')
for nm,seed in [('meadow',701),('meadowB',702)]:
 rng=np.random.default_rng(seed);m=Mesh()
 for j in range(7):
  mi=[3,4,5,11,12,13,16][j];p=q['meshes'][mi]['primitives'][0];xy=attr(q,mm,p['attributes']['POSITION']);nr=attr(q,mm,p['attributes']['NORMAL']);uv=attr(q,mm,p['attributes']['TEXCOORD_0']);ind=attr(q,mm,p['indices']).reshape(-1,3)
  a=float(rng.uniform(0,6.283));rot=ry(a)
  mid=(xy.max(0)+xy.min(0))/2;mid[1]=xy.min(0)[1]
  sc=float(rng.uniform(.85,1.28) if j<3 else rng.uniform(1.5,2.4))
  xyz=(xy-mid)@rot.T*sc+va((rng.uniform(-.35,.35),-.006,rng.uniform(-.35,.35)));norm=nr@rot.T
  for i in ind:
   smoothface(m,xyz[i],'ph_grass',norm[i],[(u,1-v) for u,v in uv[i]],tint=float(rng.uniform(.76,1)))
 m.glb(nm)
# Replace old hand-painted branch cards with actual textured cutouts from photo-derived geometry.
src=(ROOT/'tools'/'foliage_v2.py').read_text()
src=src[src.index('from detail import *'):]
src=src[:src.index("mat('springgrass'")]
a=src.index("atlas('birchleaf'");b=src.index('# Spherical silhouettes',a)
src=src[:a]+'''def atlas_photo(k,base):
 im=Image.open(OUT/(base+'.png')).convert('RGBA')
 IMG[k]=png(im);mat(k,'ffffff',.91,0,k,alpha=-1)
atlas_photo('birchleaf','birch_cluster_0');atlas_photo('appleleaf','birch_cluster_1')
atlas_photo('pineleaf','fir_cluster_0')
''' + src[b:]
# Give pine cards actual bough shape and cluster scale; stronger canopy density on near branches.
src=src.replace('(2.52 if far else 1.23)','(2.42 if far else 1.14)').replace('branchN=3 if far else (7 if pine else 6)','branchN=4 if far else (8 if pine else 7)').replace('tint=R.uniform(.74,1)','tint=R.uniform(.85,1.02)')
# Keep exact old morphology + anchors. New birches and firs use true geometry-derived cutouts.
# OUT symbol must be the GLB folder, whereas atlas photos are in scans/; rewrite photo paths.
src=src.replace("Image.open(OUT/(base+'.png'))","Image.open(ROOT/'project'/'art'/'scans'/(base+'.png'))")
exec(compile(src,'foliage_v2.py','exec'))
# Small low-poly bush clumps using the same actual broadleaf branch atlas.
from detail import *
m=Mesh()
for j in range(28):
 a=j*2.39;rad=.24+.39*((j%9)/9);h=.14+.65*(1-(rad/.85)**2)
 p=va([cos(a)*rad,h,sin(a)*rad]);d=unit([cos(a),.34,sin(a)])
 path_tube(m,[(0,0,0),p*.68,p],[.018,.009,.003],'bark',5)
 sprig(m,p,d,.82+(j%4)*.115,'birchleaf',N=3,tilt=j*.39)
m.glb('bush')

