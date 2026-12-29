"""Original procedural art workshop for My Spring Carar. Y up; metres."""
import os, math, random, json, struct, io, collections, pathlib
import numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy.ndimage import gaussian_filter
from math import sin,cos,pi,sqrt
ROOT=pathlib.Path(__file__).resolve().parents[1]
OUT=ROOT/'project'/'art'; OUT.mkdir(exist_ok=True)
rng=random.Random(4379)
def va(a):return np.array(a,dtype=float)
def unit(v):
 v=va(v);return v/max(1e-8,np.linalg.norm(v))
def color(hex):
 if isinstance(hex,str):
  a=np.array([int(hex[i:i+2],16)/255 for i in [0,2,4]]);return np.where(a<.04045,a/12.92,((a+.055)/1.055)**2.4)
 return np.array(hex)
MAT={};IMG={}
def mat(k,c,rough=.8,metal=0,tex=None,alpha=1,glow=None):
 MAT[k]=(c,rough,metal,tex,alpha,glow);return k
for k,c in {'sand':'c6ab78','soil':'8e7656','turf':'81994f','asphalt':'545c5c','gravel':'b3a17c','wood':'93744d','planks':'957457','creamwood':'c9b797','siding':'82a6a1','roof':'6e8185','rustroof':'996b51','iron':'475358','tar':'303a3d','rubber':'292d2a','brick':'ad7059','concrete':'a09f90','birch':'d5d4bd','bark':'635947','leaf':'4e7847','pine':'426648','grass':'7f9d4e','cream':'ecdfbb','yellow':'e9b64d','red':'a73d38','light':'e3ce96','water':'729f96','dark':'22303a','paper':'cfbd8c','mud':'7f6746','seat':'845b42','black':'252c30','plastic':'464a42','teal':'4f9892','palerim':'d3c8a9','white':'e4dfc8','blue':'547995','brickred':'ac624c','bronze':'a08749','hi':'e9ddbb','mark':'e7debc'}.items():mat(k,c)
mat('paint','538d87',.34,.32);mat('paint2','407a76',.36,.3);mat('ivory','e1d6b3',.36,.27);mat('chrome','bec4ba',.24,.65);mat('al','8e9894',.36,.65);mat('hub','c4b998',.34,.48);mat('tail','bd382e',.27,.1);mat('turn','d79139',.3,.12);mat('lamp','eee5ca',.22,.1);mat('glass','94c7c9',.16,.06,alpha=.22);mat('darkglass','5e838a',.26,.12)
def png(im):
 b=io.BytesIO();im.save(b,format='PNG');return b.getvalue()
