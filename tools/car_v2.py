"""Ladoga 1300T • original 1998 service estate, revision 02. Y-up metres; attach points remain v0.1."""
from detail import *
for k,c,rr,metal in [('paint','356e69',.26,.32),('paint2','284c4e',.38,.22),('ivory','d3ccb1',.33,.16),('chrome','c1c6c1',.2,.82),('gunmetal','383e3c',.35,.61),('black','151c1c',.62,0),('seal','232c28',.88,0),('plastic','343a34',.63,0),('softdash','4a5146',.72,0),('wooddash','6e4930',.38,.05),('leather','a86c41',.76,0),('seatpanel','74543d',.87,0),('seatdark','6b4934',.8,0),('stitch','d6a56f',.73,0),('headliner','b8b29a',.91,0),('carpet','383d35',.95,0),('al','909d99',.24,.72),('hub','a6a393',.40,.63),('rim','6b7976',.33,.73),('lamp','e8e4d7',.23,.25),('turn','dc8a30',.27,.15),('tail','8c2622',.24,.18),('reflector','bdc7bc',.19,.84),('tyretread','262b28',.86,0),('enginecast','7c8481',.66,.47),('bolthead','b0b0a0',.31,.69),('hose','202b24',.86,0),('airfilter','35433b',.46,.42)]:
 mat(k,c,rr,metal)
mat('rubber','202523',.88,0,'rubber')
mat('plastic','323a34',.70,0,'plastic')
mat('leather','986941',.73,0,'seat')
mat('seatpanel','674e3d',.84,0,'seat')
mat('headliner','b5b19c',.82,0,'seat')
mat('wooddash','6c482d',.38,.08,'wood')
mat('carpet','31382f',.94,0,'seat')
mat('glass','92c4ca',.1,.05,alpha=.105)
mat('mirrorglass','c1d9d4',.12,.8,alpha=1.)
mat('gaugelens','c4e8d9',.14,.0,alpha=.075)
mat('needle','ee7538',.5,.0,glow='5b260f')
mat('bulb','ead4a6',.35,.04,glow='ad853c')
signtex('plate',['К 062 АС   48'],'#dedbca','#202723',(768,154))
signtex('badge','Л А Д О Г А','#263b35','#dfd8ac',(420,94))
signtex('badge2','1300   ТУРИСТ','#2f3431','#ede9cf',(400,92))
signtex('bat','ВОЛЬТ   62','#27352f','#eac64f',(260,110),sub='12 V   /   62 А·ч')
signtex('oil','МАСЛО','#d4b264','#232e2e',(150,160),sub='15 W 40')
signtex('fuel','БЕНЗИН','#a64b37','#ead6a1',(160,160),sub='5 Л')
signtex('cool','ТОСОЛ','#487686','#efde9e',(150,160),sub='2 Л')
signtex('control','ОТОПЛЕНИЕ       ОБДУВ','#212b25','#d6dbbc',(400,90),sub='↔     ХОЛ.      ТЕПЛО')
signtex('radio','БЕРЕГ  221  •  СТЕРЕО','#242c27','#94b6ae',(560,146),sub='УКВ    66  |  69  |  71  |  74')
m=Mesh()
# Continuous stamped outer panels. Smooth loft changes both cross-section and planform.
F=np.array([[-2.165,.73,.878],[-2.09,.815,.945],[-1.92,.865,.978],[-1.5,.887,.989],[-1.14,.89,1.012],[-.91,.891,1.035],[-.25,.875,1.032],[.62,.874,1.034],[1.35,.873,1.025],[1.78,.857,1.012],[2.,.828,.982],[2.10,.77,.94]])
fw=PchipInterpolator(F[:,0],F[:,1]);fh=PchipInterpolator(F[:,0],F[:,2])
zs=np.unique(np.r_[np.arange(-2.165,2.1,.048),2.1,F[:,0],[q+.417*cos(i*pi/40) for q in [-1.34,1.36] for i in range(41)]])
def side(z,u,s):
 w=fw(z);h=fh(z);d=min(abs(z+1.34),abs(z-1.36))
 low=.397+sqrt(max(0,.419**2-d**2)) if d<.419 else .375
 y=low+(h-low)*u
 # subtle rocker inward + fender lip at full arch; crisp but curved shoulder
 radius=w-.052*np.exp(-((y-.375)/.13)**2)+.018*np.exp(-((y-.78)/.14)**2)-.034*np.exp(-((u-1)/.18)**2)
 if d<.49:radius+=.014*np.exp(-((y-low)/.039)**2)*max(0,(.49-d)/.49)
 return va([s*radius,y,z])
def normside(z,u,s):
 a=side(max(-2.165,z-.001),u,s);b=side(min(2.1,z+.001),u,s);c=side(z,max(0,u-.002),s);d=side(z,min(1,u+.002),s)
 n=unit(np.cross(b-a,d-c));return n if n[0]*s>0 else -n
