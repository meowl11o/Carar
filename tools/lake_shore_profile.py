"""Exact shoreline profile for lake ice in My Spring Carar v0.7.
Uses the original indexed collision terrain's 2m sample grid. No geometry changes.
Usage: python3 tools/lake_shore_profile.py road_height_v5.json lake_shore_v7.png
R = depth/4m, G = distance to actual shore/15m, B/A = deterministic thaw noise.
"""
import json,sys,pathlib
import numpy as np
from scipy.ndimage import distance_transform_edt,gaussian_filter
from PIL import Image
src,dst=map(pathlib.Path,sys.argv[1:]);d=json.loads(src.read_text());n=1024
# Pixel centres are aligned to the actual 103 x 91 water-quad extents.
x=40.5+(np.arange(n)+.5)*103/n;z=-39.5+(np.arange(n)+.5)*91/n
X,Z=np.meshgrid(x,z);xx=np.clip((X-d['x0'])/d['step'],0,d['nx']-1);zz=np.clip((Z-d['z0'])/d['step'],0,d['nz']-1)
i=np.minimum(xx.astype(int),d['nx']-2);j=np.minimum(zz.astype(int),d['nz']-2);u=xx-i;v=zz-j;H=np.asarray(d['height']).reshape(d['nz'],d['nx'])
a,b,c,dd=H[j,i],H[j+1,i],H[j+1,i+1],H[j,i+1]
y=np.where(v>=u,(1-v)*a+(v-u)*b+u*c,(1-u)*a+v*c+(u-v)*dd)
water=y<-1.98
depth=np.maximum(0,-1.98-y)
dist=distance_transform_edt(water,sampling=(91/n,103/n))
rng=np.random.default_rng(72810);noise=rng.normal(size=water.shape)
def normalized(sig):
 v=gaussian_filter(noise,sig,mode='reflect')
 return np.clip(.5+.18*(v-v.mean())/(v.std()+1.e-9),0.,1.)
macro=normalized(43);micro=normalized(8.5)
arr=np.stack([np.clip(depth/4,0,1),np.clip(dist/15,0,1),macro,micro],-1)
Image.fromarray(np.uint8(arr*255+.5),'RGBA').save(dst,optimize=True)
print('Profile:',n,'x',n,'shore pixels',int(water.sum()),'depth m',float(depth.max()),'max shore distance m',float(dist.max()))
