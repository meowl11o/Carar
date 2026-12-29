shader_type sky;
// CC0 panorama; use the photograph's real cloud structure with a calibrated
// daylight exposure, atmospheric horizon and correctly oriented solar azimuth.
uniform sampler2D panorama:filter_linear_mipmap,repeat_enable;
uniform float daylight=1.;
uniform float azimuth=0.0;
uniform vec3 sunset:source_color=vec3(.93,.65,.42);
uniform vec3 sun_dir=vec3(-.6,.38,-.55);
uniform float night_amount=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
vec2 sky_uv(vec3 rd){
 float theta=atan(rd.x,rd.z)+azimuth;
 float e=asin(clamp(rd.y,-1.,1.));
 float s=clamp(asin(clamp(sun_dir.y,-1.,1.)),.08,1.35);
 if(e>=0.){
  // Photograph's solar elevation = 37.97 deg. Warp the upper hemisphere
  // around it, retaining the level horizon and zenith. Visible and reflected
  // solar highlight now follows the directional light throughout the day.
  e=e<s? e/s*.6627 : .6627+(e-s)/(PI*.5-s)*(PI*.5-.6627);
 }
 return vec2(theta/(2.*PI)+.5,.5-e/PI);
}
void sky(){
 vec3 rd=normalize(EYEDIR);
 vec2 uv=sky_uv(rd);
 vec3 photo=texture(panorama,uv).rgb;
 // Gentle shoulder preserves white clouds rather than exposing the raw HDRI
 // as a dim, oversaturated background. The actual sun remains HDR radiance.
 vec3 base=photo*1.73/(1.+photo*.47);
 float haze=pow(1.-clamp(rd.y,0.,1.),5.5);
 vec3 clear=mix(vec3(.135,.28,.52),vec3(.46,.59,.65),haze);
 base=mix(base,clear,.10+.23*haze);
 float cloud_warmth=pow(max(0.,dot(rd,normalize(sun_dir))),9.);
 vec3 evening=mix(base*.58,base*sunset*1.12,haze*.72+cloud_warmth*.22);
 vec3 noct=vec3(.0035,.0068,.018)*(1.+haze*.7);
 float stars=step(.99975,hash(floor(vec2(fract(uv.x),uv.y)*vec2(2400.,1200.))))*smoothstep(.15,.55,rd.y);
 noct+=vec3(.18,.22,.30)*stars*night_amount;
 vec3 c=mix(noct,mix(evening,base,daylight),clamp(daylight*.97+(1.-night_amount)*.06,0.,1.));
 float disc=smoothstep(.99982,.99997,dot(rd,normalize(sun_dir)))*(1.-night_amount);
 c+=vec3(3.5,2.7,1.85)*disc;
 if(rd.y<.0)c=mix(c,vec3(.115,.132,.102)*daylight+.006,smoothstep(0.,.26,-rd.y));
 COLOR=c;
}

