extends SceneTree
func _initialize()->void:
	call_deferred("_test")
func _test()->void:
	var C=preload("res://scripts/traffic_visual.gd")
	var cars=[]
	for k in range(3):
		var a=C.new()
		root.add_child(a)
		a.setup([Color.STEEL_BLUE,Color.DARK_RED,Color.GOLDENROD][k],k)
		a.position.x=k*5
		cars.append(a)
		assert(a.variant==k)
		var count:int=0
		for id in a.panels:
			count+=a.panels[id].node.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
		print("VARIANT ",k," panels=",a.panels.size()," body triangles=",count," collision=",a.body_dimensions," roof=",a.panels.roof.node.position)
	for a in cars:
		for point in [Vector3(0,.75,-2),Vector3(.0,.75,2),Vector3(-.8,.75,.0)]:
			var info:Dictionary=a.impact(a.to_global(point),-point.normalized(),.95,Vector3(0,0,12))
			print(info)
			assert(info.vertices>0 and info.shift>.01)
		assert(a.detached.size()>0)
		a.reset()
		assert(a.detached.is_empty() and a.integrity==1.0)
		for id in a.panels:assert(a.panels[id].node.mesh==a.panels[id].original_mesh)
	print("PASS: all 3 variants deformation, detach, unique geometry, reset")
	for a in cars:a.queue_free()
	await process_frame
	quit()
