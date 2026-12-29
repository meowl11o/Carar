from detail import *
from PIL import Image,ImageDraw,ImageFilter
import random as _random
D=_random.Random(362985)
mat('rustedge','98684a',.91,.36,'rustroof')
mat('cupboard','637168',.75,.28,'iron')
mat('oiledwood','74523a',.76,0,'wood')
mat('toolchrome','a4a8a0',.29,.72)
mat('toolblack','2a3630',.64,.26,'iron')
mat('gunmetal','383e3c',.4,.61,'iron')
mat('wire','362f25',.82,0,'rubber')
mat('cloth','d1b594',.91,0,'seat')
mat('dirtycream','c2bea1',.84,0,'concrete')
mat('lampglow','f9e6c3',.44,.0,glow='eac68b')
mat('window','465c57',.19,.25)
mat('rubbered','282b25',.91,0,'rubber')
mat('roofridge','87928c',.66,.25,'roof')
mat('paper2','e7d8b8')
signtex('moto_poster',['ЛАДОГА','ТЕХОБСЛУЖИВАНИЕ'],'#cec2a0','#3e4f43',(560,640),sub='БЕРЕГОВОЙ МЕХАНИЧЕСКИЙ ЗАВОД')
signtex('shelfmark','МЕТИЗЫ • №07','#b6aa89','#2d402f',(300,80))
signtex('gasrate',['АИ-92','14 ₣ / 5 Л'],'#ded8c4','#273528',(300,180))
signtex('shopwork',['ОТКРЫТО','08:00 — 20:00'],'#bfbfa2','#34463b',(340,170))
signtex('repairwall',['ШИНОМОНТАЖ','МЕЛКИЙ РЕМОНТ'],'#d8c6a4','#394136',(360,170))
# hand-painted spring postcard by original texture drawing, hanging in garage
im=Image.new('RGB',(768,512),'#e1d6b5');d=ImageDraw.Draw(im)
d.rectangle((26,20,742,366),fill='#b7d0cd',outline='#405c54',width=4)
d.polygon([(29,285),(167,120),(295,230),(401,84),(598,222),(742,148),(742,366),(29,366)],fill='#8f9e77')
d.polygon([(29,316),(200,251),(394,272),(582,218),(742,292),(742,366),(29,366)],fill='#698269')
d.polygon([(30,347),(350,278),(525,293),(737,347),(737,365),(30,365)],fill='#6f9390')
d.rounded_rectangle((234,305,512,346),radius=15,fill='#456a62',outline='#304a49',width=2)
d.polygon([(270,305),(310,274),(428,274),(471,305)],fill='#38574d')
d.polygon([(292,304),(321,282),(423,282),(451,304)],fill='#c0d0bb')
for x in [285,466]:d.ellipse((x-18,328,x+18,365),fill='#323831',outline='#d2c8a9',width=5)
d.text((384,405),'БЕРЕГОВОЙ АВТОКЛУБ',font=font(36,True),fill='#496154',anchor='mm')
d.text((384,453),'ПЕРВАЯ ПОЕЗДКА — 1998',font=font(27),fill='#775641',anchor='mm')
tx('postcard',im)
# RGBA oil spots, tire tracks and rough dirt. Edges die continuously into the floor.
N=512;X,Y=np.meshgrid(np.linspace(-1,1,N),np.linspace(-1,1,N));n=noise(175)
a=np.clip((.83-np.sqrt((X*1.12)**2+(Y*.96)**2)+n*.16)*1.5,0,.83)
a*=np.clip(.60+n*.46,.08,1.);rgba=np.zeros((N,N,4),np.uint8)
rgba[:,:,:3]=np.uint8(np.clip((va([51,47,37])[None,None,:]+n[:,:,None]*5),0,255));rgba[:,:,3]=np.uint8(a*255)
IMG['oilpatch']=png(Image.fromarray(rgba,'RGBA'));mat('oilpatch','ffffff',.87,0,'oilpatch',alpha=.998)
# window texture with a tiny scenic painted diffuse reflection and curtains; not a fake screen
im=Image.new('RGB',(512,512),'#415b58');d=ImageDraw.Draw(im)
for y in range(512):
 t=y/512;c=np.array([110,145,143])*(1-t)+np.array([36,58,51])*t;d.line((0,y,512,y),fill=tuple(np.uint8(c)))
