"""Parametric rounded panel workshop: analytic surfaces, UVs and vertex normals."""
from art import *
from PIL import ImageFilter
from scipy.interpolate import PchipInterpolator
def smoothface(m,pts,k,normals,uv=None,tint=1):
 normals=np.array(normals);n=unit(normals.mean(axis=0));m.face(pts,k,n,uv,tint)
 if m.pose is not None:normals=normals@m.pose[0].T
 m.geo[k][1][-len(pts):]=[unit(a).tolist() for a in normals]
def roundbox(m,c,d,k,r=.025,rot=None,tint=1,seg=4):
 c=va(c);half=va(d)/2;rad=min(r,min(half)*.99)
 core=half-rad;div=[]
 for v in half:
  if v>rad*1.01:
   div.append(np.unique(np.round(np.r_[np.linspace(-v,-v+rad,seg+1),np.linspace(v-rad,v,seg+1)],8)))
  else:div.append(np.linspace(-v,v,seg*2+1))
 for axis in range(3):
  u=(axis+1)%3;v=(axis+2)%3
  for s in [-1,1]:
   for i in range(len(div[u])-1):
    for j in range(len(div[v])-1):
     pts=[];ns=[]
     for x,y in [(div[u][i],div[v][j]),(div[u][i+1],div[v][j]),(div[u][i+1],div[v][j+1]),(div[u][i],div[v][j+1])]:
      p=np.zeros(3);p[axis]=s*half[axis];p[u]=x;p[v]=y
      q=np.clip(p,-core,core);n=unit(p-q);q=q+rad*n
      if rot is not None:q=rot@q;n=rot@n
      pts.append(q+c);ns.append(n)
     smoothface(m,pts,k,ns,tint=tint)
def path_tube(m,pts,r,k,n=10,tint=1):
 pts=np.array(pts,float)
 if len(pts)<2:return
 rings=[];norms=[]
 for i,p in enumerate(pts):
  along=unit(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)])
  # Reference chosen from a near-orthogonal axis for continuous frame.
  e=va((0.,1.,0.)) if abs(along[1])<.95 else va((0,0,1.))
  u=unit(np.cross(along,e));v=np.cross(along,u)
  nn=[u*cos(2*pi*j/n)+v*sin(2*pi*j/n) for j in range(n)]
  rr=r[i] if isinstance(r,(list,np.ndarray)) else r
  rings.append([p+rr*a for a in nn]);norms.append(nn)
 for i in range(len(pts)-1):
  for j in range(n):
   jj=(j+1)%n;smoothface(m,[rings[i][j],rings[i][jj],rings[i+1][jj],rings[i+1][j]],k,[norms[i][j],norms[i][jj],norms[i+1][jj],norms[i+1][j]],tint=tint)
def revolve(m,center,profile,axis,k,n=48,tint=1):
 """profile = (axial position, radius); can be an open hollow shell."""
 center=va(center);axis=unit(axis);u=unit(np.cross(axis,[0,1,0] if abs(axis[1])<.9 else [1,0,0]));v=np.cross(axis,u)
 if k is None:raise ValueError()
 direction=[u*cos(2*pi*j/n)+v*sin(2*pi*j/n) for j in range(n)]
 rings=[[center+a*axis+r*d for d in direction] for a,r in profile];norm=[]
 for i,(a,r) in enumerate(profile):
  a0,r0=profile[max(0,i-1)];a1,r1=profile[min(len(profile)-1,i+1)];dv=unit([a1-a0,r1-r0])
  norm.append([unit(-dv[1]*axis+dv[0]*d) for d in direction])
 for i in range(len(profile)-1):
  for j in range(n):
   jj=(j+1)%n
   smoothface(m,[rings[i][j],rings[i][jj],rings[i+1][jj],rings[i+1][j]],k,[norm[i][j],norm[i][jj],norm[i+1][jj],norm[i+1][j]],tint=tint)
def ellipse_patch(m,c,rx_,ry_,normal,k,n=64):
 nn=unit(normal);u=unit(np.cross([0,1,0],nn));v=np.cross(nn,u);c=va(c)
 p=[c+u*rx_*cos(a)+v*ry_*sin(a) for a in np.linspace(0,2*pi,n,endpoint=False)]
 m.face(p,k,nn,[(.5+.5*cos(a),.5-.5*sin(a)) for a in np.linspace(0,2*pi,n,endpoint=False)])
def arcpts(c,rx_,ry_,t0,t1,z=0,N=48):
 return [va(c)+va([rx_*cos(t),ry_*sin(t),z]) for t in np.linspace(t0,t1,N)]
