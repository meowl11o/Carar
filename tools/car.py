from art import *
signtex('plate',['К 062 АС   48'],'#ede6c6','#17272b',(384,84))
signtex('badge','Л А Д О Г А','#263f40','#dddac3',(360,84))
signtex('dash','20    40    60    80    100','#292b26','#ead9a2',(430,116),sub='КМ / Ч      БЕНЗИН       МАСЛО')
signtex('bat','ВОЛЬТ   62','#27352f','#eac64f',(260,110),sub='12 V   /   62 А·ч')
signtex('oil','МАСЛО','#d4b264','#232e2e',(150,160),sub='15 W 40')
signtex('fuel','БЕНЗИН','#a64b37','#ead6a1',(160,160),sub='5 Л')
signtex('cool','ТОСОЛ','#487686','#efde9e',(150,160),sub='2 Л')
# build body sections from cross profiles x,y at z cuts
def loft(m,rows,k):
 rings=[np.array([[x,y,z] for x,y in a]) for z,a in rows]
 cen=va([0,.88,0])
 for ring in [rings[0],rings[-1]]:m.face(ring,k,(0,0,-1 if ring is rings[0] else 1))
 for f,t in zip(rings,rings[1:]):
  for j in range(len(f)):
   if k=='paint' and j==3 and t[0,2]<=-.9:continue
   n=(j+1)%len(f);q=[f[j],f[n],t[n],t[j]];norm=va(q).mean(axis=0)-cen;norm[2]=0;m.face(q,k,norm)
def section(w,b,t):return [(-w*.86,b),(-w,b+.12),(-w,t-.07),(-w*.95,t),(w*.95,t),(w,t-.07),(w,b+.12),(w*.86,b)]
m=Mesh()
# Stamped steel bodyshell, real open front/rear wheel arches and engine bay.
frames=[(-2.16,.75,.9),(-2.03,.86,.98),(-1.5,.89,.98),(-.91,.90,1.04),(.8,.9,1.04),(1.85,.88,1.02),(2.07,.83,.94)]
zz=np.unique(list(x[0] for x in frames)+[z+.417*cos(i*pi/16) for z in [-1.34,1.36] for i in range(17)])
rows=[]
for z in zz:
 w=np.interp(z,[q[0] for q in frames],[q[1] for q in frames]);hi=np.interp(z,[q[0] for q in frames],[q[2] for q in frames]);d=min(abs(z+1.34),abs(z-1.36))
 low=.397+sqrt(max(0,.417**2-d**2)) if d<.417 else .37
 rows.append((z,w,hi,low))
for (a,w,h,l),(b,v,j,n) in zip(rows,rows[1:]):
 for s in [-1,1]:
  m.face([(s*w,l,a),(s*v,n,b),(s*v,j-.052,b),(s*w,h-.052,a)],'paint',(s,0,0))
  m.face([(s*w,h-.052,a),(s*v,j-.052,b),(s*v*.95,j,b),(s*w*.95,h,a)],'paint',(s,.48,0))
  if l>.399 or n>.399:
   m.face([(s*w,l,a),(s*v,n,b),(s*.62,n,b),(s*.62,l,a)],'rubber',(0,-1,0))
   m.face([(s*.62,.36,a),(s*.62,.36,b),(s*.62,n,b),(s*.62,l,a)],'tar',(s,0,0))
 if a>=-.911: # rear deck/cabin floor is below the window, not a solid block at the driver's elbows
  top=.68 if a<1.53 else min(h-.07,.92)
  m.face([(-w*.93,top,a),(-v*.93,top,b),(v*.93,top,b),(w*.93,top,a)],'tar',(0,1,0))
for z,w,h,l in [rows[0],rows[-1]]:m.face([(x,y,z) for x,y in section(w,.36,h)],'paint',(0,0,-1 if z<0 else 1))
m.box((0,.456,-1.43),(1.40,.07,1.19),'tar');m.box((0,.74,-.94),(1.55,.48,.07),'iron')
for s in [-1,1]:m.box((s*.74,.914,-1.50),(.12,.10,1.04),'paint2')
m.tube((-.71,.397,-1.34),(-.868,.397,-1.34),.097,.097,'iron',20);m.tube((-.859,.397,-1.34),(-.877,.397,-1.34),.170,.17,'iron',32)
for t in range(4):
 ang=t*pi*.5;m.tube((-.877,.397+.09*cos(ang),-1.34+.09*sin(ang)),(-.913,.397+.09*cos(ang),-1.34+.09*sin(ang)),.017,.017,'al',8)
