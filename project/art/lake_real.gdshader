shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
uniform sampler2D panorama:filter_linear_mipmap,repeat_enable;
uniform sampler2D planar_tex:source_color,filter_linear,repeat_disable;
uniform float has_planar=0.0;
uniform sampler2D shore_profile:filter_linear_mipmap,repeat_disable;
uniform float has_shore_profile=0.;
uniform float ice_amount=1.;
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
// Nearest Voronoi-cell edge: fractures in the thin, thawing ice.
// Only called within the ice band; open-water rendering stays inexpensive.
float fracture(vec2 p){
 vec2 cell=floor(p),f=fract(p);
 float a=9.,b=9.;
 for(int y=-1;y<=1;y++){for(int x=-1;x<=1;x++){
  vec2 q=vec2(float(x),float(y));vec2 j=vec2(hash(cell+q),hash(cell+q+vec2(19.3,4.7)));
  vec2 d=q+.11+j*.78-f;float h=dot(d,d);
  if(h<a){b=a;a=h;}else{b=min(b,h);}
 }}
 return 1.-smoothstep(.012,.035,sqrt(b)-sqrt(a));
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz;float footprint=max(length(dFdx(p)),length(dFdy(p)));vec2 slope=vec2(0.);float tt=TIME*.52;
 vec4 prof=texture(shore_profile,(p-vec2(40.5,-39.5))/vec2(103.,91.));
 float depth=mix(max(.0,-1.98-bed_height(p)),prof.r*4.,has_shore_profile);
 // Distance measured from the exact game collision mesh's shoreline,
 // not from an ellipse approximation. Width varies naturally around bays.
 float shore_distance=mix(depth*5.2,prof.g*15.,has_shore_profile);
 float broad=mix(n(p*.10),prof.b,has_shore_profile);
 float fine=mix(n(p*.61),prof.a,has_shore_profile);
 float width=(.8+broad*4.4+fine*.8)*ice_amount;
 float ragged=(n(p*1.6)-.5)*.37+(n(p*.53)-.5)*.65;
 float seam_distance=shore_distance-width+ragged;
 float ice=(1.-smoothstep(-.16,.19,seam_distance))*smoothstep(.01,.20,ice_amount);
 // Disconnected remnants along the ice/water interface.
 float floe=smoothstep(.57,.74,n(p*1.22))*smoothstep(.42,.82,fine);
 ice=max(ice,floe*(1.-smoothstep(.1,1.3,seam_distance))*.84*smoothstep(-.35,.16,seam_distance)*ice_amount);
 float rim=exp(-pow(seam_distance*5.,2.))*ice_amount;
 slope+=wave(p,normalize(vec2(.84,.34)),1.02,.049,tt*.73);
 slope+=wave(p,normalize(vec2(.67,-.74)),2.43,.035,tt*1.1);
 slope+=wave(p,normalize(vec2(-.42,.91)),3.63,.023,tt*1.75);
 slope+=wave(p,normalize(vec2(.84,-.23)),7.13,.011,tt*2.7);
 slope+=wave(p,normalize(vec2(.42,.91)),13.5,.009,tt*3.1)*(1.-smoothstep(.055,.30,footprint));
 slope+=vec2(n(p*5.4+tt*.4)-.5,n(p*5.4-tt*.21+vec2(9.2,3.3))-.5)*.021;
 slope*=mix(.48,.025,ice);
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
 float shallow=exp(-depth*2.4);
 vec3 water=mix(vec3(.018,.068,.076),vec3(.13,.129,.072),shallow*.92);
 water*=.91+.22*n(p*.57);
 float glint=pow(max(0.,dot(ref,normalize(sun_dir))),126.)*.42*daylight;
 float seam=sin(dot(p,vec2(4.4,6.1))+n(p*.4)*3.1-tt*.4);
 float foam=exp(-pow((depth-.055)*17.,2.))*smoothstep(.77,1.,n(p*4.3)+seam*.045)*.20;
 vec3 base=mix(water,reflected,.17+.75*fres);
 // Fresh slush, dark translucent bare ice and opaque weathered snow crust.
 // Preserve the genuine mirrored scenery, attenuating reflections by ice roughness.
 float frost=0.;float cracks=0.;vec3 shelf=vec3(.12,.20,.23);
 if(ice>.001){
  float cloudy=n(p*.71+vec2(11.9,4.3))*.67+mix(n(p*3.1),.5,smoothstep(.08,.35,footprint))*.33;
  frost=smoothstep(.37,.73,cloudy)*(.56+.44*(1.-smoothstep(.2,4.7,shore_distance)));
  cracks=fracture(p*.38+vec2(n(p*.17),n(p*.14+vec2(7.5))))*.49;
  cracks*=smoothstep(.17,.55,n(p*1.05)+fine*.26)*(1.-smoothstep(.055,.34,footprint));
  vec3 dark_ice=mix(vec3(.055,.105,.118),reflected,.21+.35*fres);
  vec3 crust=mix(vec3(.29,.38,.42),vec3(.62,.67,.67),cloudy);
  shelf=mix(dark_ice,crust,frost*.88);
  shelf=mix(shelf,vec3(.46,.59,.63),cracks*(1.-frost*.5));
  shelf*=.90+.13*mix(n(p*5.3),.5,smoothstep(.055,.25,footprint));
 }
 vec3 surface=mix(base,shelf,ice);
 float slush=rim*smoothstep(.35,.68,n(p*3.8))*max(ice_amount,ice);
 foam*=1.-ice;
 ALBEDO=surface*.66+vec3(.16,.18,.15)*foam+vec3(.15,.19,.19)*slush;
 EMISSION=mix(base*(.20+.40*daylight),shelf*(.16+.30*daylight),ice)+vec3(1.,.80,.51)*glint*(1.-ice*.90)+vec3(.12,.13,.11)*foam;
 ROUGHNESS=mix(.085+.045*n(p*.33+tt*.13),mix(.29,.82,frost),ice);METALLIC=0.;SPECULAR=mix(.24,.38,ice);
 NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);
}

