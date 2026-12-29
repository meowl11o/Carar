extends RefCounted
# Exact triangle interpolation of the indexed road-conforming 2 m collision grid.
const HEIGHT_PATH="res://art/road_height_v5.json"
const ROUTES_PATH="res://art/routes.json"
const GRID_SIZE=16.
var nx:int=203
var nz:int=155
var x0:float=-200.
var z0:float=-204.
var step:float=2.
var heights:PackedFloat32Array
var segments:Dictionary={}
func _init():
 var d=JSON.parse_string(FileAccess.get_file_as_string(HEIGHT_PATH))
 if d is Dictionary:
  nx=int(d.nx);nz=int(d.nz);x0=float(d.x0);z0=float(d.z0);step=float(d.step)
  heights=PackedFloat32Array(d.height)
 assert(heights.size()==nx*nz,"Incomplete road collision height samples")
 var routes=JSON.parse_string(FileAccess.get_file_as_string(ROUTES_PATH))
 for route in routes:
  var points=route[0];var half=float(route[1])*.5;var kind=String(route[2])
  for i in range(points.size()-1):
   var a=Vector2(float(points[i][0]),float(points[i][1]))
   var b=Vector2(float(points[i+1][0]),float(points[i+1][1]))
   var seg=[a,b,half,kind]
   var margin=half+1.1
   var lo=Vector2i(floori((minf(a.x,b.x)-margin)/GRID_SIZE),floori((minf(a.y,b.y)-margin)/GRID_SIZE))
   var hi=Vector2i(floori((maxf(a.x,b.x)+margin)/GRID_SIZE),floori((maxf(a.y,b.y)+margin)/GRID_SIZE))
   for j in range(lo.y,hi.y+1):
    for k in range(lo.x,hi.x+1):
     var cell=Vector2i(k,j)
     if not segments.has(cell):segments[cell]=[]
     segments[cell].append(seg)
func height_at(x:float,z:float)->float:
 var xx=clampf((x-x0)/step,0.,float(nx-1));var zz=clampf((z-z0)/step,0.,float(nz-1))
 var i=mini(floori(xx),nx-2);var j=mini(floori(zz),nz-2)
 var u=xx-float(i);var v=zz-float(j)
 var a=heights[j*nx+i];var b=heights[(j+1)*nx+i];var c=heights[(j+1)*nx+i+1];var d=heights[j*nx+i+1]
 return (1.-v)*a+(v-u)*b+u*c if v>=u else (1.-u)*a+v*c+(u-v)*d
func surface_at(x:float,z:float)->String:
 if absf(x)<4.03 and absf(z)<4.99:return "asphalt" # concrete garage floor
 var p=Vector2(x,z)
 var cell=Vector2i(floori(x/GRID_SIZE),floori(z/GRID_SIZE))
 var best=10000.
 var surface="mud"
 for seg in segments.get(cell,[]):
  var a:Vector2=seg[0];var b:Vector2=seg[1];var half:float=seg[2]
  var q=b-a
  var t=clampf((p-a).dot(q)/maxf(q.length_squared(),.001),0.,1.)
  var dist=p.distance_to(a+q*t)
  if String(seg[3])=="asphalt" and dist<=half:return "asphalt"
  if dist<=half+.82 and dist<best:
   best=dist;surface="gravel"
 return surface
func grip_at(x:float,z:float)->float:
 match surface_at(x,z):
  "asphalt":return 1.
  "gravel":return .78
  _:return .52
