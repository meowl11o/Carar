from art import *
import itertools
from scipy.spatial import cKDTree
R=random.Random(926)
def sm(a):a=max(0,min(1,a));return a*a*(3-2*a)
def h(x,z):
 g=.9*sin(x*.034+.2)*cos(z*.026)+1.55*sin(z*.028)+.52*cos(x*.068-z*.011)+.41*sin(x*.1+z*.035)
 for xx,zz,r,y in [(0,0,17,0),(-44,-96,12,-.4),(59,-121,16,1.1),(90,-38,7,-.40)]:
  s=sm((math.hypot(x-xx,z-zz)-r)/12);g=y+(g-y)*s
 el=math.hypot((x-92)/43,(z-6)/37)
 if el<1.17:g=g*sm((el-.79)/.38)+(-3.9+1.6*el)* (1-sm((el-.79)/.38))
 return g
def lake(x,z):return math.hypot((x-92)/43,(z-6)/37)
# sample smooth road routes via piecewise cubic
def curve(coords):
 c=np.array(coords,float);p=[]
 for i in range(len(c)-1):
  a,b=c[max(0,i-1)],c[i];d,e=c[i+1],c[min(len(c)-1,i+2)]
  for t in np.arange(0,1,1/max(4,int(np.linalg.norm(d-b)/2.3))):
   p.append(.5*((2*b)+(-a+d)*t+(2*a-5*b+4*d-e)*t*t+(-a+3*b-3*d+e)*t**3))
 return np.array([*p,c[-1]])
roads=[
 ([(0,-4),(-1,-11),(-3,-18),(-15,-35),(-29,-54),(-32,-76),(-28,-94),(-38,-112),(-51,-123)],4.5,'gravel'),
 ([(-158,-130),(-110,-130),(-69,-123),(-51,-123),(-18,-137),(12,-143),(46,-137),(70,-130),(87,-121),(106,-99),(119,-72),(115,-52),(93,-41),(65,-39),(42,-27),(13,-20),(-3,-18),(-37,-6),(-73,2),(-101,23),(-142,51)],5.7,'asphalt'),
 ([(-29,-88),(-35,-96),(-44,-99),(-49,-97),(-48,-89),(-37,-83),(-32,-76)],3.8,'gravel'),
 ([(50,-135),(55,-129),(61,-123),(64,-119)],3.6,'gravel'),
 ([(93,-41),(92,-37),(92,-31),(92,-27)],3.2,'gravel')]
paths=[(curve(c),w,k) for c,w,k in roads]
allpts=np.concatenate([p for p,_,_ in paths]);roadtree=cKDTree(allpts)
terrain=Mesh()
for x in range(-200,202,4):
 for z in range(-204,104,4):
  pt=[(x,h(x,z),z),(x,h(x,z+4),z+4),(x+4,h(x+4,z+4),z+4),(x+4,h(x+4,z),z)]
  t=R.uniform(.91,1.)*(.92+.08*sin(.022*x+.044*z));k='sand' if lake(x+2,z+2)<1.07 else 'turf'
  terrain.face(pt,k,(0,1,0),tint=t)
terrain.glb('ground')
sc=Mesh();col=[];sites=[(-3,0,18),(-44,-96,11),(59,-121,12),(90,-37,7)]
def ob(p,size,rot=0):
 worldp=va(p);ang=0
 if sc.pose is not None:
  worldp=sc.pose[0]@worldp+sc.pose[1];ang=math.atan2(sc.pose[0][0,2],sc.pose[0][0,0])
 col.append([*[round(float(q),3) for q in worldp],*[round(float(q),3) for q in size],round(rot+ang,4)])
def bx(p,s,k,collision=False,tint=1):sc.box(p,s,k,tint=tint);ob(p,s) if collision else None
def loc(x,z,rot=0,y=None):sc.pose=(ry(rot),va((x,h(x,z) if y is None else y,z)))
def clear():sc.pose=None
def tileh(x,z):
 # Interpolate the actual two triangles used by the collision terrain. A continuous
 # analytic hill can sit below a coarse triangle, which would hide an asphalt decal.
 X=4*math.floor(x/4);Z=4*math.floor(z/4);u=(x-X)/4;v=(z-Z)/4
 A,B,C,D=h(X,Z),h(X,Z+4),h(X+4,Z+4),h(X+4,Z)
 return (1-v)*A+(v-u)*B+u*C if v>=u else (1-u)*A+v*C+(u-v)*D
