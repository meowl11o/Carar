"""Generate v0.5 real 2 m road-conforming terrain, exact height samples and markings.

No third party assets. Original v0.4 terrain shape remains identical outside the road
shoulder. Original buildings, collider arrays, trees, and routes.json are unchanged.
The yard / dock approaches remain flat. The sole larger road crest is on the asphalt
west of the garage, away from the mandatory delivery segment.
"""
from pathlib import Path
import math,json,struct
import numpy as np
from scipy.spatial import cKDTree
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'project'/'art'
routes=json.loads((ART/'routes.json').read_text())
X0,Z0,X1,Z1,STEP=-200.,-204.,204.,104.,2.
xs=np.arange(X0,X1+STEP,STEP);zs=np.arange(Z0,Z1+STEP,STEP);NX,NZ=len(xs),len(zs)
X,Z=np.meshgrid(xs,zs,indexing='xy')
def sm(t):
 t=np.clip(t,0.,1.);return t*t*(3-2*t)
def original_h(x,z):
 g=.9*np.sin(x*.034+.2)*np.cos(z*.026)+1.55*np.sin(z*.028)+.52*np.cos(x*.068-z*.011)+.41*np.sin(x*.1+z*.035)
 for xx,zz,r,y in [(0,0,17,0),(-44,-96,12,-.4),(59,-121,16,1.1),(90,-38,7,-.40)]:
  g=y+(g-y)*sm((np.hypot(x-xx,z-zz)-r)/12.)
 el=np.hypot((x-92)/43.,(z-6)/37.)
 b=sm((el-.79)/.38)
 return np.where(el<1.17,g*b+(-3.9+1.6*el)*(1-b),g)
def old_tileh(x,z):
 xx=4*np.floor(x/4);zz=4*np.floor(z/4);u=(x-xx)/4;v=(z-zz)/4
 A,B,C,D=original_h(xx,zz),original_h(xx,zz+4),original_h(xx+4,zz+4),original_h(xx+4,zz)
 return np.where(v>=u,(1-v)*A+(v-u)*B+u*C,(1-u)*A+v*C+(u-v)*D)
def route_samples(path):
 p=np.asarray(path,float);delta=np.diff(p,axis=0);length=np.linalg.norm(delta,axis=1);s0=np.r_[0,np.cumsum(length)[:-1]]
 points=[];arc=[]
 for a,d,l,s in zip(p[:-1],delta,length,s0):
  t=np.arange(max(1,math.ceil(l/.25)))/max(1,math.ceil(l/.25))
  points.extend(a+t[:,None]*d);arc.extend(s+t*l)
 points.append(p[-1]);arc.append(sum(length))
 return np.array(points),np.array(arc)
coords=np.stack([X.ravel(),Z.ravel()],axis=1)
road_d=np.full(X.shape,1e9);road_s=np.zeros(X.shape);road_w=np.zeros(X.shape);road_id=np.full(X.shape,-1,int)
for i,(path,w,kind) in enumerate(routes):
 pp,arc=route_samples(path);d,idx=cKDTree(pp).query(coords)
 d=d.reshape(X.shape);s=arc[idx].reshape(X.shape)
 better=d/float(w)<road_d/np.maximum(road_w,1e-4)
 road_d=np.where(better,d,road_d);road_s=np.where(better,s,road_s);road_w=np.where(better,w,road_w);road_id=np.where(better,i,road_id)
