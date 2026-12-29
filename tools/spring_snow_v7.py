"""Generate original early-spring material maps and spatial coverage.
Usage: python spring_snow_v7.py /path/to/old/project /path/to/output/patch
Reads only the previous road/forest masks and immutable 2m height grid. All new
material textures are original deterministic procedural surface synthesis.
"""
from pathlib import Path
import math,json,sys,hashlib
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);ART=OUT/'art';SCANS=ART/'scans';SCANS.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(19980322)
W,H=1536,1162
x=(np.arange(W,dtype=np.float32)+.5)/W*402-200
z=(np.arange(H,dtype=np.float32)+.5)/H*304-204
X,Z=np.meshgrid(x,z)
def smooth(v,a,b):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def field_noise(w,h):
 a=rng.standard_normal((h,w)).astype(np.float32)
 a=np.array(Image.fromarray(a,'F').resize((W,H),Image.Resampling.BICUBIC))
 return np.tanh((a-a.mean())/(a.std()+1.e-6)*.9)
def read_mask(name):
 return np.stack([np.asarray(ch.resize((W,H),Image.Resampling.BILINEAR),np.float32) for ch in Image.open(BASE/'art'/name).convert('RGBA').split()],axis=2)/255
rd=read_mask('road_material_mask.png');ec=read_mask('landscape_mask.png')
r=json.loads((BASE/'art'/'road_height_v5.json').read_text());hg=np.array(r['height'],np.float32).reshape(r['nz'],r['nx'])
u=np.clip((X-r['x0'])/r['step'],0,r['nx']-1);v=np.clip((Z-r['z0'])/r['step'],0,r['nz']-1)
i=np.minimum(np.floor(u).astype(np.int32),r['nx']-2);j=np.minimum(np.floor(v).astype(np.int32),r['nz']-2)
u-=i;v-=j;A,B,C,D=hg[j,i],hg[j+1,i],hg[j+1,i+1],hg[j,i+1]
elev=np.where(v>=u,(1-v)*A+(v-u)*B+u*C,(1-u)*A+v*C+(u-v)*D)
del i,j,u,v,A,B,C,D
# Natural thaw in broad irregular drifts, shaded woods, and open pockets.
# Never put ground snow below the actual lake surface.
broad=field_noise(24,18);medium=field_noise(78,57);detail=field_noise(230,173)
cold=.505+.24*broad+.155*medium+.065*detail+.12*ec[:,:,0]+.055*np.clip(elev/3.,-.9,.9)
slope=np.hypot(*np.gradient(elev,304/H,402/W))
cold-=.035*np.clip(slope,0,1)
cold-=.07*smooth(ec[:,:,1],.45,.95)
field=smooth(cold,.335,.655)
wet_climate=smooth(ec[:,:,1]*.70+.23*(1-medium)+.19*(1-broad),.25,.78)
asph=smooth(rd[:,:,0],.18,.82)
grav=smooth(rd[:,:,1],.12,.87)
gravel=grav*(1-asph)
rut=smooth(rd[:,:,2],.1,.83)
yard=smooth(rd[:,:,3],.15,.85)*(1-asph)
# Road shoulders are piled and dirt-streaked, never copy a hard road outline.
edge_band=smooth(rd[:,:,1],.07,.62)*(1-smooth(rd[:,:,0],.20,.76))
bank=edge_band*(.32+.54*smooth(cold,.32,.72))*(.65+.35*smooth(medium,-.6,.6))
bank*=1-.66*rut
# Regularly travelled asphalt mostly clear; interrupted icy patches remain
# underneath shaded stretches. Gravel country lanes retain thin snow with
# visibly bare parallel compressed wheel paths.
asph_patch=smooth(cold+.10*medium,.64,.87)
asph_snow=.018+.24*asph_patch
gravel_snow=.28+.64*field
gravel_snow*=1-.78*rut
yard_snow=(.18+.65*field)*(1-.68*rut)
cover=field*(1-gravel)+gravel*gravel_snow
cover=cover*(1-asph)+asph*asph_snow
cover=cover*(1-yard*.8)+yard*.8*yard_snow
cover=np.maximum(cover,bank*.82)
# Around garage keep clear ramp/door, but white drifts on both sides.
# This is only the apppearance/surface map, original collision is unchanged.
garage_clear=(1-smooth(np.abs(X),3.7,4.7))*(1-smooth(np.abs(Z),4.6,5.6))
cover*=1-garage_clear
bank*=1-garage_clear
dry_gravel=(1-field)*.35
# Meltwater and residual black ice in smooth shallow stretches and thaw pockets.
ice_patch=smooth(.52+.28*broad+.22*medium+.13*detail-.10*field,.42,.80)
wet=wet_climate*.35+(1-field)*.15
wet=np.maximum(wet,asph*(.23+.72*ice_patch))
wet=np.maximum(wet,gravel*(.18+.52*wet_climate+.15*rut))
wet=np.maximum(wet,yard*(.19+.45*wet_climate))
shore=smooth(elev,-1.98,-1.63)*(1-smooth(elev,-1.25,-.68))
wet=np.maximum(wet,shore*.74)
cover=np.maximum(cover,shore*(.28+.47*field))
# Dirty edges/old piled snow, track grime and bare brown meltwater zones.
dirt=np.clip(.07+.35*(1-field)+.18*wet+.22*bank+.45*rut+.15*yard,0,1)
dirt*=.66+.34*smooth(detail,-.55,.65)
# Avoid terra snow showing through lake geometry.
land=smooth(elev,-1.99,-1.80)
cover*=land;bank*=land;wet*=land;dirt*=land
cover=np.clip(cover,0,1);wet=np.clip(wet,0,1);bank=np.clip(bank,0,1);dirt=np.clip(dirt,0,1)
rgba=np.stack([cover,wet,bank,dirt],axis=2)
Image.fromarray(np.uint8(np.round(rgba*255)),'RGBA').save(ART/'spring_snow_v7.png',optimize=True)
land_area=land>.9;road_area=asph>.85;gravel_area=(gravel>.72)&(asph<.1)
print('Coverage terrain R>.45',round(np.mean(cover[land_area]>.45)*100,1),'%, asphalt',round(np.mean(cover[road_area]>.45)*100,1),'%, gravel',round(np.mean(cover[gravel_area]>.45)*100,1),'%, asphalt wet/ice G>.50',round(np.mean(wet[road_area]>.5)*100,1),'%')
for px,pz in [(0,-9),(6,-10),(-13,-12),(23,-141.4),(90,-40),(-56,-2.46),(-32,-70),(-38,-112),(75,6),(-1,-11)]:
 ix=int((px+200)/402*W);iz=int((pz+204)/304*H);print('SAMPLE',px,pz,np.round(rgba[iz,ix],3).tolist())
