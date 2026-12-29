shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
// Layered, lightly oxidised period enamel. No baked environment image on body panels.
uniform vec3 enamel:source_color=vec3(.21,.36,.33);
uniform sampler2D dirt_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D micro:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float local_dirt=1.;
varying vec3 local_p;
varying vec3 local_n;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
vec2 projection(vec3 p){return p.zy+vec2(p.x*.317,p.x*.143);}
void vertex(){local_p=VERTEX;local_n=NORMAL;}
void fragment(){
 vec3 weights=pow(abs(normalize(local_n)),vec3(3.));
 weights/=max(dot(weights,vec3(1.)),.001);
 vec3 dust=(texture(dirt_a,local_p.zy*2.9).rgb*weights.x+
            texture(dirt_a,local_p.xz*2.9).rgb*weights.y+
            texture(dirt_a,local_p.xy*2.9).rgb*weights.z);
 vec2 p=projection(local_p);
 float cloud=n(p*2.6+n(p*.76)*.7);
 float fine=n(p*35.);
 float domain=n(vec2(p.x*7.5,p.y*1.7)+vec2(cloud*.8,0.));
 // Mud from lower wheel wells and road spray. Vertical drying trails and more
 // exposed high panels preserve the clean coat rather than a uniform beige wash.
 float lower=(1.-smoothstep(.4,.91,local_p.y))*local_dirt;
 float arch=min(abs(local_p.z+1.34),abs(local_p.z-1.36));
 float splash=(1.-smoothstep(.24,.91,arch))*(1.-smoothstep(.49,.89,local_p.y));
 float streak=pow(n(vec2(p.x*77.,p.y*4.4)),3.)*.25;
 float soil=clamp(lower*(.20+.30*domain+.25*splash)+lower*streak,0.,.75);
 soil*=smoothstep(.12,.81,cloud*.65+fine*.35);
 float flakes=smoothstep(.86,.99,n(p*320.))*lower*(.14+.24*splash);
 // Long, rare hairline scuffs and weathered sheen within the clearcoat.
 float scratches=smoothstep(.86,.99,n(vec2(p.x*11.,p.y*520.)))*smoothstep(.54,.91,n(p*5.2));
 scratches*=1.-smoothstep(.003,.017,length(fwidth(p)));
 float fade=cloud*.035+(fine-.5)*.021;
 vec3 dry=mix(vec3(.156,.121,.078),dust*.62,.58);
 vec3 basecoat=enamel*(.965+fade);
 ALBEDO=mix(basecoat,dry,soil);
 ALBEDO=mix(ALBEDO,vec3(.088,.072,.054),flakes*.44);
 ALBEDO=mix(ALBEDO,enamel*1.18,scratches*.075);
 METALLIC=mix(.14,.015,soil);
 ROUGHNESS=clamp(.27+.095*cloud+.055*scratches+soil*.46,.23,.87);
 SPECULAR=.53;
 CLEARCOAT=mix(.77,.03,soil);
 CLEARCOAT_ROUGHNESS=.23+cloud*.085+scratches*.095;
 NORMAL_MAP=texture(micro,UV*16.).rgb;
 NORMAL_MAP_DEPTH=.065+soil*.16;
}
