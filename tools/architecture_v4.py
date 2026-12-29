"""Original 1998 rural architecture revision for My Spring Carar.
Rebuilds only district.glb, preserving the original ground, routes and collider data.
All derived material swatches use the already bundled CC0 Poly Haven maps.
Usage: python3 tools/architecture_v4.py (rebuilds art/district.glb).
"""
from workshop import *
import hashlib
from pathlib import Path

A=random.Random(277604)
S=OUT/'scans'
# Recolor real photographed texture scans, preserving their fine detail, normal
# direction and neutral weathering rather than just painting flat RGB walls.
def scan(k,source,tone,rough=.86,metal=0.,size=640,contrast=.70):
    src=Image.open(S/(source+'_albedo.jpg')).convert('RGB').resize((size,size),Image.Resampling.LANCZOS)
    px=np.asarray(src,dtype=np.float32)/255
    gray=px@va([.2126,.7152,.0722]); med=max(.03,np.median(gray))
    shade=np.clip((gray/med-1)*contrast+1,.43,1.43)
    tone=va([int(tone[i:i+2],16)/255 for i in [0,2,4]])
    rgb=np.clip(shade[:,:,None]*tone+(.11*(px-gray[:,:,None])),0,1)
    IMG[k]=png(Image.fromarray(np.uint8(rgb*255),'RGB'))
    normal=Image.open(S/(source+'_normal.jpg')).convert('RGB').resize((size,size),Image.Resampling.BILINEAR)
    IMG[k+'_n']=png(normal)
    mat(k,'ffffff',rough,metal,k)

for k,src,tone,rough,metal,cont in [
    ('house_sage','paintwood','889a83',.91,0,.60),
    ('house_ochre','paintwood','c3aa73',.91,0,.65),
    ('house_blue','paintwood','759ba0',.91,0,.60),
    ('house_gray','paintwood','a4a69a',.91,0,.68),
    ('house_natural','planks','8d7861',.94,0,.78),
    ('house_brick','brick','9f7962',.96,0,.90),
    ('house_plaster','plaster','bdbaa2',.91,0,.68),
    ('worn_trim','paintwood','c6c6ab',.89,0,.72),
    ('green_trim','paintwood','81917e',.86,0,.65),
    ('brown_trim','wood','81705d',.94,0,.67),
    ('shed_side','planks','8b7b68',.94,0,.79),
    ('shed_gable','planks','a09277',.93,0,.83),
    ('shed_door','paintwood','668c7c',.85,0,.73),
    ('shed_post','wood','a08b69',.91,0,.76),
    ('fence_board','wood','938c75',.95,0,.64),
    ('dark_eave','wood','665a49',.95,0,.70),
    ('roof_zinc','roof','828885',.63,.43,.70),
    ('roof_aged','roof','797b70',.72,.38,.88),
    ('roof_rust','roof','9b7861',.82,.33,.84),
    ('roof_olive','roof','6f7a68',.76,.36,.83),
    ('brick_plinth','brick','928774',.94,0,.92),
    ('stone_base','concrete','aaa694',.94,0,.88),
    ('cement_worn','concrete','898579',.91,0,.88),
    ('steel_aged','roof','5d6158',.72,.57,.60),
    ('cut_timbers','wood','9b8060',.95,0,.67),
    ('log_bark','bark','776957',.96,0,.75)
]:
    scan(k,src,tone,rough,metal,size=512 if k not in ('shed_side','shed_gable','shed_door','house_sage','house_blue','house_ochre','house_gray','house_natural','roof_zinc','roof_rust') else 768,contrast=cont)

for k,c,r,m in [
 ('wall_shadow','403b32',.98,0),('old_oil','39382d',.95,0),('old_hinge','55544c',.8,.56),
 ('canvas','bcae91',.96,0),('wirebrown','413b33',.89,0),('insulator','dfd1af',.66,0),
 ('old_enamel','69888b',.48,.21),('old_red','975a46',.78,.23),
 ('tin_gray','999d94',.65,.45),('tin_cream','cbc9ac',.7,.32),('bucket_dark','555b53',.7,.36),
 ('log_ring','896e49',.94,0),('log_cut','c6ad7c',.9,0),('old_glass','657269',.26,.19),
 ('glass_fixture','e7d4a0',.48,.04),('blackened','514b40',.94,0),
 ('woodchip','a49573',.97,0),('paper_card','c0b49b',.92,0),('garden_faded','728760',.88,0)
]:
    mat(k,c,r,m)
