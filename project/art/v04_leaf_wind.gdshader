shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform float shade=1.;
uniform float wind_strength=1.;
uniform sampler2D leaf:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
void vertex(){
 // Far LODs skip all wind vertex arithmetic and keep the same silhouette.
 if (wind_strength > .01) {
  vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  float tip=clamp(VERTEX.y/6.,0.,1.)*wind_strength;
  float gust=.60*sin(world.x*.31+world.z*.24+TIME*.92)+.24*sin(world.x*.66+TIME*1.27);
  VERTEX.x+=gust*.075*tip;
  VERTEX.z+=sin(world.z*.34+TIME*.89)*.041*tip;
 }
}
void fragment(){
 vec4 tex=texture(leaf,UV);
 ALBEDO=tex.rgb*COLOR.rgb*shade;
 ALPHA=tex.a;
 ALPHA_SCISSOR_THRESHOLD=.48;
 ROUGHNESS=.93;SPECULAR=0.;
 EMISSION=ALBEDO*.035;
}

