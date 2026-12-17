extends Node2D
## Asignar al pivote de aspa o a una capa visual independiente. Nunca a la casa entera.
@export var region = "default"
@export var radians_per_second = 1.4
@export var sway = false
@export var sway_amplitude = 0.07
var runtime: Node
var baseline = 0.0
var strength = 0.0
var elapsed = 0.0
var poll = 0.0
func _ready()->void:
 runtime=get_node_or_null("/root/MotorVivo")
 baseline=rotation
func _process(dt:float)->void:
 if not is_instance_valid(runtime) or runtime.service("weather")==null:return
 elapsed+=dt;poll+=dt
 if poll>=.25:
  poll=0.0;strength=float(runtime.service("weather").current(region).wind)
 if sway:rotation=baseline+sin(elapsed*2.5)*strength*sway_amplitude
 else:rotate(dt*radians_per_second*strength)