def roundpoly(m,c,width,height,k,normal=(0,0,1),rad=.015):
 n=unit(normal);u=unit(np.cross([0,1,0],n));v=np.cross(n,u);c=va(c);pts=[]
 for s,t,ang in [(1,1,0),(-1,1,pi/2),(-1,-1,pi),(1,-1,3*pi/2)]:
  for a in np.linspace(ang,ang+pi/2,7):
   pts.append(c+u*(s*(width/2-rad)+rad*cos(a))+v*(t*(height/2-rad)+rad*sin(a)))
 m.face(pts,k,n)
def tx(k,im):
 IMG[k]=png(im);mat(k,'ffffff',.72,0,k)
def texgray(k,field,base=.75,amp=.24,rough=.8):
 q=np.uint8(np.clip((base+amp*field)*255,0,255));IMG[k]=png(Image.fromarray(q,'L').convert('RGB'))
 v=list(MAT[k]);v[1]=rough;v[3]=k;MAT[k]=tuple(v)
def noise(seed,shape=(512,512)):
 R=np.random.default_rng(seed);f=R.normal(size=shape);b=np.zeros(shape)
 for sig,amp in [(1,.25),(3,.23),(10,.25),(35,.27)]:
  a=gaussian_filter(f,sig,mode='wrap');b+=(a-a.mean())/(a.std()+1e-5)*amp
 return b
def microtextures():
 n=512;x,y=np.meshgrid(np.arange(n),np.arange(n));R=np.random.default_rng(87322)
 for i,(k,rr) in enumerate([('wood',.84),('planks',.86),('creamwood',.72),('siding',.8),('asphalt',.93),('gravel',.95),('iron',.59),('rubber',.88),('soil',.91),('seat',.87),('concrete',.92),('roof',.63),('rustroof',.78),('turf',.97),('brick',.9),('sand',.94),('bark',.93),('birch',.88),('plastic',.67)]):
  f=noise(710+i);base=.78
  if k in ['wood','planks','creamwood','siding','bark','birch']:
   grain=gaussian_filter(R.normal(size=(n,n)),(1.7,30),mode='wrap');grain/=grain.std()+1e-5
   warp=gaussian_filter(R.normal(size=(n,n)),12,mode='wrap');warp/=warp.std()+1e-5
   f=.30*f+.15*grain+.18*np.sin(y*.14+warp*.9)+.09*np.sin(y*.49+warp*1.2)
   if k in ['planks','creamwood','siding']:
    f-=1.4*((y%128)<3);f+=.62*((y%128)==4)
    for yy in [15,113]:
     for xx in [8,256]:
      f-=.95*(np.hypot((x-xx)%512,(y-yy)%512)<2.8)
   if k=='birch':f=.24*f-.73*((np.sin(y*.11+warp*2)+warp*.5)>1.02)
   if k=='bark':f=.45*f-.28*np.sin(x*.17+warp*2.4)
  elif k in ['asphalt','concrete','gravel','sand','soil','turf']:
   small=R.random((n,n));f=.58*f+.65*(small-.5)
   if k=='gravel':f-=.66*(small<.08)
   if k=='asphalt':f=.57*f-.53*(small<.045)
   if k=='concrete':f=.6*f-.53*((np.sin(x*.024+f)+np.cos(y*.039))>1.3)
   if k=='turf':f=.42*f+.36*np.sin(x*.055+y*.026+f)
   base=.79
  elif k in ['roof','rustroof','iron']:
   f=.5*f+.25*np.sin(x*pi/32)
   if k!='iron':f-=.65*((x%64)<4)+.42*((y%256)<2)
  elif k=='brick':
   f-=1.25*((y%62<3)|((x+(y//62%2)*62)%124<3));f+=.44*(y%62==4)
  elif k in ['seat','rubber','plastic']:
   f=.45*f+.16*np.sin(x*pi/2)*np.cos(y*pi/2)
  texgray(k,f,base,.25,rr)
  # Surface-normal map from high-frequency height. Original, seamless.
  dy,dx=np.gradient(f);strength=.35 if k in ('plastic','seat','rubber') else .65
  vec=np.stack([-dx*strength,dy*strength,np.ones_like(dx)],axis=-1);vec/=np.linalg.norm(vec,axis=-1,keepdims=True)
  IMG[k+'_n']=png(Image.fromarray(np.uint8(np.clip(vec*.5+.5,0,1)*255),'RGB'))
microtextures()