uu=np.linspace(0,1,13)
for s in [-1,1]:
 for a,b in zip(zs,zs[1:]):
  for c,d in zip(uu,uu[1:]):
   pars=[(a,c),(b,c),(b,d),(a,d)]
   smoothface(m,[side(z,u,s) for z,u in pars],'paint',[normside(z,u,s) for z,u in pars])
  # inward floor / tub and lip contour
  l,r=side(a,0,s),side(b,0,s)
  if l[1]>.40 or r[1]>.40:
   m.face([l,r,(s*.59,r[1],b),(s*.59,l[1],a)],'seal',(0,-1,0))
   m.face([(s*.59,.37,a),(s*.59,.37,b),(s*.59,r[1],b),(s*.59,l[1],a)],'black',(s,0,0))
  else:m.face([l,r,(s*.69,.345,b),(s*.69,.345,a)],'paint2',(s,-.5,0))
  if a>=-.911:
   ya=.58 if a<1.53 else .78;yb=.58 if b<1.53 else .78
   m.face([(-fw(a)*.94,ya,a),(-fw(b)*.94,yb,b),(fw(b)*.94,yb,b),(fw(a)*.94,ya,a)],'carpet',(0,1,0))
 # inner door steel, rocker and rain gutter
 roundbox(m,(s*.806,.625,.43),(.105,.395,2.7),'paint2',.042,seg=3)
 path_tube(m,[side(z,.98,s)+va((0,.012,0)) for z in np.linspace(-.97,1.89,74)],.012,'chrome',8)
 # upper body molding wraps around the fenders
 path_tube(m,[va([s*(fw(z)+.017),.861+(.009*sin(z)),z]) for z in np.linspace(-2.05,2.01,100)],.018,'seal',8)
 path_tube(m,[va([s*(fw(z)+.018),.841,z]) for z in np.linspace(-2.05,2.01,100)],.007,'chrome',8)
 for z in [-.96,.28,1.04,1.88]:
  if z in [-.96,1.88]:continue
  # Fine dark panel reveals, proportioned to doors, not lines floating off body.
  pp=[side(z,u,s)+va([s*.003,0,0]) for u in np.linspace(.035,.99,20)]
  path_tube(m,pp,.0036,'seal',6)
  x=s*(fw(z)+.01);roundbox(m,(x,.961,z-.19),(.044,.045,.18),'chrome',.019,seg=3)
  roundbox(m,(x+s*.018,.963,z-.175),(.055,.016,.105),'gunmetal',.007,seg=2)
  m.tube((x,.923,z-.205),(x+s*.025,.923,z-.205),.009,.008,'chrome',12)
 for zz in [-1.34,1.36]:
  pts=[]
  for t in np.linspace(pi,0,65):
   z=zz+.420*cos(t);y=.397+.421*sin(t);x=side(z,0,s)[0]+s*.005
   pts.append((x,y,z))
  path_tube(m,pts,.014,'chrome',10)
 # door sealing & windows, curved A pillar, B pillar & D pillar
 for z0,z1,t0,t1 in [(-.947,.245,-.465,.245),(.296,1.00,.296,1.),(1.055,1.835,1.055,1.62)]:
  corners=[(s*.842,1.051,z0),(s*.842,1.051,z1),(s*.704,1.551,t1),(s*.704,1.551,t0)]
  m.face(corners,'glass',(s,0,0))
  path_tube(m,corners+[corners[0]],.018,'seal',10)
  path_tube(m,[(x+s*.019,y,z) for x,y,z in corners]+[(corners[0][0]+s*.019,corners[0][1],corners[0][2])],.008,'chrome',8)
 for z0,z1 in [(-.971,-.454),(.267,.266),(1.026,1.026),(1.852,1.65)]:
  path_tube(m,[(s*.853,1.03,z0),(s*.823,1.175,z0*.72+z1*.28),(s*.730,1.48,z0*.13+z1*.87),(s*.704,1.558,z1)],.031,'paint',12)
 # door mirror sculpted pod and attaching stalk, actual mirror surface
 path_tube(m,[(s*.851,1.037,-.733),(s*.966,1.113,-.72),(s*1.005,1.134,-.68)],.024,'gunmetal',12)
 roundbox(m,(s*1.021,1.145,-.682),(.209,.126,.100),'paint2',.043,seg=4)
 roundbox(m,(s*1.021,1.147,-.625),(.167,.090,.016),'seal',.007,seg=3)
 roundbox(m,(s*1.021,1.147,-.615),(.150,.079,.006),'mirrorglass',.003,seg=2)
 # door card ergonomics, stitched vinyl centres, pull handles, window winder, map pocket
 for zmid,ln in [(-.285,1.075),(.676,.720)]:
  roundbox(m,(s*.789,.855,zmid),(.120,.458,ln),'seatpanel',.055,seg=4)
  roundbox(m,(s*.722,.846,zmid),(.035,.304,ln*.88),'leather',.016,seg=3)
  roundbox(m,(s*.718,.660,zmid),(.035,.18,ln*.89),'seatdark',.015,seg=3)
  roundbox(m,(s*.686,.808,zmid+.065),(.113,.091,ln*.52),'softdash',.038,seg=4)
  path_tube(m,[(s*.638,.801,zmid-.14),(s*.617,.84,zmid-.055),(s*.628,.84,zmid+.15)],.016,'chrome',12)
  m.tube((s*.708,.963,zmid-.24),(s*.66,.963,zmid-.24),.029,.026,'gunmetal',16)
  path_tube(m,[(s*.659,.963,zmid-.24),(s*.639,1.021,zmid-.21)],.009,'chrome',9)
  roundbox(m,(s*.638,1.019,zmid-.196),(.030,.032,.048),'black',.012,seg=3)
  for off in np.linspace(-ln*.34,ln*.34,18):
   roundbox(m,(s*.701,.976,zmid+off),(.004,.003,.022),'stitch',.001,seg=1)
 roundbox(m,(s*.751,.645,.30),(.10,.027,2.48),'chrome',.011,seg=3)