half=road_w*.5
# Worn edge is gently irregular, while the actual original route centre never changes.
half+=.12*np.sin(road_s*.17)+.055*np.sin(road_s*.79+1.4)
inside=1-sm((road_d-half+.45)/1.9)
asph=road_id==1
crown=np.maximum(0,1-(road_d/np.maximum(half,.01))**2)*np.where(asph,.060,.080)
ruts=np.exp(-((road_d-.91)/.66)**2)*np.where(asph,.018,.065)
undulation=np.where(asph,.020,.037)*(np.sin(road_s*.36+road_id*.6)+.40*np.sin(road_s*.91))
# Local gentle heaves & depressions along everyday route, no large jump required there.
soft_heaves=np.zeros_like(X)
for x,z,amp,rx,rz in [(31,-24.4,.15,4.0,3.8),(67,-39.2,-.08,4.5,4.0),(-21.0,-43.0,.13,4.0,4.7),(-33,-70,-.06,5.0,4.0),(-107,-128,.12,4.4,4.4),(111,-89,.11,4.2,4.0)]:
 soft_heaves+=amp*np.exp(-((X-x)/rx)**2-((Z-z)/rz)**2)
protect=np.ones_like(X)
for x,z,r in [(0,0,10.),(-44,-96,10.),(59,-121,12.),(90,-37,6.)]:
 protect*=sm((np.hypot(X-x,Z-z)-r)/6.)
# Rounded short crest on open western asphalt. Profile rises and falls smoothly;
# its collision mesh is the road itself, not a decorative or trigger-only ramp.
crest_center=np.array([-56.,-2.46])
crest_direction=np.array([-.9852,.1714]);crest_direction/=np.linalg.norm(crest_direction)
rel=coords-crest_center
along=(rel@crest_direction).reshape(X.shape)
across=(rel@np.array([-crest_direction[1],crest_direction[0]])).reshape(X.shape)
radius=5.1
crest=np.where(np.abs(along)<radius,.78*.5*(1+np.cos(np.pi*along/radius)),0.)
crest*=1-sm((np.abs(across)-2.5)/2.0)
crest*=np.where(asph,1.,0.)
height=old_tileh(X,Z)+protect*inside*(crown-ruts+undulation+soft_heaves)+crest
# Float32 values directly drive both collision GLB and the runtime interpolation.
height=np.asarray(height,dtype='<f4')
def h_at(x,z):
 x=np.asarray(x);z=np.asarray(z)
 xx=np.clip((x-X0)/STEP,0,NX-1);zz=np.clip((z-Z0)/STEP,0,NZ-1)
 i=np.minimum(np.floor(xx).astype(int),NX-2);j=np.minimum(np.floor(zz).astype(int),NZ-2)
 u=xx-i;v=zz-j
 A=height[j,i];B=height[j+1,i];C=height[j+1,i+1];D=height[j,i+1]
 return np.where(v>=u,(1-v)*A+(v-u)*B+u*C,(1-u)*A+v*C+(u-v)*D)
# Runtime sample data (short float text, no special binary import/export rules).
(ART/'road_height_v5.json').write_text(json.dumps({'x0':X0,'z0':Z0,'step':STEP,'nx':NX,'nz':NZ,'height':np.round(height.astype(float),6).ravel().tolist()},separators=(',',':')))
# Exact same grid encoded in R/G at 1/4096 m, [-8,8). Used by vertex contact shade.
encoded=np.clip(np.round((height+8)*4096),0,65535).astype(np.uint16)
rgb=np.stack([(encoded>>8).astype(np.uint8),(encoded&255).astype(np.uint8),np.zeros_like(encoded,dtype=np.uint8)],axis=2)
Image.fromarray(rgb,'RGB').save(ART/'road_height_v5.png',optimize=True)
# Compact shared-index terrain GLB. Area normals from actual sample slopes; one
# surface and 16-bit indices. This preserves firstmesh(terrain).create_trimesh_collision.
pos=np.stack([X,height,Z],axis=2).reshape(-1,3).astype('<f4')
dz,dx=np.gradient(height,STEP,STEP)
normal=np.stack([-dx,np.ones_like(height),-dz],axis=2).reshape(-1,3)
normal=(normal/np.linalg.norm(normal,axis=1,keepdims=True)).astype('<f4')
uv=np.stack([X*.5,Z*.5],axis=2).reshape(-1,2).astype('<f4')
base=np.arange(NZ*NX,dtype=np.uint32).reshape(NZ,NX)[:-1,:-1].ravel()
indices=np.stack([base,base+NX,base+NX+1,base,base+NX+1,base+1],axis=1).ravel().astype('<u2')
raw=bytearray();views=[];acc=[]
def buf(a,target,ty,component,bounds=False):
 while len(raw)%4:raw.append(0)
 b=a.tobytes();views.append({'buffer':0,'byteOffset':len(raw),'byteLength':len(b),'target':target});raw.extend(b)
 aa={'bufferView':len(views)-1,'componentType':component,'count':len(a),'type':ty}
 if bounds:aa.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
 acc.append(aa);return len(acc)-1
