extends Node2D
## Presentación ambiental opcional. Límite de partículas y luz por región.
@export var region = "default"
@export_range(0,180) var particle_cap = 70
@export var darken = true
var runtime: Node
var reading: Dictionary = {}
var time = 0.0
var poll = 0.0
var light: CanvasModulate
var layer: CanvasLayer
var painter: Node2D
func attach(engine: Node, region_id: String) -> void:
 runtime = engine; region = region_id
func _ready() -> void:
 if runtime == null: runtime = get_node_or_null("/root/MotorVivo")
 if darken:
  light=CanvasModulate.new();add_child(light)
 layer=CanvasLayer.new();layer.layer=2;add_child(layer)
 painter=Node2D.new();layer.add_child(painter);painter.draw.connect(_paint)
func _process(dt: float) -> void:
 if not is_instance_valid(runtime) or runtime.service("weather") == null: return
 time += dt; poll += dt
 if poll >= 0.2 or reading.is_empty():
  poll=0.0;reading=runtime.service("weather").current(region)
  if is_instance_valid(light):
   light.color=Color("#7b92b5").lerp(Color.WHITE,float(reading.daylight))
 if reading.kind in ["rain","storm","snow","blizzard","wind","fog"]:
  painter.queue_redraw()
 elif painter.visible:
  painter.queue_redraw()
 painter.visible=reading.kind!="clear"
func _noise(n: int) -> float:
 return fposmod(sin(float(n)*127.1+311.7)*43758.5453,1.0)
func _paint() -> void:
 if reading.is_empty() or particle_cap==0:return
 var kind: String=reading.kind;var sz=get_viewport_rect().size
 if sz.x<=0 or sz.y<=0:return
 if kind=="fog" or kind=="blizzard":
  painter.draw_rect(Rect2(Vector2.ZERO,sz),Color(0.73,0.83,0.87,0.16))
 if not kind in ["rain","storm","snow","blizzard","wind"]:return
 var snow=kind in ["snow","blizzard"];var leaf=kind=="wind"
 var count=particle_cap if int(reading.severity)>=3 else int(particle_cap*0.5)
 for n in range(count):
  var r=_noise(n+117)
  var speed=45.0+r*60.0 if snow or leaf else 300.0+r*220.0
  var wind=float(reading.wind)*100.0*cos(float(reading.direction))
  var pos=Vector2(fposmod(_noise(n)*sz.x+time*wind,sz.x),fposmod(_noise(n+1000)*sz.y+time*speed,sz.y))
  if snow:painter.draw_circle(pos,1.0+r*2.0,Color(0.92,0.96,1.0,0.65))
  elif leaf:painter.draw_line(pos,pos+Vector2(4,-2),Color(0.85,0.76,0.42,0.6),2.0,true)
  else:painter.draw_line(pos,pos+Vector2(wind/speed*15.0,13.0+r*10.0),Color(0.72,0.86,1.0,0.44),1.0,true)
