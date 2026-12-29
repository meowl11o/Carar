shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
uniform sampler2D panorama:filter_linear_mipmap,repeat_enable;
uniform sampler2D planar_tex:source_color,filter_linear,repeat_disable;
uniform float has_planar=0.0;
uniform float daylight=1.;
uniform float azimuth=0.;
uniform vec3 sun_dir=vec3(-.50,.45,-.45);
varying vec3 wp;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
vec2 wave(vec2 p,vec2 d,float f,float amp,float phase){return amp*d*cos(dot(p,d)*f+phase);}
float bed_height(vec2 p){
 float g=.9*sin(p.x*.034+.2)*cos(p.y*.026)+1.55*sin(p.y*.028)+.52*cos(p.x*.068-p.y*.011)+.41*sin(p.x*.1+p.y*.035);
 float el=length((p-vec2(92.,6.))/vec2(43.,37.));
 if(el<1.17)g=mix(-3.9+1.6*el,g,smoothstep(0.,1.,(el-.79)/.38));
 return g;
}
vec2 sky_uv(vec3 rd){
 float theta=atan(rd.x,rd.z)+azimuth;
 float e=asin(clamp(rd.y,-1.,1.));
 float s=clamp(asin(clamp(sun_dir.y,-1.,1.)),.08,1.35);
 if(e>=0.)e=e<s?e/s*.6627:.6627+(e-s)/(PI*.5-s)*(PI*.5-.6627);
 return vec2(theta/(2.*PI)+.5,.5-e/PI);
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz;vec2 slope=vec2(0.);float tt=TIME*.52;
 slope+=wave(p,normalize(vec2(.84,.34)),1.02,.049,tt*.73);
 slope+=wave(p,normalize(vec2(.67,-.74)),2.43,.035,tt*1.1);
 slope+=wave(p,normalize(vec2(-.42,.91)),3.63,.023,tt*1.75);
 slope+=wave(p,normalize(vec2(.84,-.23)),7.13,.011,tt*2.7);
 slope+=wave(p,normalize(vec2(.42,.91)),13.5,.009,tt*3.1);
 slope+=vec2(n(p*5.4+tt*.4)-.5,n(p*5.4-tt*.21+vec2(9.2,3.3))-.5)*.021;
 vec3 wn=normalize(vec3(slope.x,1.,slope.y));vec3 vr=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 float fres=.035+.965*pow(1.-clamp(dot(wn,vr),0.,1.),4.5);
 vec3 ref=reflect(-vr,wn);vec3 hdr=textureLod(panorama,sky_uv(ref),.75).rgb;
 vec3 sky=hdr*1.50/(1.+hdr*.55)*daylight;
 // Genuine mirrored game camera, with ripples perturbing the reflected ray.
 // In distant/economy views use the calibrated HDRI rather than a second render.
 vec2 distorted=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+slope*vec2(.105,.068);
 vec3 scene_ref=texture(planar_tex,clamp(distorted,vec2(.002),vec2(.998))).rgb;
 float frame_edge=smoothstep(.0,.075,min(distorted.x,1.-distorted.x))*smoothstep(.0,.075,min(distorted.y,1.-distorted.y));
 vec3 reflected=mix(sky,scene_ref*1.03,has_planar*frame_edge);
 float depth=max(.0,-1.98-bed_height(p));
 float shallow=exp(-depth*2.4);
 vec3 water=mix(vec3(.018,.068,.076),vec3(.13,.129,.072),shallow*.92);
 water*=.91+.22*n(p*.57);
 float glint=pow(max(0.,dot(ref,normalize(sun_dir))),126.)*.42*daylight;
 float seam=sin(dot(p,vec2(4.4,6.1))+n(p*.4)*3.1-tt*.4);
 float foam=exp(-pow((depth-.055)*17.,2.))*smoothstep(.77,1.,n(p*4.3)+seam*.045)*.20;
 vec3 base=mix(water,reflected,fres*.88);
 ALBEDO=base*.66+vec3(.16,.18,.15)*foam;
 EMISSION=base*(.20+.40*daylight)+vec3(1.,.80,.51)*glint+vec3(.12,.13,.11)*foam;
 ROUGHNESS=.14+.075*n(p*.33+tt*.13);METALLIC=0.;SPECULAR=.24;
 NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);
}

