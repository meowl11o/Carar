"""Small non-colliding snowbank drift with irregular lip and embedded skirt."""
from art import *
R=random.Random(1376);m=Mesh()
mat("snow_drift07","d9dcd8",.91)
# Elliptical bank. Several irregular rings with decaying height towards edges.
N=28
ring_noise=[R.uniform(.84,1.17) for _ in range(N)]
rings=[]
for r,h in [(1.,-.12),(.86,.018),(.68,.090),(.39,.141),(.11,.155)]:
 ring=[]
 for i in range(N):
  a=i*2*pi/N;rad=ring_noise[i]*(1+.045*sin(a*3+1.1))
  x=cos(a)*r*1.08*rad;z=sin(a)*r*.58*rad
  y=h+.025*sin(a*2.7+.3)*r+.014*cos(a*7.1)*r
  ring.append(va([x,y,z]))
 rings.append(ring)
for i in range(len(rings)-1):
 for j in range(N):
  jj=(j+1)%N
  m.face([rings[i][j],rings[i][jj],rings[i+1][jj],rings[i+1][j]],"snow_drift07",(0,1,0),tint=.94+.055*R.random())
m.face(rings[-1],"snow_drift07",(0,1,0))
m.glb("meadowSnow")
