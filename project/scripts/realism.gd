extends RefCounted
# Scan-based PBR surface library. Original game geometry stays untouched.
const SCANS="res://art/scans/"
var mats:Dictionary={}
var ground_material:ShaderMaterial
var road_hidden:ShaderMaterial
func tex(k:String)->Texture2D:
 for ext in [".jpg",".png",".hdr",".exr"]:
  var p=SCANS+k+ext
  if ResourceLoader.exists(p):return load(p)
 return null
func terrain()->ShaderMaterial:
 if ground_material:return ground_material
 var m=ShaderMaterial.new();m.shader=load("res://art/terrain_real.gdshader")
 for k in ["grass","dry","earth","gravel","asphalt","sand"]:
  var src="drygrass" if k=="dry" else ("green" if k=="grass" else k)
  m.set_shader_parameter(k+"_a",tex(src+"_albedo"));m.set_shader_parameter(k+"_n",tex(src+"_normal"))
 m.set_shader_parameter("road_mask",load("res://art/road_material_mask.png"))
 m.set_shader_parameter("landscape_mask",load("res://art/landscape_mask.png"))
 m.set_shader_parameter("forest_a",tex("forest_albedo"));m.set_shader_parameter("forest_n",tex("forest_normal"))
 ground_material=m;return m
func hidden()->ShaderMaterial:
 if road_hidden:return road_hidden
 road_hidden=ShaderMaterial.new();road_hidden.shader=load("res://art/invisible_road.gdshader");return road_hidden
func tint_for(k:String)->Color:
 var cols={"wood":"#dfd1bd","planks":"#dad0ba","oiledwood":"#bda78d","creamwood":"#f5f0dc","siding":"#accaC1","paintwood":"#9dbbb0","rustroof":"#ad9381","roof":"#a8b2b1","brick":"#e0c3aa","dirtycream":"#d4d1c5","seat":"#d4ac8d","seatpanel":"#b69173","leather":"#e3bea0","seatdark":"#a88a71","wooddash":"#b3a28a","headliner":"#d5d0bf","carpet":"#44463d","bark":"#acaca4","birch":"#c7c5b6","gunmetal":"#595e58","iron":"#8c9690","blue":"#a5bac6","brickred":"#ccad9c"}
 return Color(cols.get(k,"#f1f0ec"))
func scan_material(old:StandardMaterial3D,key:String,kind:String,scale:float,metal=0.,rough=.88)->StandardMaterial3D:
 var m=old.duplicate() as StandardMaterial3D
 m.resource_name=key+" • scan";m.albedo_color=tint_for(key)
 m.albedo_texture=tex(kind+"_albedo");m.normal_enabled=true;m.normal_texture=tex(kind+"_normal")
 m.normal_scale=.72 if key not in ["leather","seat","headliner","seatdark","carpet","wooddash"] else .4
 m.metallic=metal;m.roughness=rough
 var rt=tex(kind+"_rough")
 if rt:m.roughness_texture=rt;m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;m.roughness=1.
 m.uv1_scale=Vector3(scale,scale,1.)
 m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 m.vertex_color_use_as_albedo=false
 m.metallic_specular=.35
 return m
