shader_type spatial;
render_mode cull_disabled;
uniform vec3 deep:source_color=vec3(.11,.23,.25);
uniform vec3 shallows:source_color=vec3(.38,.47,.32);
uniform vec3 sky_tint:source_color=vec3(.53,.69,.74);
uniform vec3 sun_dir=vec3(-.58,.42,-.45);
uniform float daylight=1.;
varying vec3 world_p;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
vec2 wave(vec2 p,vec2 d,float f,float amp,float phase){return amp*d*cos(dot(p,d)*f+phase);}
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=world_p.xz;vec2 s=vec2(0.);float tt=TIME*.67;
 s+=wave(p,normalize(vec2(.84,.34)),1.02,.054,tt*.73);
 s+=wave(p,normalize(vec2(.67,-.74)),2.43,.032,tt*1.1);
 s+=wave(p,normalize(vec2(-.42,.91)),3.63,.022,tt*1.75);
 s+=wave(p,normalize(vec2(.84,-.23)),7.13,.011,tt*2.7);
 s+=vec2(n(p*5.4+tt*.4)-.5,n(p*5.4-tt*.21+vec2(9.2,3.3))-.5)*.035;
 vec3 wn=normalize(vec3(s.x,1.,s.y));vec3 vr=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 float f=.025+.78*pow(1.-clamp(dot(wn,vr),0.,1.),4.);
 float shore=length((p-vec2(92.,6.))/vec2(43.,37.));float sand=smoothstep(.72,1.025,shore);
 vec3 water=mix(deep,shallows,sand*.76)*(.9+.16*n(p*.17));vec3 reflected=mix(sky_tint,vec3(.35,.47,.46),.30+.13*n(p*.18+s*3.));
 vec3 refl=reflect(-vr,wn);float glint=pow(max(0.,dot(refl,normalize(sun_dir))),max(14.,42.+n(p*1.7)*28.))*.65;
 ALBEDO=mix(water,reflected,f)+vec3(1.,.79,.49)*glint*daylight;
 EMISSION=mix(water,reflected,f)*(.11+.12*daylight)+vec3(.76,.55,.31)*glint*.65*daylight;
 ROUGHNESS=.20+.22*n(p*.33+tt*.13);METALLIC=.15;SPECULAR=.43;NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);
}

