extends RefCounted
## Arcade integration smoke test. All impacts use CharacterBody3D movement
## and the real game's physics/damage callback; no damage events are fabricated.
const ARCADE_LABEL="АРКАДА — СВОБОДНЫЙ ЗАЕЗД"
const DT=1./60.
var barriers:Array[StaticBody3D]=[]
func frames(g,n:int):
 for i in n:await g.get_tree().physics_frame
func find_button(parent,txt:String)->Button:
 if parent is Button and parent.text==txt and parent.is_visible_in_tree():return parent
 for c in parent.get_children():
  var b=find_button(c,txt)
  if b!=null:return b
 return null
func click_button(g,txt:String)->bool:
 var viewport=g.get_viewport()
 # Headless DisplayServer starts at 64x64 even with a larger project size;
 # allocate the normal game virtual canvas so the *actual* GUI is clickable.
 if DisplayServer.get_name()=="headless" and viewport is Window and viewport.size.x<960:
  viewport.size=Vector2i(1280,720)
  viewport.content_scale_size=Vector2i(1280,720)
  viewport.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 await g.get_tree().process_frame
 var button=find_button(g.ui.page,txt)
 if button==null:return false
 var position:Vector2=button.get_global_transform_with_canvas()*(button.size*.5)
 var motion=InputEventMouseMotion.new();motion.position=position;motion.global_position=position
 viewport.push_input(motion,true)
 await g.get_tree().process_frame
 # Genuine GUI hover + mouse press/release, not a direct signal emission.
 var e=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT;e.position=position;e.global_position=position;e.pressed=true
 viewport.push_input(e,true)
 await g.get_tree().process_frame
 e=e.duplicate();e.pressed=false
 viewport.push_input(e,true)
 await g.get_tree().process_frame
 return true
func key(g,keycode:int):
 var e=InputEventKey.new()
 e.keycode=keycode;e.physical_keycode=keycode;e.pressed=true;e.echo=false
 # The actual gameplay key handler, never a direct restart/helper substitute.
 g._unhandled_input(e)
func all_installed(g)->bool:
 for k in g.NUTS:
  if not g.fixed.get(k,false) or g.bolts.get(k,0)!=g.NUTS[k]:return false
 return true
func settle(g,x:float,z:float,yaw:float):
 g.paused=true;g.driving=true
 g.car.position=Vector3(x,g.level.wheel_ground_at(x,z)+.20,z)
 g.car.rotation=Vector3(0.,yaw,0.);g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035
 g.steering=0.;g.sample_t=0.;g.impact_t=0.
 g.reset_vehicle_motion(0.)
 for i in range(24):g.update_drive(DT,0.,0.,true)
 g.sample_t=0.;g.impact_t=0.
func collision_with(g,body:PhysicsBody3D,frames_count:int=110,gas:float=0.)->bool:
 var events_before:int=g.damage.events.size()
 for i in range(frames_count):
  g.update_drive(DT,gas,0.,false)
  for n in range(g.car.get_slide_collision_count()):
   var contact:KinematicCollision3D=g.car.get_slide_collision(n)
   if contact.get_collider()==body and absf(contact.get_normal().y)<.58 and g.damage.events.size()>events_before:
    print("ARCADE_IMPACT event=",g.damage.events.size()," zone=",g.damage.last_zone," severity=",g.damage.last_severity," impulse=",g.vehicle.last_impact," collider=",body.name," contact=",contact.get_position())
    return true
 return false
func orchard_impact(g)->bool:
 # Known real orchard tree and tested path from the previous crash regression.
 g.paused=true;g.driving=true
 g.car.position=Vector3(-8.1,g.level.wheel_ground_at(-8.1,-3.62)+.08,-3.62)
 g.car.rotation=Vector3(0,PI/2.,0.);g.visual.rotation=Vector3.ZERO;g.visual.position.y=-.035
 g.steering=0.;g.sample_t=0.;g.impact_t=0.;g.reset_vehicle_motion(24.)
 var tree=g.level.tree_collisions.nearest_trunk(Vector3(-14.,0.,-3.),0.,1.)
 if tree.is_empty():return false
 return collision_with(g,tree.body,100)
func make_barrier(g,p:Vector3,yaw:float,size:Vector3,tag:String)->StaticBody3D:
 # This is real test-only concrete, with matching visible geometry and collider.
 var body=StaticBody3D.new();body.name=tag
 body.collision_layer=1;body.collision_mask=0;g.add_child(body)
 body.global_position=Vector3(p.x,g.level.ground_at(p.x,p.z)+size.y*.5,p.z);body.rotation.y=yaw
 g.collision(body,g.bbox(size),Vector3.ZERO)
 var block=MeshInstance3D.new();var box=BoxMesh.new();box.size=size;block.mesh=box
 var mat=StandardMaterial3D.new();mat.albedo_color=Color("#b2ad9e");mat.roughness=.92
 block.material_override=mat;body.add_child(block);barriers.append(body)
 return body