mat('lamp_old','e9dbad',.48,0,glow='cbb589')
# Exterior glass is dark, slightly reflective and textured with textile weave
# and soft tree silhouettes, not an emissive image. Original painted texture.
N=512
xx,yy=np.meshgrid(np.arange(N),np.arange(N))
n=noise(117,shape=(N,N))
sky=np.clip(.54-.30*yy/N+.055*n,0,1)
base=np.zeros((N,N,3),float)
for i,t in enumerate([.70,.81,.82]):base[:,:,i]=sky*t
im=Image.fromarray(np.uint8(base*255),'RGB').convert('RGBA')
fol=Image.open(S/'spruce_needle_atlas.png').convert('RGBA')
for i in range(10):
    sz=A.randint(98,220); tree=fol.resize((sz,sz),Image.Resampling.LANCZOS)
    # A muted reflection of branches, blurred through weathered glass.
    alpha=tree.getchannel('A').point(lambda p:int(p*.22))
    tree=Image.new('RGBA',tree.size,(38,60,56,255));tree.putalpha(alpha)
    im.alpha_composite(tree,(A.randint(-100,460),A.randint(190,455)))
rgb=np.asarray(im.convert('RGB'),dtype=float)/255
# faded, unevenly folded linen curtains along sides
for side in [-1,1]:
    p=xx if side==-1 else N-1-xx
    edge=92+18*np.sin(yy*.006+.7*side)+6*np.sin(yy*.025)
    a=np.clip((edge-p)/12,0,1)*.84
    pleat=(.89+.10*np.cos(p*.18+.2*np.sin(yy*.035))+.035*n)
    lace=.965+.035*np.sin(xx*1.65)*np.sin(yy*1.65)
    cloth=pleat[:,:,None]*lace[:,:,None]*va([.64,.62,.52])
    rgb=rgb*(1-a[:,:,None])+cloth*a[:,:,None]
rgb=np.clip(rgb+(.018*n+.01*np.sin(xx*.063+yy*.018))[:,:,None],0,1)
IMG['windowpaint']=png(Image.fromarray(np.uint8(rgb*255),'RGB'))
mat('windowpaint','ffffff',.28,.25,'windowpaint')
# Painted notices drawn from scratch.
signtex('house_num',['УЛ. ЛЕСНАЯ','07'],'#5e716b','#dedbc3',(360,220))
signtex('yard_caution',['ПОСТОРОННИМ','ВХОД ВОСПРЕЩЁН'],'#ccb38d','#5f4933',(350,155))
signtex('fuse_label',['220 В','РУБИЛЬНИК'],'#d6c6a9','#675842',(320,144))
signtex('oil_label',['МАСЛО','М-8'],'#cbb986','#586652',(280,220))
signtex('bench_label',['ИНСТРУМЕНТ','НЕ ВЫНОСИТЬ'],'#c9b991','#4e4b38',(360,170))
signtex('workshop_notice',['ПЕРЕД ВЫЕЗДОМ','ПРОВЕРЬ ДАВЛЕНИЕ'],'#ece0ba','#5a5a43',(460,200))

def styles(cl,ro,x,z):
    if (x,z)==(-10,6): return 'house_sage','roof_rust'
    if (x,z)==(59,-117): return 'house_blue','roof_zinc'
    if (x,z)==(-54,-91): return 'house_plaster','roof_aged'
    v=int(abs(x*17+z*13))%7
    a={'creamwood':['house_ochre','house_gray','house_plaster'],
       'siding':['house_sage','house_blue','house_gray'],
       'blue':['house_blue','house_gray'],
       'brickred':['house_brick'],
       'wood':['house_natural']}[cl]
    return a[v%len(a)], ['roof_aged','roof_rust','roof_zinc','roof_olive'][v%4]

