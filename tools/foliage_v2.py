"""Original spring vegetation atlas and near/far instanced meshes. No photos or external assets."""
from detail import *
R=random.Random(222520)
N=512
def leafshape(d,c,a,ln,wd,col):
 ux,uy=cos(a),sin(a);vx,vy=-uy,ux;x,y=c
 pts=[(x-ln*.5*ux,y-ln*.5*uy)]
 for t in np.linspace(-.85,.85,9):
  s=sin((t+1)*pi/2)**.88*wd*.5;pts.append((x+ln*.5*t*ux+vx*s,y+ln*.5*t*uy+vy*s))
 pts.append((x+ln*.5*ux,y+ln*.5*uy))
 for t in np.linspace(.85,-.85,9):
  s=sin((t+1)*pi/2)**.88*wd*.5;pts.append((x+ln*.5*t*ux-vx*s,y+ln*.5*t*uy-vy*s))
 d.polygon(pts,fill=col)
 d.line([(x-ln*.38*ux,y-ln*.38*uy),(x+ln*.42*ux,y+ln*.42*uy)],fill=tuple(max(0,min(255,int(c*.73+12))) for c in col[:3])+(col[3],),width=1)
 for t in [-.15,.03,.20]:
  px=x+ln*t*ux;py=y+ln*t*uy
  for s in [-1,1]:d.line([(px,py),(px+ux*ln*.13+vx*wd*.26*s,py+uy*ln*.13+vy*wd*.26*s)],fill=tuple(max(0,min(255,int(c*.84+10))) for c in col[:3])+(col[3],),width=1)
def atlas(key,species):
 im=Image.new('RGBA',(N,N),(0,0,0,0));d=ImageDraw.Draw(im)
 # A hand-authored assemblage of individual leaf and needle silhouettes, layered in 2D.
 for j in range(19 if species!='pine' else 24):
  a=-pi/2+R.uniform(-1.27,1.27);L=R.uniform(115,209);x0,y0=256+R.uniform(-37,37),R.uniform(371,443)
  ux,uy=cos(a),sin(a);x1,y1=x0+ux*L,y0+uy*L
  d.line((x0,y0,x1,y1),fill=(83,75,46,255),width=R.randint(2,5))
  for i in range(11 if species!='pine' else 17):
   t=.10+.85*i/(10 if species!='pine' else 16);x=x0+(x1-x0)*t;y=y0+(y1-y0)*t
   for side in [-1,1]:
    b=a+side*R.uniform(.45,1.17);lg=R.uniform(24,58)*(1-.45*t)
    xx=x+cos(b)*lg*.37;yy=y+sin(b)*lg*.37
    if species=='pine':
     col=R.choice([(43,78,53,255),(59,96,60,255),(74,113,63,255),(90,127,73,255),(115,142,80,255)])
     for k in range(5):
      bb=b+R.uniform(-.42,.42);l=lg*R.uniform(.65,1.1);d.line((x+R.uniform(-3,3),y+R.uniform(-3,3),x+cos(bb)*l,y+sin(bb)*l),fill=col,width=R.randint(2,4))
    else:
     col=R.choice([(66,105,42,255),(89,132,49,255),(113,153,62,255),(139,167,76,255),(163,180,85,255),(68,119,51,255)])
     leafshape(d,(xx,yy),b,lg,lg*R.uniform(.45,.64),col)
     if species=='apple' and R.random()<.30:
      rad=R.uniform(4.5,9);cl=R.choice([(239,214,199,255),(253,232,218,255),(218,175,169,255)])
      for k in range(5):
       p=k*2*pi/5;cx=xx+rad*.67*cos(p);cy=yy+rad*.67*sin(p);d.ellipse((cx-rad*.56,cy-rad*.56,cx+rad*.56,cy+rad*.56),fill=cl)
      d.ellipse((xx-2,yy-2,xx+2,yy+2),fill=(177,121,53,255))
 # Fill RGB transparent pixels with nearest foliage green for neutral mip edges.
 arr=np.asarray(im).copy();alpha=arr[:,:,3]==0;arr[alpha,:3]=np.array([93,137,64],np.uint8)
 IMG[key]=png(Image.fromarray(arr,'RGBA'));mat(key,'ffffff',.94,0,key,alpha=-1)
atlas('birchleaf','birch');atlas('pineleaf','pine');atlas('appleleaf','apple')
# Spherical silhouettes formed from twisted cards with actual branches; all mesh surfaces are cutout textured.
def sprig(m,p,d,sz,k,ribbon=.14,N=3,tilt=0):
 p=va(p);d=unit(d);u=unit(np.cross(d,(0,1,0) if abs(d[1])<.95 else (1,0,0)));v=np.cross(d,u)
 for j in range(N):
  a=j*pi/N+tilt;up=unit(v*cos(a)+u*sin(a));base=p-d*.29*sz;top=p+d*.78*sz
  w=sz*.64
  pts=[base-up*w*.50,base+up*w*.50,top+up*w*.50,top-up*w*.50]
  m.face(pts,k,np.cross(pts[1]-pts[0],pts[2]-pts[0]),[(0,1),(1,1),(1,0),(0,0)],tint=R.uniform(.74,1))
