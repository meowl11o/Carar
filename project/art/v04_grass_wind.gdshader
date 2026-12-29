shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Same data map, UVs and snow coverage as the terrain and grip system.
uniform sampler2D snow_mask:repeat_disable,filter_linear_mipmap;
uniform float burial_strength=1.;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float cover=textureLod(snow_mask,(world.xz+vec2(200.,204.))/vec2(402.,304.),0.).r;
 // Surviving tawny shoots emerge gradually from thawed patches. Dense snow
 // buries low blades below the surface; reed stalks retain extra height.
 float buried=smoothstep(.35,.82,cover)*burial_strength;
 VERTEX.y=mix(VERTEX.y,min(VERTEX.y,-.072),buried);
 float gust=.58*sin(world.x*.37+world.z*.21+TIME*1.35)+.34*sin(world.z*.73-TIME*1.03);
 float tip=clamp(UV.y,0.,1.);tip*=tip;
 float wind=(1.-buried)*(1.-smoothstep(14.,25.,distance(world,CAMERA_POSITION_WORLD)));
 VERTEX.x+=(.016+gust*.027)*tip*wind;
 VERTEX.z+=.021*sin(world.x*.31+TIME*1.24)*tip*wind;
}
void fragment(){
 vec3 up=VIEW_MATRIX[1].xyz;
 NORMAL=normalize(mix(NORMAL,up,.68));
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.90;SPECULAR=0.;
 EMISSION=ALBEDO*.025;
}
