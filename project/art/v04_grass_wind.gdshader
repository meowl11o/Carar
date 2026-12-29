shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float gust=.58*sin(world.x*.37+world.z*.21+TIME*1.35)+.34*sin(world.z*.73-TIME*1.03);
 float tip=pow(clamp(UV.y,0.,1.),1.8);
 VERTEX.x+=(.016+gust*.027)*tip;
 VERTEX.z+=.021*sin(world.x*.31+TIME*1.24)*tip;
}
void fragment(){
 vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 NORMAL=normalize(mix(NORMAL,up,.68));
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.90;SPECULAR=.16;
 EMISSION=ALBEDO*.025;
}

