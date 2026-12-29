"""V0.4 third-distance tree LOD: bake actual textured low tree GLBs from
three orthographic views. Original geometry and existing CC0 source textures,
no external model or image requests. One six-triangle crossed-card GLB/species."""
from art import *
from scipy.ndimage import distance_transform_edt
from PIL import Image
import struct
SIZE=384
ANGLES=[0.,math.pi/3.,math.pi*2./3.]

def parse(path):
 b=path.read_bytes();jslen=struct.unpack_from('<I',b,12)[0];doc=json.loads(b[20:20+jslen]);raw=memoryview(b)[28+jslen:]
 def data(i):
  a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']];ct={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
  dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']])
  return np.ndarray((a['count'],ct),dtype=dt,buffer=raw,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',ct*dt.itemsize),dt.itemsize)).copy()
 prims=[]
 for p in doc['meshes'][0]['primitives']:
  attr=p['attributes'];pos=data(attr['POSITION']);nor=data(attr['NORMAL']);uv=data(attr['TEXCOORD_0']);vc=data(attr['COLOR_0']);ind=data(p['indices']).reshape(-1,3)
  m=doc['materials'][p['material']];P=m['pbrMetallicRoughness'];col=np.array(P['baseColorFactor'][:3]);tex=None
  if 'baseColorTexture' in P:
   im=doc['images'][doc['textures'][P['baseColorTexture']['index']]['source']];bv=doc['bufferViews'][im['bufferView']];by=raw[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']]
   tex=np.array(Image.open(io.BytesIO(by)).convert('RGBA'),dtype=np.float32)/255
  prims.append((pos,nor,uv,vc,ind,col,tex,m.get('alphaMode','OPAQUE')))
 return prims

def lin(rgb):return np.where(rgb<.04045,rgb/12.92,((rgb+.055)/1.055)**2.4)
def srgb(rgb):rgb=np.clip(rgb,0,1);return np.where(rgb<.0031308,12.92*rgb,1.055*rgb**(1/2.4)-.055)
def render(prims,angle):
 u=va([cos(angle),0,sin(angle)]);up=va([0,1,0]);v=unit(np.cross(u,up))
 allpts=np.concatenate([p[0] for p in prims]);screen=np.c_[allpts@u,allpts[:,1]]
 l,b=np.min(screen,axis=0)-.025;r,t=np.max(screen,axis=0)+.025
 # Pad projection bounds, retain exact actual dimensions for the world-space card.
 org=np.array([l,b]);scale=np.array([SIZE-4,SIZE-4])/np.array([r-l,t-b])
 im=np.zeros((SIZE,SIZE,4),np.uint8);depth=np.full((SIZE,SIZE),-1e9,np.float32)
 light=unit(va([-.43,.87,-.26]))
 for pos,nor,uv,vc,indices,col,tex,mode in prims:
  xy=(np.c_[pos@u,pos[:,1]]-org)*scale+2;xy[:,1]=SIZE-xy[:,1];d=pos@v
  for ii in indices:
   q=xy[ii];xmin=max(0,int(np.floor(q[:,0].min())));xmax=min(SIZE-1,int(np.ceil(q[:,0].max())));ymin=max(0,int(np.floor(q[:,1].min())));ymax=min(SIZE-1,int(np.ceil(q[:,1].max())))
   if xmin>xmax or ymin>ymax:continue
   a,b1,c=q;den=(b1[1]-c[1])*(a[0]-c[0])+(c[0]-b1[0])*(a[1]-c[1])
   if abs(den)<.002:continue
   xx,yy=np.meshgrid(np.arange(xmin,xmax+1)+.5,np.arange(ymin,ymax+1)+.5)
   wa=((b1[1]-c[1])*(xx-c[0])+(c[0]-b1[0])*(yy-c[1]))/den
   wb=((c[1]-a[1])*(xx-c[0])+(a[0]-c[0])*(yy-c[1]))/den;wc=1-wa-wb
   zz=wa*d[ii[0]]+wb*d[ii[1]]+wc*d[ii[2]]
   valid=(wa>=-.001)&(wb>=-.001)&(wc>=-.001)&(zz>depth[ymin:ymax+1,xmin:xmax+1])
   if not valid.any():continue
   rows,cs=np.where(valid);W=np.stack([wa[valid],wb[valid],wc[valid]],-1);zz=zz[valid]
   shade=W@nor[ii];shade/=np.maximum(1e-8,np.linalg.norm(shade,axis=1,keepdims=True))
   # Baked broad ambient direction gives depth to the distant crown, not strong duplicate sunlight.
   illum=.76+.24*np.abs(shade@light)
   colors=(W@vc[ii])*col[None,:]
   if tex is not None:
    uv1=W@uv[ii];uv1=(uv1%1.)
    pix=tex[np.clip((uv1[:,1]*(tex.shape[0]-1)).astype(int),0,tex.shape[0]-1),np.clip((uv1[:,0]*(tex.shape[1]-1)).astype(int),0,tex.shape[1]-1)]
    keep=(pix[:,3]>.31) if mode=='MASK' else np.ones(len(rows),bool)
    rows=rows[keep];cs=cs[keep];zz=zz[keep]
    colors=colors[keep]*lin(pix[keep,:3]);illum=illum[keep]
   if len(rows):
    y=ymin+rows;x=xmin+cs
    im[y,x,:3]=np.uint8(srgb(colors*illum[:,None])*255+.5);im[y,x,3]=255;depth[y,x]=zz
 # Nearest opaque color dilation beneath alpha prevents black borders at mips.
 transparent=im[:,:,3]==0
 if (~transparent).any():
  ix=distance_transform_edt(transparent,return_distances=False,return_indices=True)
  im[transparent,:3]=im[ix[0][transparent],ix[1][transparent],:3]
 return im,(l,b,r,t)

for kind in ['pineA','spruceA','birchA','birchB','apple']:
 prims=parse(OUT/(kind+'_far.glb'));atl=[];bounds=[]
 for a in ANGLES:
  im,box=render(prims,a);atl.append(im);bounds.append(box)
 atlas=np.concatenate(atl,axis=1);key=kind+'_impostor_atlas';IMG[key]=png(Image.fromarray(atlas,'RGBA'));mat(key,'ffffff',.99,0,key,alpha=-1)
 m=Mesh()
 for i,(angle,box) in enumerate(zip(ANGLES,bounds)):
  l,b,r,t=box;u=va([cos(angle),0,sin(angle)]);y=va([0,1,0])
  pts=[u*l+y*b,u*r+y*b,u*r+y*t,u*l+y*t]
  uv0=(i*SIZE+2)/(SIZE*3);uv1=((i+1)*SIZE-2)/(SIZE*3);v0=2/SIZE;v1=1-v0
  m.face(pts,key,unit(np.cross(u,y)),[(uv0,v1),(uv1,v1),(uv1,v0),(uv0,v0)],tint=1.)
 m.glb(kind+'_impostor')