func improved(old:Material,modelname:String)->Material:
 if not old is StandardMaterial3D:return old
 var k=old.resource_name
 # Imported materials may have numeric suffixes; retain original model name.
 if k.ends_with("Material"):return old
 var id=modelname+"|"+k
 if mats.has(id):return mats[id]
 var m:Material=null
 var isdistrict=modelname=="district"
 if modelname=="ground":
  m=terrain()
 elif isdistrict and k in ["asphalt","gravel","soil"]:m=hidden()
 elif modelname.ends_with("_impostor"):
  var leaf=old.duplicate() as StandardMaterial3D;leaf.albedo_color=Color(.64,.70,.61,1.);leaf.roughness=.99;leaf.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;leaf.alpha_scissor_threshold=.43;m=leaf
 elif k=="fresh_blade":
  var wind=ShaderMaterial.new();wind.shader=load("res://art/v04_grass_wind.gdshader");m=wind
 elif k.ends_with("04") and (k.find("branch")>=0 or k.find("leaf")>=0 or k.find("young")>=0) and old.albedo_texture!=null:
  var leaf=ShaderMaterial.new();leaf.shader=load("res://art/v04_leaf_wind.gdshader");leaf.set_shader_parameter("leaf",old.albedo_texture);leaf.set_shader_parameter("shade",.82 if modelname.ends_with("_far") else .94);m=leaf
 elif modelname in ["wagon","bonnet"] and k in ["paint","paint2","ivory"]:
  var s=ShaderMaterial.new();s.shader=load("res://art/car_enamel.gdshader")
  var enamel=Color("#355b50") if k=="paint" else (Color("#2b453e") if k=="paint2" else Color("#bdb8a6"))
  s.set_shader_parameter("enamel",enamel);s.set_shader_parameter("dirt_a",tex("earth_albedo"));s.set_shader_parameter("micro",tex("micro_normal"))
  s.set_shader_parameter("local_dirt",0.0 if modelname=="bonnet" or k=="ivory" else 1.0);m=s
 elif modelname=="wagon" and k=="glass":
  var s=ShaderMaterial.new();s.shader=load("res://art/glass_real.gdshader");s.set_shader_parameter("micro",tex("micro_normal"));m=s
 elif k in ["wood","oiledwood"]:m=scan_material(old,k,"wood",1.0)
 elif k in ["planks","creamwood"]:m=scan_material(old,k,"planks",2.0)
 elif k=="siding":m=scan_material(old,k,"paintwood",2.6)
 elif k in ["rustroof","roof","roofridge"]:m=scan_material(old,k,"roof",.74,.35)
 elif k in ["concrete","dirtycream"]:m=scan_material(old,k,"concrete",1.)
 elif k=="brick":m=scan_material(old,k,"brick",1.05)
 elif isdistrict and k=="blue":m=scan_material(old,k,"plaster",1.05)
 elif isdistrict and k=="brickred":m=scan_material(old,k,"brick",1.05)
 elif k=="bark":m=scan_material(old,k,"bark",1.9)
 elif k=="birch":
  var bm=scan_material(old,k,"bark",1.6);bm.albedo_texture=tex("birch_albedo");bm.albedo_color=Color("#e0decb");m=bm
 elif modelname in ["wagon","steering","column"] and k in ["seat","seatpanel","leather","seatdark","headliner","carpet","softdash","plastic","wooddash"]:
  var skin={"seat":"carleather","seatpanel":"carcloth","leather":"carleather","seatdark":"carleatherdark","headliner":"carheadliner","carpet":"carpetfine","softdash":"carvinyl","plastic":"carvinyl","wooddash":"carwalnut"}
  var tile={"seat":4.5,"seatpanel":6.0,"leather":4.5,"seatdark":5.0,"headliner":6.0,"carpet":5.0,"softdash":4.0,"plastic":4.0,"wooddash":2.0}
  var pm=scan_material(old,k,skin[k],tile[k]);pm.albedo_color=Color.WHITE;pm.normal_scale=.30 if k in ["leather","seat","seatdark","wooddash"] else .48;pm.metallic_specular=.38;m=pm
 elif k in ["seat","seatpanel","leather","seatdark"]:m=scan_material(old,k,"leather",5.)
 elif k=="wooddash":m=scan_material(old,k,"dashwood",2.8,.02,.42)
 elif modelname=="wheel" and k in ["rubber","tyretread"]:
  var s=ShaderMaterial.new();s.shader=load("res://art/car_tyre_v4.gdshader");s.set_shader_parameter("sidewall",tex("tyreletter"));s.set_shader_parameter("micro",tex("micro_normal"))
  s.set_shader_parameter("tread",1.0 if k=="tyretread" else 0.0);m=s
 elif modelname in ["wagon","bonnet","wheel","column","steering","engine","radiator","battery"] and k in ["chrome","al","rim","hub","bolthead","gunmetal","enginecast","iron","black","plastic","softdash","rubber","tyretread","seal","headliner","carpet","mirrorglass"]:
  var mm=old.duplicate() as StandardMaterial3D;mm.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  if k in ["chrome","al","rim","hub","bolthead","mirrorglass"]:
   mm.metallic=.95 if k=="mirrorglass" else (.87 if k=="chrome" else .72);mm.roughness=.12 if k=="mirrorglass" else (.24 if k=="chrome" else .36);mm.metallic_specular=.53
   mm.albedo_color=Color("#b1b8b2") if k=="chrome" else mm.albedo_color.darkened(.075)
   if k=="chrome":
    mm.normal_texture=tex("micro_normal");mm.normal_enabled=true;mm.normal_scale=.06
   if k in ["hub","rim"] and modelname=="wheel":
    mm.albedo_color=Color("#a4a39a");mm.metallic=.6;mm.roughness=.40
  elif k in ["black","plastic","softdash","rubber","tyretread","seal","headliner","carpet"]:
   mm.normal_texture=tex("micro_normal");mm.normal_enabled=true;mm.normal_scale=.23;mm.roughness=.78 if k in ["rubber","tyretread","seal","headliner","carpet"] else .56
  m=mm
 elif isdistrict and k=="darkglass":
  var mm=old.duplicate() as StandardMaterial3D;mm.albedo_color=Color("#32403e");mm.roughness=.27;mm.metallic=.22;m=mm
 if m==null:m=old
 mats[id]=m;return m
func process_node(n:Node,k:String):
 if n is MeshInstance3D and n.mesh!=null:
  var me=n.mesh
  for i in me.get_surface_count():
   var old=me.surface_get_material(i)
   if old:
    var mm=improved(old,k)
    if mm!=old:me.surface_set_material(i,mm)
 for c in n.get_children():process_node(c,k)
func panorama()->Texture2D:return tex("sky")