# Front and rear closure panels; lower floors and firewall. Filler on right rear wing.
for z,wd,h,sgn in [(-2.158,.747,.91,-1),(2.103,.776,.96,1)]:
 roundbox(m,(0,.657,z), (wd*2,.537,.098),'paint',.043,seg=5)
 roundbox(m,(0,.429,z+sgn*.015),(wd*2.1,.135,.13),'paint2',.048,seg=4)
roundbox(m,(0,.459,-1.47),(1.43,.088,1.17),'gunmetal',.022,seg=3)
roundbox(m,(0,.739,-.942),(1.57,.47,.080),'iron',.026,seg=3)
for s in [-1,1]:
 roundbox(m,(s*.735,.892,-1.47),(.14,.155,1.025),'paint2',.037,seg=4)
 roundbox(m,(s*.600,.731,-1.23),(.141,.12,.32),'gunmetal',.025,seg=3)
 path_tube(m,[(s*.668,.7,-1.99),(s*.643,.75,-1.45),(s*.658,.77,-.98)],.014,'hose',10)
for x,z in [(-.576,-1.24),(-.39,-1.28)]:roundbox(m,(x,.709,z),(.11,.028,.25),'gunmetal',.009,seg=2)
# fixed rear wheel suspension and open front left brake hub
for s in [-1,1]:
 for z in [-1.34,1.36]:
  path_tube(m,[(s*.35,.43,z+.18),(s*.66,.40,z+.02),(s*.86,.395,z)],.036,'gunmetal',12)
  revolve(m,(s*.81,.397,z),[(0,.035),(s*.057,.035),(s*.057,.174),(s*.077,.174),(s*.077,.045)],(1,0,0),'enginecast',40)
  roundbox(m,(s*.865,.49,z+.098),(.068,.095,.086),'gunmetal',.023,seg=3)
for t in range(4):
 ang=t*pi*.5;m.tube((-.877,.397+.09*cos(ang),-1.34+.09*sin(ang)),(-.913,.397+.09*cos(ang),-1.34+.09*sin(ang)),.017,.017,'bolthead',8)
revolve(m,(.893,.92,1.46),[(0,.049),(.014,.049),(.019,.043),(.022,.032)],(1,0,0),'chrome',32)
# Glass screen with curved edges. Lowered headliner dimensional opening for eye and camera.
def screen(front):
 z0=-.968 if front else 1.87;z1=-.466 if front else 1.64;sgn=-1 if front else 1
 cols=[]
 for t in np.linspace(-1,1,35):
  b=(t*.844,1.066+.023*t*t,z0+.053*t*t*(-sgn));a=(t*.698,1.553,z1+.037*t*t*(-sgn));cols.append((b,a))
 for (a,b),(c,d) in zip(cols,cols[1:]):m.face([a,c,d,b],'glass',(0,.39,sgn))
 path_tube(m,[a for a,b in cols],.021,'seal',10);path_tube(m,[b for a,b in cols],.019,'seal',10)
 path_tube(m,[a for a,b in cols],.008,'chrome',10)
screen(True);screen(False)
# Roof stamped crown; smooth rounded ivory cap and inset headliner.
zd=np.linspace(-.515,1.683,49)
def roof(z,t):
 width=.718-.044*(abs((z-.58)/1.1)**7);x=t*width;y=1.620+.044*(1-t*t)-.018*(abs((z-.58)/1.1)**7)
 return (x,y,z)
for a,b in zip(zd,zd[1:]):
 for c,d in zip(np.linspace(-1,1,25),np.linspace(-1,1,25)[1:]):
  pp=[(a,c),(b,c),(b,d),(a,d)];smoothface(m,[roof(z,t) for z,t in pp],'ivory',[(t*.14,1.,.04*(z-.5)) for z,t in pp])
  if abs(c)<.96 and abs(d)<.96:
   m.face([(x*.961,y-.037,z) for x,y,z in [roof(z,t) for z,t in pp]],'headliner',(0,-1,0))
for z in [-.493,1.649]:
 path_tube(m,[(x,1.575+.008*(1-(x/.7)**2),z) for x in np.linspace(-.70,.70,41)],.027,'softdash',10)
for s in [-1,1]:
 path_tube(m,[va(roof(z,s)) for z in zd],.024,'ivory',12);path_tube(m,[(x+s*.014,y+.003,z) for x,y,z in [roof(z,s) for z in zd]],.008,'chrome',8)
 for z in [-.036,1.17]:
  roundbox(m,(s*.53,1.688,z),(.071,.077,.116),'seal',.020,seg=3)
 path_tube(m,[(s*.55,1.706,-.12),(s*.55,1.771,.04),(s*.55,1.771,1.15),(s*.55,1.71,1.28)],.016,'chrome',14)
