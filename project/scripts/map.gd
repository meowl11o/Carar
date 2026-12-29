extends Control
var game
var f:Font
func conv(x:float,z:float)->Vector2:
 return Vector2((x+154.)/310.*size.x,(z+177.)/235.*size.y)
func _draw():
 if not game or not game.level:return
 if not f:f=load("res://art/display.ttf")
 draw_rect(Rect2(Vector2.ZERO,size),Color("#ded5b4"))
 for n in range(1,9):
  var y=size.y*n/9
  draw_line(Vector2(0,y),Vector2(size.x,y+6),Color("#c4bc9e"),.8)
 for n in range(1,11):
  var x=size.x*n/11
  draw_line(Vector2(x,0),Vector2(x-5,size.y),Color("#c4bc9e"),.8)
 var lake=PackedVector2Array()
 for i in 48:
  var a=i*TAU/48;lake.append(conv(92+43*cos(a),6+37*sin(a)))
 draw_colored_polygon(lake,Color("#88b6b1"))
 for road in game.level.routes:
  var p=PackedVector2Array()
  for a in road[0]:p.append(conv(a[0],a[1]))
  draw_polyline(p,Color("#a29273"),5,true);draw_polyline(p,Color("#f2e7c5"),2.8,true)
 for row in [[0,0,"ГАРАЖ"],[-44,-96,"АЗС"],[59,-121,"СЕЛЬПО"],[92,-37,"ПРИСТАНЬ"]]:
  var p=conv(row[0],row[1]);draw_circle(p,4,Color("#b45f3d"));draw_string(f,p+Vector2(7,-3),row[2],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#35534a"))
 var q=conv(game.car.position.x,game.car.position.z);draw_arc(q,6,0,TAU,20,Color("#226a63"),2)
 var pos=game.car.position if game.driving else game.player.position
 var cp=conv(pos.x,pos.z);draw_circle(cp,3.8,Color("#203937"))
 draw_string(f,Vector2(10,size.y-10),"СЕВЕР ↑     •     БЕРЕГОВОЙ РАЙОН / 04",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#566651"))

