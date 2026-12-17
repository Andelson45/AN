extends Node2D
var runtime: Node
var scale_px=20.0
var focus=Vector3.ZERO
func _process(_dt:float)->void:
 queue_redraw()
func _draw()->void:
 if not is_instance_valid(runtime):return
 var s=get_viewport_rect().size
 var offset=Vector2(focus.x,focus.z)*scale_px
 draw_rect(Rect2(offset-s*0.5,s),Color("#203b3d"))
 var grid=scale_px*4
 for x in range(-12,13):
  var a=offset+Vector2(x*grid,-600);draw_line(a,a+Vector2(0,1200),Color("#335253"),1)
 for y in range(-12,13):
  var a=offset+Vector2(-800,y*grid);draw_line(a,a+Vector2(1600,0),Color("#335253"),1)
 draw_circle(offset,28*scale_px,Color("#68958b22"),true)
 draw_arc(offset,28*scale_px,0,TAU,80,Color("#7eb5aa88"),2,true)
 var world=runtime.service("world")
 if world!=null:
  for id in world.db().resources:
   var r:Dictionary=world.resource(id)
   if r.position.distance_to(focus)>60:continue
   var p=Vector2(r.position.x,r.position.z)*scale_px
   draw_rect(Rect2(p-Vector2(4,0),Vector2(8,16)),Color("#aa8967"))
   draw_circle(p-Vector2(0,5),15,Color("#84a476") if r.amount>0 else Color("#5c7770"),true,-1,true)
   draw_string(ThemeDB.fallback_font,p+Vector2(-20,30),str(r.amount)+" leña",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#e8ede3"))
 for id in ["iris","ana","guardian"]:
  var a:Dictionary=runtime.agent(id)
  if a.is_empty():continue
  var p=Vector2(a.home.x,a.home.z)*scale_px
  draw_rect(Rect2(p-Vector2(20,18),Vector2(40,34)),Color("#657c71"))
  draw_rect(Rect2(p-Vector2(20,18),Vector2(40,34)),Color("#c2c4a2"),false,2)
  draw_string(ThemeDB.fallback_font,p+Vector2(-17,4),"hogar",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#f5efcf"))
