"""Generate a standalone derivative-safe terrain shader hotfix from v0.5.
Usage: python make_terrain_hotfix.py /path/to/old/terrain_real.gdshader /path/to/new/terrain_real.gdshader
Never overwrites the input shader. Copy the produced shader into the hotfix checkout.
"""
from pathlib import Path
import re,sys
source,target=map(Path,sys.argv[1:]);assert source.resolve()!=target.resolve()
s=source.read_text()
s=s.replace('float fb(vec2 p){return .51*n(p)+.28*n(p*2.03)+.14*n(p*4.29)+.07*n(p*10.1);}', '''// Filter analytic noise to the actual covered world-space footprint; high
// frequencies fade into their mean rather than blinking when the camera moves.
float filtered_n(vec2 p,float w){
 return mix(n(p),.5,smoothstep(.28,.92,w));
}
float fb(vec2 p,float w){
 return .51*filtered_n(p,w)+.28*filtered_n(p*2.03,w*2.03)+.14*filtered_n(p*4.29,w*4.29)+.07*filtered_n(p*10.1,w*10.1);
}''')
a=s.index('vec3 sample_color(');b=s.index('vec3 mixn',a)
s=s[:a]+'''// Use the derivatives of the continuous world coordinates BEFORE any
// material-selection branches. Implicit texture() derivatives inside a
// nonuniform fragment branch are undefined on some GPUs.
vec3 sample_color(sampler2D tex,vec2 p,float size,vec2 dx,vec2 dy,float footprint){
 vec2 a=p/size;
 mat2 rot=mat2(vec2(.781,.624),vec2(-.624,.781))*.93;
 vec2 b=rot*a+vec2(.31,.67);
 float t=smoothstep(.35,.68,filtered_n(p*.26,footprint*.26));
 return mix(textureGrad(tex,a,dx/size,dy/size).rgb,textureGrad(tex,b,rot*(dx/size),rot*(dy/size)).rgb,t);
}
vec3 sample_normal(sampler2D tex,vec2 p,float size,vec2 dx,vec2 dy){
 return textureGrad(tex,p/size,dx/size,dy/size).rgb;
}
'''+s[b:]
s=s.replace('vec3 asphalt_col(vec2 p,float macro,float fine,float road){','vec3 asphalt_col(vec2 p,float macro,float fine,float road,vec2 dx,vec2 dy,float footprint){')
s=s.replace('sample_color(asphalt_a,p,3.35)','sample_color(asphalt_a,p,3.35,dx,dy,footprint)')
s=s.replace('fb(p*.070+vec2(27.1,43.8))','fb(p*.070+vec2(27.1,43.8),footprint*.070)')
s=s.replace('fb(p*.135+vec2(67.1,9.3))','fb(p*.135+vec2(67.1,9.3),footprint*.135)')
s=s.replace(' vec2 p=wp.xz;', ''' vec2 p=wp.xz;
 vec2 dx=dFdx(p);vec2 dy=dFdy(p);
 float footprint=max(length(dx),length(dy));''')
s=s.replace('texture(road_mask,map_uv)','textureGrad(road_mask,map_uv,dx/vec2(402.,304.),dy/vec2(402.,304.))')
s=s.replace('texture(landscape_mask,map_uv)','textureGrad(landscape_mask,map_uv,dx/vec2(402.,304.),dy/vec2(402.,304.))')
s=s.replace('fb(p*.043)','fb(p*.043,footprint*.043)').replace('fb(p*.15+vec2(11.4,18.3))','fb(p*.15+vec2(11.4,18.3),footprint*.15)').replace('fb(p*.7+vec2(9.9,8.4))','fb(p*.7+vec2(9.9,8.4),footprint*.7)')
s=s.replace('asphalt_col(p,macro,fine,road)','asphalt_col(p,macro,fine,road,dx,dy,footprint)')
s=re.sub(r'sample_color\((\w+_a),p,([\d.]+)\)',r'sample_color(\1,p,\2,dx,dy,footprint)',s)
s=re.sub(r'texture\((\w+_n),p/([\d.]+)\)\.rgb',r'sample_normal(\1,p,\2,dx,dy)',s)
s=s.replace('ALBEDO=col;ROUGHNESS=mix(mix(.94,.78,road),.36,wet*.77);METALLIC=0.;SPECULAR=mix(.29,.48,wet);\n NORMAL_MAP=nr;NORMAL_MAP_DEPTH=mix(mix(.81,.44,road),.37,wet*.68);', '''// Limit unresolved normal-map/specular variation at far grazing distances.
 float unresolved=smoothstep(.10,.95,footprint);
 ALBEDO=col;ROUGHNESS=max(mix(mix(.94,.78,road),.36,wet*.77),.79*unresolved);
 METALLIC=0.;SPECULAR=mix(.29,.43,wet)*mix(1.,.73,unresolved);
 NORMAL_MAP=nr;NORMAL_MAP_DEPTH=mix(mix(.81,.44,road),.37,wet*.68)*mix(1.,.37,unresolved);''')
assert not re.search(r'texture\(\w+_n,',s)
assert 'float footprint=max(length(dx),length(dy));' in s
assert 'textureGrad(' in s and 'unresolved=smoothstep' in s
target.write_text(s)
print('WROTE',target,len(s),'characters')
