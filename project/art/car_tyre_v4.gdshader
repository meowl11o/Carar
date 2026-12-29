shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
// Tyre sidewall relief graphic is original and not a transplanted brand.
uniform sampler2D sidewall:repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D micro:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float tread=0.;
varying vec3 local_p;
varying vec3 local_n;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
void vertex(){local_p=VERTEX;local_n=NORMAL;}
void fragment(){
 float r=length(local_p.yz);
 float side=smoothstep(.21,.77,abs(local_n.x))*(1.-smoothstep(.319,.343,r));
 vec2 uv=vec2(.5+local_p.z*sign(-local_p.x)/.72,.5-local_p.y/.72);
 float relief=texture(sidewall,uv).r*side*(1.-tread);
 float q=n(local_p.yz*44.)*.7+n(local_p.yz*141.+vec2(local_p.x*12.,0.))*.3;
 float dusty=(smoothstep(.25,.36,r))*(.15+.22*q);
 vec3 base=mix(vec3(.016,.017,.016),vec3(.073,.067,.053),dusty);
 ALBEDO=base*(.88+.20*q)+vec3(.021)*relief;
 METALLIC=0.;
 ROUGHNESS=clamp(.79+.12*dusty-.16*relief-.06*tread,.56,.95);
 SPECULAR=.27;
 NORMAL_MAP=texture(micro,UV*24.).rgb;
 NORMAL_MAP_DEPTH=.13;
}
