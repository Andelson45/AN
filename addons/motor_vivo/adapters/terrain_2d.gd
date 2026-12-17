extends Node2D
## Visualización procedural simple; sustituir colores por atlas TileMapLayer de tu arte.
@export var pixels_per_unit=6.0
var description:Dictionary={}
func build(data:Dictionary)->bool:
 if data.get("protected",false):return false
 description=data.duplicate(true)
 position=Vector2(data.coord.x,data.coord.y)*float(data.size)*pixels_per_unit
 queue_redraw();return true
func _draw()->void:
 if description.is_empty():return
 var n=int(description.samples);var step=float(description.size)*pixels_per_unit/n
 var h=description.heights
 for y in range(n):
  for x in range(n):
   var value=float(h[y*(n+1)+x]);var c=Color("#41798b") if value<float(description.water_level) else (Color("#a6afa4") if value>8 else Color("#5c9167").lerp(Color("#b5ad74"),clampf((value+4)/15.0,0,1)))
   draw_rect(Rect2(Vector2(x,y)*step,Vector2.ONE*(step+.4)),c)
 var extent=float(description.size)*pixels_per_unit
 for side in description.roads:
  var p=float(description.roads[side])
  if p<0:continue
  var edge=Vector2(p*extent,0) if side=="north" else (Vector2(p*extent,extent) if side=="south" else (Vector2(0,p*extent) if side=="west" else Vector2(extent,p*extent)))
  draw_line(edge,Vector2.ONE*extent*.5,Color("#c5ab81"),maxf(1,pixels_per_unit*1.1),true)