def roadlayer(p,w,k,lift):
 if len(p)<2:return
 p2=[]
 for a,b in zip(p,p[1:]):
  N=max(1,int(math.ceil(np.linalg.norm(b-a)/.95)))
  p2.extend([a+(b-a)*t/N for t in range(N)])
 p2.append(p[-1]);prev=None
 for i,pt in enumerate(p2):
  tang=unit(p2[min(i+1,len(p2)-1)]-p2[max(0,i-1)]);n=va([-tang[1],tang[0]])*w/2
  edge=[]
  for frac in np.linspace(-1,1,max(2,int(math.ceil(w/.94))+1)):
   c=pt+n*frac;edge.append((c[0],tileh(*c)+lift,c[1]))
  if prev:
   for j in range(len(edge)-1):sc.face([prev[j],prev[j+1],edge[j+1],edge[j]],k,(0,1,0),tint=.963)
  prev=edge
for p,w,k in paths:
 roadlayer(p,w+1.8,'gravel',.035);roadlayer(p,w,k,.064)
 if k=='asphalt':
  for i in range(0,len(p)-1,4):roadlayer(p[i:i+2],.085,'mark',.08)
 else:
  for sign in [-1,1]:
   q=[]
   for i,pt in enumerate(p):
    t=unit(p[min(i+1,len(p)-1)]-p[max(0,i-1)]);q.append(pt+va([-t[1],t[0]])*sign*.85)
   roadlayer(np.array(q),.24,'soil',.075)
# detailed weathered yards and sheds.
signtex('garage','ГАРАЖ  № 07','#315551','#eee2b8',(500,124))
signtex('calendar',['МАЙ  •  1998','ПН  ВТ  СР  ЧТ  ПТ  СБ  ВС'],'#dbc9a7','#735242',(360,310),sub='БЕРЕГОВОЙ МЕХАНИЧЕСКИЙ ЗАВОД')
signtex('work','БЕРЕГОВОЕ   •   ПОЧТА','#31524c','#ead4a6',(500,130),sub='ЗАКАЗЫ   /   РЕЙС  04')
signtex('pump','ТОПЛИВО','#923a2c','#f5e1ad',(480,144),sub='АЗС № 3   •   92')
signtex('coop','СЕЛЬПО','#3b6b69','#f2dba9',(480,146),sub='МАГАЗИН • ПРИЁМ ТАРЫ')
signtex('village','БЕРЕГОВОЕ','#d9dcbe','#283c39',(510,122))
signtex('dock','ПРИСТАНЬ  04','#e4d7ae','#344945',(442,123),sub='ПРИЁМ ПОСЫЛОК')
signtex('service','РЕМЗОНА','#b26443','#fff0bc',(380,123))
def gable(x,y,z,w,ln,hgt,k,wall):
 top=y+hgt;rise=w*.34; over=.32
 for s in [-1,1]:
  sc.face([(x,y,z+s*ln/2),(x+w/2,y,z+s*ln/2),(x+w/2,top,z+s*ln/2),(x,top+rise,z+s*ln/2),(x-w/2,top,z+s*ln/2),(x-w/2,y,z+s*ln/2)],wall,(0,0,s))
 for s in [-1,1]:
  sc.face([(x,top+rise+.08,z-ln/2-over),(x,top+rise+.08,z+ln/2+over),(x+s*(w/2+over),top-.04,z+ln/2+over),(x+s*(w/2+over),top-.04,z-ln/2-over)],k,(s,1,0))
  sc.beam((x+s*(w/2+over),top-.04,z-ln/2-over),(x+s*(w/2+over),top-.04,z+ln/2+over),.12,'creamwood')