for z in [0,.5,1.15]:path_tube(m,[(-.55,1.775,z),(0,1.785,z),(.55,1.775,z)],.015,'chrome',12)
for x in [-.363,.36]:roundbox(m,(x,1.56,-.39),(.49,.024,.10),'headliner',.011,rx(-.06),seg=3)
# chrome wiper arms and blades at windscreen lower edge
for xx in [-.44,.23]:
 m.tube((xx,1.064,-.925),(xx,1.09,-.903),.021,.020,'gunmetal',14)
 path_tube(m,[(xx,1.074,-.936),(xx+.12,1.125,-.894),(xx+.245,1.182,-.837)],.009,'gunmetal',8)
 path_tube(m,[(xx+.042,1.176,-.846),(xx+.42,1.184,-.838)],.007,'seal',8)
# Bumpers, cast grille and actual layered lamps, concave filleted lenses
for z,sgn in [(-2.190,-1),(2.146,1)]:
 roundbox(m,(0,.493,z),(1.77,.125,.141),'chrome',.055,seg=5)
 roundbox(m,(0,.493,z+sgn*.073),(1.717,.047,.040),'seal',.019,seg=4)
 for x in [-.633,.633]:
  roundbox(m,(x,.495,z+sgn*.099),(.094,.147,.10),'black',.034,seg=3)
  roundbox(m,(x,.559,z+sgn*.153),(.071,.055,.012),'chrome',.010,seg=2)
roundbox(m,(0,.788,-2.185),(1.022,.278,.078),'black',.038,seg=4)
for x in np.linspace(-.474,.474,45):
 roundbox(m,(x,.791,-2.235),(.009,.233,.014),'gunmetal',.004,seg=1)
for yy in np.linspace(.685,.889,9):
 roundbox(m,(0,yy,-2.242),(.974,.009,.014),'chrome',.004,seg=1)
for x in [-.730,-.52,.52,.73]:
 y=.834;r=.096 if abs(x)>.60 else .086;z=-2.153 if abs(x)>.60 else -2.189
 revolve(m,(x,y,z),[(0,r+.020),(-.036,r+.018),(-.064,r+.006),(-.072,r-.004),(-.058,r-.01),(-.045,r-.02)],(0,0,1),'chrome',48)
 revolve(m,(x,y,z-.065),[(0,r-.013),(-.018,r-.025),(-.027,r*.55),(-.030,.0005)],(0,0,1),'lamp',48)
 for dx in np.linspace(-r*.77,r*.77,15):
  hh=sqrt(max(0,(r-.014)**2-dx**2));path_tube(m,[(x+dx,y-hh+.004,z-.090),(x+dx,y+hh-.004,z-.090)],.0019,'reflector',5)
for s in [-1,1]:
 x=s*.712
 roundbox(m,(x,.662,-2.182),(.245,.085,.047),'chrome',.035,seg=4)
 roundbox(m,(x,.667,-2.213),(.206,.061,.027),'turn',.016,seg=4)
 for q in np.linspace(x-.086,x+.086,10):roundbox(m,(q,.667,-2.230),(.003,.051,.003),'bronze',.001,seg=1)
 roundbox(m,(s*.644,.817,2.155),(.290,.216,.072),'chrome',.026,seg=3)
 roundbox(m,(s*.644,.851,2.201),(.257,.113,.035),'tail',.016,seg=3)
 roundbox(m,(s*.644,.773,2.201),(.257,.042,.034),'turn',.012,seg=3)
 for q in np.linspace(s*.644-.111,s*.644+.111,15):roundbox(m,(q,.851,2.224),(.005,.09,.005),'red',.002,seg=1)
m.textplate((0,.585,-2.270),.505,.104,'plate')
m.textplate((0,.708,2.200),.505,.104,'plate',(0,0,1))
m.textplate((0,.913,2.175),.35,.046,'badge',(0,0,1));m.textplate((.40,.913,2.161),.22,.041,'badge2',(0,0,1))
# Hood catch and lower cooling intake
roundbox(m,(0,.943,-2.172),(.21,.045,.03),'chrome',.014,seg=3)
roundbox(m,(0,.645,-2.185),(.70,.041,.018),'black',.015,seg=3)
# Cabin. Sculpted dashboard carrier, separate upper hood, veneered instrument plate.
roundbox(m,(0,.997,-.735),(1.567,.257,.447),'plastic',.096,rx(-.03),seg=6)
roundbox(m,(0,1.114,-.764),(1.523,.081,.343),'softdash',.038,rx(-.04),seg=5)
roundbox(m,(0,1.022,-.487),(1.455,.144,.074),'wooddash',.031,seg=4)
roundbox(m,(-.394,1.122,-.617),(.678,.220,.252),'black',.071,seg=6)
roundbox(m,(-.394,1.119,-.487),(.623,.172,.028),'gunmetal',.014,seg=4)
# Brushed inset dashboard, driver dials sit high and visible around steering spokes.
def dial(k,typ,maxn):
 N=768;im=Image.new('RGB',(N,N),'#191f1c');d=ImageDraw.Draw(im);d.ellipse((17,17,N-17,N-17),outline='#a0a297',width=11);d.ellipse((54,54,N-54,N-54),outline='#404943',width=4)
 ctr=N/2;rad=N*.39;fontn=font(48,True)
 # Coordinates on artwork are clockwise from lower-left to lower-right.
 for i in range(61):
  a=math.radians(141-i*282/60);a=-a # image Y downward
  # start near 7:30, through top to 4:30
  a=math.radians(135+i*4.5)
  x=ctr+rad*cos(a);y=ctr+rad*sin(a);l=37 if i%10==0 else (24 if i%5==0 else 13)
  d.line((x,y,ctr+(rad-l)*cos(a),ctr+(rad-l)*sin(a)),fill='#dddcc6',width=7 if i%10==0 else 3)
 for i in range(7):
  a=math.radians(135+i*45);x=ctr+rad*.73*cos(a);y=ctr+rad*.73*sin(a)
  val=int(i*maxn/6)
  d.text((x,y),str(val),font=fontn,fill='#dcdcc7',anchor='mm')
 d.text((ctr,ctr+103),typ,font=font(37,True),fill='#a8bbab',anchor='mm')
 d.rounded_rectangle((ctr-110,ctr+137,ctr+110,ctr+191),radius=8,fill='#d4c8ad')
 d.text((ctr,ctr+164),'062481' if k=='speedface' else 'ЛАДОГА',font=font(32,True),fill='#2b372e',anchor='mm')
 tx(k,im)
