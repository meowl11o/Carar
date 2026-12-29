shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_opaque,specular_schlick_ggx;
// Automotive laminated glass: modest normal-incidence reflection, pronounced at grazing angles.
// Wiper arc reduces dust on the front windscreen only; clear for first-person driving.
uniform vec3 tint:source_color=vec3(.60,.71,.67);
uniform sampler2D micro:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec4 crash_glass=vec4(0.);
uniform vec2 crash_front=vec2(0.,1.26);
uniform vec2 crash_rear=vec2(0.,1.26);
uniform vec2 crash_left=vec2(0.,1.26);
uniform vec2 crash_right=vec2(0.,1.26);
varying vec3 glass_pos;
varying vec3 glass_normal;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
void vertex(){glass_pos=VERTEX;glass_normal=NORMAL;}
void fragment(){
 float ndv=clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.,1.);
 float fresnel=.042+.958*pow(1.-ndv,5.);
 vec2 p=vec2(glass_pos.x+glass_pos.z*.65,glass_pos.y);
 float lower=1.-smoothstep(1.06,1.29,glass_pos.y);
 float edge=clamp(lower*.5+smoothstep(.63,.84,abs(glass_pos.x))*.4,0.,1.);
 float footprint=length(fwidth(p));
 float dry_trail=pow(n(vec2(p.x*91.,p.y*5.)),3.)*(1.-smoothstep(.004,.014,footprint));
 float grime=(.11+.42*lower+.47*edge)*(.28+.39*n(p*14.)+.22*dry_trail);
 float windscreen=smoothstep(.55,.9,abs(glass_normal.z))*step(glass_pos.z,-.52);
 float w1=length(vec2(glass_pos.x+.44,glass_pos.y-1.064));
 float w2=length(vec2(glass_pos.x-.23,glass_pos.y-1.064));
 float wiped=max(smoothstep(.06,.12,w1)*(1.-smoothstep(.38,.41,w1)),
                 smoothstep(.06,.12,w2)*(1.-smoothstep(.4,.43,w2)));
 grime*=1.-wiped*windscreen*.87;
 ALBEDO=mix(tint,vec3(.43,.43,.36),grime*.22);
 METALLIC=.04;
 ROUGHNESS=.13+grime*.32+.05*smoothstep(.002,.016,footprint);
 SPECULAR=.61;
 CLEARCOAT=.34;
 CLEARCOAT_ROUGHNESS=.16;
 ALPHA=clamp(.018+fresnel*.42+grime*.09,.028,.53);
 NORMAL_MAP=texture(micro,UV*16.).rgb;
 NORMAL_MAP_DEPTH=.018*(1.-.75*smoothstep(.003,.024,footprint));
 // Local body coordinates preserve independent front/rear/side crack fields.
 bool side=abs(glass_normal.x)>abs(glass_normal.z);
 bool left=glass_pos.x<0.;
 bool front=glass_pos.z<.05;
 float damage=side?(left?crash_glass.z:crash_glass.w):(front?crash_glass.x:crash_glass.y);
 if(damage>.07){
  vec2 origin=side?(left?crash_left:crash_right):(front?crash_front:crash_rear);
  vec2 q=vec2(side?glass_pos.z:glass_pos.x,glass_pos.y)-origin;
  float r=length(q);
  float a=atan(q.y,q.x);
  float spoke=abs(sin(a*7.+.4*sin(a*3.)+r*2.7))*r;
  float ring=abs(sin(r*43.+.32*cos(a*9.)))/43.;
  float antialias=max(.0014,length(fwidth(q))*1.1);
  float fracture=max((1.-smoothstep(.0008,.0016+antialias,spoke)),(1.-smoothstep(.00055,.0014+antialias,ring))*.82);
  fracture*=1.-smoothstep(damage*.38,damage*.78,r);
  float core=(1.-smoothstep(.01,.045,r))*damage;
  ALBEDO=mix(ALBEDO,vec3(.76,.87,.85),clamp(fracture*.94+core,0.,1.));
  ALPHA=max(ALPHA,clamp(fracture*.88+core,0.,.94));
  ROUGHNESS=max(ROUGHNESS,fracture*.52);
  // Laminated windscreen keeps its sheet; other tempered windows shed shards.
  if((side||!front)&&damage>.88 && r<damage*.23 && n(q*26.)>.56)ALPHA=0.;
 }
}