# A horizontally lapped profile, with a pronounced shadowed lower lip. Every
# board is clipped around windows & doors; no collision footprint is changed.
def horizontal(m,lo,hi,y0,y1,normal,depth,k,offset=.032,split=True,style='clap'):
    if hi-lo<.08 or y1-y0<.03:return
    # local axes: for Z-facing walls u=x; for X-facing walls u=z
    a,b=normal[0],normal[2]
    def p(u,y,d):return (a*(depth+d)+abs(b)*u,y,b*(depth+d)+abs(a)*u)
    if style=='log': profile=[(0,-.004),(.10,.024),(.31,.044),(.65,.044),(.91,.018),(1,-.002)]
    else:profile=[(0,.044),(.10,.044),(.18,.029),(.89,.008),(1,.008)]
    # staggering joins every ~2m, plus grain variation from consistent UVs.
    pts=[lo,hi]
    if split and hi-lo>2.6:
        t=lo+A.uniform(1.0,2.4)
        while t<hi-.25:pts.insert(-1,t);t+=A.uniform(1.7,3.0)
    for i in range(len(pts)-1):
        l=pts[i]+(.003 if i else 0);r=pts[i+1]-(.003 if i<len(pts)-2 else 0)
        if r-l<.035:continue
        tint=A.uniform(.89,1.)*(.92 if y0<.55 else 1.)
        for (f,d),(f2,d2) in zip(profile,profile[1:]):
            yl=y0+(y1-y0)*f;yh=y0+(y1-y0)*f2
            m.face([p(l,yl,d+offset),p(r,yl,d+offset),p(r,yh,d2+offset),p(l,yh,d2+offset)],k,normal,
                [(l*.56,-yl*.95),(r*.56,-yl*.95),(r*.56,-yh*.95),(l*.56,-yh*.95)],tint=tint)

def subtract(lo,hi,windows,y0,y1):
    iv=[(lo,hi)]
    for x0,x1,a,b in windows:
        if y1<a or y0>b:continue
        out=[]
        for l,r in iv:
            if x1<=l or x0>=r:out.append((l,r));continue
            if l<x0:out.append((l,x0))
            if r>x1:out.append((x1,r))
        iv=out
    return iv

def wall(m,normal,depth,width,ht,k,openings,gable_rise=0):
    top=ht+.24;step=.195 if k!='house_natural' else .226
    for y in np.arange(.43,top-.004,step):
        y1=min(y+step-.006,top)
        for l,r in subtract(-width/2+.033,width/2-.033,openings,y,y1):
            horizontal(m,l,r,y,y1,normal,depth,k,.007,style='log' if k=='house_natural' else 'clap')
    if gable_rise:
        for y in np.arange(top,top+gable_rise,step):
            y1=min(y+step-.004,top+gable_rise);q=(1-(y1-top)/gable_rise)*width/2
            if q>.035:horizontal(m,-q,q,y,y1,normal,depth,k,.007,style='clap')

def add_window_trim(m,w,l):
    for s in [-1,1]:
        for pos in [-.29,.21]:
            # Late-19th century-inspired simple wooden nalichniki common to
            # old village houses, backed by the already existing window.
            xc=pos*w;z=s*(l/2+.188)
            m.box((xc,2.42,z),(1.32,.113,.11),'worn_trim')
            m.box((xc,2.49,z),(1.10,.038,.12),'brown_trim')
            m.box((xc,1.06,z),(1.28,.08,.115),'brown_trim')
            for x in [xc-.600,xc+.600]:
                m.box((x,1.74,z),(.070,1.28,.087),'green_trim')
                for yy in [1.18,2.31]:
                    m.box((x,yy,z+s*.056),(.097,.066,.015),'worn_trim')
            m.box((xc,1.69,z+s*.043),(.95,.026,.025),'worn_trim')
            # scalloped small head molding, distinct but not ornate
            for j in range(7):
                x=xc+(j-3)*.153
                m.face([(x-.055,2.49,z+s*.067),(x+.055,2.49,z+s*.067),(x,2.53+(j%2)*.025,z+s*.067)],'worn_trim',(0,0,s))
        for pos in [-.25,.25]:
            zz=pos*l;x=s*(w/2+.196)
            for z in [zz-.565,zz+.565]:m.box((x,1.71,z),(.08,1.30,.073),'green_trim')
            m.box((x,2.365,zz),(.112,.101,1.25),'worn_trim')
            m.box((x,1.10,zz),(.13,.080,1.27),'brown_trim')

