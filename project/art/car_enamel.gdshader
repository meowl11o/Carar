shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
// Layered, lightly oxidised period enamel. No baked environment image on body panels.
uniform vec3 enamel:source_color=vec3(.21,.36,.33);
uniform sampler2D dirt_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D micro:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float local_dirt=1.;
// Early spring: salts drying around the wheel arch and a darker, wet sill.
uniform float spring_wetness=.15;
uniform float spring_salt=.29;
// Independent FL, FR, RL, RR accumulated contacts, in car-local coordinates.
uniform vec4 snow_cake=vec4(0.);
uniform vec4 slush_cake=vec4(0.);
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
 float footprint=length(fwidth(p));
 float fine=mix(n(p*35.),.5,smoothstep(.010,.033,footprint));
 float domain=n(vec2(p.x*7.5,p.y*1.7)+vec2(cloud*.8,0.));
 // Mud from lower wheel wells and road spray. Vertical drying trails and more
 // exposed high panels preserve the clean coat rather than a uniform beige wash.
 float lower=(1.-smoothstep(.4,.91,local_p.y))*local_dirt;
 float arch=min(abs(local_p.z+1.34),abs(local_p.z-1.36));
 float splash=(1.-smoothstep(.24,.91,arch))*(1.-smoothstep(.49,.89,local_p.y));
 float streak=pow(n(vec2(p.x*77.,p.y*4.4)),3.)*.25*(1.-smoothstep(.004,.016,footprint));
 float soil=clamp(lower*(.20+.30*domain+.25*splash)+lower*streak,0.,.75);
 soil*=smoothstep(.12,.81,cloud*.65+fine*.35);
 float flakes=smoothstep(.86,.99,n(p*320.))*lower*(.14+.24*splash)*(1.-smoothstep(.0008,.0032,footprint));
 // Long, rare hairline scuffs and weathered sheen within the clearcoat.
 float scratches=smoothstep(.86,.99,n(vec2(p.x*11.,p.y*520.)))*smoothstep(.54,.91,n(p*5.2));
 scratches*=1.-smoothstep(.0006,.0026,footprint);
 float fade=cloud*.035+(fine-.5)*.021;
 vec3 dry=mix(vec3(.156,.121,.078),dust*.62,.58);
 vec3 basecoat=enamel*(.965+fade);
 ALBEDO=mix(basecoat,dry,soil);
 ALBEDO=mix(ALBEDO,vec3(.088,.072,.054),flakes*.44);
 ALBEDO=mix(ALBEDO,enamel*1.18,scratches*.075);
 float wet_sill=lower*spring_wetness*(.21+.46*splash)*smoothstep(.20,.79,domain);
 float salt_line=lower*spring_salt*(.09+.24*splash)*smoothstep(.31,.82,cloud)*(.65+.35*fine);
 // Dried road salt and thaw-water stain only the lower panels, not glass or roof.
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.69,.76,.79),wet_sill);
 ALBEDO=mix(ALBEDO,vec3(.38,.39,.35),salt_line*(1.-wet_sill*.55));
 // Body-local placement follows wheel arches, rocker panels and bumper aprons.
 float left=1.-smoothstep(-.18,.18,local_p.x);
 float front=1.-smoothstep(-.70,.70,local_p.z);
 float load=mix(mix(snow_cake.w,snow_cake.z,left),mix(snow_cake.y,snow_cake.x,left),front);
 float slush=mix(mix(slush_cake.w,slush_cake.z,left),mix(slush_cake.y,slush_cake.x,left),front);
 float side=smoothstep(.55,.82,abs(local_p.x));
 float wz=local_p.z<0.?-1.34:1.36;
 float rim=length(vec2(local_p.z-wz,local_p.y-.397));
 float rim_lip=(1.-smoothstep(.085,.29,abs(rim-.435)))*side*(1.-smoothstep(.83,1.04,local_p.y));
 float rocker=side*(1.-smoothstep(.43,.75,local_p.y))*.79;
 float fender=side*(1.-smoothstep(.25,.96,abs(local_p.z-wz)))*(1.-smoothstep(.44,.94,local_p.y));
 float apron=smoothstep(1.70,2.13,abs(local_p.z))*(1.-smoothstep(.50,.96,local_p.y))*.94;
 float placement=max(max(rim_lip,rocker),max(fender*.85,apron))*local_dirt;
 float grain=mix(n(p*15.3+vec2(7.6,2.)),.5,smoothstep(.020,.065,footprint));
 float patches=.64*cloud+.36*grain;
 float caked=smoothstep(.10,.74,load*placement*(.70+.68*patches));
 float grime_cake=smoothstep(.15,.80,slush*placement*(.61+.56*patches))*(1.-caked*.82);
 vec3 snowcol=mix(vec3(.69,.73,.74),vec3(.32,.33,.30),clamp(slush*.62+(1.-patches)*.27,0.,.78));
 ALBEDO=mix(ALBEDO,vec3(.20,.183,.148)*(.88+.25*patches),grime_cake*.67);
 ALBEDO=mix(ALBEDO,snowcol*(.87+.20*grain),caked*.94);
 METALLIC=mix(mix(.14,.015,soil),.0,max(caked,grime_cake*.7));
 ROUGHNESS=clamp(.30+.095*cloud+.055*scratches+soil*.46+.07*smoothstep(.001,.020,footprint),.27,.87);
 ROUGHNESS=clamp(ROUGHNESS+salt_line*.24-wet_sill*.14,.25,.90);
 ROUGHNESS=mix(ROUGHNESS,.91,max(caked,grime_cake*.7));
 SPECULAR=mix(.53,.19,caked);
 CLEARCOAT=mix(mix(.77,.03,soil),.0,max(caked,grime_cake));
 CLEARCOAT_ROUGHNESS=.23+cloud*.085+scratches*.095;
 NORMAL_MAP=texture(micro,UV*16.).rgb;
 NORMAL_MAP_DEPTH=(.065+soil*.16+caked*.29)*(1.-.85*smoothstep(.003,.024,footprint));
}
