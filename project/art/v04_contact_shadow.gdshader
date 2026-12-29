shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
// Terrain-following contact darkening, rather than a flat rectangle hovering
// halfway above ruts. The same 4 m terrain triangle interpolation as collision.
uniform sampler2D ao_tex:filter_linear,repeat_disable;
float h(vec2 p){
 float g=.9*sin(p.x*.034+.2)*cos(p.y*.026)+1.55*sin(p.y*.028)+.52*cos(p.x*.068-p.y*.011)+.41*sin(p.x*.1+p.y*.035);
 g=mix(0.,g,smoothstep(0.,1.,(length(p)-17.)/12.));
 g=mix(-.4,g,smoothstep(0.,1.,(length(p-vec2(-44.,-96.))-12.)/12.));
 g=mix(1.1,g,smoothstep(0.,1.,(length(p-vec2(59.,-121.))-16.)/12.));
 g=mix(-.4,g,smoothstep(0.,1.,(length(p-vec2(90.,-38.))-7.)/12.));
 float el=length((p-vec2(92.,6.))/vec2(43.,37.));
 if(el<1.17)g=mix(-3.9+1.6*el,g,smoothstep(0.,1.,(el-.79)/.38));
 return g;
}
float th(vec2 p){
 vec2 a=floor(p*.25)*4.;
 vec2 f=(p-a)*.25;
 float A=h(a), B=h(a+vec2(0.,4.)), C=h(a+vec2(4.,4.)), D=h(a+vec2(4.,0.));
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
 ALPHA=clamp(under+tyre,0.,.77);
}