def house_v4(m,w,l,h,cl,ro,x,z):
    top=h+.24;rise=w*.34;special=(x,z) in [(59,-117),(-54,-91)]
    if cl not in ('house_brick','house_plaster'):
        for s in [-1,1]:
            openings=[(p*w-.64,p*w+.64,1.08,2.44) for p in [-.29,.21]]
            if s==-1:openings.append((-.64,.36,.22,2.43))
            wall(m,(0,0,s),l/2,w,h,cl,openings,rise)
            wall(m,(s,0,0),w/2,l,h,cl,[(p*l-.61,p*l+.61,1.10,2.39) for p in [-.25,.25]])
    # Richly shadowed perimeter foundation: standing on existing slab.
    for s in [-1,1]:
        m.box((s*(w*.5+.086),.24,0),(.09,.31,l+.18),'brick_plinth')
        m.box((0,.24,s*(l*.5+.086)),(w+.18,.31,.09),'brick_plinth')
        # Practical full-length eaves and roofing drip edges, with underside
        # shadow plus individual rafter tails every 65cm. Roof stays original.
        m.box((s*(w*.5+.18),top-.04,0),(.41,.084,l+.63),'dark_eave')
        m.box((s*(w*.5+.347),top-.062,0),(.055,.218,l+.70),'brown_trim')
        for zz in np.arange(-l/2-.24,l/2+.27,.64):
            m.box((s*(w*.5+.15),top-.104,zz),(.39,.085,.077),'shed_post')
        for side in [-1,1]:
            zz=side*(l/2+.354)
            m.beam((0,top+rise+.075,zz),(s*(w/2+.36),top-.04,zz),.083,'dark_eave')
            m.beam((0,top+rise+.127,zz+side*.022),(s*(w/2+.375),top+.015,zz+side*.022),.041,'steel_aged')
        # Downspout and rain splash slab at rear corner.
        m.box((s*(w/2+.30),.145,l/2-.39),(.36,.075,.36),'cement_worn')
    # Gable vent and attic grille - visual focal point beneath roof peak.
    for s in [-1,1]:
        zz=s*(l/2+.075); gcy=top+rise*.53
        m.box((0,gcy,zz),(.56,.64,.04),'wall_shadow')
        for xx in [-.31,.31]:m.box((xx,gcy,zz+s*.025),(.074,.75,.059),'worn_trim')
        for yy in [gcy-.34,gcy+.34]:m.box((0,yy,zz+s*.025),(.60,.071,.06),'worn_trim')
        for yy in np.arange(gcy-.23,gcy+.25,.081):
            m.box((0,yy,zz+s*.047),(.47,.048,.045),'brown_trim',rx(-s*.34))
    add_window_trim(m,w,l)
    # Chimney flashing, rain cap and soot at top; no facade flat planes alone.
    m.box((w*.19,top+2.17,l*.18),(.59,.077,.58),'cement_worn')
    for s in [-1,1]:m.box((w*.19+s*.207,top+2.25,l*.18),(.06,.12,.43),'old_hinge')
    m.box((w*.19,top+2.33,l*.18),(.53,.06,.53),'steel_aged')
    if not special:
        # Simple covered entrance, less deep than one step at rural sites.
        # Avoid occupying the gameplay store/repair stations or road.
        cx=-.14;zz=-l/2-.53
        m.box((cx,.17,zz),(1.76,.21,1.02),'stone_base')
        m.box((cx,.32,zz),(1.79,.10,1.02),'cut_timbers')
        for i in range(7):
            xx=cx-.77+i*.258;m.box((xx,.374,zz),(.23,.021,.98),'brown_trim')
        for a in [-1,1]:
            xx=cx+a*.78
            m.box((xx,1.57,zz-.42),(.10,2.32,.10),'shed_post')
            m.beam((xx,2.39,zz-.42),(xx,2.66,zz+.45),.09,'brown_trim')
            m.beam((xx,1.11,zz-.42),(xx,1.11,zz+.43),.055,'fence_board')
        roofpts=[(cx-.96,2.66,zz+.43),(cx+.96,2.66,zz+.43),(cx+.96,2.39,zz-.64),(cx-.96,2.39,zz-.64)]
        m.face(roofpts,ro,(0,1,0),[(0,0),(1.6,0),(1.6,1),(0,1)])
        m.box((cx,2.385,zz-.65),(1.94,.13,.06),'dark_eave')
        m.beam((cx-.96,2.66,zz+.43),(cx-.96,2.39,zz-.64),.075,'brown_trim')
        m.beam((cx+.96,2.66,zz+.43),(cx+.96,2.39,zz-.64),.075,'brown_trim')
    if (x,z)==(-10,6):
        m.textplate((.72,2.03,-l/2-.10),.28,.18,'house_num')
    # Small corner board seams and steel fixing heads.
    for s in [-1,1]:
        for side in [-1,1]:
            zz=side*(l/2+.084);xx=s*(w/2-.039)
            m.box((xx,1.73,zz),(.13,2.72,.068),'brown_trim')
            m.box((s*(w/2+.086),1.73,side*(l/2-.04)),(.068,2.72,.13),'brown_trim')
            for yy in [.54,1.46,2.59]:
                m.tube((xx,yy,zz+side*.034),(xx,yy,zz+side*.038),.011,.010,'old_hinge',6)

