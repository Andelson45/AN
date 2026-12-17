extends CharacterBody3D
## 3D: estado lógico en metros. La escena define mallas, colisiones y animación.
signal motion_changed(direction: Vector3, moving: bool)
@export var agent_id = ""
@export var navigation: NavigationAgent3D
@export var animation_player: AnimationPlayer
@export var gravity_enabled = false
@export var orient_mesh: Node3D
var runtime: Node
var last_target = Vector3.INF
func attach(engine: Node, id: String) -> bool:
 runtime = engine; agent_id = id
 if not runtime.bind_body(id, self): return false
 global_position = runtime.agent(id).position
 return true
func _ready() -> void:
 if runtime == null and agent_id != "":
  var m = get_node_or_null("/root/MotorVivo")
  if m != null: attach(m, agent_id)
func _exit_tree() -> void:
 if is_instance_valid(runtime): runtime.unbind_body(agent_id, self)
func _physics_process(dt: float) -> void:
 if not is_instance_valid(runtime): return
 var a: Dictionary = runtime.agent(agent_id)
 if a.is_empty() or not a.alive or int(a.level) != 0:
  visible = false; velocity = Vector3.ZERO; return
 if not visible:
  global_position = a.position; visible = true
 if runtime.service("transport")!=null and runtime.service("transport").in_transit(agent_id):
  global_position = a.position
  return
 var dest: Vector3 = a.target
 if navigation != null and NavigationServer3D.map_get_iteration_id(navigation.get_navigation_map()) > 0:
  if dest.distance_to(last_target) > 0.1:
   navigation.target_position = dest; last_target = dest
  dest = navigation.get_next_path_position()
 var v = dest - global_position
 v.y = 0.0
 var move = Vector3.ZERO if v.length() <= 0.1 else v.normalized() * float(a.speed)
 if a.get("controlled", false):
  var input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
  move = Vector3(input.x, 0.0, input.y) * float(a.speed)
 velocity.x = move.x; velocity.z = move.z
 if gravity_enabled:
  velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * dt
 else: velocity.y = 0.0
 move_and_slide()
 runtime.move_agent(agent_id, global_position)
 var moving = move.length_squared() > 0.01
 if moving and orient_mesh != null:
  orient_mesh.rotation.y = lerp_angle(orient_mesh.rotation.y, atan2(-move.x, -move.z), minf(1.0, dt * 8.0))
 if animation_player != null:
  var anim = "walk" if moving else "idle"
  if animation_player.has_animation(anim) and (animation_player.current_animation != anim or not animation_player.is_playing()): animation_player.play(anim)
 motion_changed.emit(move.normalized(), moving)
