extends SceneTree
const Damage=preload("res://damage_state.gd")
class Fixture:
 extends Node3D
 var visual=Node3D.new()
 var fixed={"wheel":true}
 var running=false
 var motor=null
 var damage=Damage.new()
 var crash_debris={}
 func _ready():add_child(visual)
 func detach_crash_wheel(_incoming,_severity):fixed.wheel=false
 func detach_crash_bonnet(_incoming,_severity):pass
 func detach_crash_part(part,incoming,direction,severity):
  var b=RigidBody3D.new();b.mass=3.;add_child(b);b.linear_velocity=incoming*.38-direction*severity+Vector3.UP*2.;crash_debris[part]=b
  return true
func _initialize():call_deferred("run")
func run():
 var g=Fixture.new();root.add_child(g);var d=g.damage
 var f=Vector3(-.6,.8,-2.1);var front=Vector3(0,0,1)
 d.impact(g,f,front,4.9,5.5,-front*4.9);assert(d.events.is_empty())
 for i in 3:d.impact(g,f,front,11.,12.,-front*11.)
 assert(d.zones.front>.55 and d.detached_parts.has("front_bumper") and d.detached_parts.has("headlight_left"))
 assert(not d.detached_parts.has("headlight_right"))
 var rear=Vector3(0,0,-1)
 d.impact(g,Vector3(.68,.75,2.1),rear,21.,23.,-rear*21.)
 assert(d.detached_parts.has("rear_bumper") and d.detached_parts.has("taillight_right") and not d.detached_parts.has("taillight_left"))
 var side=Vector3(-1,0,0)
 d.impact(g,Vector3(.84,.80,-.98),side,18.,20.,-side*18.)
 assert(d.zones.right>.5 and d.corners.fr>.4 and d.corners.rr>.1)
 assert(g.crash_debris.size()==4 and d.grip_factor()<.9 and d.drive_factor()<.8)
 for part in g.crash_debris:assert(g.crash_debris[part].linear_velocity.length()>2.)
 var state=d.state();var parsed=JSON.parse_string(JSON.stringify(state));var other=Damage.new();other.restore(parsed)
 assert(other.detached_parts==d.detached_parts and other.zones.is_empty()==false and absf(other.corners.fr-d.corners.fr)<.00001)
 assert(other.events.size()==d.events.size() and absf(other.drive_factor()-d.drive_factor())<.00001)
 print("zones=",d.zones," corners=",d.corners," debris=",d.detached_parts," drive=",d.drive_factor()," grip=",d.grip_factor()," stress=",d.part_stress)
 other.restore({"schema":1,"zones":{"front":.5},"engine":.3,"wheel_detached":true});assert(other.detached_wheel and other.detached_parts.is_empty() and other.zones.front==.5)
 other.clear();assert(not other.has_damage() and other.drive_factor()==1. and other.grip_factor()==1. and other.detached_parts.is_empty())
 print("damage test PASS cumulative front+side+rear, physical mock fragments, JSON, legacy repair")
 quit()