attrs={'POSITION':buf(pos,34962,'VEC3',5126,True),'NORMAL':buf(normal,34962,'VEC3',5126),'TEXCOORD_0':buf(uv,34962,'VEC2',5126)}
ind=buf(indices,34963,'SCALAR',5123)
while len(raw)%4:raw.append(0)
doc={'asset':{'version':'2.0','generator':'My Spring Carar v0.5 road surface'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':'ground','mesh':0}],'meshes':[{'name':'ground','primitives':[{'attributes':attrs,'indices':ind,'material':0,'mode':4}]}],'buffers':[{'byteLength':len(raw)}],'bufferViews':views,'accessors':acc,'materials':[{'name':'turf','doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':[.25,.36,.15,1],'roughnessFactor':.9,'metallicFactor':0}}]}
def build_glb(doc,blob):
 j=json.dumps(doc,separators=(',',':')).encode();j+=b' ' *(-len(j)%4)
 return struct.pack('<4sII',b'glTF',2,28+len(j)+len(blob))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(blob),b'BIN\0')+blob
(ART/'ground.glb').write_bytes(build_glb(doc,raw))
# Reproject only original painted centre-line geometry; retain all buildings and
# original non-marking buffer bytes, material/mesh count, exact collider arrays.
p=ART/'district.glb';data=p.read_bytes();jl=struct.unpack_from('<I',data,12)[0]
d=json.loads(data[20:20+jl]);blob=bytearray(data[28+jl:]);mark_count=0;changed=[]
for mesh in d['meshes']:
 for primitive in mesh['primitives']:
  mat=d['materials'][primitive['material']]['name']
  if mat!='mark':continue
  a=d['accessors'][primitive['attributes']['POSITION']];v=d['bufferViews'][a['bufferView']]
  off=v.get('byteOffset',0)+a.get('byteOffset',0)
  assert a['componentType']==5126 and a['type']=='VEC3' and v.get('byteStride',12)==12
  points=np.frombuffer(blob,dtype='<f4',count=a['count']*3,offset=off).reshape(-1,3)
  points[:,1]=h_at(points[:,0],points[:,2])+.024
  a['min']=points.min(axis=0).tolist();a['max']=points.max(axis=0).tolist()
  mark_count+=len(points);changed.append((off,off+points.nbytes))
new=build_glb(d,blob);p.write_bytes(new)
# Report quantitative profile and invariants as generator diagnostics.
dist=np.abs(height-old_tileh(X,Z));nonroad=(road_d>half+1.9)&(np.abs(across)>4.5)
print('GROUND',NX,NZ,'vertices',len(pos),'triangles',len(indices)//3,'bytes',(ART/'ground.glb').stat().st_size)
print('MARKINGS',mark_count,'vertices reprojected, non-road binary position buffers preserved')
print('MAX DIFFERENCE OFF ROAD',float(dist[nonroad].max()),'m')
print('CREST START/CENTRE/END')
for t in range(-14,15,2):
 x,z=crest_center+crest_direction*t
 print(t,round(float(x),3),round(float(z),3),round(float(h_at(x,z)),3),round(float(h_at(x,z)-old_tileh(x,z)),3))
print('TEST CREST YAW',math.atan2(-crest_direction[0],-crest_direction[1]),'radius',radius)