# Seamless lumpy old snow. Author it with wrapped, correlated noise and
# crystal-sized pits, not a photograph or a pure white solid color.
N=1024
def wrap_noise(sigma):
 a=gaussian_filter(rng.normal(size=(N,N)).astype(np.float32),sigma,mode='wrap')
 return (a-a.mean())/(a.std()+1.e-6)
coarse=wrap_noise(18.);patch=wrap_noise(5.);grain=wrap_noise(1.6);crystal=wrap_noise(.6)
grit=smooth(patch*.55+grain*.35,.7,1.6)*smooth(coarse,-.3,1.25)
height=.54+.075*coarse+.048*patch+.023*grain+.008*crystal
# Snow albedo light-neutral with natural dust and thaw speckling; let PBR
# lighting create shading instead of baking a directional false shadow.
gray=np.clip(.905+.024*coarse+.018*patch+.011*grain+.006*crystal-.075*grit,.72,.985)
snow=np.stack([gray*.988,gray*.997,np.minimum(gray*1.011,1.)],axis=2)
Image.fromarray(np.uint8(np.round(snow*255)),'RGB').save(SCANS/'snow_v7_albedo.png',optimize=True)
# Derive tangent normals from wrapped height gradients (small close detail).
dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*1.65
dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*1.65
nn=np.stack([-dx,-dy,np.ones_like(height)],axis=2);nn/=np.linalg.norm(nn,axis=2,keepdims=True)
Image.fromarray(np.uint8(np.clip(nn*.5+.5,0,1)*255),'RGB').save(SCANS/'snow_v7_normal.png',optimize=True)
rough=np.clip(.84+.035*patch+.02*grain-.075*grit,.58,.96)
ao=np.clip(.965+.025*patch+.015*grain-.06*grit,.79,1.)
Image.fromarray(np.uint8(np.round(np.stack([rough,ao,height],axis=2).clip(0,1)*255)),'RGB').save(SCANS/'snow_v7_rough_ao.png',optimize=True)
# Supply exact lossless mip-enabled imports from old data texture template.
# UIDs are left for Godot to assign; destination name follows res-path md5.
template=(BASE/'art'/'road_material_mask.png.import').read_text()
import re
for p in [ART/'spring_snow_v7.png']+list(SCANS.glob('snow_v7_*.png')):
 rel=p.relative_to(OUT).as_posix();res='res://'+rel;dst='res://.godot/imported/'+p.name+'-'+hashlib.md5(res.encode()).hexdigest()+'.ctex'
 s=template.replace('res://art/road_material_mask.png',res).replace('res://.godot/imported/road_material_mask.png-c6fde13a4cb05ce09f028f30e671dbf8.ctex',dst)
 # template replacement order means path may have remained old filename; enforce destination.
 s=re.sub(r'res://.godot/imported/[^"]+?\.ctex',dst,s)
 s=re.sub(r'^uid="[^"]+"\n','',s,flags=re.M)
 s=s.replace('mipmaps/generate=false','mipmaps/generate=true').replace('process/fix_alpha_border=true','process/fix_alpha_border=false').replace('detect_3d/compress_to=1','detect_3d/compress_to=0')
 p.with_suffix('.png.import').write_text(s)
print('Generated original mask, snow PBR sheets and mip-enabled lossless import metadata.')