def fence_v4(m,a,b,n,ht,h):
    a=va(a);b=va(b);dv=b-a
    # Uneven sawn posts capped at slightly different heights; selectively
    # broken/missing pales, so this is not a closed new collision object.
    for j in range(n+1):
        x,z=a+dv*j/n;y=h(x,z);s=A.uniform(.95,1.10)
        m.box((x,y+.51*ht*s,z),(.175,ht*s,.175),'fence_board',ry(A.uniform(-.036,.036)))
        m.box((x,y+ht*s+.016,z),(.192,.036,.192),'dark_eave')
    ang=math.atan2(-dv[1],dv[0])
    for j in range(n):
        for f in [.17,.39,.61,.83]:
            if A.random()<.30:continue
            x,z=a+dv*(j+f)/n;y=h(x,z);t=A.uniform(.65,1.02)*ht
            m.box((x,y+t*.49+.045,z),(.083,t,.046),'fence_board',ry(ang)@rz(A.uniform(-.07,.07)),tint=A.uniform(.78,1.))
            # pointed end cap
            rot=ry(ang);p=va((x,y+t+.023,z));q=[p+rot@va(v) for v in [(-.041,0,.023),(.041,0,.023),(0,.074,.023)]]
            m.face(q,'fence_board',rot@va((0,0,1)))

