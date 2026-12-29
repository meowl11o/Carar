from pathlib import Path
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter
import numpy as np
P=Path(__file__).resolve().parents[1]/'project/art/scans'
r=np.random.default_rng(86452);N=512
f=r.normal(size=(N,N));q=.52*gaussian_filter(f,.68,mode='wrap')+.48*gaussian_filter(f,2.1,mode='wrap');dy,dx=np.gradient(q);v=np.stack([-dx*.45,dy*.45,np.ones_like(dx)],-1);v/=np.linalg.norm(v,axis=-1,keepdims=True)
Image.fromarray(np.uint8(np.clip(v*.5+.5,0,1)*255),'RGB').save(P/'micro_normal.png')
# Original birch bark processed from the CC0 bark scan, irregular lenticel strips, white cork.
b=np.asarray(Image.open(P/'bark_albedo.jpg').convert('RGB').resize((1024,1024)),dtype=np.float32).mean(2)/255.
N=1024;x,y=np.meshgrid(np.arange(N),np.arange(N));n=r.normal(size=(N,N));q=gaussian_filter(n,7,mode='wrap');q/=q.std()+.001
lent=np.zeros((N,N),np.float32)
for j in range(310):
 cx=r.integers(0,N);cy=r.integers(0,N);a=r.uniform(12,75);d=r.uniform(1,6)
 dx=(x-cx+N/2)%N-N/2;dy=(y-cy+N/2)%N-N/2
 lens=np.exp(-((dx/a)**4+(dy/d)**2))
 lent=np.maximum(lent,lens*r.uniform(.22,.65))
base=np.clip(.76+(b-.49)*.31+q*.029-lent,0,1);out=np.stack([base,base*.977,base*.913],-1)
Image.fromarray(np.uint8(out*255),'RGB').save(P/'birch_albedo.jpg',quality=92)