def roofopen(w,ln,y,rise,k):
 for s in [-1,1]:
  sc.face([(0,y+rise,-ln/2),(0,y+rise,ln/2),(s*w/2,y,ln/2),(s*w/2,y,-ln/2)],k,(s,1,0))
  sc.face([(-w/2,y,s*ln/2),(0,y+rise,s*ln/2),(w/2,y,s*ln/2)],'planks',(0,0,s))
def house(x,z,angle,w,ln,cl,ro):
 loc(x,z,angle);ht=2.8
 bx((0,.17,0),(w+.2,.4,ln+.2),'concrete',True);bx((0,ht/2+.24,0),(w,ht,ln),cl,True)
 gable(0,ht+.24,0,w,ln,0,ro,cl)
 for side in [-1,1]:
  for pos in [-.29,.21]:
   xc=pos*w;zz=side*(ln/2+.035)
   bx((xc,1.74,zz),(1.17,1.31,.10),'creamwood');bx((xc,1.76,zz+side*.06),(.96,1.08,.04),'darkglass')
   bx((xc,1.73,zz+side*.09),(.062,1.1,.04),'cream');bx((xc,1.86,zz+side*.09),(.96,.055,.04),'cream');bx((xc,1.056,zz+side*.06),(1.31,.09,.16),'creamwood')
  for pg in [-.25,.25]:
   zz=pg*ln;xx=side*(w/2+.05)
   bx((xx,1.7,zz),(.12,1.26,1.12),'creamwood');bx((xx+side*.07,1.72,zz),(.035,1.04,.92),'darkglass');bx((xx+side*.1,1.7,zz),(.022,1.04,.06),'cream')
 bx((-.14,1.25,-ln/2-.06),(.78,2,.07),'wood');bx((-.14,.22,-ln/2-.4),(1.35,.17,.72),'concrete');bx((w*.19,ht+1.12,ln*.18),(.44,1.9,.45),'brick');bx((w*.19,ht+2.10,ln*.18),(.55,.14,.56),'concrete')
 clear();sites.append((x,z,max(w,ln)*.8))
def fence(a,b,n,ht=1.1,wood='creamwood'):
 a,b=va(a),va(b);dv=b-a
 for j in range(n+1):
  x,z=a+dv*j/n;y=h(x,z);sc.box((x,y+ht*.5,z),(.14,ht,.14),wood)
  if j<n:
   x2,z2=a+dv*(j+1)/n;y2=h(x2,z2)
   for yy in [.34,.78]:sc.beam((x,y+ht*yy,z),(x2,y2+ht*yy,z2),.075,wood)
# Garage on three sides and deliberately open front, aperture sized for sedan
loc(0,0)
bx((0,.035,0),(8.2,.12,10.2),'concrete',True)
for s in [-1,1]:
 bx((s*4,1.53,0),(.18,3.,10),'planks',True);bx((s*3.58,1.51,-4.95),(.76,3,.18),'siding',True)
 bx((s*3.9,1.49,-5.75),(.13,2.95,1.73),'siding',True)
 for yy in [.38,2.59]:bx((s*3.82,yy,-5.71),(.045,.1,1.69),'iron')
 for zz in [-4.7,-2.3,0,2.3,4.7]:bx((s*3.84,1.54,zz),(.13,3.04,.13),'wood')
bx((0,1.54,4.95),(8.1,3.03,.22),'planks',True)
roofopen(8.7,10.65,3.11,1.53,'rustroof')
for zz in [-4.6,-2.4,0,2.4,4.6]:
 bx((0,3.04,zz),(8.05,.14,.14),'wood');sc.beam((-3.9,3.07,zz),(0,4.55,zz),.11,'wood');sc.beam((0,4.55,zz),(3.9,3.07,zz),.11,'wood')
sc.textplate((0,3.51,-5.34),2.02,.52,'garage')
# workbenches and props all local:
bx((-3.23,.93,1.24),(1.1,.13,4.1),'wood',True)
for x in [-3.61,-2.86]:
 for z in [-.47,2.97]:bx((x,.45,z),(.1,.92,.1),'iron')
bx((-.78,.89,4.33),(3.46,.13,.94),'wood',True)
for x in [-2.32,.76]:
 for z in [3.99,4.63]:bx((x,.45,z),(.09,.9,.09),'iron')