# hood is a separate openable part: lower body remains when bonnet open; engine visible above centre bulk
for side in [-1,1]:
 s=side
 m.box((s*.85,.525,0),(.07,.16,1.82),'paint2')
 m.box((s*.893,.78,.02),(.018,.035,3.84),'chrome')
 m.box((s*.906,.827,.02),(.018,.038,3.87),'rubber')
 # window surround and doors, 3 windows
 m.beam((s*.875,1.04,-.96),(s*.692,1.57,-.48),.064,'paint')
 m.beam((s*.875,1.04,1.86),(s*.692,1.55,1.63),.075,'paint')
 for z in [.26,1.03]:
  m.beam((s*.867,1.04,z),(s*.705,1.57,z),.062,'paint')
 for z1,z2,z3,z4 in [(-.91,.225,-.45,.225),(.295,.995,.295,.995),(1.065,1.8,1.065,1.58)]:
  m.face([(s*.86,1.065,z1),(s*.86,1.065,z2),(s*.70,1.544,z4),(s*.70,1.544,z3)],'glass',(s,0,0))
 m.beam((s*.881,1.04,-.945),(s*.881,1.04,1.84),.038,'chrome')
 for z in [.25,1.04]:
  m.beam((s*.896,.52,z),(s*.896,1.025,z),.015,'tar')
  m.box((s*.9,.965,z-.13),(.044,.045,.19),'chrome')
 for z in [-1.34,1.36]:
  # arch/lip outline raised around tyre
  for i in range(10):
   t=pi*i/10;v=pi*(i+1)/10
   m.beam((s*.906,.41+.40*sin(t),z+.40*cos(t)),(s*.906,.41+.40*sin(v),z+.40*cos(v)),.032,'chrome')
 # mirror
 m.beam((s*.85,1.03,-.74),(s*1.01,1.13,-.7),.033,'al');m.box((s*1.03,1.145,-.69),(.18,.12,.08),'paint2');m.box((s*1.03,1.145,-.64),(.14,.08,.008),'chrome')
# windscreen and rear glass
m.face([(-.84,1.07,-.95),(.84,1.07,-.95),(.682,1.547,-.476),(-.682,1.547,-.476)],'glass',(0,.4,-1))
m.face([(-.84,1.06,1.86),(.84,1.06,1.86),(.687,1.531,1.64),(-.687,1.531,1.64)],'glass',(0,.3,1))
loft(m,[(z,section(w,1.54,1.62)) for z,w in [(-.50,.68),(-.39,.718),(1.52,.715),(1.67,.674)]],'ivory')
for s in [-1,1]:
 m.beam((s*.705,1.57,-.5),(s*.705,1.57,1.66),.033,'chrome')
 for z in [-.04,1.16]:m.box((s*.55,1.688,z),(.078,.13,.115),'rubber')
 m.box((s*.57,1.76,.55),(.035,.035,1.72),'chrome')
for z in [0,.5,1.15]:m.box((0,1.755,z),(1.17,.029,.045),'chrome')
# bumpers, front grille/frame & twin lamps
for z in [-2.18,2.095]:
 m.box((0,.50,z),(1.80,.139,.118),'chrome');m.box((0,.505,z+(.062 if z>0 else -.062)),(1.75,.043,.018),'rubber')
for s in [-1,1]:
 for x in [.53,.72]:
  m.tube((s*x,.826,-2.14),(s*x,.826,-2.211),.105,.105,'chrome',18)
  m.tube((s*x,.826,-2.211),(s*x,.826,-2.216),.083,.081,'lamp',18)
 m.box((s*.757,.647,-2.158),(.155,.063,.034),'turn')
 m.box((s*.682,.803,2.078),(.285,.18,.039),'chrome')
 m.box((s*.68,.835,2.103),(.255,.08,.024),'tail');m.box((s*.68,.757,2.102),(.25,.05,.024),'turn')