for i in range(25):
 x=i*24-24;y=D.randint(180,390);cl=D.choice(['#53766a','#47665b','#6d8978']);d.polygon([(x,y),(x+18,y-53),(x+36,y),(x+27,512),(x+9,512)],fill=cl)
for edge in [0,1]:
 for j in range(12):
  x=8+j*14 if edge==0 else 504-j*14;w=11+(j%3);d.line((x,0,x+(18 if edge==0 else -18),512),fill=['#c8be9f','#aca48b','#ded4b3'][j%3],width=w)
tx('windowpaint',im)
def deco_box(m,p,s,k,r=.015,seg=2,rot=None):roundbox(m,p,s,k,r,rot,seg=seg)
def pipe(m,pts,r,col,n=10):path_tube(m,pts,r,col,n)
def flat(m,x,z,y,w,l,k,angle=0):
 pts=[va((x,y,z))+ry(angle)@va((a*w/2,0,b*l/2)) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 m.face(pts,k,(0,1,0),[(0,1),(1,1),(1,0),(0,0)])
def decorate_house(m,w,l,h,cl,ro):
 top=h+.24;rise=w*.34; over=.32
 # Well-defined foundation/plinth trim, fascia, rain gutters, roof ridge and seams.
 for s in [-1,1]:
  deco_box(m,(s*(w*.5+.065),.379,0),(.15,.16,l+.21),'dirtycream',.025)
  deco_box(m,(0,.38,s*(l*.5+.065)),(w+.21,.16,.15),'dirtycream',.025)
  deco_box(m,(s*(w*.5+.055),top-.125,0),(.14,.20,l+.30),'creamwood',.018)
  for z in [-l/2-.021,l/2+.021]:
   deco_box(m,(s*(w/2-.06),1.70,z),(.15,2.77,.093),'creamwood',.015)
  for x in [s*(w*.5+.27)]:
   pipe(m,[(x,top-.069,-l/2-.42),(x,top-.12,0),(x,top-.069,l/2+.42)],.046,'roofridge',8)
  # Roof seams in raised corrugated metal; shading lines are geometry.
  for z in np.arange(-l/2-.24,l/2+.28,.42):
   pipe(m,[(0,top+rise+.092,z),(s*(w*.5+.32),top-.015,z)],.013,'roofridge',6)
  # Downspout and brackets
  x=s*(w/2+.14);z=l/2-.39;pipe(m,[(x,top,z),(x+s*.08,top-.23,z),(x+s*.08,.55,z),(x+s*.32,.24,z)],.035,'roofridge',10)
  for yy in [.77,1.55,2.30]:deco_box(m,(x+s*.05,yy,z),(.10,.048,.095),'toolchrome',.015)
 pipe(m,[(0,top+rise+.125,-l/2-.34),(0,top+rise+.125,l/2+.34)],.061,ro,10)
 # Painted sawn wooden window surrounds, sills, drip cap and glass/recesses.
 for s in [-1,1]:
  for pos in [-.29,.21]:
   xc=pos*w;zz=s*(l/2+.125)
   m.textplate((xc,1.76,zz+s*.012),.976,1.084,'windowpaint',(0,0,s))
   for x in [xc-.51,xc+.51]:deco_box(m,(x,1.74,zz+s*.024),(.085,1.207,.065),'creamwood',.011)
   for y in [1.209,2.32]:deco_box(m,(xc,y,zz+s*.023),(1.13,.087,.065),'creamwood',.010)
   deco_box(m,(xc,1.76,zz+s*.030),(.045,1.087,.044),'cream',.008)
   deco_box(m,(xc,1.87,zz+s*.03),(.970,.046,.044),'cream',.007)
   deco_box(m,(xc,1.105,zz+s*.055),(1.29,.069,.17),'creamwood',.017)
   deco_box(m,(xc,2.394,zz+s*.039),(1.26,.072,.16),'roof',.013)
  for pos in [-.25,.25]:
   z=pos*l;x=s*(w/2+.128)
   m.textplate((x+s*.028,1.72,z),.93,1.04,'windowpaint',(s,0,0))
   for zz in [z-.49,z+.49]:deco_box(m,(x+s*.037,1.70,zz),(.058,1.17,.094),'creamwood',.012)
   for y in [1.185,2.251]:deco_box(m,(x+s*.041,y,z),(.06,.080,1.10),'creamwood',.010)
   deco_box(m,(x+s*.042,1.72,z),(.053,1.06,.049),'cream',.008)
   deco_box(m,(x+s*.075,1.83,z),(.043,.047,.96),'cream',.008)
 # door layered panels and old varnish, knob/steps/porch light
 z=-l/2-.106
 for x in [-.59,.31]:deco_box(m,(x,1.31,z),(.119,2.246,.077),'creamwood',.017)
 deco_box(m,(-.14,2.38,z),(.99,.112,.12),'creamwood',.019)
 for yy in [.62,1.25,1.93]:
  deco_box(m,(-.14,yy,z-.019),(.613,.452,.056),'oiledwood',.034)
  deco_box(m,(-.14,yy,z-.055),(.522,.371,.038),'wood',.023)
 revolve(m,(.13,1.22,z-.063),[(0,.025),(-.022,.025),(-.037,.035),(-.057,.025)],(0,0,1),'toolchrome',20)
 for i in range(3):deco_box(m,(-.14,.083+.07*i,z-.60+i*.20),(1.10,.14,.35),'concrete',.014)
 deco_box(m,(.514,2.14,z-.03),(.15,.21,.16),'toolblack',.024)
 deco_box(m,(.51,2.125,z-.112),(.105,.142,.046),'lampglow',.016)
def decorate_district(m,loc,clear,tileh,paths):
 # Garage floor. Worn planks, nail heads, steel door braces, reliable clear walkable space.
 loc(0,0)
 for s in [-1,1]:
  for y in np.arange(.18,3.05,.265):
   deco_box(m,(s*3.897,y,0),(.018,.012,9.67),'oiledwood',.004,1)
  for z in [-4.6,-2.3,0,2.3,4.6]:
   for yy in [.30,1.59,2.82]:
    m.tube((s*3.763,yy,z),(s*3.74,yy,z),.010,.009,'toolchrome',8)
  # open leaf vertical tongue-and-groove panels, diagonal brace and hinge bolts
  for z in np.arange(-6.54,-4.95,.162):
   deco_box(m,(s*3.818,1.49,z),(.032,2.82,.153),'siding',.008)
   deco_box(m,(s*3.797,1.49,z+.073),(.015,2.84,.010),'paint2',.003,1)
  for yy in [.45,2.58]:
   deco_box(m,(s*3.761,yy,-5.75),(.055,.105,1.72),'iron',.016)
   for zz in [-5.11,-5.63,-6.39]:m.tube((s*3.729,yy,zz),(s*3.708,yy,zz),.027,.023,'toolchrome',10)
  pipe(m,[(s*3.752,.41,-6.52),(s*3.752,2.61,-4.99)],.041,'oiledwood',8)
  pipe(m,[(s*3.73,1.40,-6.44),(s*3.63,1.40,-6.44),(s*3.63,1.64,-6.44),(s*3.73,1.64,-6.44)],.014,'toolchrome',10)
 # corrugated roof ribs and shingle drip trim
 for z in np.arange(-5.28,5.28,.44):
  for s in [-1,1]:pipe(m,[(0,4.674,z),(s*4.35,3.14,z)],.015,'rustedge',6)
 for z in [-2.7,.7]:
  deco_box(m,(0,2.855,z),(1.64,.061,.238),'gunmetal',.019)
  for x in [-.34,.34]:deco_box(m,(x,2.812,z),(.715,.040,.077),'lampglow',.014)
  pipe(m,[(.76,2.845,z),(1.35,2.85,z),(3.75,2.85,z),(3.74,2.43,z)],.007,'wire',8)
 # actual oil spots, tyre scuffs at car bay and entrance
 for x,z,w,l,ag in [(-.08,-1.22,1.27,1.42,.16),(-.39,-1.65,.91,.72,-.3),(2.05,2.0,.62,.48,.6),(1.03,-4.24,.38,1.1,.05),(-.97,-3.96,.29,.88,.05),(-2.87,.93,.87,1.14,.69)]:flat(m,x,z,.103,w,l,'oilpatch',ag)
 # steel workbench drawers, vice, metal-capped work surface and several tool silhouettes 
 for z in [-.16,1.20,2.56]:
  deco_box(m,(-3.23,.56,z),(.83,.64,.85),'cupboard',.035)
  for i in range(3):
   yy=.335+i*.206;deco_box(m,(-2.807,yy,z),(.045,.17,.771),'iron',.017)
   pipe(m,[(-2.77,yy,z-.126),(-2.721,yy,z-.126),(-2.721,yy,z+.126),(-2.77,yy,z+.126)],.010,'toolchrome')
 deco_box(m,(-3.228,.994,1.25),(1.09,.024,4.09),'oiledwood',.010)
 # vice outside mechanical spawn points (engine & radiator remain unchanged)
 deco_box(m,(-3.10,1.074,-.645),(.30,.118,.24),'toolblack',.032,4)
 deco_box(m,(-3.12,1.178,-.645),(.23,.135,.178),'iron',.025,3)
 for xx in [-3.23,-3.00]:
  deco_box(m,(xx,1.252,-.646),(.098,.075,.194),'toolchrome',.011)
 m.tube((-3.10,1.165,-.646),(-2.84,1.165,-.646),.027,.027,'toolblack',16)
 pipe(m,[(-2.846,1.059,-.646),(-2.846,1.270,-.646)],.012,'toolchrome')
 for yy in [1.059,1.27]:revolve(m,(-2.846,yy,-.646),[(0,.022),(.006,.013)],(0,1,0),'toolchrome',12)
 # tool chest and blue metal latches, open shelf cans of different sizes
 deco_box(m,(-3.27,1.160,2.88),(.61,.33,.41),'red',.033,4)
 deco_box(m,(-3.27,1.343,2.88),(.636,.05,.444),'rustedge',.019)
 pipe(m,[(-3.41,1.35,2.90),(-3.41,1.431,2.90),(-3.13,1.431,2.90),(-3.13,1.35,2.90)],.011,'toolchrome',8)
 for z in [2.77,2.99]:deco_box(m,(-2.95,1.25,z),(.043,.051,.035),'toolchrome',.008)
 m.textplate((-2.92,1.14,2.88),.24,.072,'shelfmark',(1,0,0))
 # rags, manual, bolts alongside engine without interfering
 for p,ag in [((-3.22,1.035,-.79),.3),((-3.53,1.034,.39),-.2),((-3.22,1.033,2.25),.15)]:
  deco_box(m,p,(.235,.041,.19),'cloth',.016,2,ry(ag))
 for j in range(12):
  x=-3.43+D.uniform(-.13,.13);z=.70+D.uniform(-.08,.12)
  m.tube((x,1.012,z),(x,1.050,z),.012,.011,'toolchrome',6)
 # wall pegboard pins and recognizable steel tools
 deco_box(m,(-2.54,1.87,4.679),(1.68,1.23,.027),'wood',.011)
 for x in np.linspace(-3.27,-1.81,15):
  for y in np.linspace(1.38,2.34,10):m.tube((x,y,4.659),(x,y,4.664),.005,.005,'black',7)
 for j in range(7):
  x=-3.17+j*.191;y=1.68+(j%3)*.10;l=.38+(j%3)*.08
  pipe(m,[(x,y,4.638),(x,y+l,4.638)],.015,'toolchrome',8)
  m.tube((x,y-.027,4.643),(x,y-.027,4.617),.046,.044,'toolchrome',16)
  m.tube((x,y+l+.018,4.643),(x,y+l+.018,4.617),.039,.037,'toolchrome',12)
  m.tube((x,y+l+.018,4.616),(x,y+l+.018,4.613),.021,.021,'black',12)
 for x,col in [(-2.98,'blue'),(-2.76,'red'),(-2.55,'yellow'),(-2.33,'black')]:
  pipe(m,[(x,1.40,4.622),(x,1.53,4.622)],.018,col,10)
  pipe(m,[(x,1.52,4.622),(x,1.72,4.622)],.005,'toolchrome',8)
 m.textplate((2.12,1.94,4.795),.96,1.11,'moto_poster')
 m.textplate((-3.782,2.19,2.87),.85,.56,'postcard',(1,0,0))
 # shelves with slats, vintage tins/crates and radio on upper shelf
 for yy in [.32,.92,1.64,2.28]:
  deco_box(m,(2.928,yy+.018,2.82),(.069,.092,3.19),'oiledwood',.015)
 for z in [1.4,4.23]:
  for y in [.34,1.0,1.66,2.34]:m.tube((2.891,y,z),(2.865,y,z),.014,.012,'toolchrome',10)
 for z in [1.76,2.61,3.37]:
  deco_box(m,(3.37,.494,z),(.64,.30,.67),'wood',.019)
  for yy in [.385,.52,.62]:deco_box(m,(3.03,yy,z),(.03,.065,.69),'creamwood',.009,1)
 for z in np.linspace(1.61,4.0,9):
  height=D.uniform(.14,.265);k=D.choice(['cream','red','blue','iron','bronze'])
  revolve(m,(3.42,1.677,z),[(0,.065),(.019,.069),(height-.02,.063),(height,.062)],(0,1,0),k,23)
  revolve(m,(3.42,1.677+height,z),[(0,.064),(.012,.061),(.013,.0001)],(0,1,0),'toolchrome',20)
 deco_box(m,(3.32,2.43,2.63),(.25,.23,.49),'toolblack',.033,3)
 for j in range(11):deco_box(m,(3.175,2.43,2.48+j*.028),(.011,.111,.008),'iron',.002,1)
 pipe(m,[(3.35,2.56,2.78),(3.38,2.79,2.94),(3.37,2.97,3.0)],.005,'toolchrome',6)
 # garage compressor with cable and tyre stack beside wall
 revolve(m,(3.29,.37,-2.42),[(-.41,.054),(-.34,.147),(-.23,.221),(.25,.221),(.34,.147),(.41,.058)],(0,0,1),'red',48)
 for z in [-2.65,-2.14]:deco_box(m,(3.29,.134,z),(.31,.15,.13),'black',.029)
 deco_box(m,(3.29,.620,-2.43),(.36,.14,.32),'toolblack',.033)
 for z in [-2.56,-2.34]:
  deco_box(m,(3.26,.734,z),(.22,.176,.17),'iron',.019)
  for j in range(7):deco_box(m,(3.26,.68+j*.020,z),(.253,.008,.20),'al',.003,1)
 pipe(m,[(3.4,.59,-2.2),(3.51,.49,-1.88),(3.38,.22,-1.65),(3.39,.18,-1.39)],.012,'wire',8)
 for jj in range(3):
  y=.12+jj*.17
  revolve(m,(3.30,y,-.35),[(-.075,.23),(-.079,.31),(-.045,.355),(.044,.355),(.079,.31),(.075,.23)],(0,1,0),'rubbered',48)
 # posted task board with rain cap, fasteners, hanging mailbox
 deco_box(m,(-2.98,2.076,-5.98),(1.88,.085,.24),'oiledwood',.017)
 for xx in [-3.75,-2.20]:deco_box(m,(xx,.21,-5.98),(.183,.28,.16),'concrete',.020)
 for x in [-3.64,-2.30]:
  for y in [1.34,1.94]:m.tube((x,y,-6.053),(x,y,-6.068),.012,.010,'toolchrome',10)
 deco_box(m,(-2.99,1.048,-6.013),(.38,.28,.217),'red',.021,3)
 deco_box(m,(-2.99,1.151,-6.129),(.28,.034,.017),'black',.008)
 clear()
 # Station/town detail; pumps stay interactive at previous locations. Add reading meters and hoses, lights and air box.
 loc(-44,-96,y=-.4)
 for x in [-2.,2.]:
  deco_box(m,(x,1.62,-.303),(.706,.228,.029),'toolblack',.034)
  m.textplate((x,1.62,-.321),.56,.171,'gasrate')
  for side in [-1,1]:
   pts=[(x+side*.44,1.51,.03),(x+side*.58,1.26,.03),(x+side*.61,.62,.02),(x+side*.59,.50,-.04),(x+side*.49,.78,-.13)]
   pipe(m,pts,.024,'rubbered',10)
   deco_box(m,(x+side*.475,.91,-.115),(.097,.205,.064),'toolchrome',.024,3,rx(-.2))
 for x in [-3.8,0,3.8]:
  deco_box(m,(x,3.704,-1.35),(.75,.053,.27),'lampglow',.015)
 deco_box(m,(4.1,.70,2.9),(.53,1.30,.53),'cupboard',.051)
 for ss in [-1,1]:
  for z in [-4.76,4.76]:deco_box(m,(ss*5.45,.563,z),(.188,1.075,.186),'yellow',.035)
  for zz in np.linspace(-4.76,4.76,11):deco_box(m,(ss*5.77,.119,zz),(.17,.11,.44),'dirtycream',.012,1)
 clear()
 loc(59,-117)
 m.textplate((1.21,1.50,-3.337),.65,.34,'shopwork')
 for x in [-2.72,2.72]:
  deco_box(m,(x,.48,-4.01),(.69,.66,.53),'wood',.020)
  for yy in [.26,.47,.68]:deco_box(m,(x,yy,-4.291),(.71,.079,.03),'creamwood',.008,1)
 for x in [-3.44,3.44]:
  deco_box(m,(x,1.06,-4.47),(.19,.225,.19),'toolblack',.026)
  deco_box(m,(x,1.01,-4.47),(.125,.138,.125),'lampglow',.017)
 clear();loc(-54,-91,.04);m.textplate((1.18,1.464,-3.983),.88,.42,'repairwall');clear()
 # Pier planking nail heads, cleats and visible piled rowing boat, tied line.
 loc(92,-33,y=-.43)
 for q in range(31):
  z=q*.39
  for x in [-1.12,1.12]:
   m.tube((x,.104,z),(x,.110,z),.011,.010,'toolchrome',6)
 for z in [0,3.7,7.5,11.3]:
  for x in [-1.12,1.12]:deco_box(m,(x,.452,z),(.195,.090,.195),'wood',.021)
 for z in [1.,7.8]:
  deco_box(m,(-.95,.11,z),(.13,.04,.16),'iron',.010)
  pipe(m,[(-1.0,.145,z),(-1.0,.22,z),(-.9,.22,z),(-.9,.145,z)],.017,'toolchrome')
 clear()
 # actual wooden rowing boat floating at the sheltered shore, with stripes + benches
 loc(95.2,-28.6,-.21,y=-1.98)
 zs=np.linspace(-1.8,1.8,40);rr=.63*np.sqrt(np.maximum(0,1-(zs/1.82)**2))
 for j in range(len(zs)-1):
  a,b=zs[j:j+2];u,v=rr[j:j+2]
  for s in [-1,1]:
   m.face([(s*u*.57,-.19+.13*abs(a)/1.8,a),(s*v*.57,-.19+.13*abs(b)/1.8,b),(s*v,.27+.14*abs(b)/1.8,b),(s*u,.27+.14*abs(a)/1.8,a)],'blue',(s,.1,0))
   m.face([(s*u*.57,-.148,a),(s*u*.99,.254,a),(s*v*.99,.254,b),(s*v*.57,-.148,b)],'wood',(-s,.3,0))
   pipe(m,[(s*u,.27+.14*abs(a)/1.8,a),(s*v,.27+.14*abs(b)/1.8,b)],.028,'creamwood',8)
  m.face([(-u*.57,-.15,a),(u*.57,-.15,a),(v*.57,-.15,b),(-v*.57,-.15,b)],'wood',(0,1,0))
 for z in [-.88,0,.88]:deco_box(m,(0,.17,z),(1.08 if z==0 else .88,.055,.237),'creamwood',.018)
 pipe(m,[(-.25,.23,-1.27),(.40,.23,.91)],.023,'wood',9);deco_box(m,(.49,.245,1.14),(.16,.047,.50),'wood',.021,3,ry(.3))
 clear()

