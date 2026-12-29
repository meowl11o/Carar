extends Node3D
## Original lightweight 1990s traffic sedan. Local mesh crush and bounded rigid fragments.
static var shared: Dictionary = {}
static var fragment_count: int = 0
var integrity: float = 1.0
var zone_damage: Dictionary = {"front":0.0,"rear":0.0,"left":0.0,"right":0.0,"roof":0.0}
var impact_count: int = 0
var last_changed_vertices: int = 0
var last_max_shift: float = 0.0
var detached: Array[String] = []
var fragments: Array[RigidBody3D] = []
var panels: Dictionary = {}
var wheels: Array[Node3D] = []
var wheel_spin: Array[Node3D] = []
var paint: StandardMaterial3D
var materials: Dictionary = {}
var _ready_model: bool = false

func _material(color: Color, rough: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=rough
	m.metallic=metallic
	return m

var variant:int=0
var body_dimensions:Vector3=Vector3(1.66,1.42,4.14)
var collision_center:Vector3=Vector3(0,.71,0)

func setup(color: Color, model_variant: int=0) -> void:
	if _ready_model:
		reset()
		paint.albedo_color=color
		return
	_ready_model=true
	variant=posmod(model_variant,3)
	paint=_material(color,.32,.37)
	paint.clearcoat_enabled=true
	paint.clearcoat=.32
	paint.clearcoat_roughness=.29
	materials={"paint":paint,"rubber":_material(Color(.024,.027,.028),.88),"trim":_material(Color(.055,.058,.06),.66),"seal":_material(Color(.022,.024,.025),.85),"glass":_material(Color(.065,.098,.119),.13,.37),"lamp":_material(Color(.88,.87,.78),.22,.25),"red":_material(Color(.49,.026,.021),.21,.20),"steel":_material(Color(.43,.45,.46),.37,.76),"chrome":_material(Color(.62,.65,.66),.20,.85),"amber":_material(Color(.87,.37,.025),.23),"plate":_material(Color(.84,.84,.78),.67),"reverse":_material(Color(.72,.74,.72),.24)}
	# Three independent profiles fit the shared 1.62x4.02 collision envelope.
	var roof_y:float=[1.29,1.365,1.325][variant]
	body_dimensions.y=roof_y+.055
	collision_center.y=body_dimensions.y*.5
	var roof_end:float=[.75,1.48,1.18][variant]
	var rear_slope:float=[1.02,1.53,1.35][variant]
	var rear_glass_y:float=[1.075,1.17,1.11][variant]
	var rear_glass_angle:float=[.66,1.30,.95][variant]
	var belt:float=[.865,.895,.90][variant]
	var roof_start:float=-.69 if variant!=2 else -.76
	var roof_len:float=roof_end-roof_start
	_panel("floor",Vector3(0,.40,0),Vector3(1.43,.22,3.54),"trim",false,4)
	# Body volume, visible wheel openings leave tyres outside. Lower rocker is narrow.
	_panel("body_center",Vector3(0,.66,0),Vector3(1.21,.48,3.48),"paint",false,6)
	_panel("hood",Vector3(0,belt,-1.34),Vector3(1.44,.12,1.13),"paint",true,10)
	_panel("trunk",Vector3(0,belt-.018,1.45),Vector3(1.43,.14,.95),"paint",true,9)
	_panel("roof",Vector3(0,roof_y,(roof_end+roof_start)*.5),Vector3(1.22,.105,roof_len),"paint",false,9)
	_panel("front_fascia",Vector3(0,.62,-1.87),Vector3(1.51,.40,.22),"paint",false,8)
	_panel("rear_fascia",Vector3(0,.62,1.88),Vector3(1.50,.39,.19),"paint",false,8)
	_panel("front_bumper",Vector3(0,.39,-1.97),Vector3(1.57,.20,.14),"trim",true,7)
	_panel("rear_bumper",Vector3(0,.39,1.97),Vector3(1.57,.20,.14),"trim",true,7)
	_panel("grille",Vector3(0,.705,-1.996),Vector3(.66,.16,.026),"seal",false,3)
	for i in range(4):
		_panel("grille_slat_"+str(i),Vector3(0,.65+i*.036,-2.015),Vector3(.63,.011,.015),"chrome" if i==3 else "trim",false,1)
	_panel("air_intake",Vector3(0,.34,-2.046),Vector3(.59,.072,.014),"seal",false,2)
	_panel("front_plate",Vector3(0,.43,-2.053),Vector3(.29,.103,.015),"plate",false,2)
	_panel("rear_plate",Vector3(0,.63,2.01),Vector3(.30,.103,.015),"plate",false,2)
	# Original plate marks, not real registration or copied brand.
	for end in [-1,1]:
		var y:float=.43 if end<0 else .63
		var z:float=-2.063 if end<0 else 2.02
		_panel("plate_band_"+str(end),Vector3(-.122,y,z),Vector3(.033,.081,.008),"trim",false,1)
		for j in range(6):
			_panel("plate_mark_"+str(end)+"_"+str(j),Vector3(-.074+float(j)*.032,y,z),Vector3(.014,.047,.006),"seal",false,1)
	# Sloping windshield and tapered passenger cell. Seals give glass legible depth.
	var ws_y:float=(roof_y+belt)*.5
	var ws_len:float=.79 if variant==2 else .72
	_panel("windshield_seal",Vector3(0,ws_y,-.92),Vector3(1.33,.047,ws_len+.045),"seal",false,4,Vector3(-.69,0,0))
	_panel("windshield",Vector3(0,ws_y+.022,-.926),Vector3(1.25,.04,ws_len),"glass",false,5,Vector3(-.69,0,0))
	_panel("rear_window_seal",Vector3(0,rear_glass_y,rear_slope),Vector3(1.30,.05,.79 if variant==0 else .55),"seal",false,4,Vector3(rear_glass_angle,0,0))
	_panel("rear_window",Vector3(0,rear_glass_y+.02,rear_slope+.013),Vector3(1.21,.04,.72 if variant==0 else .49),"glass",false,5,Vector3(rear_glass_angle,0,0))
	for side in [-1,1]:
		var s:float=float(side)
		var k:String="left" if side<0 else "right"
		_panel(k+"_front_fender",Vector3(s*.727,.65,-1.40),Vector3(.15,.43,1.08),"paint",false,11)
		_panel(k+"_rear_fender",Vector3(s*.727,.65,1.40),Vector3(.15,.44,1.08),"paint",false,11)
		_panel(k+"_front_door",Vector3(s*.75,.67,-.45),Vector3(.135,.40,.85),"paint",true,8)
		_panel(k+"_rear_door",Vector3(s*.75,.67,.47),Vector3(.135,.40,.90),"paint",true,8)
		_panel(k+"_sill",Vector3(s*.733,.386,0),Vector3(.15,.12,1.85),"trim",false,5)
		_panel(k+"_side_moulding",Vector3(s*.822,.61,0),Vector3(.018,.035,1.79),"trim",false,4)
		var w_y:float=(roof_y+belt)*.5
		var w_h:float=roof_y-belt-.085
		var seat_end:float=.80 if variant==0 else 1.02
		_panel(k+"_a_pillar",Vector3(s*.667,w_y,-.92),Vector3(.080,.07,.69),"paint",false,3,Vector3(-.69,0,0))
		_panel(k+"_c_pillar",Vector3(s*.648,rear_glass_y,rear_slope),Vector3(.11,.076,.78 if variant==0 else .58),"paint",false,3,Vector3(rear_glass_angle,0,0))
		if variant!=0:
			_panel(k+"_rear_upper_quarter",Vector3(s*.718,belt+.038,1.46),Vector3(.14,.155,.74),"paint",false,5)
		_panel(k+"_side_glass_base",Vector3(s*.661,w_y,.035),Vector3(.075,w_h+.065,1.87),"seal",false,5,Vector3(0,0,s*.22))
		_panel(k+"_front_window",Vector3(s*.697,w_y,-.44),Vector3(.022,w_h,.82),"glass",false,5,Vector3(0,0,s*.22))
		_panel(k+"_rear_window",Vector3(s*.697,w_y,seat_end-.39),Vector3(.022,w_h,.65 if variant==0 else .80),"glass",false,5,Vector3(0,0,s*.22))
		_panel(k+"_pillar",Vector3(s*.700,w_y,.018),Vector3(.03,w_h+.08,.055),"paint",false,2,Vector3(0,0,s*.22))
		if variant!=0:
			var q:float=1.30 if variant==1 else 1.02
			_panel(k+"_quarter_window",Vector3(s*.662,w_y,q),Vector3(.04,w_h*.87,.52 if variant==1 else .27),"glass",false,4,Vector3(0,0,s*.22))
			_panel(k+"_quarter_pillar",Vector3(s*.667,w_y,q-.29),Vector3(.07,w_h+.04,.07),"paint",false,2,Vector3(0,0,s*.22))
		_panel(k+"_handle_front",Vector3(s*.826,.802,-.12),Vector3(.024,.048,.155),"trim",false,2)
		_panel(k+"_handle_rear",Vector3(s*.826,.802,.79),Vector3(.024,.048,.155),"trim",false,2)
		_panel(k+"_mirror",Vector3(s*.863,1.0,-.8),Vector3(.20,.115,.18),"paint",true,3)
		_panel(k+"_mirror_glass",Vector3(s*.865,1.007,-.706),Vector3(.16,.085,.014),"chrome",false,1)
		_panel("front_lamp_"+k,Vector3(s*.53,.737,-2.003),Vector3(.365,.171,.05),"lamp",true,5)
		_panel("rear_lamp_"+k,Vector3(s*.55,.735,1.997),Vector3(.35,.168,.055),"red",true,5)
		_panel("reverse_"+k,Vector3(s*.53,.695,2.033),Vector3(.25,.046,.013),"reverse",false,2)
		_panel("indicator_"+k,Vector3(s*.727,.735,-1.993),Vector3(.091,.165,.058),"amber",false,3)
		for z in [-1.32,1.32]:
			_wheel(Vector3(s*.77,.31,float(z)),s)


func _panel(id: String,pos: Vector3,size: Vector3,mat: String,breakable: bool,segments:int,rot:Vector3=Vector3.ZERO)->void:
	var part:=MeshInstance3D.new()
	part.name=id
	var key:=id+":"+str(size)+":"+str(segments)+":"+str(variant)
	if not shared.has(key):
		# Rounded subdivided cube, faces retain distinct normals; shared immutable geometry.
		var mesh:=BoxMesh.new()
		mesh.size=size
		mesh.subdivide_width=segments
		mesh.subdivide_height=maxi(1,segments/3)
		mesh.subdivide_depth=segments
		var arr:Array=mesh.get_mesh_arrays()
		var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
		var rounding:float=minf(.084,minf(size.x,minf(size.y,size.z))*.32)
		var h:=size*.5-Vector3.ONE*rounding
		for i in range(v.size()):
			var c:=Vector3(clampf(v[i].x,-h.x,h.x),clampf(v[i].y,-h.y,h.y),clampf(v[i].z,-h.z,h.z))
			var d:Vector3=(v[i]-c).normalized()
			if d.length_squared()>.01:
				v[i]=c+d*rounding
				n[i]=d
		# Rounded hood and trunk shoulders, wheel arch with smooth circular opening.
		for i in range(v.size()):
			var vv:Vector3=v[i]
			if id.ends_with("_fender"):
				var wheel_z:float=-1.32 if "front" in id else 1.32
				var dz:float=vv.z+pos.z-wheel_z
				if absf(dz)<.347:
					var arch:float=.31+sqrt(maxf(0.,.347*.347-dz*dz))
					vv.y=maxf(vv.y,arch-pos.y)
				vv.x*=.86+minf(1.,absf(vv.y)/.20)*.14
			elif id=="hood" or id=="trunk":
				var shoulder:float=pow(absf(vv.x)/(size.x*.5),2.)
				vv.y-=.036*shoulder
				vv.x*=1.-.065*pow(absf(vv.z)/(size.z*.5),2.)
			elif id=="roof":
				vv.y-=.035*pow(absf(vv.x)/(size.x*.5),2.)
				vv.x*=1.-.045*pow(absf(vv.z)/(size.z*.5),3.)
			elif id=="front_fascia" or id=="rear_fascia" or id.ends_with("_bumper"):
				var taper:float=pow(absf(vv.x)/(size.x*.5),3.)*.075
				vv.z+=taper if pos.z<0 else -taper
			elif id.ends_with("front_window") and "left" in id or id.ends_with("front_window") and "right" in id:
				# Sloped front edge follows the windshield and A pillar.
				vv.z+=maxf(0.,vv.y)/(size.y*.5)*.11*clampf((-vv.z)/(size.z*.5),0.,1.)
			v[i]=vv
		arr[Mesh.ARRAY_VERTEX]=v
		arr[Mesh.ARRAY_NORMAL]=n
		var out:=ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		shared[key]=out
	part.mesh=shared[key]
	part.material_override=materials[mat]
	add_child(part)
	part.position=pos
	part.rotation=rot
	var base: Array=part.mesh.surface_get_arrays(0)
	panels[id]={"node":part,"base":base[Mesh.ARRAY_VERTEX],"current":base[Mesh.ARRAY_VERTEX].duplicate(),"arrays":base,"original_mesh":part.mesh,"breakable":breakable,"damage":0.0,"size":size}

func _wheel(pos:Vector3,side:float)->void:
	var pivot:=Node3D.new()
	add_child(pivot)
	pivot.position=pos
	wheels.append(pivot)
	var spin:=Node3D.new()
	pivot.add_child(spin)
	wheel_spin.append(spin)
	for ring in range(2):
		var m:=MeshInstance3D.new()
		var cm:=CylinderMesh.new()
		cm.top_radius=.305 if ring==0 else .19
		cm.bottom_radius=cm.top_radius
		cm.height=.215 if ring==0 else .222
		cm.radial_segments=24
		cm.rings=1
		m.mesh=cm
		m.material_override=materials["rubber" if ring==0 else "steel"]
		spin.add_child(m)
		m.rotation.z=PI*.5
	# Steel hub cap, dark slots.
	for k in range(8):
		var a:=TAU*float(k)/8.0
		var slot:=MeshInstance3D.new()
		var box:=BoxMesh.new()
		box.size=Vector3(.008,.045,.075)
		slot.mesh=box
		slot.material_override=materials["trim"]
		spin.add_child(slot)
		slot.position=Vector3(side*.115,cos(a)*.126,sin(a)*.126)
		slot.rotation.x=a

func animate_motion(speed:float,steering:float,dt:float)->void:
	for i in range(wheels.size()):
		if wheels[i].position.z<0:
			wheels[i].rotation.y=lerpf(wheels[i].rotation.y,clampf(steering,-1,1)*.43,clampf(dt*8,0,1))
		wheel_spin[i].rotate_x(-speed*dt/.305)

func _zone(p:Vector3)->String:
	if absf(p.z)>absf(p.x)*1.5: return "front" if p.z<0 else "rear"
	if p.y>1.3: return "roof"
	return "left" if p.x<0 else "right"

func impact(world_point:Vector3,inward_world_dir:Vector3,severity:float,incoming_vel:Vector3=Vector3.ZERO)->Dictionary:
	severity=clampf(severity,0,1)
	var p:Vector3=to_local(world_point)
	var d:Vector3=global_basis.inverse()*inward_world_dir.normalized()
	if d.length_squared()<.01: d=(-p).normalized()
	# Kinematic contact is reported at the other collider (especially head-on
	# NPC pairs). Project it onto this car's local physical shell rather than
	# allowing the shared world point to miss one of the visible meshes.
	p.x=clampf(p.x,-.82,.82);p.y=clampf(p.y,.32,1.34);p.z=clampf(p.z,-2.04,2.04)
	if absf(d.z)>absf(d.x)*1.25 and absf(d.z)>.35:
		p.z=-signf(d.z)*1.96
	elif absf(d.x)>.35:
		p.x=-signf(d.x)*.76
	var zone:=_zone(p)
	last_changed_vertices=0
	last_max_shift=0
	var newly:Array[String]=[]
	if severity<.04: return {"zone":zone,"severity":severity,"detached":newly,"integrity":integrity,"vertices":0,"shift":0.0}
	impact_count+=1
	zone_damage[zone]=clampf(float(zone_damage[zone])+severity*.78,0,1)
	integrity=maxf(.0,integrity-severity*.31)
	var radius:float=.62+severity*.70
	for id in panels:
		var record:Dictionary=panels[id]
		var node:MeshInstance3D=record.node
		if not node.visible: continue
		var center:Vector3=node.position
		var dist:=center.distance_to(p)
		if dist>radius+Vector3(record.size).length()*.5: continue
		var vs:PackedVector3Array=record.current
		var base:PackedVector3Array=record.base
		var changed:int=0
		var local_d:Vector3=node.basis.inverse()*d
		for j in range(vs.size()):
			var w:Vector3=node.transform*base[j]
			var f:float=1.0-smoothstep(0.0,radius,w.distance_to(p))
			if f<.01: continue
			var orig:Vector3=vs[j]
			var wrinkle:float=sin((w.x+w.z)*24.1+w.y*17.0)*.05
			var delta:Vector3=(local_d*(.35+wrinkle)+Vector3(0,wrinkle*1.6,0))*severity*f
			vs[j]=base[j]+(orig+delta-base[j]).limit_length(.58)
			if orig.distance_squared_to(vs[j])>.0000001:
				changed+=1
				last_max_shift=maxf(last_max_shift,base[j].distance_to(vs[j]))
		if changed==0: continue
		last_changed_vertices+=changed
		record.current=vs
		record.damage=clampf(float(record.damage)+severity*maxf(.1,1-dist/(radius+.4)),0,1)
		var arr:Array=record.arrays.duplicate()
		arr[Mesh.ARRAY_VERTEX]=vs
		var norms:=PackedVector3Array()
		norms.resize(vs.size())
		var ix:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		for k in range(0,ix.size(),3):
			var a:int=ix[k]
			var b:int=ix[k+1]
			var c:int=ix[k+2]
			var normal:Vector3=(vs[c]-vs[a]).cross(vs[b]-vs[a])
			norms[a]+=normal
			norms[b]+=normal
			norms[c]+=normal
		var orig_n:PackedVector3Array=record.arrays[Mesh.ARRAY_NORMAL]
		for k in range(norms.size()):
			norms[k]=norms[k].normalized() if norms[k].length_squared()>.000001 else orig_n[k]
		arr[Mesh.ARRAY_NORMAL]=norms
		var damaged:=ArrayMesh.new()
		damaged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		node.mesh=damaged
		if record.breakable and (float(record.damage)>.51 or (severity>.78 and dist<.73)):
			_detach(str(id),record,inward_world_dir,severity,incoming_vel)
			newly.append(str(id))
	return {"zone":zone,"severity":severity,"detached":newly,"integrity":integrity,"vertices":last_changed_vertices,"shift":last_max_shift}

func _detach(id:String,record:Dictionary,dir:Vector3,severity:float,vel:Vector3)->void:
	var node:MeshInstance3D=record.node
	node.hide()
	detached.append(id)
	if fragments.size()>=5 or fragment_count>=24 or not is_inside_tree(): return
	var owner_node:Node=get_tree().current_scene
	if owner_node==null: owner_node=get_tree().root
	var body:=RigidBody3D.new()
	body.mass=7.0
	body.collision_layer=8
	body.collision_mask=1
	body.linear_damp=.4
	body.angular_damp=.8
	var m:=MeshInstance3D.new()
	m.mesh=node.mesh
	m.material_override=node.material_override
	body.add_child(m)
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(record.size).max(Vector3(.04,.04,.04))
	col.shape=shape
	body.add_child(col)
	owner_node.add_child(body)
	body.global_transform=node.global_transform
	fragments.append(body)
	fragment_count+=1
	body.tree_exited.connect(func(): fragment_count=maxi(0,fragment_count-1),CONNECT_ONE_SHOT)
	body.apply_central_impulse((dir.normalized()*severity*3+vel*.22+Vector3.UP*2.7)*body.mass)
	body.apply_torque_impulse(Vector3(2.1,1.7,-2.2)*severity*body.mass)
	# The debris owns its lifetime timer. Unlike a SceneTreeTimer lambda, it
	# cannot retain a removed body/visual after reset or game shutdown.
	var ttl=Timer.new()
	ttl.one_shot=true;ttl.wait_time=28.
	body.add_child(ttl)
	ttl.timeout.connect(body.queue_free)
	ttl.start()
	
func reset()->void:
	for body in fragments:
		if is_instance_valid(body): body.queue_free()
	fragments.clear()
	for id in panels:
		var rec:Dictionary=panels[id]
		var node:MeshInstance3D=rec.node
		node.mesh=rec.original_mesh
		node.show()
		rec.current=rec.base.duplicate()
		rec.damage=0.0
	for k in zone_damage: zone_damage[k]=0.0
	detached.clear()
	integrity=1.0
	impact_count=0
	last_changed_vertices=0
	last_max_shift=0
	for wheel in wheels: wheel.rotation=Vector3.ZERO
	for spin in wheel_spin: spin.rotation=Vector3.ZERO

func _exit_tree()->void:
	for body in fragments:
		if is_instance_valid(body): body.queue_free()
	fragments.clear()
