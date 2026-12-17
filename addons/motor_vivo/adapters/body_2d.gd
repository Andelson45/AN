extends CharacterBody2D
## 2D: X/Z del estado lógico -> X/Y en píxeles. Coloca en una escena de NPC.
signal motion_changed(direction: String, moving: bool)
@export var agent_id = ""
@export var pixels_per_unit = 24.0
@export var navigation: NavigationAgent2D
@export var animated_sprite: AnimatedSprite2D
var runtime: Node
var facing = "S"
var last_target = Vector2.INF
func attach(engine: Node, id: String) -> bool:
 runtime = engine; agent_id = id
 if not runtime.bind_body(id, self): return false
 var a: Dictionary = runtime.agent(id)
 global_position = Vector2(a.position.x, a.position.z) * pixels_per_unit
 return true
func _ready() -> void:
 if runtime == null and agent_id != "":
  var m = get_node_or_null("/root/MotorVivo")
  if m != null: attach(m, agent_id)
func _exit_tree() -> void:
 if is_instance_valid(runtime): runtime.unbind_body(agent_id, self)
func _physics_process(_dt: float) -> void:
 if not is_instance_valid(runtime): return
 var a: Dictionary = runtime.agent(agent_id)
 if a.is_empty() or not a.alive:
  visible = false; velocity = Vector2.ZERO; return
 if int(a.level) != 0:
  visible = false; velocity = Vector2.ZERO; return
 if not visible:
  global_position = Vector2(a.position.x, a.position.z) * pixels_per_unit
  visible = true
 if runtime.service("transport")!=null and runtime.service("transport").in_transit(agent_id):
  global_position = Vector2(a.position.x,a.position.z)*pixels_per_unit
  return
 var dest = Vector2(a.target.x, a.target.z) * pixels_per_unit
 if navigation != null and NavigationServer2D.map_get_iteration_id(navigation.get_navigation_map()) > 0:
  if dest.distance_to(last_target) > 2.0:
   navigation.target_position = dest; last_target = dest
  dest = navigation.get_next_path_position()
 var v = dest - global_position
 velocity = Vector2.ZERO if v.length() < 2.0 else v.normalized() * float(a.speed) * pixels_per_unit
 if a.get("controlled", false):
  velocity = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") * float(a.speed) * pixels_per_unit
 move_and_slide()
 runtime.move_agent(agent_id, Vector3(global_position.x / pixels_per_unit, a.position.y, global_position.y / pixels_per_unit))
 var moving = velocity.length_squared() > 1.0
 if moving:
  var angle = atan2(velocity.y, velocity.x)
  facing = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"][posmod(roundi(angle / (PI / 4.0)), 8)]
 if animated_sprite != null and animated_sprite.sprite_frames != null:
  var prefix = "walk" if moving else "idle"
  var candidate = prefix + "_" + facing
  if animated_sprite.sprite_frames.has_animation(candidate):
   if animated_sprite.animation != candidate or not animated_sprite.is_playing(): animated_sprite.play(candidate)
  elif animated_sprite.sprite_frames.has_animation(prefix):
   if animated_sprite.animation != prefix or not animated_sprite.is_playing(): animated_sprite.play(prefix)
 motion_changed.emit(facing, moving)
