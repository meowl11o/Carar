extends RefCounted

const DEFAULT_DISTANCE=5.96
const DEFAULT_PITCH=.255
const MIN_PITCH=-.12
const MAX_PITCH=1.08
var yaw:float=0.
var pitch:float=DEFAULT_PITCH
var distance:float=DEFAULT_DISTANCE
var shown_yaw:float=0.
var shown_pitch:float=DEFAULT_PITCH
var shown_distance:float=DEFAULT_DISTANCE
var boom:float=DEFAULT_DISTANCE
var anchor:Vector3=Vector3.ZERO
var initialized=false
var obstructed=false
var sphere=SphereShape3D.new()

func _init():
 sphere.radius=.19

func reset():
 yaw=0.;pitch=DEFAULT_PITCH;distance=DEFAULT_DISTANCE
 shown_yaw=yaw;shown_pitch=pitch;shown_distance=distance
 boom=distance;initialized=false;obstructed=false

func mouse_motion(rel:Vector2):
 yaw=wrapf(yaw-rel.x*.004,-PI,PI)
 pitch=clampf(pitch+rel.y*.0035,MIN_PITCH,MAX_PITCH)

func zoom(direction:float):
 distance=clampf(distance*pow(1.13,direction),3.2,12.5)

func update(g,dt:float,snap=false):
 if not is_instance_valid(g.car) or not is_instance_valid(g.drive_camera):return
 var k:float=1. if snap or not initialized else 1.-exp(-12.*minf(dt,.10))
 var target:Vector3=g.car.to_global(Vector3(0,1.12,-.36))
 if not initialized:anchor=target
 anchor=anchor.lerp(target,k)
 shown_yaw=lerp_angle(shown_yaw,yaw,k)
 shown_pitch=lerpf(shown_pitch,pitch,k)
 shown_distance=lerpf(shown_distance,distance,k)
 var heading:float=g.car.rotation.y+shown_yaw
 var dir:Vector3=Vector3(sin(heading)*cos(shown_pitch),sin(shown_pitch),cos(heading)*cos(shown_pitch))
 var dest:Vector3=anchor+dir*shown_distance
 dest.y=maxf(dest.y,g.level.ground_at(dest.x,dest.z)+.60)
 var motion:Vector3=dest-anchor
 var wanted:float=motion.length()
 if wanted<.05:return
 var space:PhysicsDirectSpaceState3D=g.get_world_3d().direct_space_state
 var exclude:Array[RID]=[g.car.get_rid(),g.player.get_rid()]
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=sphere;query.transform=Transform3D(Basis.IDENTITY,anchor);query.motion=motion;query.collision_mask=1|16;query.exclude=exclude
 var safe:PackedFloat32Array=space.cast_motion(query)
 var limit:float=wanted
 if safe.size()>0:limit=minf(limit,maxf(.32,safe[0]*wanted-.12))
 var ray=PhysicsRayQueryParameters3D.create(anchor,dest,1|16,exclude)
 var hit:Dictionary=space.intersect_ray(ray)
 if not hit.is_empty():limit=minf(limit,maxf(.32,anchor.distance_to(hit.position)-.25))
 obstructed=limit<wanted-.05
 if snap or not initialized or limit<boom:boom=limit
 else:boom=lerpf(boom,limit,1.-exp(-4.3*minf(dt,.10)))
 var pos:Vector3=anchor+motion.normalized()*boom
 pos.y=maxf(pos.y,g.level.ground_at(pos.x,pos.z)+.30)
 g.drive_camera.global_position=pos
 g.drive_camera.look_at(anchor)
 g.drive_camera.fov=68
 initialized=true
