extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g);current_scene=g
 await process_frame
 g.savepath="user://spring_autotest_tmp.json"
 var old=JSON.parse_string(FileAccess.get_file_as_string(g.savepath))
 var ok=old is Dictionary and old.get("v",0)==1 and not old.get("damage",{}).has("glass")
 ok=ok and g.load_game() and g.money==int(old.money) and g.jobs==int(old.jobs) and g.fixed==old.fixed
 ok=ok and g.damage.extra_wheel_losses()==0 and g.damage.glass_damage.values().all(func(v):return is_zero_approx(float(v)))
 print("REAL V08 SAVE ", "PASS" if ok else "FAIL", " money=",g.money," jobs=",g.jobs," schema=",old.get("v")," glass=",g.damage.glass_damage)
 await g.shutdown(0 if ok else 1)