for yy in [.32,.92,1.64,2.28]:
 bx((3.37,yy,2.81),(.86,.06,3.12),'wood')
for x in [3.0,3.75]:
 for z in [1.32,4.3]:bx((x,1.17,z),(.04,2.38,.05),'iron')
for j in range(18):
 z=R.uniform(1.48,4.19);yy=R.choice([.95,1.67,2.31]);sc.tube((3.35,yy,z),(3.35,yy+R.uniform(.12,.27),z),.073,.07,R.choice(['blue','bronze','red','cream']),10)
sc.textplate((.7,1.96,4.81),.72,.92,'calendar')
bx((-2.54,1.87,4.77),(1.7,1.25,.11),'mud')
for j in range(9):sc.beam((-3.18+j*.16,1.62,4.684),(-3.14+j*.16,2.13+(j%3)*.06,4.684),.031,'al')
for z in [-2.7,.7]:bx((0,2.91,z),(1.55,.09,.19),'cream')
for q in range(3):sc.tube((3.3,.09+q*.17,-.35),(3.3,.25+q*.17,-.35),.355,.35,'rubber',24)
# jobs board outdoors near left doorway
for xx in [-3.74,-2.2]:bx((xx,.97,-5.97),(.09,1.96,.11),'wood')
bx((-2.97,1.62,-5.98),(1.72,.82,.10),'wood');sc.textplate((-2.97,1.64,-6.04),1.58,.65,'work')
clear();house(-10,6,-.12,6.6,6.3,'siding','roof');fence((-16,-5),(-16,14),10);fence((-16,14),(6,14),12);fence((6,14),(6,6.6),4)
# Repair canopy with counter, service pump
loc(-44,-96,y=-.4);bx((0,.10,0),(12,.22,10),'concrete',True)
for x in [-5.1,5.1]:
 for z in [-3.9,3.9]:bx((x,1.9,z),(.24,3.8,.24),'red',True);bx((x,.54,z),(.37,1.08,.37),'concrete')
bx((0,3.9,0),(12.3,.32,10.3),'cream');bx((0,3.85,-5.18),(12.4,.33,.15),'red');bx((0,3.85,5.18),(12.4,.33,.15),'red')
for x in [-2.0,2.0]:
 bx((x,.27,0),(1.6,.33,1.12),'concrete',True);bx((x,.92,0),(.84,1.06,.5),'red',True);bx((x,1.53,0),(.91,.55,.55),'cream',True);bx((x,1.6,-.29),(.69,.26,.026),'black');sc.textplate((x,1.09,-.26),.64,.24,'pump')
 for side in [-1,1]:
  sc.beam((x+side*.435,1.45,0),(x+side*.62,.71,0),.052,'rubber');sc.beam((x+side*.62,.71,0),(x+side*.49,1.1,.11),.052,'rubber')
bx((0,3.86,-5.31),(3.9,.78,.1),'red');sc.textplate((0,3.86,-5.37),3.7,.69,'pump')
clear();house(-54,-91,.04,5.6,7.8,'creamwood','rustroof');loc(-54,-91,.04);sc.textplate((0,2.68,-3.98),2.85,.56,'service');clear()
# Store and village lanes
house(59,-117,0,8.0,6.4,'siding','roof');loc(59,-117);sc.textplate((0,2.57,-3.32),3.94,.76,'coop')
for x in [-3.5,3.5]:bx((x,1.27,-4.47),(.10,2.55,.10),'creamwood')
bx((0,2.58,-4.03),(7.5,.1,1.37),'rustroof');clear()
for x,z,ag,k in [(34,-121,-.25,'creamwood'),(39,-150,.25,'blue'),(70,-151,.15,'creamwood'),(80,-112,-.37,'brickred'),(91,-128,.23,'siding'),(-87,-111,0,'creamwood'),(-111,-143,.4,'siding'),(123,-88,.4,'wood')]:
 house(x,z,ag,R.uniform(5.1,7.2),R.uniform(5.7,8.3),k,R.choice(['rustroof','roof']))
