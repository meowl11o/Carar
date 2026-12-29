extends SceneTree
const Spray=preload("res://wheel_spray.gd")
class Vehicle:
 var wheel_contacts:Array=[]
 var airborne=false
 var world_velocity=Vector3(0,0,-5.5)
class Graphics:
 var data={"foliage":0}
class Fixture extends Node3D:
 var driving=true
 var vehicle=Vehicle.new()
 var graphics=Graphics.new()
 var car=Node3D.new()
 var level=null
func _initialize():call_deferred("run_test")
func check(v:bool,msg:String):
 if not v:push_error("FAIL "+msg);quit(1)
 else:print("PASS ",msg)
func run_test():
 var g=Fixture.new();root.add_child(g);g.add_child(g.car)
 var spray=Spray.new();spray.setup(g)
 for i in 4:
  g.vehicle.wheel_contacts.append({"position":Vector3(-.88 if i%2==0 else .88,0.,-1.34 if i<2 else 1.36),"grounded":i!=3,"surface":"asphalt" if i==1 else "snow","coverage":.68,"slip":.5})
 print("BEFORE ",spray.get_coating_state())
 for j in 300:spray.update(1./60.)
 var c=spray.get_coating_state()
 print("AFTER_5SEC ",c)
 check(spray.snow_load[0]>.4 and spray.snow_load[2]>.4,"real snow contact visibly accumulates at 5.5m/s within 5s")
 check(spray.snow_load[1]==0. and spray.snow_load[3]==0.,"dry and detached zones remain clean")
 check(spray.slush_load[0]>.1,"dirty thaw layer also accumulates")
 g.vehicle.airborne=true
 for j in 120:spray.update(1./60.)
 check(spray.snow_load[0]<c.snow[0],"airborne cannot deposit")
 g.vehicle.airborne=false
 for i in 4:g.vehicle.wheel_contacts[i].surface="asphalt"
 for j in 300:spray.update(1./60.)
 check(spray.snow_load[0]<c.snow[0]-.2,"dry road sheds snow")
 spray.restore_coating(c)
 check(spray.get_coating_state()==c,"exact visual state restore")
 g.driving=false
 for j in 300:spray.idle_tick(1./60.)
 check(spray.snow_load[0]>c.snow[0]-.06 and spray.snow_load[0]<c.snow[0],"parked melt gradual")
 spray.clear_surface_coating()
 check(spray.snow_load==PackedFloat32Array([0.,0.,0.,0.]),"fresh game clean")
 print("COATING_QC_OK")
 quit()