def tree(kind,far=False):
 m=Mesh();pine=kind=='pineA';apple=kind=='apple';ht=8.7 if pine else (5.0 if apple else (8.3 if kind=='birchA' else 7.3))
 trunk='bark' if apple or pine else 'birch';leaf='pineleaf' if pine else ('appleleaf' if apple else 'birchleaf')
 sway=R.uniform(-.25,.25)
 pts=[(0,-.045,0),(.04,ht*.23,.015),(sway*.56,ht*.48,-.10),(sway,ht*.74,.08),(sway*.8,ht,-.12)]
 path_tube(m,pts,[ht*.024,ht*.021,ht*.015,ht*.007,.013],trunk,7 if far else 12)
 if not far:
  for j in range(15 if not apple and not pine else 10):
   y=ht*(.035+.035*j);x=.04*y/(ht*.23);rad=ht*.024*(1-y/ht*.82)
   a=R.random()*2*pi;wa=R.uniform(.045,.15);hs=R.uniform(.035,.076)
   m.face([(x+rad*cos(a-wa),y-hs,rad*sin(a-wa)),(x+rad*cos(a+wa),y-hs,rad*sin(a+wa)),(x+rad*1.03*cos(a+wa),y+hs,rad*1.03*sin(a+wa)),(x+rad*1.03*cos(a-wa),y+hs,rad*1.03*sin(a-wa))],'bark',(cos(a),.032,sin(a)))
 # Irregular layered branches with twigs, no faceted balls.
 levels=6 if pine else 4;branchN=3 if far else (7 if pine else 6)
 for j in range(levels):
  y=ht*((.24 if pine else .46)+j*(.103 if pine else .123))
  radius=((2.26-j*.315) if pine else ((1.85 if apple else 1.71)*(1.02-j*.18)))
  for k in range(branchN):
   a=2*pi*k/branchN+j*1.7+R.uniform(-.20,.20);dir=va((cos(a),R.uniform(.11,.29),sin(a)));f=radius*R.uniform(.80,1.12)
   p=va((sway*y/ht,y,0));q=p+dir*f
   if not far:path_tube(m,[p,p+dir*f*.52+va((0,.07,0)),q],[.07*(1-j/levels)+.014,.042,.008],trunk,8)
   else:path_tube(m,[p,q],[.058,.01],trunk,5)
   for u in ([.63,1.04] if far else [.33,.60,.83,1.02]):
    for ss in ([-1,1] if not far else [1]):
     a2=a+ss*R.uniform(.36,1.0);direc=unit([cos(a2),R.uniform(.19,.62),sin(a2)])
     p2=p+dir*f*u+va((0,R.uniform(-.21,.32),0));l=R.uniform(.7,1.07)*(1-j*.07)
     if not far:path_tube(m,[p2,p2+direc*l*.55],[.018,.004],trunk,5)
     sz=(2.52 if far else 1.23)*R.uniform(.83,1.17)*(1-j*.055)
     sprig(m,p2,direc,sz,leaf,N=2 if far else 3,tilt=R.random())
   if not far and not pine:sprig(m,q+va([0,.31,0]),unit(dir+va((0,.58,0))),1.10,leaf,N=3)
 for k in range(7 if far else 11):
  a=k*2.39;b=va((cos(a)*.5,.7,sin(a)*.5));sprig(m,(sway,ht*.90,-.05),b,1.75 if far else 1.21,leaf,N=2 if far else 3)
 m.glb(kind+('_far' if far else ''))
for k in ['birchA','birchB','pineA','apple']:
 for far in [False,True]:tree(k,far)
mat('springgrass','718841',.94);mat('deepgrass','4f683a',.91);mat('palespring','acb46d',.94);mat('daisywhite','ede0c3',.69);mat('goldflower','dea947',.81)
for k in ['meadow','reed']:
 m=Mesh();reed=k=='reed'
 for i in range(30 if reed else 29):
  x=R.uniform(-.63,.63);z=R.uniform(-.63,.63);h=R.uniform(.21,.57)*(2.1 if reed else 1.);a=R.random()*2*pi
  w=R.uniform(.014,.028)*(1.4 if reed else 1);u=va((cos(a),0,sin(a)));v=va((-sin(a),0,cos(a)));base=va((x,0,z))
  col=R.choice(['springgrass','deepgrass','palespring'])
  rows=[]
  for t in [0,.38,.72,1.]:
   p=base+va((0,h*t,0))+u*(.29*t*t*h);rr=w*(1-t*.98);rows.append([p-v*rr,p,p+v*rr])
  for a,b in zip(rows,rows[1:]):
   for j in range(2):m.face([a[j],a[j+1],b[j+1],b[j]],col,None,tint=R.uniform(.82,1))
  if not reed and i%7==0:
   p=rows[-1][1];rr=.031
   for j in range(6):
    a=j*2*pi/6;d=va((cos(a),.17,sin(a)));m.face([p,p+d*rr+va((-.008,0,.005)),p+d*rr*1.32,p+d*rr-va((-.008,0,.005))],'daisywhite',(0,1,0))
   m.tube(p,p+va((0,.009,0)),.011,.010,'goldflower',8)
  elif reed and i%4==0:m.tube(rows[-1][1]-va((0,.085,0)),rows[-1][1]+va((0,.052,0)),.013,.009,'bark',8)
 m.glb(k)

