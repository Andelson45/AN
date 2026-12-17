extends Node
## Genera y libera chunks de representación alrededor de un foco. Un nuevo chunk/pulso.
const T2=preload("terrain_2d.gd")
const T3=preload("terrain_3d.gd")
@export_enum("2d","3d") var dimension="2d"
@export_range(0,3) var radius=1
@export var pixels_per_unit=6.0
@export var collision_3d=false
var runtime:Node
var center=Vector3.ZERO
var loaded:Dictionary={}
var clock=0.0
func attach(engine:Node)->void:runtime=engine
func _ready()->void:
 if runtime==null:runtime=get_node_or_null("/root/MotorVivo")
func focus(position:Vector3)->void:center=position
func _process(dt:float)->void:
 clock+=dt
 if clock<0.15:return
 clock=0.0
 refresh()
func refresh()->void:
 if not is_instance_valid(runtime) or runtime.service("terrain")==null:return
 var c:Vector2i=runtime.service("world").chunk_coordinate(center);var needed=[]
 for y in range(-radius,radius+1):
  for x in range(-radius,radius+1):needed.append(c+Vector2i(x,y))
 for coord in loaded.keys():
  if not coord in needed:
   if is_instance_valid(loaded[coord]):loaded[coord].queue_free()
   loaded.erase(coord)
 needed.sort_custom(func(a,b):return a.distance_squared_to(c)<b.distance_squared_to(c))
 for coord in needed:
  if loaded.has(coord):continue
  var d:Dictionary=runtime.service("terrain").describe(coord)
  if d.get("protected",false):loaded[coord]=null;continue
  var node=T2.new() if dimension=="2d" else T3.new()
  if dimension=="2d":node.pixels_per_unit=pixels_per_unit
  else:node.collision=collision_3d
  add_child(node)
  if node.build(d):loaded[coord]=node
  else:node.queue_free()
  break