dial('speedface','км/ч',120);dial('rpmface','×1000',6)
for x,r,k in [(-.531,.079,'speedface'),(-.342,.073,'rpmface')]:
 c=(x,1.127,-.452)
 revolve(m,c,[(-.014,r+.008),(.004,r+.009),(.014,r+.005),(.017,r-.005)],(0,0,1),'chrome',60)
 ellipse_patch(m,(x,1.127,-.434),r-.008,r-.008,(0,0,1),k,64)
 revolve(m,(x,1.127,-.423),[(0,.012),(.007,.010),(.009,.008)],(0,0,1),'chrome',20)
 # unlit needle is independent asset moved in GDScript
# fuel and water indicator mini gauges
for j,(x,cname) in enumerate([(-.198,'fuelmini'),(-.103,'tempmini')]):
 im=Image.new('RGB',(384,200),'#1c2924');d=ImageDraw.Draw(im)
 d.arc((31,33,353,340),190,350,fill='#cdd1bd',width=8)
 d.text((74,153),'0',font=font(34,True),fill='#cdd1bd',anchor='mm');d.text((312,153),'1' if j==0 else '90',font=font(34,True),fill='#cdd1bd',anchor='mm')
 d.text((192,104),'БАК' if j==0 else '°C',font=font(35,True),fill='#cdd1bd',anchor='mm');tx(cname,im)
 roundbox(m,(x,1.101,-.455),(.092,.066,.028),'chrome',.015,seg=3)
 m.textplate((x,1.101,-.438),.080,.046,cname,(0,0,1))
 path_tube(m,[(x,1.092,-.431),(x+.017,1.121,-.431)],.0024,'needle',6)
for x,col in [(-.172,'tail'),(-.139,'turn'),(-.106,'bulb')]:
 roundbox(m,(x,1.154,-.437),(.021,.013,.008),col,.004,seg=2)
# vents proper fins, radio, heater, tactile controls
for x in [-.711,.105,.305,.657]:
 roundbox(m,(x,1.069,-.468),(.124,.077,.040),'black',.012,seg=3)
 for y in np.linspace(1.043,1.093,6):roundbox(m,(x,y,-.442),(.107,.006,.020),'gunmetal',.002,seg=1)
roundbox(m,(.19,.972,-.467),(.269,.075,.037),'black',.018,seg=3);m.textplate((.19,.975,-.444),.241,.044,'radio',(0,0,1))
for x in [.071,.308]:
 revolve(m,(x,.969,-.431),[(0,.011),(.009,.013),(.018,.012)],(0,0,1),'gunmetal',20)
roundbox(m,(.19,.898,-.454),(.272,.053,.038),'black',.015,seg=3);m.textplate((.19,.9,-.431),.247,.037,'control',(0,0,1))
for x in [-.687,-.056,.386,.421]:
 revolve(m,(x,.974,-.434),[(0,.012),(.014,.014),(.020,.010)],(0,0,1),'black',20)
 roundbox(m,(x,.974,-.410),(.009,.003,.006),'cream',.001,seg=1)
roundbox(m,(.513,1.005,-.458),(.398,.112,.037),'softdash',.022,seg=4)
roundbox(m,(.515,1.015,-.436),(.094,.019,.018),'chrome',.009,seg=2)
roundbox(m,(0,.683,-.035),(.253,.217,.79),'carpet',.071,seg=4)
# transmission boot & knob, handbrake, brake and accelerator
for yy,ww,dd in [(.788,.135,.153),(.807,.105,.12),(.828,.073,.088),(.85,.048,.045)]:
 roundbox(m,(0,yy,-.065),(ww,.025,dd),'rubber',.012,seg=2)
 path_tube(m,[(0,.83,-.064),(.019,.965,-.02),(.018,1.004,.012)],.013,'chrome',12)