m.box((0,.798,-2.177),(.88,.274,.035),'rubber')
for y in [.705,.755,.806,.855,.907]:m.box((0,y,-2.204),(.86,.016,.018),'chrome')
m.textplate((0,.532,-2.251),.54,.12,'plate');m.textplate((0,.714,2.102),.55,.12,'plate',(0,0,1))
m.textplate((.41,.917,2.10),.28,.058,'badge',(0,0,1))
# detailed cockpit
m.box((0,1.032,-.71),(1.58,.22,.46),'plastic');m.box((-.4,1.135,-.665),(.55,.14,.12),'black');m.textplate((-.4,1.134,-.60),.46,.098,'dash',(0,0,1))
for x in [-.65,.18,.57]:m.box((x,1.036,-.465),(.15,.06,.02),'black')
for z in [0,.81]:
 for x in [-.408,.408]:
  m.box((x,.737,z),(.57,.16,.51),'seat')
  m.box((x,1.02,z+.23),(.57,.49,.115),'seat',rx(-.12));m.box((x,1.34,z+.23),(.27,.18,.13),'seat')
  for xx in [-.18,0,.18]:m.box((x+xx,1.02,z+.164),(.014,.40,.015),'mud',rx(-.12))
# wheel in plane XY before tilting; stalks
C=va([-.405,1.12,-.33]);rr=.165
for j in range(20):
 t=j*pi/10;v=(j+1)*pi/10;m.beam(C+va((rr*cos(t),rr*sin(t),-.04*sin(t))),C+va((rr*cos(v),rr*sin(v),-.04*sin(v))),.023,'black')
for j in [0,2.3,4.2]:m.beam(C,C+va((rr*cos(j),rr*sin(j),0)),.023,'al')
# Dash in real geometry: two dark dials, bezels, painted ticks and needles facing the driver.
for x,r in [(-.484,.072),(-.321,.064)]:
 m.tube((x,1.151,-.594),(x,1.151,-.587),r+.004,r+.004,'chrome',30)
 m.tube((x,1.151,-.586),(x,1.151,-.579),r,r,'black',30)
 for aa in np.linspace(-.71,3.7,12):
  m.beam((x+cos(aa)*r*.77,1.151+sin(aa)*r*.77,-.575),(x+cos(aa)*r*.92,1.151+sin(aa)*r*.92,-.575),.004,'cream')
 m.beam((x,1.151,-.569),(x-r*.64,1.151-r*.33,-.569),.0045,'turn')
m.tube((-.405,1.10,-.62),C,.035,.035,'black');m.box((0,.68,-.08),(.20,.24,.55),'rubber');m.beam((0,.77,-.14),(0,1.0,-.1),.023,'al');m.box((0,1.016,-.1),(.063,.06,.063),'black')
m.tube((-.63,.32,1.59),(-.63,.32,2.19),.047,.047,'al',12);m.glb('wagon')
h=Mesh()
hoodR=[(-1.19,.757,-.070),(-1.03,.788,-.023),(-.54,.816,.019),(-.065,.826,.029),(0,.822,.026)]
for (za,wa,ya),(zb,wb,yb) in zip(hoodR,hoodR[1:]):
 for s in [-1,1]:
  h.face([(s*wa,ya-.013,za),(0,ya+.012,za),(0,yb+.012,zb),(s*wb,yb-.013,zb)],'paint',(0,1,0))
  h.face([(s*wa,ya-.050,za),(s*wa,ya-.013,za),(s*wb,yb-.013,zb),(s*wb,yb-.050,zb)],'paint',(s,0,0))
  h.face([(s*wa,ya-.050,za),(0,ya-.020,za),(0,yb-.020,zb),(s*wb,yb-.050,zb)],'paint2',(0,-1,0))