def pile(m,center,nx=5,nrows=4,axis=2):
    cx,cy,cz=center
    for row in range(nrows):
        for i in range(nx-(row//2)):
            r=A.uniform(.104,.153);ln=A.uniform(.44,.67)
            x=cx+(i-(nx-1)*.5)*.255+row*.052;y=cy+.13+row*.22;z=cz+A.uniform(-.035,.035)
            a=va((x,y,z-ln/2));b=va((x+A.uniform(-.018,.018),y+A.uniform(-.018,.022),z+ln/2))
            m.tube(a,b,r,r*A.uniform(.87,1.05),'log_bark',11,tint=A.uniform(.82,1.))
            for s,p in [(-1,a),(1,b)]:
                p=p+va((0,0,s*.003));m.tube(p,p+va((0,0,s*.005)),r*.88,r*.88,'log_cut',13)
                for q in [.36,.63,.79]:
                    path=[p+va((r*q*cos(t),r*q*sin(t),s*.010)) for t in np.linspace(0,2*pi,15)]
                    path_tube(m,path,.0048,'log_ring',5)
                for j in range(3):
                    a=A.random()*2*pi
                    m.beam(p+va((r*.47*cos(a),r*.47*sin(a),s*.011)),p+va((r*.83*cos(a),r*.83*sin(a),s*.011)),.004,'log_ring')
    m.box((cx,cy+.025,cz),(nx*.28,.075,.85),'cut_timbers')

def bench(m,x,y,z,angle=0):
    rt=ry(angle)
    p=va((x,y,z))
    def box(c,d,k):m.box(p+rt@va(c),d,k,rt)
    for a in [-1,1]:
        box((a*.66,.23,0),(.11,.47,.42),'dark_eave')
        box((a*.66,.53,.17),(.08,1.05,.08),'shed_post')
    for t in [-.15,0,.15]:box((0,.47,t),(1.68,.083,.132),'fence_board')
    for yy in [.67,.87]:box((0,yy,.18),(1.55,.127,.067),'fence_board')

def garage_v4(m,loc,clear,tileh,paths):
    loc(0,0)
    # Corrugated roof is now a credible weatherproof shell with wide eaves,
    # dark fascia, visible rafters, front fascia trim and an open rain gutter.
    for s in [-1,1]:
        x=s*4.25
        m.box((x,3.08,0),(.37,.13,10.94),'dark_eave')
        m.box((s*4.42,3.00,0),(.074,.195,10.99),'shed_post')
        for z in np.arange(-5.4,5.48,.62):
            m.box((s*4.18,3.00,z),(.51,.095,.082),'cut_timbers')
        path_tube(m,[(s*4.49,2.94,-5.50),(s*4.49,2.90,0),(s*4.49,2.86,5.49)],.068,'steel_aged',11)
        path_tube(m,[(s*4.49,2.86,5.49),(s*4.38,2.68,5.35),(s*4.29,2.49,5.13),(s*4.29,.42,5.13),(s*4.43,.22,5.32)],.048,'steel_aged',10)
        for z in [-5.37,5.37]:
            s2=-1 if z<0 else 1
            m.beam((0,4.73,z),(s*4.46,3.11,z),.13,'shed_post')
            m.beam((0,4.79,z+.045*s2),(s*4.50,3.17,z+.045*s2),.055,'steel_aged')
        # corner masonry, dark stained skirting, rainscreen lateral boards
        m.box((s*4.08,.22,0),(.13,.33,9.78),'brick_plinth')
        for y in np.arange(.46,2.99,.209):
            horizontal(m,-4.86,4.86,y,min(3.0,y+.200),(s,0,0),4.09,'shed_side',.005)
        # reinforced front posts maintain the original 6.4 m open bay.
        m.box((s*4.075,1.59,-4.985),(.235,3.12,.36),'shed_post')
        m.box((s*4.075,.25,-4.985),(.275,.45,.39),'stone_base')
        m.box((s*4.075,2.89,-4.985),(.275,.20,.39),'shed_post')
        for yy in [.37,1.57,2.70]:
            m.tube((s*4.07,yy,-5.17),(s*4.07,yy,-5.19),.021,.021,'old_hinge',8)
        # painted door leaves weathered by hand with dark edging and braces
        for z in np.arange(-6.48,-4.97,.162):
            m.box((s*3.976,1.49,z),(.035,2.76,.149),'shed_door',tint=A.uniform(.85,1.))
        for yy in [.26,2.78]:
            m.box((s*4.004,yy,-5.72),(.035,.14,1.65),'shed_post')
        m.beam((s*4.015,.35,-6.43),(s*4.015,2.68,-5.01),.070,'dark_eave')
    # Gable boards and a dark lintel under the roof, with legible sign clear.
    for y in np.arange(3.15,4.55,.169):
        y1=min(4.62,y+.161);half=max(0,(4.65-y1)/1.53*4.3)
        if half<.12:continue
        spans=[(-half,half)]
        if y<3.80 and y1>3.22:spans=[(-half,min(-1.09,half)),(max(1.09,-half),half)]
        for a,b in spans:
            if b-a>.1:horizontal(m,a,b,y,y1,(0,0,-1),5.326,'shed_gable',.002)
    m.box((0,3.11,-5.27),(8.64,.20,.23),'shed_post')
    m.box((0,3.00,-5.27),(7.22,.047,.155),'dark_eave')
    m.box((0,3.94,-5.39),(.46,.22,.038),'wall_shadow')
    for x in np.linspace(-.20,.20,6):m.box((x,3.94,-5.418),(.034,.17,.020),'steel_aged',rz(.14))
    # Porch lamp over doorway, wired to an older ceramic junction box.
    m.box((2.86,2.72,-5.20),(.29,.12,.13),'old_hinge')
    m.box((2.86,2.66,-5.30),(.21,.105,.17),'glass_fixture')
    for x in [2.78,2.86,2.94]:
        path_tube(m,[(x,2.72,-5.24),(x,2.62,-5.35),(x,2.60,-5.30)],.008,'old_hinge',6)
    path_tube(m,[(2.86,2.76,-5.19),(3.73,2.76,-5.19),(3.73,2.93,-5.17)],.012,'wirebrown',6)
    # Workshop floor: mottled tyre/grease traces and random hairline
    # shrinkage cracks. These are decals only, keeping floor collision.
    for i in range(17):
        x=A.uniform(-3.85,3.85);z=A.uniform(-4.75,4.75)
        pts=[va((x,.098,z))]
        for j in range(A.randint(3,8)):
            q=pts[-1]+va((A.uniform(-.17,.23),0,A.uniform(.06,.23)))
            if abs(q[0])>3.88 or abs(q[2])>4.9:break
            pts.append(q)
        for p,q in zip(pts,pts[1:]):
            d=unit(q-p);n=va((-d[2],0,d[0]))*.004
            m.face([p-n,p+n,q+n,q-n],'blackened',(0,1,0),tint=.93)
    for x,z,w,l,ag in [(-2.01,-1.47,.72,1.01,.50),(1.06,-2.82,.29,1.80,.05),(-1.02,-2.67,.37,1.48,-.01),(2.28,3.71,.56,.63,.65),(0.52,1.50,1.45,.95,-.2)]:
        flat(m,x,z,.104,w,l,'oilpatch',ag)
    # Electrical panel beside entry, with exposed insulated wiring conduit.
    m.box((3.737,2.16,-3.93),(.18,.46,.39),'steel_aged')
    m.box((3.628,2.16,-3.93),(.04,.40,.34),'old_enamel')
    m.textplate((3.603,2.21,-3.93),.27,.14,'fuse_label',(-1,0,0))
    m.box((3.598,2.035,-3.93),(.035,.08,.14),'old_hinge')
    path_tube(m,[(3.73,2.39,-3.93),(3.73,2.78,-3.93),(3.73,2.78,-2.7),(3.73,2.65,-2.7)],.014,'wirebrown',8)
    for zz in [-3.88,-3.45,-2.95]:m.box((3.717,2.78,zz),(.031,.035,.038),'insulator')
    # Red extinguisher hanging high enough not to obstruct compressor.
    m.tube((3.62,1.15,-3.18),(3.62,1.67,-3.18),.091,.089,'old_red',18)
    m.tube((3.62,1.68,-3.18),(3.62,1.74,-3.18),.046,.044,'old_hinge',12)
    m.box((3.62,1.77,-3.18),(.12,.026,.06),'old_hinge')
    path_tube(m,[(3.64,1.72,-3.15),(3.53,1.69,-3.10),(3.48,1.42,-3.05),(3.56,1.31,-3.08)],.015,'wirebrown',9)
    # Neatly piled cans near the existing shelf/back wall; never occupy the
    # original loose-item coordinates documented in game.gd.
    for x,z,r,hh,k in [(3.40,3.53,.12,.36,'old_enamel'),(3.46,2.06,.096,.29,'tin_cream'),(3.47,3.90,.12,.33,'tin_gray')]:
        y=2.34
        m.tube((x,y,z),(x,y+hh,z),r,r,k,18)
        for gy in [y+.035,y+hh-.030]:m.tube((x,gy,z),(x,gy+.016,z),r+.004,r+.004,'old_hinge',18)
        m.textplate((x-r-.002,y+hh*.57,z),r*1.54,hh*.55,'oil_label',(-1,0,0))
    # Back-wall shelving, peg hooks, coil extension hose, storage boxes.
    m.box((1.90,2.63,4.72),(2.43,.12,.30),'cut_timbers')
    for xx in [.85,2.93]:
        m.beam((xx,2.26,4.82),(xx,2.61,4.60),.055,'steel_aged')
    for i in range(5):
        x=.98+i*.46;r=.105+.02*(i%2);h=.20+.038*(i%3)
        m.tube((x,2.69,4.72),(x,2.69+h,4.72),r,r,'tin_gray' if i%2 else 'tin_cream',14)
        m.tube((x,2.69+h,4.72),(x,2.71+h,4.72),.040,.04,'old_hinge',10)
    m.textplate((-.90,2.38,4.818),.66,.25,'workshop_notice')
    for i in range(4):
        rr=.22-i*.024;path_tube(m,[(2.92+rr*cos(a),1.74+rr*sin(a),4.78-i*.013) for a in np.linspace(0,2*pi,28)],.018,'wirebrown',7)
    path_tube(m,[(2.92,1.53,4.74),(3.03,1.38,4.70),(3.03,1.15,4.70)],.017,'wirebrown',7)
    m.box((2.92,1.95,4.81),(.10,.07,.07),'old_hinge')
    # Under back bench, rustic drawers leave original pickup surface free.
    for xx in [-2.20,-1.38,-.55,.27]:
        m.box((xx,.39,4.35),(.68,.57,.58),'cut_timbers',tint=A.uniform(.84,1.))
        for yy in [.17,.35,.54]:m.box((xx,yy,4.045),(.71,.102,.052),'fence_board')
        m.box((xx,.40,4.006),(.22,.036,.053),'old_hinge')
    m.textplate((-3.75,2.45,.17),.64,.24,'bench_label',(1,0,0))
    # Outdoor stacked wood protected by a small lean-to along the garage
    # far-left side, behind normal driving/player action zones.
    pile(m,(-5.18,.03,2.65),7,5)
    for z in [2.24,3.21]:
        for x in [-6.15,-4.53]:
            m.box((x,.69,z),(.09,1.37,.09),'shed_post')
    m.face([(-6.44,1.55,2.10),(-4.30,1.62,2.10),(-4.30,1.52,3.47),(-6.44,1.44,3.47)],'roof_aged',(0,1,0))
    m.box((-5.38,1.45,3.46),(2.19,.084,.085),'brown_trim')
    # Old bench and planter in safe sideyard, rain barrel by back wall.
    bench(m,5.57,.01,2.1,pi/2)
    m.tube((4.63,.05,4.51),(4.63,.95,4.51),.31,.31,'steel_aged',24)
    for y in [.12,.51,.89]:m.tube((4.63,y,4.51),(4.63,y+.037,4.51),.324,.324,'old_hinge',24)
    m.tube((4.63,.946,4.51),(4.63,.978,4.51),.285,.285,'old_enamel',24)
    clear()
    # Front home yard (beside well-worn wood house) with mail post and
    # garden bench, located in the original fence's sideyard.
    loc(-10,6,-.12)
    bench(m,3.93,.03,1.4,pi/2)
    m.box((-2.25,.78,-4.07),(.10,1.56,.10),'fence_board')
    m.box((-2.25,1.48,-4.07),(.33,.31,.25),'old_enamel')
    m.box((-2.25,1.55,-4.207),(.23,.033,.014),'wall_shadow')
    m.box((-2.25,1.65,-4.07),(.36,.055,.29),'steel_aged')
    clear()
    # Shop steps/real roof edge and crate displays tucked below the canopy.
    loc(59,-117)
    m.box((0,.18,-4.04),(7.3,.24,1.45),'stone_base')
    m.box((0,.335,-4.04),(7.3,.085,1.42),'cut_timbers')
    for i in range(32):
        x=-3.48+i*.224;m.box((x,.383,-4.04),(.205,.014,1.36),'fence_board',tint=A.uniform(.83,1.))
    m.box((0,2.51,-4.70),(7.57,.17,.095),'shed_post')
    m.box((0,2.58,-4.71),(7.63,.04,.14),'steel_aged')
    for x in [-3.44,3.44]:
        m.box((x,.26,-4.47),(.20,.39,.20),'stone_base')
    for x in [-2.75,2.75]:
        for y in [.37,.65]:
            for z in [-4.3,-4.15]:m.box((x,y,z),(.56,.08,.12),'cut_timbers')
    clear()
    # A roadside village house's weathered well and bench, not in roadway.
    for xx,zz in [(30,-113.5),(86,-105.9),(-95,-104.5)]:
        loc(xx,zz,0,y=tileh(xx,zz))
        bench(m,0,.03,0,A.uniform(-.3,.3))
        clear()

# Treat the original district builder as a deterministic recipe. The v4 output
# retains its base geometry, collision footprints, all signs, garage mechanics
# and all road markings. No changes to ground or navigation data.
src=(Path(__file__).parent/'world.py').read_text()
src=src.replace('from art import *','from detail import *\nfrom workshop import *')
src=src.replace("terrain.glb('ground')","# Keep original collision terrain and ground.glb unchanged.")
src=src.replace('loc(x,z,angle);ht=2.8','loc(x,z,angle);ht=2.8\n cl,ro=styles(cl,ro,x,z)')
src=src.replace("clear();sites.append((x,z,max(w,ln)*.8))","decorate_house(sc,w,ln,ht,cl,ro)\n house_v4(sc,w,ln,ht,cl,ro,x,z)\n clear();sites.append((x,z,max(w,ln)*.8))")
src=src.replace("# Garage on three sides", " fence_v4(sc,a,b,n,ht,h)\n# Garage on three sides")
src=src.replace("roofopen(8.7,10.65,3.11,1.53,'rustroof')","roofopen(8.7,10.65,3.11,1.53,'roof_rust')")
src=src.replace("(.18,3.,10),'planks'","(.18,3.,10),'shed_side'").replace("(8.1,3.03,.22),'planks'","(8.1,3.03,.22),'shed_side'").replace("(.76,3,.18),'siding'","(.76,3,.18),'shed_door'").replace("(.13,2.95,1.73),'siding'","(.13,2.95,1.73),'shed_door'")
src=src.replace("sc.glb('district')","decorate_district(sc,loc,clear,tileh,paths)\ngarage_v4(sc,loc,clear,tileh,paths)\nsc.glb('district')")
src=src.split("json.dump(col,")[0]
exec(compile(src,'world.py','exec'))

