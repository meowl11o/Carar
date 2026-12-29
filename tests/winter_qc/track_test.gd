extends SceneTree
const TRACKS=preload("res://snow_tracks.gd")
func _initialize():
 var tracks=TRACKS.new()
 var wheel={"position":Vector3(10,0,10),"grounded":true,"coverage":.95,"slip":2.0}
 tracks.deposit([wheel],Vector3(1,0,0));tracks.tick(.13)
 print("red ",tracks.value_at(wheel.position).r," stamps ",tracks.stamp_count," uploads ",tracks.upload_count)
 assert(tracks.value_at(wheel.position).r>.35)
 var count=tracks.active.size()
 wheel.position=Vector3(11,0,10);wheel.grounded=false
 tracks.deposit([wheel],Vector3(3,0,0));assert(tracks.active.size()==count)
 wheel.grounded=true;tracks.deposit([wheel],Vector3.ZERO);assert(tracks.active.size()==count)
 wheel.position=Vector3(10.3,0,10);tracks.deposit([wheel],Vector3(3,0,0));wheel.position=Vector3(11.0,0,10);tracks.deposit([wheel],Vector3(3,0,0));assert(tracks.active.size()>count)
 var before=tracks.value_at(wheel.position).r
 tracks.tick(3.1);assert(tracks.value_at(wheel.position).r<before)
 print("tracks PASS ",tracks.active.size()," fading ",before," -> ",tracks.value_at(wheel.position).r)
 quit()
