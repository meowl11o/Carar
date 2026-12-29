extends RefCounted
# Stateless adapter called only by district surface processing. All original
# scan texture maps, UV transforms and vertex colours are preserved.
const ROOF_KEYS=["roof","rustroof","roofridge","roof_zinc","roof_aged","roof_rust","roof_olive"]
const WALL_KEYS=["house_sage","house_ochre","house_blue","house_gray","house_natural","house_brick","house_plaster","shed_side","shed_gable","shed_door","shed_post","worn_trim","green_trim","brown_trim","fence_board","brick_plinth","stone_base"]
static func wrap(m:Material,old:Material,key:String,is_district:bool)->Material:
 if not is_district or not m is StandardMaterial3D or not (key in ROOF_KEYS or key in WALL_KEYS):return m
 var st=m as StandardMaterial3D
 var ret=ShaderMaterial.new();ret.shader=preload("res://art/spring_roof.gdshader")
 ret.resource_name=key+" • ранняя весна"
 ret.set_shader_parameter("finish_color",st.albedo_color)
 ret.set_shader_parameter("finish_scale",Vector2(st.uv1_scale.x,st.uv1_scale.y))
 ret.set_shader_parameter("finish_offset",Vector2(st.uv1_offset.x,st.uv1_offset.y))
 ret.set_shader_parameter("finish_rough",st.roughness)
 ret.set_shader_parameter("finish_metal",st.metallic)
 ret.set_shader_parameter("finish_spec",st.metallic_specular)
 ret.set_shader_parameter("normal_scale",st.normal_scale)
 ret.set_shader_parameter("use_a",1. if st.albedo_texture!=null else 0.)
 if st.albedo_texture!=null:ret.set_shader_parameter("finish_a",st.albedo_texture)
 ret.set_shader_parameter("use_n",1. if st.normal_enabled and st.normal_texture!=null else 0.)
 if st.normal_texture!=null:ret.set_shader_parameter("finish_n",st.normal_texture)
 ret.set_shader_parameter("use_r",1. if st.roughness_texture!=null else 0.)
 if st.roughness_texture!=null:ret.set_shader_parameter("finish_r",st.roughness_texture)
 ret.set_shader_parameter("use_vertex_color",1. if st.vertex_color_use_as_albedo else 0.)
 ret.set_shader_parameter("roof",1. if key in ROOF_KEYS else 0.)
 ret.set_shader_parameter("snow_amount",.72 if key=="roofridge" else .85)
 return ret
