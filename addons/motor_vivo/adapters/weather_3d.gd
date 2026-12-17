extends Node3D
## El juego proporciona Light3D, WorldEnvironment y partículas opcionales.
@export var region = "default"
@export var sun: DirectionalLight3D
@export var rain: CPUParticles3D
@export var snow: CPUParticles3D
@export var wind_pivot: Node3D
@export var max_wind_rotation=1.6
var runtime: Node
var reading: Dictionary={}
var poll=0.0
func attach(engine:Node,region_id:String)->void:
 runtime=engine;region=region_id
func _ready()->void:
 if runtime==null:runtime=get_node_or_null("/root/MotorVivo")
func _process(dt:float)->void:
 if not is_instance_valid(runtime) or runtime.service("weather")==null:return
 poll+=dt
 if poll>=.25 or reading.is_empty():
  poll=0.0;reading=runtime.service("weather").current(region)
  if sun!=null:sun.light_energy=float(reading.daylight)*1.3
  if rain!=null:rain.emitting=reading.kind in ["rain","storm"]
  if snow!=null:snow.emitting=reading.kind in ["snow","blizzard"]
 if wind_pivot!=null:wind_pivot.rotate_z(float(reading.wind)*max_wind_rotation*dt)