roundbox(m,(.018,1.022,.013),(.065,.067,.067),'wooddash',.030,seg=4)
roundbox(m,(.017,1.057,.011),(.037,.005,.033),'chrome',.002,seg=1)
path_tube(m,[(.10,.75,.32),(.10,.82,.19),(.10,.873,.11)],.020,'black',12)
roundbox(m,(.10,.872,.095),(.044,.044,.166),'seal',.020,rx(.5),seg=4)
for x,z,w,h in [(-.58,-.59,.068,.107),(-.44,-.585,.067,.104),(-.30,-.61,.043,.144)]:
 path_tube(m,[(x,.873,z-.12),(x,.771,z-.063),(x,.693,z)],.011,'gunmetal',10)
 roundbox(m,(x,.690,z+.021),(w,h,.019),'black',.009,rx(-.36),seg=3)
 for d in np.linspace(-h*.33,h*.33,5):roundbox(m,(x,.690+d,z+.036-d*.35),(w*.76,.003,.006),'al',.001,seg=1)
# Front seats: cloth centre, molded leather bolsters, piping, stitched channels, rails and adjusters
def seating(x,z,back_width):
 frame=back_width
 for s in [-1,1]:roundbox(m,(x+s*frame*.34,.611,z),(.05,.037,.47),'gunmetal',.013,seg=3)
 roundbox(m,(x,.694,z),(.55,.103,.525),'seatdark',.046,seg=5)
 roundbox(m,(x,.771,z-.028),(.44,.108,.445),'seatpanel',.049,rx(.05),seg=5)
 for s in [-1,1]:
  roundbox(m,(x+s*.237,.796,z-.009),(.132,.137,.482),'leather',.059,rx(.045),seg=5)
  path_tube(m,[(x+s*.174,.817,z-.225),(x+s*.170,.837,z-.175),(x+s*.162,.839,z+.152),(x+s*.176,.827,z+.211)],.0036,'stitch',8)
 for dz in np.linspace(-.178,.16,9):
  path_tube(m,[(x-.174,.824,z+dz),(x,.832,z+dz-.006),(x+.174,.824,z+dz)],.0018,'seatdark',6)
 # sculpted back tilts away from road, side wings and inset panel
 rot=rx(-.15);base=va((x,1.050,z+.264))
 roundbox(m,base,(.56,.471,.131),'leather',.060,rot,seg=5)
 roundbox(m,base+rot@va((0,0,-.076)),(.389,.398,.050),'seatpanel',.024,rot,seg=4)
 for s in [-1,1]:
  roundbox(m,base+rot@va((s*.235,-.015,-.062)),(.112,.438,.149),'leather',.053,rot,seg=5)
  pts=[base+rot@va((s*.171,y,-.105)) for y in np.linspace(-.18,.18,17)];path_tube(m,pts,.003,'stitch',8)
 for yy in np.linspace(-.161,.161,9):
  pts=[base+rot@va((q,yy,-.109)) for q in np.linspace(-.168,.168,11)];path_tube(m,pts,.0019,'seatdark',5)
 for s in [-1,1]:
  m.tube(base+rot@va((s*.083,.216,0)),base+rot@va((s*.083,.319,0)),.011,.011,'chrome',12)
 roundbox(m,base+rot@va((0,.319,0)),(.286,.172,.145),'leather',.066,rot,seg=5)
seating(-.409,.027,.56);seating(.409,.027,.56)
# rear bench, three seating places and detailed luggage mat
roundbox(m,(0,.730,.925),(1.48,.174,.602),'leather',.086,rx(.045),seg=6)
roundbox(m,(0,.810,.933),(1.32,.08,.523),'seatpanel',.034,rx(.045),seg=4)
roundbox(m,(0,1.041,1.22),(1.43,.44,.17),'leather',.074,rx(-.23),seg=6)
for x in [-.465,0,.465]:
 roundbox(m,(x,1.043,1.121),(.43,.354,.047),'seatpanel',.023,rx(-.23),seg=3)
 for yy in np.linspace(.909,1.156,7):path_tube(m,[(x-.17,yy,1.093+(.12*(yy-1.0))),(x+.17,yy,1.093+(.12*(yy-1.0)))],.0023,'seatdark',6)
roundbox(m,(0,.801,1.753),(1.339,.033,.536),'carpet',.009,seg=3)
for z in np.linspace(1.55,1.97,9):roundbox(m,(0,.820,z),(1.24,.006,.010),'gunmetal',.002,seg=1)
# seatbelt coils and buckles, passenger grab handles, cabin light
for s in [-1,1]:
 roundbox(m,(s*.772,.741,.333),(.065,.061,.052),'black',.021,seg=3)
 path_tube(m,[(s*.702,1.496,.29),(s*.757,1.197,.34),(s*.774,.821,.33)],.014,'seatdark',8)
 roundbox(m,(s*.162,.805,.226),(.053,.081,.052),'black',.014,rx(-.40),seg=3)
 roundbox(m,(s*.163,.842,.224),(.035,.021,.036),'red',.006,seg=2)
 for z in [.26,.94]:path_tube(m,[(s*.65,1.52,z-.078),(s*.683,1.48,z-.035),(s*.683,1.48,z+.116),(s*.65,1.52,z+.152)],.012,'headliner',10)
