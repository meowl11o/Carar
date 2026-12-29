shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_color:hint_screen_texture,filter_linear,repeat_disable;
uniform float speed_blur:hint_range(0.0,0.04)=0.0;
uniform vec2 camera_blur=vec2(0.);
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 radial=uv-vec2(.5,.46);
 // Selective radial smear for longitudinal motion, plus directional smear
 // measured from the actual camera's rotation. HUD is in a later CanvasLayer.
 vec2 shift=radial*speed_blur+camera_blur;
 float rim=smoothstep(.04,.41,length(radial));
 shift*=mix(.48,1.,rim);
 vec4 color=texture(scene_color,uv)*.40;
 color+=texture(scene_color,clamp(uv-shift*.45,vec2(.001),vec2(.999)))*.21;
 color+=texture(scene_color,clamp(uv+shift*.45,vec2(.001),vec2(.999)))*.21;
 color+=texture(scene_color,clamp(uv-shift,vec2(.001),vec2(.999)))*.09;
 color+=texture(scene_color,clamp(uv+shift,vec2(.001),vec2(.999)))*.09;
 COLOR=vec4(color.rgb,1.);
}
