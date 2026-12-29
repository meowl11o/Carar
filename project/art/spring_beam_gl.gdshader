shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint:source_color=vec3(1.,.87,.63);
uniform float strength=.035;
varying float axial;
void vertex(){
 axial=clamp(.5-VERTEX.y,0.,1.);
}
void fragment(){
 float fade=smoothstep(.015,.12,axial)*pow(1.-axial,1.35);
 // An extremely soft contribution on the inner beam; the silhouette fades
 // instead of displaying a bright translucent cone edge.
 float facing=pow(abs(dot(normalize(NORMAL),normalize(VIEW))),1.2);
 ALBEDO=tint;
 EMISSION=tint*.16;
 ALPHA=clamp(strength*fade*facing,0.,.13);
}