for a,b in [((28,-126),(42,-126)),((30,-112),(49,-112)),((70,-107),(89,-107)),((31,-145),(49,-145)),((-98,-103),(-77,-103))]:fence(a,b,8)
# lake & dock, with boat and rings of reeds
loc(92,-33,y=-.43)
for q in range(31):bx((0,.03,q*.39),(2.55,.14,.36),'wood',True)
for z in [0,3.7,7.5,11.3]:
 for x in [-1.12,1.12]:sc.tube((x,-3,z),(x,.45,z),.12,.10,'wood',9)
for xx in [-2.5,-1.3]:bx((xx,1.04,-3.3),(.11,2.1,.11),'wood')
sc.textplate((-1.9,1.76,-3.38),1.65,.53,'dock')
clear()
# roadside signs and power lines
for x,z,rot,key in [(-8,-20,.4,'village'),(27,-135.3,1.42,'village'),(85,-45,1.22,'dock'),(-34,-91,-1.5,'pump')]:
 loc(x,z,rot);bx((0,1.17,0),(.10,2.38,.10),'iron');bx((0,2.08,0),(2.42,.68,.038),'iron');sc.textplate((0,2.08,-.021),2.4,.66,key);clear()
for coords,ww,k in paths[:2]:
 old=None
 for j in range(2,len(coords)-2,10):
  pt=coords[j];d=unit(coords[j+1]-coords[j-1]);x,z=pt+va([-d[1],d[0]])*(ww/2+2.1);y=h(x,z)
  sc.tube((x,y,z),(x,y+5.73,z),.135,.088,'wood',8);sc.box((x,y+5.33,z),(1.26,.105,.14),'iron');ob((x,y+2.5,z),(.25,5,.25))
  cur=[]
  for dx in [-.48,0,.48]:
   sc.tube((x+dx,y+5.35,z),(x+dx,y+5.58,z),.062,.062,'cream',7);cur.append(va((x+dx,y+5.59,z)))
  if old:
   for a,b in zip(old,cur):
    p=a
    for f in [.25,.5,.75,1]:
     v=a*(1-f)+b*f-va((0,.59*sin(pi*f),0));sc.tube(p,v,.016,.016,'tar',4,cap=False);p=v
  old=cur
sc.glb('district')
json.dump(col,open(OUT/'colliders.json','w'),separators=(',',':'))
json.dump([[p.round(2).tolist(),w,k]for p,w,k in paths],open(OUT/'routes.json','w'),separators=(',',':'))
# Reusable tree, blossom & meadow clump meshes. Godot places with MultiMesh GPU instancing.
def crown(m,center,r,high,k,shade,nn=8):
 x,y,z=center;rings=[];phase=R.random()*6
 for rad,dy in [(0.23,-.8),(.79,-.54),(1,0),(.66,.53),(.13,.88)]:
  ring=[]
  for i in range(nn):
   a=phase+i*2*pi/nn+(dy*.34);rr=r*rad*R.uniform(.83,1.15);ring.append(va([x+rr*cos(a),y+dy*high+R.uniform(-.12,.12)*high,z+rr*sin(a)]))
  rings.append(ring)
 for b,t in zip(rings,rings[1:]):
  for i in range(nn):
   j=(i+1)%nn
   for q in [(b[i],b[j],t[j]),(b[i],t[j],t[i])]:m.face(q,k,(np.mean(q,axis=0)-va(center)),tint=np.clip(shade*R.uniform(.8,1.04),.0,1))
