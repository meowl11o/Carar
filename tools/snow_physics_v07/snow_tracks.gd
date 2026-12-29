extends RefCounted
## A world-space RG compression/grit map sampled directly by the terrain shader.
## Stamps only loaded, moving tyres. Fades as snow softens; session-local.
const SIZE=2048
const ORIGIN=Vector2(-200.,-204.)
const EXTENT=Vector2(402.,304.)
const PIXEL=EXTENT/float(SIZE)
const UPDATE_INTERVAL=.12
const FADE_INTERVAL=3.
const MAX_ACTIVE=70000
var image:Image
var texture:ImageTexture
var active:Dictionary={}
var previous:Dictionary={}
var dirty=false
var stamp_count=0
var upload_count=0
var clock=0.
var fade_clock=0.
var fade_cursor=0
var enabled=true

func _init()->void:
 image=Image.create(SIZE,SIZE,false,Image.FORMAT_RG8)
 image.fill(Color(0,0,0,1))
 texture=ImageTexture.create_from_image(image)

func bind(material:ShaderMaterial)->void:
 if material!=null:material.set_shader_parameter("snow_tracks",texture)

func clear()->void:
 if active.is_empty() and not dirty:previous.clear();return
 image.fill(Color(0,0,0,1));active.clear();previous.clear();dirty=true

func world_pixel(p:Vector2)->Vector2:
 return (p-ORIGIN)/EXTENT*float(SIZE)-Vector2(.5,.5)

func value_at(p:Vector3)->Color:
 var xy=world_pixel(Vector2(p.x,p.z)).round()
 if xy.x<0 or xy.y<0 or xy.x>=SIZE or xy.y>=SIZE:return Color.BLACK
 return image.get_pixel(int(xy.x),int(xy.y))

func _stamp(a:Vector2,b:Vector2,coverage:float,skid:float)->void:
 var radius=.16+clampf(skid*.012,0.,.09)
 var low=world_pixel(a.min(b)-Vector2.ONE*radius).floor()
 var high=world_pixel(a.max(b)+Vector2.ONE*radius).ceil()
 var d=b-a;var length2=maxf(d.length_squared(),.000001)
 var hit=false
 for y in range(maxi(0,int(low.y)),mini(SIZE-1,int(high.y))+1):
  for x in range(maxi(0,int(low.x)),mini(SIZE-1,int(high.x))+1):
   var p=ORIGIN+(Vector2(x,y)+Vector2(.5,.5))*PIXEL
   var t=clampf((p-a).dot(d)/length2,0.,1.)
   var distance=p.distance_to(a+d*t)
   var weight=(1.-smoothstep(radius*.55,radius+PIXEL.length()*.28,distance))*coverage
   if weight<.035:continue
   var key=y*SIZE+x
   if not active.has(key) and active.size()>=MAX_ACTIVE:continue
   var c=image.get_pixel(x,y)
   var red=maxf(c.r,weight*.92);var green=maxf(c.g,weight*(.27+clampf(skid*.045,0.,.39)))
   if red>c.r+.003 or green>c.g+.003:
    image.set_pixel(x,y,Color(red,green,0,1));active[key]=true;dirty=true;hit=true
 if hit:stamp_count+=1

func deposit(contacts:Array,velocity:Vector3)->void:
 var speed=Vector2(velocity.x,velocity.z).length()
 if not enabled or speed<.65:previous.clear();return
 for i in contacts.size():
  var wheel:Dictionary=contacts[i]
  if not wheel.get("grounded",false) or float(wheel.get("coverage",0.))<.24:
   previous.erase(i);continue
  var p:Vector3=wheel.position;var b=Vector2(p.x,p.z)
  var a:Vector2=previous.get(i,b)
  if a.distance_to(b)>1.3:a=b # no traces across teleports or jumps
  _stamp(a,b,float(wheel.coverage),float(wheel.get("slip",0.)))
  previous[i]=b

func tick(dt:float)->void:
 clock+=dt;fade_clock+=dt
 if fade_clock>=FADE_INTERVAL:
  fade_clock=0.
  # Bounded fade pass. The cap bounds worst-case CPU work on very long drives.
  # Every pass decays a rotating slice, eventually removing old tracks.
  var keys=active.keys();var n=keys.size()
  if n>0:
   var count=mini(n,3200);var start=fade_cursor%n
   for j in count:
    var key:int=keys[(start+j)%n];var x=key%SIZE;var y=key/SIZE
    var c=image.get_pixel(x,y);var amount=.055*maxf(1.,float(n)/float(count))
    var r=maxf(0.,c.r-amount);var g=maxf(0.,c.g-amount*.32)
    if r<.015 and g<.015:active.erase(key);r=0.;g=0.
    image.set_pixel(x,y,Color(r,g,0,1));dirty=true
   fade_cursor=start+count
 if clock>=UPDATE_INTERVAL:
  clock=0.
  if dirty:
   texture.update(image);dirty=false;upload_count+=1
