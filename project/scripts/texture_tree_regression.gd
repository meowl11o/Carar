extends RefCounted
func run(t,g):
 var visual_resources=["art/scans/asphalt_albedo.jpg","art/scans/asphalt_normal.jpg","art/scans/wood_albedo.jpg","art/scans/micro_normal.png","art/scans/carcloth_normal.png","art/road_material_mask.png","art/landscape_mask.png"]
 var total:int=0
 for n in visual_resources:
  var tex:Texture2D=load("res://"+n)
  var img:Image=tex.get_image() if tex!=null else null
  var count:int=img.get_mipmap_count() if img!=null else -1
  t.check(count>=9,"actual loaded mip chain: "+n+" levels="+str(count))
  total+=count
 var ht:Texture2D=load("res://art/road_height_v5.png")
 t.check(ht.get_image().get_mipmap_count()==0,"packed physical height samples remain unmipmapped")
 t.check(g.level.realistic.ground_material.shader.code.contains("textureGrad("),"terrain uses explicit world-space sampling gradients")
 var trees=g.level.tree_collisions
 t.check(trees!=null and trees.tree_count()==3848 and trees.chunk_count()==245,"all 3848 visual trunks have batched physical colliders")
 t.check(trees.shape_resource_count()<200,"shared quantized tree collider resources")
 var one:Dictionary=trees.nearest_trunk(Vector3(-150,0,-170),0,100)
 t.check(not one.is_empty(),"remote woodland trunk exists outside old collision zones")
 if not one.is_empty():
  var base:Vector3=one.base
  var q=PhysicsRayQueryParameters3D.create(base+Vector3(1.5,.70,0),base+Vector3(0,.70,0),1)
  var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(q)
  t.check(not hit.is_empty() and hit.collider==one.body,"physics ray hits remote visible trunk")
 print("MIP LEVELS TOTAL ",total," / BATCHED TREE COLLIDERS ",trees.chunk_count())