mat('newleaf','81a64e');mat('blossom','f2d1bd');mat('meadow','83994d');mat('petal','ebdba4')
for typ in ['birchA','birchB','pineA','apple','meadow','reed']:
 m=Mesh()
 if typ.startswith('birch') or typ=='apple':
  apple=typ=='apple';ht=5.1 if apple else (8.5 if typ=='birchA' else 7.3);bk='bark' if apple else 'birch'
  m.tube((0,0,0),(.12,ht*.71,-.1),ht*.027,ht*.009,bk,9)
  if not apple:
   for j in range(13):
    y=R.uniform(.1,ht*.62);xx=.12*y/(.71*ht);zz=-.1*y/(.71*ht);rr=.19*(1-y/ht)
    m.tube((xx,y,zz),(xx,y+.026+R.random()*.05,zz),rr*1.05,rr*.98,'bark',8)
  for j in range(10 if apple else 8):
   a=j*2.39;yy=ht*(.40+.40*(j/10));rr=(1.68 if apple else 1.57)*(1.12-j*.05);p=(rr*cos(a),yy+ht*.075,rr*sin(a))
   m.beam((.08,yy-ht*.15,0),p,.07,bk)
   crown(m,p,1.40 if apple else 1.36,1.13 if apple else 1.48,'blossom' if apple and j%2==0 else 'newleaf',.77+R.random()*.21,7)
  crown(m,(.13,ht*.84,-.03),1.38,ht*.22,'newleaf',.93,7)
 elif typ=='pineA':
  m.tube((0,0,0),(.07,8.6,0),.23,.04,'bark',9)
  for j in range(6):
   y=2+j*1.04;rad=2.35-j*.32;nn=10;phase=R.random()*2
   brim=[va([rad*R.uniform(.85,1.16)*cos(phase+i*2*pi/nn),y+R.uniform(-.39,.27),rad*R.uniform(.85,1.16)*sin(phase+i*2*pi/nn)]) for i in range(nn)]
   for i in range(nn):
    p=[brim[i],brim[(i+1)%nn],va([.05,y+2.92-j*.12,0])];m.face(p,'pine',np.mean(p,axis=0)-va([0,y,0]),tint=R.uniform(.66,.97))
 elif typ=='meadow' or typ=='reed':
  reed=typ=='reed'
  for j in range(22 if not reed else 13):
   x=R.uniform(-.75,.75);z=R.uniform(-.75,.75);y=R.uniform(.23,.66)*(2. if reed else 1);a=R.random()*2*pi;u=.033*cos(a);v=.033*sin(a)
   m.face([(x-u,0,z-v),(x+u,0,z+v),(x+.16,y,z+.09)],'meadow', (0,1,0),tint=R.uniform(.74,1))
   if j%5==1 and not reed:m.face([(x+.12,y-.04,z+.04),(x+.21,y-.04,z+.05),(x+.17,y+.013,z+.12)],'petal',(0,1,0))
 m.glb(typ)
instances={k:[] for k in ['birchA','birchB','pineA','apple','meadow','reed']}
def clearzone(x,z):
 return any((x-a)**2+(z-b)**2<r*r for a,b,r in sites)
for j in range(5100):
 x=R.uniform(-198,198);z=R.uniform(-200,98);ll=lake(x,z);road=roadtree.query((x,z))[0]
 if road<5.6 or clearzone(x,z) or ll<1.09:continue
 density=sin(x*.063)+.58*cos(z*.051)+.55*sin((x+z)*.034)
 if j>1450 and density<.56:continue
 if j>3000 and abs(x)<123 and -148<z<28:continue
 typ=R.choice(['birchA','birchA','birchB','pineA','pineA','pineA']);s=R.uniform(.70,1.3);instances[typ].append([round(x,2),round(h(x,z),2),round(z,2),round(R.random()*6.28,2),round(s,2)])
for x,z in [(-14,-3),(-7,13),(-17,5),(21,-10),(26,-121),(46,-117),(85,-104),(52,-110),(2,10)]:instances['apple'].append([x,h(x,z),z,R.random()*6.2,1.])
for j in range(12200):
 x=R.uniform(-137,140);z=R.uniform(-157,52);el=lake(x,z);road=roadtree.query((x,z))[0]
 if .88<el<1.02 and j%2==0:k='reed'
 elif el>1.05 and road>4.1 and not clearzone(x,z):k='meadow'
 else:continue
 if k=='meadow' and j>2800 and road>11:continue
 instances[k].append([round(x,2),round(h(x,z),2),round(z,2),round(R.random()*6.28,2),round(R.uniform(.75,1.6),2)])
json.dump(instances,open(OUT/'instances.json','w'),separators=(',',':'));print('instances',[(k,len(v))for k,v in instances.items()])