func side_impact(g)->bool:
 settle(g,65.,-39.,1.839)
 var right:Vector3=g.car.global_basis.x
 var rear:Vector3=g.car.global_basis.z
 # Car is sliding laterally under its own existing momentum; the initial
 # test velocity is the only intervention. No teleport into the obstacle.
 var p:Vector3=g.car.global_position+right*3.1+rear*.58
 var wall=make_barrier(g,p,1.839,Vector3(.44,1.40,2.1),"QASideConcreteBarrier")
 await g.get_tree().physics_frame
 g.reset_vehicle_motion(0.)
 g.vehicle.world_velocity=right*21.5;g.car.velocity=g.vehicle.world_velocity
 g.impact_t=0.;g.sample_t=0.
 var hit=collision_with(g,wall,65)
 wall.collision_layer=0;wall.queue_free()
 return hit
func rear_impact(g)->bool:
 settle(g,65.,-39.,1.839)
 var rear:Vector3=g.car.global_basis.z;var right:Vector3=g.car.global_basis.x
 # Fast reverse-moving momentum from a test start, aimed at the rear-right
 # corner. Reverse throttle itself is still speed-limited in normal driving.
 var p:Vector3=g.car.global_position+rear*7.+right*.68
 var wall=make_barrier(g,p,1.839,Vector3(.44,1.36,.40),"QARearConcreteBollard")
 await g.get_tree().physics_frame
 g.impact_t=0.;g.sample_t=0.;g.reset_vehicle_motion(-22.)
 var hit=collision_with(g,wall,105)
 wall.collision_layer=0;wall.queue_free()
 return hit
func front_impact(g)->bool:
 settle(g,65.,-39.,1.839)
 var f:Vector3=-g.car.global_basis.z;var right:Vector3=g.car.global_basis.x
 var p:Vector3=g.car.global_position+f*7.-right*.69
 var wall=make_barrier(g,p,1.839,Vector3(.44,1.36,.40),"QAFrontConcreteBollard")
 await g.get_tree().physics_frame
 g.impact_t=0.;g.sample_t=0.;g.reset_vehicle_motion(22.)
 return collision_with(g,wall,100)
func cleanup_barriers():
 for wall in barriers:
  if is_instance_valid(wall):
   wall.collision_layer=0;wall.queue_free()
 barriers.clear()
func physical_debris(g)->Array[RigidBody3D]:
 var found:Array[RigidBody3D]=[]
 if is_instance_valid(g.bonnet_debris) and g.bonnet_debris.visible and not g.bonnet_debris.freeze:found.append(g.bonnet_debris)
 if g.damage.detached_wheel and not g.items.wheel.freeze and g.items.wheel.visible:found.append(g.items.wheel)
 for b in g.crash_debris.values():
  if is_instance_valid(b) and b is RigidBody3D and b.visible and not b.freeze:found.append(b)
 return found
func original_meshes(g)->bool:
 for entry in g.damage_mesh.entries:
  if not is_instance_valid(entry.node) or entry.node.mesh!=entry.original_mesh:return false
 return true