for z,ww,yy in [hoodR[0],hoodR[-1]]:h.face([(-ww,yy-.05,z),(ww,yy-.05,z),(ww,yy-.013,z),(0,yy+.012,z),(-ww,yy-.013,z)],'paint',(0,0,-1 if z<0 else 1))
for s in [-1,1]:
 for (za,wa,ya),(zb,wb,yb) in zip(hoodR,hoodR[1:]):h.beam((s*wa*.72,ya-.002,za),(s*wb*.72,yb-.002,zb),.012,'paint2')
h.glb('bonnet')
wh=Mesh()
for x,r,k in [(-.09,.323,'rubber'),(-.067,.358,'rubber'),(.066,.358,'rubber'),(.091,.326,'rubber')]:pass
for a,b,r,t in [(-.103,-.084,.296,.343),(-.084,-.067,.343,.355),(-.067,.067,.355,.355),(.067,.084,.355,.343),(.084,.103,.343,.296)]:wh.tube((a,0,0),(b,0,0),r,t,'rubber',30)
for s in [-1,1]:
 wh.tube((s*.102,0,0),(s*.116,0,0),.224,.216,'al',32);wh.tube((s*.116,0,0),(s*.126,0,0),.171,.15,'hub',24)
 for j in range(12):
  t=j*2*pi/12;wh.tube((s*.114,.187*cos(t),.187*sin(t)),(s*.12,.187*cos(t),.187*sin(t)),.02,.024,'black',8)
 for j in range(4):
  t=j*pi/2+.5;wh.tube((s*.126,.092*cos(t),.092*sin(t)),(s*.143,.092*cos(t),.092*sin(t)),.025,.022,'iron',6)
wh.glb('wheel')
e=Mesh();e.box((0,.08,0),(.44,.16,.56),'iron');e.box((0,.23,0),(.32,.23,.55),'al');e.box((0,.37,0),(.37,.1,.59),'teal')
for z in [-.195,-.065,.065,.195]:
 e.tube((-.19,.28,z),(-.29,.21,z),.032,.036,'bronze');e.tube((-.29,.21,z),(-.29,.12,z+.03),.037,.033,'bronze')
 e.tube((.1,.401,z),(.13,.46,z),.015,.014,'dark')
e.tube((0,.365,-.1),(0,.48,-.1),.12,.15,'rubber',18)
e.glb('engine')
a=Mesh();a.box((0,.112,0),(.28,.225,.20),'plastic');a.box((0,.238,0),(.29,.037,.206),'black')
for s,k in [(-1,'red'),(1,'al')]:a.tube((s*.094,.252,0),(s*.094,.277,0),.024,.02,k,12)
a.textplate((0,.12,-.101),.24,.104,'bat');a.glb('battery')
a=Mesh();a.box((0,.18,0),(.55,.36,.065),'iron')
for x in np.linspace(-.24,.24,27):a.box((x,.18,-.038),(.008,.292,.012),'al')
for y in [.025,.335]:a.box((0,y,0),(.55,.05,.093),'plastic')
a.tube((.18,.358,0),(.18,.383,0),.032,.032,'chrome',12);a.glb('radiator')
for key,k in [('oil','yellow'),('fuel','red'),('cool','blue')]:
 a=Mesh();a.box((0,.18,0),(.27,.35,.15),k);a.box((-.048,.368,0),(.145,.033,.08),k)
 a.tube((.075,.36,0),(.075,.39,0),.044,.044,'black',12);a.textplate((0,.18,-.077),.195,.19,key);a.glb(key)
a=Mesh();a.box((0,.15,0),(.72,.30,.48),'wood')
for x in [-.27,.27]:
 for z in [-.249,.249]:a.box((x,.15,z),(.06,.32,.022),'creamwood')
for y in [.04,.15,.265]:a.box((0,y,-.254),(.69,.018,.012),'mud')
signtex('cargo','П О Ч Т А','#f1dcab','#4c5049',(264,94));a.textplate((0,.17,-.264),.28,.10,'cargo');a.glb('crate')
a=Mesh();a.box((0,.018,0),(.042,.035,.22),'al');a.tube((0,.01,-.12),(0,.034,-.12),.046,.043,'al',8);a.box((0,.026,-.162),(.033,.039,.037),'dark');a.glb('spanner')