roundbox(m,(0,1.573,.405),(.161,.036,.089),'headliner',.013,seg=3);roundbox(m,(0,1.551,.405),(.092,.015,.069),'bulb',.007,seg=2)
# rear-view mirror geometry & dummy optical surface, separate live viewport attached by game when high quality
path_tube(m,[(0,1.551,-.434),(0,1.476,-.402)],.016,'gunmetal',12)
roundbox(m,(0,1.469,-.378),(.223,.092,.032),'black',.014,seg=4)
roundbox(m,(0,1.469,-.357),(.202,.074,.006),'mirrorglass',.003,seg=3)
# underbody/exhaust (visible low from outside)
path_tube(m,[(-.24,.348,-1.22),(.14,.323,-.54),(.14,.315,1.18),(-.55,.305,1.61),(-.63,.32,2.18)],.026,'iron',12)
roundbox(m,(.13,.321,1.10),(.19,.12,.42),'enginecast',.054,seg=4)
revolve(m,(-.63,.32,2.16),[(0,.041),(.063,.041),(.067,.029)],(0,0,1),'chrome',25)
m.glb('wagon')
# Independent bonnet closes flush with sculpted fenders, smooth crown.
h=Mesh();H=np.array([[-1.19,.74,-.073],[-1.11,.768,-.018],[-.94,.788,.005],[-.55,.81,.026],[-.12,.826,.029],[0,.823,.028]])
ww=PchipInterpolator(H[:,0],H[:,1]);yy=PchipInterpolator(H[:,0],H[:,2]);zz=np.linspace(-1.19,0,44)
def hood(z,t):return va([ww(z)*t,yy(z)+.037*(1-t*t)-.002*cos(t*3.1),z])
for a,b in zip(zz,zz[1:]):
 for c,d in zip(np.linspace(-1,1,29),np.linspace(-1,1,29)[1:]):
  pars=[(a,c),(a,d),(b,d),(b,c)];pp=[hood(z,t) for z,t in pars]
  smoothface(h,pp,'paint',[(t*.10,1.,-.08 if z<-.9 else -.018) for z,t in pars])
  h.face([q-va((0,.034,0)) for q in pp],'paint2',(0,-1,0))
 for s in [-1,1]:
  pa,pb=hood(a,s),hood(b,s);h.face([pa,pb,pb-va((0,.034,0)),pa-va((0,.034,0))],'paint',(s,0,0))
for s in [-1,1]:
 path_tube(h,[hood(z,s*.68)+va((0,.001,0)) for z in zz],.005,'paint2',8)
 for z in [-.97,-.31]:path_tube(h,[hood(z,t)-va((0,.039,0)) for t in np.linspace(-.80,.80,31)],.012,'paint2',8)
h.glb('bonnet')
# Modular 165 R13 radial tyre, tread blocks with chevron channels, shaped dished steel and rim slots.
w=Mesh()
revolve(w,(0,0,0),[(-.108,.228),(-.122,.270),(-.117,.308),(-.099,.333),(-.074,.352),(-.046,.360),(.046,.360),(.074,.352),(.099,.333),(.117,.308),(.122,.270),(.108,.228)],(1,0,0),'rubber',96)
for j in range(76):
 t=j*2*pi/76
 for lane,x in enumerate([-.065,-.022,.022,.065]):
  a=t+(lane-1.5)*.021;ww=.022
  R=.357 if lane in [0,3] else .362
  A=[]
  for xx,th in [(x-ww/2,a-.023),(x-ww/2,a+.023),(x+ww/2,a+.039),(x+ww/2,a-.008)]:
   A.append((xx,R*cos(th),R*sin(th)))
  w.face(A,'tyretread',(0,cos(a),sin(a)))
for s in [-1,1]:
 # multi-curved metal rim, bead/flange/rim centre
 p=[(.105,.241),(.128,.236),(.137,.224),(.137,.217),(.119,.209),(.105,.202),(.100,.177),(.116,.153),(.128,.140),(.133,.101),(.138,.072),(.138,.001)]
 revolve(w,(0,0,0),[(s*a,r) for a,r in (p if s>0 else p[::-1])],(1,0,0),'hub',80)
 revolve(w,(0,0,0),[(s*.126,.235),(s*.139,.233),(s*.143,.223)],(1,0,0),'chrome',84)
 for j in range(12):
  t=j*2*pi/12;x=s*.129;r=.174
  # dark stamped oval recess over raised spoke plane; near actual dish
  pp=[(x+s*.002,(r+.019*cos(q))*cos(t)+.024*sin(q)*(-sin(t)),(r+.019*cos(q))*sin(t)+.024*sin(q)*cos(t)) for q in np.linspace(0,2*pi,20,endpoint=False)]
  w.face(pp,'black',(s,0,0))
 for j in range(4):
  t=j*pi/2+.5;Y=.092*cos(t);Z=.092*sin(t)
  revolve(w,(0,Y,Z),[(s*.136,.023),(s*.147,.021),(s*.157,.014)],(1,0,0),'bolthead',6)
 revolve(w,(0,0,0),[(s*.136,.065),(s*.149,.063),(s*.157,.057),(s*.162,.014)],(1,0,0),'chrome',52)