# Embedded microtexture sheets tiled in world space. Colour comes from material and vertex tints.
nr=np.random.default_rng(349)
for k,kind in [('turf','earth'),('gravel','gravel'),('wood','wood'),('planks','planks'),('creamwood','planks'),('siding','planks'),('asphalt','asphalt'),('roof','metal'),('rustroof','metal'),('concrete','concrete'),('brick','brick'),('iron','metal'),('soil','earth'),('rubber','rubber'),('seat','seat')]:
 N=128;x,y=np.meshgrid(np.arange(N),np.arange(N));n=nr.normal(size=(N,N));q=gaussian_filter(n,6,mode='wrap');q=q/(q.std()+.001)
 a=230+3*n+3*q
 if kind in ('earth','gravel','asphalt','concrete'):a=216+n*(15 if kind=='gravel' else 9)+7*q
 if kind in ('wood','planks'):a=221+6*np.sin(2*pi*(y/10+q*.17))+n*4+q*7
 if kind=='planks':a[(y%32)<2]-=42;a[(y%32)==2]+=17
 if kind=='metal':a=224+14*np.cos(2*pi*x/16)+3*q+n*3
 if kind=='brick':
  a=219+6*n+q*8;a[(y%24<2)|((x+(y//24%2)*23)%48<2)]=169
 if kind=='rubber':a=216+5*n+6*((x+y*2)%12<3)
 if kind=='seat':a=230+n*5-17*(y%16<2)
 im=Image.fromarray(np.uint8(np.clip(a,0,255)),'L').convert('RGB');IMG[k]=png(im);m=list(MAT[k]);m[3]=k;MAT[k]=tuple(m)
def font(size,bold=False):return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans'+('-Bold' if bold else '')+'.ttf',size)
def signtex(key,lines,bg,fg,sz=(512,184),sub=None):
 w,h=sz;im=Image.new('RGB',sz,bg);d=ImageDraw.Draw(im);d.rounded_rectangle((7,7,w-8,h-8),radius=6,outline=fg,width=3)
 if isinstance(lines,str):lines=[lines]
 yy=20
 for idx,line in enumerate(lines):
  size=min(int(h*.5/len(lines)+15),int(w/max(2,len(line))*.95))
  ft=font(size,True)
  while d.textlength(line,font=ft)>w-36:size-=1;ft=font(size,True)
  ty=(h*(idx+.5)/len(lines)) if not sub else (h*(idx+.44)/(len(lines)+.15))
  d.text((w/2,ty),line,font=ft,fill=fg,anchor='mm')
 if sub:d.text((w/2,h-22),sub,font=font(max(12,min(18,int(w/len(sub)*1.30)))),fill=fg,anchor='mm')
 IMG[key]=png(im);mat(key,'ffffff',.72,0,key)
def sign_uv():return [(0,1),(1,1),(1,0),(0,0)]
class Mesh:
 def __init__(self):self.geo=collections.defaultdict(lambda:[[],[],[],[],[]]);self.pose=None;self.mul=1.
 def face(self,pts,k,normal=None,uv=None,tint=1.):
  a=np.array(pts,dtype=float)
  if self.pose is not None:a=a@self.pose[0].T+self.pose[1]
  cross=np.cross(a[1]-a[0],a[2]-a[0]); n=unit(cross)
  if normal is not None:
   nn=va(normal) if self.pose is None else self.pose[0]@normal
   flip=n@nn<0
  else:flip=False
  if flip:n=-n
  g=self.geo[k];idx=len(g[0]);g[0].extend(a.tolist());g[1].extend([n.tolist()]*len(a))
  if uv is None:
   axes=np.argsort(np.abs(n))[:2]; axes=np.sort(axes); uv=[(v[axes[0]]/2,-v[axes[1]]/2) for v in a]
  g[2].extend(uv);tt=np.clip(va(tint)*self.mul,0,1.);cl=(np.ones(3)*tt).tolist();g[3].extend([cl]*len(a))
  for j in range(1,len(a)-1):g[4].extend([idx,idx+j+1,idx+j] if flip else [idx,idx+j,idx+j+1])
 def box(self,p,size,k,tilt=None,tint=1):
  p=va(p);sx,sy,sz=va(size)/2
  corners=np.array([[-sx,-sy,-sz],[sx,-sy,-sz],[sx,sy,-sz],[-sx,sy,-sz],[-sx,-sy,sz],[sx,-sy,sz],[sx,sy,sz],[-sx,sy,sz]])
  if tilt is not None: corners=corners@tilt.T
  corners+=p
  for ids in [(0,3,2,1),(4,5,6,7),(0,4,7,3),(1,2,6,5),(3,7,6,2),(0,1,5,4)]:self.face(corners[list(ids)],k,tint=tint)
 def tube(self,a,b,r1,r2,k,n=8,tint=1,cap=True):
  a=va(a);b=va(b);w=unit(b-a);u=unit(np.cross(w,[0,1,0] if abs(w[1])<.9 else [1,0,0]));v=np.cross(w,u);ring=[cos(2*pi*i/n)*u+sin(2*pi*i/n)*v for i in range(n)]
  ra=[a+r1*x for x in ring];rb=[b+r2*x for x in ring]
  for i in range(n):j=(i+1)%n;self.face([ra[i],ra[j],rb[j],rb[i]],k,tint=tint)
  if cap:
   if r1>.00001:self.face(ra[::-1],k,tint=tint)
   if r2>.00001:self.face(rb,k,tint=tint)
 def beam(self,a,b,width,k,tint=1):
  a=va(a);b=va(b);w=unit(b-a);u=unit(np.cross(w,[0,1,0] if abs(w[1])<.9 else [1,0,0]));v=unit(np.cross(w,u));self.box((a+b)/2,(width,width,np.linalg.norm(b-a)),k,np.stack([u,v,w],axis=1),tint)
 def textplate(self,p,w,h,k,dir=(0,0,-1)):
  n=unit(dir);u=unit(np.cross([0,1,0],n));v=np.array([0,1,0]);p=va(p)
  self.face([p-u*w/2-v*h/2,p+u*w/2-v*h/2,p+u*w/2+v*h/2,p-u*w/2+v*h/2],k,n,sign_uv())
 def glb(self,name):
  raw=bytearray();views=[];acc=[];mats=[];ims=[];tex=[];prims=[]
  def addbuf(data,target=None):
   while len(raw)%4:raw.append(0)
   ix=len(views);v={'buffer':0,'byteOffset':len(raw),'byteLength':len(data)}
   if target:v['target']=target
   views.append(v);raw.extend(data);return ix
  def attrib(arr,dtype,ct,ty,target=34962,bounds=False):
   ar=np.array(arr,dtype=dtype); ac={'bufferView':addbuf(ar.tobytes(),target),'componentType':ct,'count':len(arr),'type':ty}
   if bounds:ac.update(min=ar.min(axis=0).tolist(),max=ar.max(axis=0).tolist())
   acc.append(ac);return len(acc)-1
  for k,g in self.geo.items():
   c,rough,metal,tx,al,glow=MAT[k];m={'name':k,'doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':[*color(c).tolist(),al],'roughnessFactor':rough,'metallicFactor':metal}}
   if al<1:
    if al<0:m['alphaMode']='MASK';m['alphaCutoff']=.31;m['pbrMetallicRoughness']['baseColorFactor'][-1]=1.
    else:m['alphaMode']='BLEND'
   if glow is not None:m['emissiveFactor']=list(color(glow))
   if tx:
    ims.append({'name':tx,'mimeType':'image/png','bufferView':addbuf(IMG[tx])});tex.append({'source':len(ims)-1,'sampler':0});m['pbrMetallicRoughness']['baseColorTexture']={'index':len(tex)-1}
   if tx and tx+'_n' in IMG:
    nt=tx+'_n';ims.append({'name':nt,'mimeType':'image/png','bufferView':addbuf(IMG[nt])});tex.append({'source':len(ims)-1,'sampler':0});m['normalTexture']={'index':len(tex)-1,'scale':.24 if k in ('turf','seat','headliner','carpet') else .49}
   mats.append(m);attrs={'POSITION':attrib(g[0],'<f4',5126,'VEC3',bounds=True),'NORMAL':attrib(g[1],'<f4',5126,'VEC3'),'TEXCOORD_0':attrib(g[2],'<f4',5126,'VEC2'),'COLOR_0':attrib(g[3],'<f4',5126,'VEC3')}
   ind=attrib(g[4],'<u4',5125,'SCALAR',34963);prims.append({'attributes':attrs,'indices':ind,'material':len(mats)-1,'mode':4})
  while len(raw)%4:raw.append(0)
  dj={'asset':{'version':'2.0','generator':'My Spring Carar original asset workshop'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':name,'mesh':0}],'meshes':[{'name':name,'primitives':prims}],'buffers':[{'byteLength':len(raw)}],'bufferViews':views,'accessors':acc,'materials':mats}
  if ims:dj.update(images=ims,textures=tex,samplers=[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}])
  js=json.dumps(dj,separators=(',',':')).encode();js+=b' ' *(-len(js)%4);out=struct.pack('<4sII',b'glTF',2,28+len(js)+len(raw))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(raw),b'BIN\0')+raw
  (OUT/(name+'.glb')).write_bytes(out); print(name,len(out),sum(len(g[4])//3 for g in self.geo.values()),flush=True)
def ry(w):return np.array([[cos(w),0,sin(w)],[0,1,0],[-sin(w),0,cos(w)]])
def rx(w):return np.array([[1,0,0],[0,cos(w),-sin(w)],[0,sin(w),cos(w)]])
def rz(w):return np.array([[cos(w),-sin(w),0],[sin(w),cos(w),0],[0,0,1]])

