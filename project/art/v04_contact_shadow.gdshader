shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
// Terrain-following contact darkening, rather than a flat rectangle hovering
// halfway above ruts. The same 2 m terrain triangle interpolation as collision.
uniform sampler2D ao_tex:filter_linear,repeat_disable;
uniform float strength=1.;
// RG-packed collision-height texture, 1/4096 metre quantisation. No filtered sampling.
uniform sampler2D road_height:filter_nearest,repeat_disable;
float h(ivec2 cell){
 vec2 v=texelFetch(road_height,cell,0).rg;
 return (round(v.r*255.)*256.+round(v.g*255.))/4096.-8.;
}
float th(vec2 p){
 vec2 pos=clamp((p+vec2(200.,204.))*.5,vec2(0.),vec2(202.,154.));
 ivec2 i=ivec2(min(floor(pos),vec2(201.,153.)));
 vec2 f=pos-vec2(i);
 float A=h(i), B=h(i+ivec2(0,1)), C=h(i+ivec2(1,1)), D=h(i+ivec2(1,0));
 return f.y>=f.x?(1.-f.y)*A+(f.y-f.x)*B+f.x*C:(1.-f.x)*A+f.y*C+(f.x-f.y)*D;
}
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float y=th(world.xz)+.015;
 if(abs(world.x)<4.03&&abs(world.z)<4.99)y=max(y,.128);
 VERTEX.y=y-MODEL_MATRIX[3].y;
}
void fragment(){
 vec2 p=(UV-.5)*vec2(2.40,4.72);
 float under=texture(ao_tex,UV).a*.56;
 float tyre=.40*exp(-pow((abs(p.x)-.88)/.14,2.)-pow((abs(p.y)-1.35)/.24,2.));
 ALBEDO=vec3(.012,.017,.013);
 ALPHA=clamp(under+tyre,0.,.77)*strength;
}