w.glb('wheel')
# Steering independent pivot; leather-rim torus, three perforated spokes, textured brand centre
sw=Mesh()
revolve(sw,(0,0,0),[(z,.177+r) for z,r in [(-.019,-.002),(-.017,.012),(-.007,.019),(.007,.019),(.017,.012),(.019,-.002),(.016,-.013),(.006,-.019),(-.006,-.019),(-.016,-.013),(-.019,-.002)]],(0,0,1),'seatdark',80)
for a in [0,2*pi/3,4*pi/3]:
 rot=rz(a)
 poly=[rot@va(p) for p in [(-.020,.030,.001),(.020,.030,.001),(.031,.153,-.006),(-.033,.153,-.006)]]
 sw.face(poly,'gunmetal',(0,0,1));path_tube(sw,[(rot@va((-.020,.056,.003))),(rot@va((-.024,.149,-.005)))],.0035,'chrome',8)
 for y in [.080,.106,.133]:revolve(sw,rot@va((0,y,.003)),[(0,.006),(.003,.005)],(0,0,1),'black',12)
roundbox(sw,(0,.0,.017),(.142,.088,.034),'black',.016,seg=4)
signtex('steering_badge','ЛАДОГА','#36443b','#dbddca',(320,110));sw.textplate((0,0,.038),.102,.031,'steering_badge',(0,0,1))
for a in np.linspace(0,2*pi,72,endpoint=False):
 path_tube(sw,[va((.162*cos(a),.162*sin(a),.009)),va((.163*cos(a+.028),.163*sin(a+.028),.011))],.0011,'stitch',5)
sw.glb('steering')
nn=Mesh();nn.face([(-.007,-.009,0),(.008,-.009,0),(.002,.063,0),(-.002,.063,0)],'needle',(0,0,1));revolve(nn,(0,0,.001),[(0,.008),(.004,.009),(.005,.006)],(0,0,1),'gunmetal',22);nn.glb('needle')
# steering column and two stalk controls stored as a separate static mesh to not rotate.
col=Mesh()
path_tube(col,[(-.414,.963,-.56),(-.414,1.055,-.405),(-.414,1.085,-.345)],.042,'gunmetal',24)
for s in [-1,1]:
 path_tube(col,[(-.414+s*.038,1.055,-.424),(-.414+s*.216,1.077,-.391)],.009,'black',12)
 roundbox(col,(-.414+s*.215,1.077,-.390),(.06,.029,.035),'black',.012,seg=3)
col.glb('column')
# Preserve functional spare coordinates. Refine engine; exact old footprints and action sockets.
e=Mesh()
roundbox(e,(0,.080,0),(.441,.148,.566),'enginecast',.035,seg=5)
roundbox(e,(0,.205,0),(.335,.180,.541),'iron',.031,seg=5)
roundbox(e,(0,.344,0),(.369,.098,.565),'enginecast',.029,seg=4)
for x in np.linspace(-.142,.142,7):roundbox(e,(x,.394,0),(.017,.013,.45),'al',.006,seg=2)
for z in [-.195,-.065,.065,.195]:
 path_tube(e,[(-.165,.282,z),(-.261,.269,z),(-.291,.195,z),(-.284,.084,z*.51)],.028,'bronze',12)
 m2=(.102,.388,z);path_tube(e,[m2,(.177,.365,z),(.185,.28,z)],.012,'hose',10)
 for x in [-.22,.22]:revolve(e,(x,.190,z),[(0,.015),(.012,.014)],(0,1,0),'bolthead',6)
revolve(e,(.09,.401,-.03),[(0,.042),(.025,.037),(.029,.032)],(0,1,0),'black',28)
revolve(e,(0,.361,.13),[(0,.091),(.041,.125),(.048,.125),(.060,.105),(.065,.0005)],(0,1,0),'airfilter',48)
for x,y in [(-.102,.181),(.099,.175),(.015,.074)]:
 revolve(e,(x,y,-.273),[(0,.055),(-.025,.051),(-.036,.051)],(0,0,1),'gunmetal',28)
 path_tube(e,[(x+.050*cos(t),y+.050*sin(t),-.310) for t in np.linspace(0,2*pi,40)],.004,'rubber',6)
e.glb('engine')
a=Mesh();roundbox(a,(0,.113,0),(.280,.224,.200),'black',.015,seg=4);roundbox(a,(0,.237,0),(.292,.033,.209),'plastic',.012,seg=3)
for s,k in [(-1,'red'),(1,'al')]:
 revolve(a,(s*.1,.254,0),[(0,.021),(.018,.017),(.020,.015)],(0,1,0),k,24)
for z in [-.043,.043]:
 for x in [-.048,0,.048]:roundbox(a,(x,.260,z),(.033,.014,.026),'iron',.006,seg=2)
a.textplate((0,.121,-.105),.239,.109,'bat');a.glb('battery')
a=Mesh();roundbox(a,(0,.179,0),(.551,.352,.067),'gunmetal',.022,seg=4)
for z in [-.042,.042]:
 for x in np.linspace(-.24,.24,39):roundbox(a,(x,.179,z),(.004,.278,.009),'al',.002,seg=1)
for yy in [.025,.335]:roundbox(a,(0,yy,0),(.556,.055,.101),'black',.018,seg=3)
revolve(a,(.20,.365,0),[(0,.029),(.016,.029),(.020,.024)],(0,1,0),'chrome',32)
path_tube(a,[(-.24,.29,.012),(-.269,.30,.043),(-.289,.30,.085)],.023,'black',12)
a.glb('radiator')
# Original canisters/cargo/tool from first version are retained (their gameplay footprints identical).

