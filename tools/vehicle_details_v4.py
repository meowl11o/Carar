"""Generate v0.4's original additive wagon detailing.

Runs the original v0.2 analytic geometry generator unchanged in memory, intercepting
only wagon and bonnet output to append small visual features. Other modular part
files, wheel pivots, geometry, interactions and physics are preserved byte-for-byte.
"""
from pathlib import Path
from detail import *
ROOT=Path(__file__).resolve().parents[1]
src=ROOT/'tools'/'car_v2.py'
original=Mesh.glb
ns={'__name__':'__main__','__file__':str(src)}

def detail_wagon(m):
    # Low, quiet pressed body seams and small body fittings.
    side=ns['side']
    for s in (-1,1):
        for z in (-.96,1.87):
            pts=[side(z,u,s)+va((s*.004,0,0)) for u in np.linspace(.035,.94,20)]
            path_tube(m,pts,.0028,'seal',6)
        # Rubber mudflaps over the vehicle's existing wheel envelope.
        for z in (-.89,1.81):
            roundbox(m,(s*.877,.29,z),(.234,.246,.024),'rubber',.01,rx(-.08),seg=2)
            for x in (s*.79,s*.95):
                m.tube((x,.391,z-.016),(x,.391,z+.016),.007,.007,'bolthead',8)
        # Small front-fender amber repeater with translucent moulded ribs.
        z=-1.05;y=.78;x=s*(ns['fw'](z)+.018)
        roundbox(m,(x,y,z),(.025,.050,.100),'seal',.013,seg=3)
        roundbox(m,(x+s*.011,y,z),(.024,.037,.081),'turn',.010,seg=3)
        for q in np.linspace(-.029,.029,6):
            roundbox(m,(x+s*.024,y,z+q),(.002,.026,.0026),'bronze',.001,seg=1)
        # Roof rack actual fasteners; washer screws and rear reflectors.
        for zz in (-.036,1.17):
            m.tube((s*.53,1.719,zz),(s*.53,1.731,zz),.007,.007,'gunmetal',8)
        for x in (s*.215,s*.242):
            m.tube((x,.585,-2.269),(x,.585,-2.275),.0032,.0032,'bolthead',8)
            m.tube((x,.708,2.2),(x,.708,2.206),.0032,.0032,'bolthead',8)
        # Under door rocker chrome edge, broken by the wheel arches.
        path_tube(m,[(s*.835,.415,z) for z in np.linspace(-.85,.88,24)],.0065,'gunmetal',8)

    # Rear wiper for a practical estate, and hatch weather seal.
    m.tube((-.30,1.101,1.881),(-.30,1.101,1.897),.022,.022,'seal',14)
    path_tube(m,[(-.30,1.101,1.898),(-.08,1.178,1.855),(.21,1.25,1.815)],.0073,'gunmetal',10)
    path_tube(m,[(-.20,1.215,1.831),(.33,1.269,1.802)],.0053,'rubber',8)
    roundbox(m,(0,.926,2.193),(.09,.035,.021),'chrome',.007,seg=2)
    for x in (-.012,.012):m.tube((x,.926,2.206),(x,.926,2.208),.003,.003,'black',8)
    # A thin rubber bump strip and step at the rear hatch protects painted load lip.
    roundbox(m,(0,.799,1.991),(1.13,.026,.046),'rubber',.007,seg=2)
    for x in np.linspace(-.49,.49,18):
        roundbox(m,(x,.812,1.99),(.013,.0035,.032),'gunmetal',.001,seg=1)

    # Recessed defroster slots, real dashboard fixture.
    for x in (-.44,.44):
        roundbox(m,(x,1.158,-.829),(.31,.007,.048),'black',.006,seg=2)
        for z in (-.84,-.829,-.817):
            roundbox(m,(x,1.163,z),(.284,.004,.004),'gunmetal',.001,seg=1)
    # Molded floor mats with a perimeter and shallow transverse ribs. They are
    # decorative only, and remain below all original pedal and seat clearances.
    for x in (-.415,.415):
        roundbox(m,(x,.589,-.285),(.45,.019,.585),'rubber',.009,seg=3)
        for z in np.linspace(-.53,-.043,15):
            roundbox(m,(x,.601,z),(.397,.0038,.012),'seal',.0015,seg=1)
        for s in (-1,1):
            roundbox(m,(x+s*.209,.602,-.285),(.008,.010,.535),'seal',.003,seg=2)
        for z in (-.56,-.01):
            roundbox(m,(x,.602,z),(.424,.009,.011),'seal',.003,seg=2)
    # Small factory data sticker on the closed passenger-side glovebox frame.
    signtex('manualsticker','КОНТРОЛЬ  ОТК','#92907c','#2b302b',(216,62),sub='БЕРЕГОВО  •  1998')
    m.textplate((.626,.970,-.433),.078,.022,'manualsticker',(0,0,1))
    # A tiny old instruction book lying on the passenger seat, original typography.
    im=Image.new('RGB',(512,684),'#516470');d=ImageDraw.Draw(im)
    d.rectangle((19,19,492,664),outline='#a5a18e',width=3)
    d.line((36,117,474,117),fill='#b9b29a',width=2)
    d.text((256,74),'ЛАДОГА',font=font(62,True),fill='#e2dbc4',anchor='mm')
    d.text((256,159),'1300 ТУРИСТ',font=font(31,True),fill='#c0ba9e',anchor='mm')
    for j in range(4):
        d.line((70,225+j*13,442,225+j*13),fill='#69777a',width=2)
    d.rounded_rectangle((94,285,418,402),radius=12,outline='#c8c0a3',width=3)
    # Original simple diagram, no borrowed logo or manufacturer image.
    d.line([(123,365),(135,335),(220,330),(247,303),(328,303),(344,333),(393,341),(403,365),(123,365)],fill='#c7bfa1',width=4)
    d.ellipse((154,343,204,393),outline='#c7bfa1',width=4);d.ellipse((333,343,383,393),outline='#c7bfa1',width=4)
    d.text((256,472),'РУКОВОДСТВО',font=font(34,True),fill='#ded7bd',anchor='mm')
    d.text((256,514),'ПО УХОДУ И РЕМОНТУ',font=font(21),fill='#ded7bd',anchor='mm')
    d.text((256,607),'Издание 1998',font=font(25),fill='#c9c1a8',anchor='mm')
    tx('ownersguide',im)
    cx=.408;cz=.063;angle=.20;R=ry(angle)
    c=np.array([cx,.843,cz])
    roundbox(m,c,(.145,.017,.20),'paper',.003,R,seg=2)
    roundbox(m,c+va((0,-.010,0)),(.150,.003,.205),'blue',.001,R,seg=1)
    # Cover faces use deliberate orientation so letters are legible from cabin.
    corners=[c+R@va((x,.010,z)) for x,z in [(-.075,.102),(.075,.102),(.075,-.102),(-.075,-.102)]]
    m.face(corners,'ownersguide',(0,1,0),[(0,1),(1,1),(1,0),(0,0)])
    # Folded paper peeking from glovebox/door pocket.
    roundbox(m,(.693,.705,-.21),(.016,.052,.171),'paper',.004,seg=2)

def detail_bonnet(m):
    # Washer nozzles on the original bonnet's independent pivot.
    for x in (-.37,.37):
        roundbox(m,(x,.074,-.105),(.028,.014,.025),'seal',.005,seg=2)
        m.tube((x,.078,-.097),(x,.078,-.09),.0025,.0025,'gunmetal',8)

def export(m,name):
    if name=='wagon':
        detail_wagon(m)
    elif name=='bonnet':
        detail_bonnet(m)
    else:
        return
    original(m,name)
Mesh.glb=export
try:
    exec(compile(src.read_text(),str(src),'exec'),ns)
finally:
    Mesh.glb=original
