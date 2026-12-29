shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D road_mask: repeat_disable,filter_linear_mipmap;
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
float fb(vec2 p){return .51*n(p)+.28*n(p*2.03)+.14*n(p*4.29)+.07*n(p*10.1);}
vec3 sample_color(sampler2D tex,vec2 p,float size){
 vec2 a=p/size;vec2 b=mat2(vec2(.781,.624),vec2(-.624,.781))*a*.93+vec2(.31,.67);
 float t=smoothstep(.35,.68,n(p*.26));
 return mix(texture(tex,a).rgb,texture(tex,b).rgb,t);
}
vec3 mixn(vec3 a,vec3 b,float t){return normalize(mix(a*2.-1.,b*2.-1.,t))*.5+.5;}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz;
 vec2 map_uv=(p+vec2(200.,204.))/vec2(402.,304.);
 vec4 rd=texture(road_mask,map_uv);
 vec3 ecology=texture(landscape_mask,map_uv).rgb;
 float macro=fb(p*.043);float moss=fb(p*.15+vec2(11.4,18.3));float fine=fb(p*.7+vec2(9.9,8.4));
 float edge=(fine-.5)*.24;float road=clamp(smoothstep(.15,.83,rd.r+edge*(1.-abs(rd.r*2.-1.))),0.,1.);
 float pebble=clamp(smoothstep(.12,.87,rd.g+edge*(1.-abs(rd.g*2.-1.))),0.,1.);
 float rut=rd.b;
 float yrd=clamp(rd.a+(fine-.5)*rd.a*.45,0.,1.);
 float variation=smoothstep(.23,.82,macro*.54+moss*.46);
 vec3 a=sample_color(grass_a,p,2.51);vec3 b=sample_color(dry_a,p,2.0);
 // Early May: moist grass next to last year's straw. Earth emerges irregularly.
 float straw=smoothstep(.35,.8,variation)*.23+(1.-ecology.b)*.10;
 straw=clamp(straw,0.,.39);
 // Darker, varied green under each real grove, olive spring growth in sunny glades.
 a*=mix(vec3(.69,.80,.62),vec3(.98,1.04,.89),smoothstep(.15,.83,ecology.b));
 a*=mix(.91,1.05,macro);
 vec3 col=mix(a,b,straw);
 vec3 nr=mixn(texture(grass_n,p/2.51).rgb,texture(dry_n,p/2.).rgb,straw);
 float soil=smoothstep(.66,.93,moss)*(.12+(1.-ecology.b)*.49);
 vec3 ec=sample_color(earth_a,p,1.12);
 col=mix(col,ec,soil);nr=mixn(nr,texture(earth_n,p/1.1).rgb,soil);
 float forest=clamp(ecology.r*(.75+fine*.36)*(1.-max(road,max(pebble,yrd)))*.88,0.,.88);
 if (forest > .015) {
  vec3 litter=sample_color(forest_a,p,1.52);
  col=mix(col,litter*.83,forest);nr=mixn(nr,texture(forest_n,p/1.52).rgb,forest);
 }
 float shore=clamp((1.-smoothstep(.94,1.09,length((p-vec2(92.,6.))/vec2(43.,37.))+(moss-.50)*.045)),0.,1.);
 col=mix(col,sample_color(sand_a,p,2.0)*mix(vec3(.68,.65,.56),vec3(.92,.9,.82),fine),shore*.92);
 nr=mixn(nr,texture(sand_n,p/2.).rgb,shore*.92);
 col=mix(col,ec,yrd*.9);nr=mixn(nr,texture(earth_n,p/1.12).rgb,yrd*.9);
 vec3 gc=sample_color(gravel_a,p,3.0)*vec3(1.05,1.04,1.02);
 col=mix(col,gc,pebble);nr=mixn(nr,texture(gravel_n,p/3.).rgb,pebble);
 col=mix(col,ec*.66,clamp(rut*.72,0.,.9));nr=mixn(nr,texture(earth_n,p/1.12).rgb,rut*.6);
 // Compressed muddy hollows retain the same terrain collision; a small damp
 // optical roughness reduction is truthful and does not create false water geometry.
 float wet=clamp(ecology.g*(.75+fine*.45)*(1.-road*.92),0.,1.);
 col*=mix(vec3(1.),vec3(.53,.59,.65),wet*.76);
 vec3 ac=sample_color(asphalt_a,p,3.0)*.91;
 // Patchy aggregate loss, differential wear and dusty shoulder.
 float dust=smoothstep(.55,.83,fb(p*.26+3.1))*.24+(.13*(1.-road));
 ac=mix(ac,gc*.62,dust);
 col=mix(col,ac,road);nr=mixn(nr,texture(asphalt_n,p/3.).rgb,road);
 // Large-scale patching avoids repeating carpet effect.
 col*=mix(.86,1.08,macro)*mix(.94,1.08,moss);
 ALBEDO=col;ROUGHNESS=mix(mix(.94,.83,road),.34,wet*.74);METALLIC=0.;SPECULAR=mix(.29,.48,wet);
 NORMAL_MAP=nr;NORMAL_MAP_DEPTH=mix(mix(.81,.43,road),.38,wet*.68);
}

