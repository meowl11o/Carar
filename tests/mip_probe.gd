extends SceneTree
func _initialize():
 for path in ["art/scans/asphalt_albedo.jpg","art/scans/asphalt_normal.jpg","art/scans/wood_albedo.jpg","art/scans/micro_normal.png","art/scans/carcloth_normal.png","art/road_material_mask.png","art/road_height_v5.png"]:
  var t=load("res://"+path)
  if t==null:
   print("MISSING ",path);continue
  var i=t.get_image()
  print("MIPS ",path," size=",t.get_size()," levels=",i.get_mipmap_count() if i!=null else -1)
 quit()
