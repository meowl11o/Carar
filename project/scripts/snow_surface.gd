extends RefCounted
# Exact same losslessly imported RGBA coverage that is sampled by terrain/foliage.
# R snow, G melt/ice, B old banks, A dirt/grit. Pixel-center bilinear UV sampling
# intentionally matches the GPU (clamp-to-edge, no sRGB transform).
const MASK_PATH="res://art/spring_snow_v7.png"
const WORLD_MIN=Vector2(-200.,-204.)
const WORLD_SIZE=Vector2(402.,304.)
var mask:Image
var width:int=0
var height:int=0
func _init():
 var texture=load(MASK_PATH) as Texture2D
 assert(texture!=null,"Missing snow coverage texture")
 mask=texture.get_image()
 if mask.is_compressed():assert(mask.decompress()==OK)
 width=mask.get_width();height=mask.get_height()
 assert(width>1 and height>1,"Invalid snow coverage size")
func sample(x:float,z:float)->Vector4:
 var uv=(Vector2(x,z)-WORLD_MIN)/WORLD_SIZE
 var pos=uv*Vector2(width,height)-Vector2(.5,.5)
 var fx=floorf(pos.x);var fy=floorf(pos.y)
 var i0=clampi(int(fx),0,width-1);var i1=clampi(int(fx)+1,0,width-1)
 var j0=clampi(int(fy),0,height-1);var j1=clampi(int(fy)+1,0,height-1)
 var a=mask.get_pixel(i0,j0).lerp(mask.get_pixel(i1,j0),pos.x-fx)
 var b=mask.get_pixel(i0,j1).lerp(mask.get_pixel(i1,j1),pos.x-fx)
 var c=a.lerp(b,pos.y-fy)
 return Vector4(c.r,c.g,c.b,c.a)
func grip(base:float,x:float,z:float)->float:
 var m=sample(x,z)
 var cover=smoothstep(.16,.62,m.x)
 var ice=smoothstep(.50,.84,m.y)*(1.-cover*.82)
 var wet=smoothstep(.18,.50,m.y)*(1.-cover)
 return lerpf(lerpf(lerpf(base,base*.79,wet),minf(base,.48),cover),minf(base,.24),ice)
