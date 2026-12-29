shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D road_mask: repeat_disable,filter_linear_mipmap;
// Shared world-space data mask: snow, melt/ice, old banks, dirt/grit.
uniform sampler2D snow_mask:repeat_disable,filter_linear_mipmap;
// Runtime track image: R compressed snow, G dirty rut, no baked fake tire marks.
uniform sampler2D snow_tracks:hint_default_black,filter_linear,repeat_disable;
uniform sampler2D snow_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D snow_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D snow_ra:repeat_enable,filter_linear_mipmap_anisotropic;
// v0.4 world-space ecology: actual canopy locations, wet patches and meadow density
uniform sampler2D landscape_mask:repeat_disable,filter_linear_mipmap;
uniform sampler2D forest_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D forest_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grass_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grass_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D dry_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D dry_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D earth_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D earth_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D gravel_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D gravel_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D sand_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D sand_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 wp;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
// Filter analytic noise to the actual covered world-space footprint; high
// frequencies fade into their mean rather than blinking when the camera moves.
float filtered_n(vec2 p,float w){
 return mix(n(p),.5,smoothstep(.28,.92,w));
}
float fb(vec2 p,float w){
 return .51*filtered_n(p,w)+.28*filtered_n(p*2.03,w*2.03)+.14*filtered_n(p*4.29,w*4.29)+.07*filtered_n(p*10.1,w*10.1);
}
// Use the derivatives of the continuous world coordinates BEFORE any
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
vec3 mixn(vec3 a,vec3 b,float t){return normalize(mix(a*2.-1.,b*2.-1.,t))*.5+.5;}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
// Distinct worn patches, aggregate microdetail and darker repaired asphalt.
// The collision geometry below these textures now includes actual crown/ruts/heaves.
vec3 asphalt_col(vec2 p,float macro,float fine,float road,vec2 dx,vec2 dy,float footprint){
 vec3 ac=sample_color(asphalt_a,p,3.35,dx,dy,footprint);
 float weather=fb(p*.070+vec2(27.1,43.8),footprint*.070);
 float repair=smoothstep(.64,.79,fb(p*.135+vec2(67.1,9.3),footprint*.135));
 float wear=smoothstep(.30,.75,weather)*.24;
 ac*=mix(vec3(.79,.81,.79),vec3(1.13,1.10,1.03),wear+macro*.31);
 ac=mix(ac,ac*vec3(.62,.67,.67),repair*.69);
 float dust=smoothstep(.58,.88,fine)*.09+.18*(1.-road);
 ac=mix(ac,ac*vec3(1.19,1.14,1.02),dust);
 return ac;
}
void fragment(){
 vec2 p=wp.xz;
 vec2 dx=dFdx(p);vec2 dy=dFdy(p);
 float footprint=max(length(dx),length(dy));
 vec2 map_uv=(p+vec2(200.,204.))/vec2(402.,304.);
 vec4 rd=textureGrad(road_mask,map_uv,dx/vec2(402.,304.),dy/vec2(402.,304.));
 vec3 ecology=textureGrad(landscape_mask,map_uv,dx/vec2(402.,304.),dy/vec2(402.,304.)).rgb;
 vec2 map_dx=dx/vec2(402.,304.);vec2 map_dy=dy/vec2(402.,304.);
 vec4 spring=textureGrad(snow_mask,map_uv,map_dx,map_dy);
 float macro=fb(p*.043,footprint*.043);float moss=fb(p*.15+vec2(11.4,18.3),footprint*.15);float fine=fb(p*.7+vec2(9.9,8.4),footprint*.7);
 float edge=(fine-.5)*.24;
 float road=clamp(smoothstep(.15,.83,rd.r+edge*(1.-abs(rd.r*2.-1.))),0.,1.);
 float pebble=clamp(smoothstep(.12,.87,rd.g+edge*(1.-abs(rd.g*2.-1.))),0.,1.);
 float rut=rd.b;
 float yrd=clamp(rd.a+(fine-.5)*rd.a*.45,0.,1.);
 float wet=clamp(ecology.g*(.75+fine*.45)*(1.-road*.85),0.,1.);
 vec3 col;
 vec3 nr;
 // Fast path: at a road interior don't fetch any forest/grass/sand textures.
 if (road>.97) {
  col=asphalt_col(p,macro,fine,road,dx,dy,footprint);
  nr=sample_normal(asphalt_n,p,3.35,dx,dy);
 } else {
  float variation=smoothstep(.23,.82,macro*.54+moss*.46);
  float straw=clamp(.24+smoothstep(.35,.8,variation)*.28+(1.-ecology.b)*.14,0.,.58);
  vec3 a=sample_color(grass_a,p,2.51,dx,dy,footprint);vec3 b=sample_color(dry_a,p,2.0,dx,dy,footprint);
  a*=mix(vec3(.69,.80,.62),vec3(.98,1.04,.89),smoothstep(.15,.83,ecology.b));
  a*=mix(.91,1.05,macro);
  a*=vec3(.86,.85,.77);col=mix(a,b,straw);
  nr=mixn(sample_normal(grass_n,p,2.51,dx,dy),sample_normal(dry_n,p,2.,dx,dy),straw);
  float soil=smoothstep(.66,.93,moss)*(.12+(1.-ecology.b)*.49);
  if (max(soil,max(yrd,rut))>.014) {
   vec3 ec=sample_color(earth_a,p,1.12,dx,dy,footprint);
   vec3 en=sample_normal(earth_n,p,1.12,dx,dy);
   col=mix(col,ec,soil);nr=mixn(nr,en,soil);
   col=mix(col,ec,yrd*.9);nr=mixn(nr,en,yrd*.9);
  }
  float forest=clamp(ecology.r*(.75+fine*.36)*(1.-max(road,max(pebble,yrd)))*.88,0.,.88);
  if (forest > .015) {
   vec3 litter=sample_color(forest_a,p,1.52,dx,dy,footprint);
   col=mix(col,litter*.83,forest);nr=mixn(nr,sample_normal(forest_n,p,1.52,dx,dy),forest);
  }
  float shore=clamp((1.-smoothstep(.94,1.09,length((p-vec2(92.,6.))/vec2(43.,37.))+(moss-.50)*.045)),0.,1.);
  if (shore>.014) {
   col=mix(col,sample_color(sand_a,p,2.0,dx,dy,footprint)*mix(vec3(.68,.65,.56),vec3(.92,.9,.82),fine),shore*.92);
   nr=mixn(nr,sample_normal(sand_n,p,2.,dx,dy),shore*.92);
  }
  if (pebble>.014) {
   // Crushed aggregate plus fine dust, with visibly worn wheel paths.
   vec3 gc=sample_color(gravel_a,p,2.6,dx,dy,footprint)*mix(vec3(.86,.85,.82),vec3(1.11,1.07,1.01),fine);
   col=mix(col,gc,pebble);nr=mixn(nr,sample_normal(gravel_n,p,2.6,dx,dy),pebble);
  }
  if (rut>.014) {
   vec3 ec=sample_color(earth_a,p,1.12,dx,dy,footprint);
   col=mix(col,ec*.69,clamp(rut*.73,0.,.9));nr=mixn(nr,sample_normal(earth_n,p,1.12,dx,dy),rut*.63);
  }
  if (road>.014) {
   col=mix(col,asphalt_col(p,macro,fine,road,dx,dy,footprint),road);
   nr=mixn(nr,sample_normal(asphalt_n,p,3.35,dx,dy),road);
  }
 }
 // Early spring: original scanned grass/gravel below a patchy layer of authored
 // crystalline snow, slushy edges and smooth shaded black ice. The coverage
 // transition is the exact same function used by CPU tyre grip.
 float cover=smoothstep(.16,.62,spring.r);
 float ice=smoothstep(.50,.84,spring.g)*(1.-cover*.82);
 float thaw=smoothstep(.18,.50,spring.g)*(1.-cover);
 wet=max(wet,thaw*.72);
 col*=mix(vec3(1.),vec3(.53,.59,.65),wet*.76);
 col*=mix(.88,1.08,macro)*mix(.95,1.06,moss);
 float rough=mix(mix(.94,.78,road),.36,wet*.77);
 float spec=mix(.29,.43,wet);
 // Thin clear ice stays darker than old snow, shows the asphalt pattern beneath,
 // and reflects the sky softly. It is not a white tile or a fake mirrored decal.
 col=mix(col,col*vec3(.63,.76,.87)+vec3(.018,.023,.032),ice*.70);
 rough=mix(rough,.23,ice*.83);spec=mix(spec,.60,ice);
 float ao=1.;
 float sss=0.;
 if(cover>.008){
  vec3 snow=sample_color(snow_a,p,2.4,dx,dy,footprint);
  vec3 sn=sample_normal(snow_n,p,2.4,dx,dy);
  vec3 ra=textureGrad(snow_ra,p/2.4,dx/2.4,dy/2.4).rgb;
  float older=clamp(spring.b*.53+spring.a*.39+spring.g*.18,0.,.85);
  snow*=mix(vec3(1.0,1.0,1.025),vec3(.62,.60,.55),older);
  // Cloud-scale variation is visible on the broad drifts, not harsh tiled grain.
  snow*=mix(.79,1.02,macro)*mix(.91,1.04,fine);
  vec4 tracks=textureGrad(snow_tracks,map_uv,map_dx,map_dy);
  float near_tracks=1.-smoothstep(.18,1.1,footprint);
  float compression=tracks.r*near_tracks;
  float dirt=tracks.g*near_tracks;
  // A compressed track discolours and polishes the snow, never moves collision.
  float packed=clamp(compression*.77+dirt*.45,0.,1.);
  vec3 packed_col=mix(snow*.72,col*.70+snow*.14,dirt*.78);
  snow=mix(snow,packed_col,packed);
  // Track-map gradients produce real normal grooves across moving wheel paths.
  // Fade by world footprint so unfiltered runtime texels cannot shimmer far away.
  if(packed>.015){
   vec2 px=1./vec2(textureSize(snow_tracks,0));
   float l=textureGrad(snow_tracks,map_uv-vec2(px.x,0.),map_dx,map_dy).r;
   float r=textureGrad(snow_tracks,map_uv+vec2(px.x,0.),map_dx,map_dy).r;
   float d=textureGrad(snow_tracks,map_uv-vec2(0.,px.y),map_dx,map_dy).r;
   float u=textureGrad(snow_tracks,map_uv+vec2(0.,px.y),map_dx,map_dy).r;
   vec2 g=vec2(r-l,u-d)*.64*near_tracks;
   vec3 gn=normalize(vec3(g,1.))*.5+.5;
   sn=mixn(sn,gn,.64);
  }
  float snow_rough=mix(ra.r,.44,older*.47+packed*.49);
  col=mix(col,snow,cover);
  nr=mixn(nr,sn,cover*.93);
  rough=mix(rough,snow_rough,cover);
  spec=mix(spec,.31+packed*.13,cover);
  ao=mix(1.,ra.g*(1.-packed*.20),cover);
  sss=cover*(1.-older*.62)*(1.-packed*.78);
 }
 // Limit unresolved normal-map/specular variation at far grazing distances.
 float unresolved=smoothstep(.10,.95,footprint);
 ALBEDO=col;ROUGHNESS=max(rough,.79*unresolved);
 METALLIC=0.;SPECULAR=spec*mix(1.,.73,unresolved);
 AO=ao;AO_LIGHT_AFFECT=.18;
 NORMAL_MAP=nr;
 NORMAL_MAP_DEPTH=mix(mix(mix(.81,.44,road),.37,wet*.68),.52,cover)*mix(1.,.37,unresolved);
 #if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
 // Actual material subsurface scatter gives clean snow a soft, diffuse edge.
 SSS_STRENGTH=.16*sss;
 #else
 // Compatibility approximation, deliberately subtle; retains real PBR normals.
 EMISSION=col*sss*.012;
 #endif
}
