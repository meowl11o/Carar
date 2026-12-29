shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D finish_a:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D finish_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D finish_r:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 finish_color:source_color=vec4(1.);
uniform vec2 finish_scale=vec2(1.);
uniform vec2 finish_offset=vec2(0.);
uniform float finish_rough=.8;
uniform float finish_metal=.1;
uniform float finish_spec=.32;
uniform float normal_scale=.4;
uniform float use_a=1.;
uniform float use_n=1.;
uniform float use_r=0.;
uniform float use_vertex_color=0.;
uniform float roof=1.;
uniform float snow_amount=.8;
varying vec3 wp;
varying vec3 wn;
varying vec4 vc;
float rnd(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float nn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(rnd(i),rnd(i+vec2(1.,0.)),f.x),mix(rnd(i+vec2(0.,1.)),rnd(i+vec2(1.,1.)),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);vc=COLOR;}
void fragment(){
 float foot=max(length(dFdx(wp)),length(dFdy(wp)));
 vec2 uv=UV*finish_scale+finish_offset;
 vec3 col=finish_color.rgb*mix(vec3(1.),texture(finish_a,uv).rgb,use_a)*mix(vec3(1.),vc.rgb,use_vertex_color);
 float rough=mix(finish_rough,texture(finish_r,uv).r,use_r);
 vec3 nm=mix(vec3(.5,.5,1.),texture(finish_n,uv).rgb,use_n);
 // Darker weathering tracks and capillary damp in weather-exposed wood.
 // Corrugation and directional normal maps remain visible beneath runoff.
 vec3 no=normalize(wn);
 float drip=nn(vec2(wp.x+wp.z,wp.y)*vec2(2.4,.28));
 float mottled=nn(wp.xz*.78+wp.y*.29);
 float weather=smoothstep(.35,.91,drip*.58+mottled*.42);
 float wet=mix(weather*.28,weather*.45,roof);
 col*=mix(vec3(1.),vec3(.70,.77,.78),wet);
 rough=mix(rough,.43,wet*.62);
 float snow=0.;float slush=0.;float granular=0.;
 if(roof>.5 && FRONT_FACING && no.y>.34){
  // Drifts collect on north-facing slopes; irregular thaw exposes broad
  // sheets of metal. The mask is world-space so it crosses roof panel seams.
  float shade=.12-.18*no.x-.05*no.z;
  float large=nn(wp.xz*.29+vec2(14.1,-.8));
  float lobes=nn(wp.xz*.83+large*.7);
  float small=mix(nn(wp.xz*2.7+vec2(1.7,-8.2)),.5,smoothstep(.11,.40,foot));
  float field=large*.59+lobes*.29+small*.12+shade;
  float slope=smoothstep(.34,.74,no.y);
  float cut=.57-(snow_amount-.6)*.18;
  snow=smoothstep(cut-.026,cut+.031,field)*slope;
  slush=(smoothstep(cut-.097,cut-.008,field)-smoothstep(cut-.014,cut+.045,field))*slope;
  float grains=mix(nn(wp.xz*19.),.5,smoothstep(.018,.075,foot));
  granular=grains;
  vec3 snow_col=mix(vec3(.59,.66,.68),vec3(.87,.90,.88),clamp(.17+lobes*.48+grains*.22,0.,1.));
  snow_col*=.93+.07*small;
  col=mix(col,col*vec3(.61,.67,.67),slush*.64);
  col=mix(col,snow_col,snow);
  rough=mix(rough,.47,slush*.62);
  rough=mix(rough,.87+.08*grains,snow);
  // A melt crust is a smoother microfacet than corrugated metal; a hint of
  // granular relief remains, without displacing original roof geometry.
  vec3 melt_nm=vec3(.5+(grains-.5)*.045,.5+(small-.5)*.065,1.);
  nm=mix(nm,melt_nm,snow*.87);
 }
 ALBEDO=col;
 ROUGHNESS=clamp(max(rough,.82*smoothstep(.12,.75,foot)),.17,.99);
 METALLIC=finish_metal*(1.-snow);
 SPECULAR=mix(finish_spec,.31,snow);
 NORMAL_MAP=nm;NORMAL_MAP_DEPTH=normal_scale*(1.-snow*.53)*(1.-.55*smoothstep(.10,.85,foot));
}