func run(t,g):
 # This must only run inside the separate automatic test save context.
 t.check(g.state_test and g.savepath!="user://beregovo_shift_v1.json","arcade regression uses isolated career save path")
 if not g.state_test or g.savepath=="user://beregovo_shift_v1.json":return
 g.start_session(false)
 var career_money=271;var career_jobs=4
 g.money=career_money;g.jobs=career_jobs
 t.check(g.save_game(),"arcade regression prepares actual independent career save")
 g.return_to_menu()
 await g.get_tree().process_frame
 var career_path:String=g.savepath
 var original_save:PackedByteArray=FileAccess.get_file_as_bytes(career_path)
 t.check(not original_save.is_empty() and not g.arcade_mode and not g.started,"career save intact at main menu")
 var tapped=await click_button(g,ARCADE_LABEL)
 t.check(tapped and g.arcade_mode and g.started,"connected arcade button enters actual arcade via click")
 if not g.arcade_mode:return
 t.check(all_installed(g) and g.running and g.driving and g.missing()=="" and g.oil>=.99 and g.coolant>=.99,"arcade instantly assembles, ignites and enters car")
 t.check(is_zero_approx(float(g.fuel)) and g.health>=99.9,"arcade runs with empty fuel tank and full mechanical health")
 var spawn:Vector3=g.car.global_position
 var fuel_before:float=g.fuel
 g.paused=true
 await g.get_tree().physics_frame
 for i in 145:g.update_drive(DT,1.,0.,false)
 t.check(g.car.global_position.distance_to(spawn)>3. and g.running and is_equal_approx(g.fuel,fuel_before),"real movement with throttle requires/consumes no fuel in arcade")
 t.check(not g.save_game() and not g.load_game(),"manual career save/load never operate in arcade")
 g.paused=false;key(g,KEY_F5);key(g,KEY_F9);g.paused=true
 t.check(FileAccess.get_file_as_bytes(career_path)==original_save and g.arcade_mode,"arcade F5/F9 leave original career file byte-identical")
 await g.get_tree().physics_frame
 var tree_hit=orchard_impact(g)
 t.check(tree_hit and not g.damage.events.is_empty(),"arcade physical collision with existing orchard tree")
 var first_events:int=g.damage.events.size()
 var first_front:float=g.damage.zones.front
 var side_hit=await side_impact(g)
 t.check(side_hit and g.damage.events.size()>first_events and maxf(float(g.damage.zones.left),float(g.damage.zones.right))>.045,"actual lateral impact accumulates damage in independent body zone")
 var side_events:int=g.damage.events.size()
 var rear_hit=await rear_impact(g)
 t.check(rear_hit and g.damage.events.size()>side_events and g.damage.zones.rear>.10,"real rearward momentum hits rear bollard and dents rear body")
 var rear_lamp=bool(g.damage.detached_parts.get("taillight_left",false)) or bool(g.damage.detached_parts.get("taillight_right",false))
 t.check(bool(g.damage.detached_parts.get("rear_bumper",false)) and rear_lamp and is_instance_valid(g.crash_debris.get("rear_bumper")),"severe rear collision detaches rear bumper and taillamp")
 var rear_events:int=g.damage.events.size()
 var strong=await front_impact(g)
 t.check(strong and g.damage.events.size()>rear_events,"fourth actual collision adds severe front damage without intermediate repair")
 t.check(g.damage.zones.front>=first_front and g.damage.zones.front>.10 and g.damage.zones.rear>.10 and maxf(float(g.damage.zones.left),float(g.damage.zones.right))>.045 and g.damage_mesh.total_changed_vertices>100,"front, side and rear deformation remain accumulated")
 var debris=physical_debris(g)
 t.check(debris.size()>0 and g.damage.has_damage(),"actual detached rigid-body debris is visible and physical")
 var hidden_detached=false
 for name in g.crash_debris.keys():
  var part=g.damage_mesh.get_part_node(String(name))
  if is_instance_valid(part) and not part.visible:hidden_detached=true
 t.check(hidden_detached or (g.damage.detached_bonnet and not g.bonnet.visible) or (g.damage.detached_wheel and not g.fixed.wheel),"detached original mesh no longer draws on damaged car")
 g.paused=false
 key(g,KEY_R)
 g.paused=true
 t.check(g.arcade_mode and g.running and all_installed(g) and g.missing()=="" and g.health>=99.9 and absf(g.speed)<.01,"actual R key immediately repairs/restarts arcade")
 t.check(g.car.global_position.distance_to(spawn)<.35 and g.car.velocity.length()<.01 and g.vehicle.world_velocity.length()<.01,"R respawns designated driveway and clears physical momentum")
 t.check(not g.damage.has_damage() and g.damage_mesh.total_changed_vertices==0 and original_meshes(g),"R restores undamaged original geometry and all damage state")
 t.check(g.bonnet.visible and g.fixed.wheel and g.crash_debris.is_empty() and not is_instance_valid(g.bonnet_debris),"R restores all detached parts and clears physical debris")
 t.check(FileAccess.get_file_as_bytes(career_path)==original_save,"R and crash activity never modify career file")
 cleanup_barriers()
 g.return_to_menu()
 await g.get_tree().process_frame
 var continue_tapped=await click_button(g,"ПРОДОЛЖИТЬ")
 t.check(continue_tapped and not g.arcade_mode and g.started and g.money==career_money and g.jobs==career_jobs,"returning through career Continue reloads untouched prior save")
 t.check(FileAccess.get_file_as_bytes(career_path)==original_save,"career file stays byte-for-byte identical through arcade lifecycle")
 g.paused=false
 print("ARCADE_REGRESSION done tree=",tree_hit," side=",side_hit," rear=",rear_hit," severe=",strong," debris=",debris.size())
