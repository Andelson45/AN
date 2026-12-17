extends CharacterBody3D
## Control 3D para cámara en primera/tercera persona que el creador configura.
signal action_requested(action:String)
@export var speed=5.0
@export var jump_speed=5.5
@export var gravity=18.0
@export var camera_pivot:Node3D
@export var camera:Camera3D
@export var mouse_look=false
@export var sensitivity=.002
@export var agent_id=""
var runtime:Node
func _ready()->void:runtime=get_node_or_null("/root/MotorVivo")
func _unhandled_input(event:InputEvent)->void:
 if mouse_look and event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  rotate_y(-event.relative.x*sensitivity)
  if camera_pivot!=null:camera_pivot.rotation.x=clampf(camera_pivot.rotation.x-event.relative.y*sensitivity,-1.35,1.35)
func _physics_process(dt:float)->void:
 var input=Input.get_vector("ui_left","ui_right","ui_up","ui_down");var move=(transform.basis*Vector3(input.x,0,input.y)).normalized()*minf(1,input.length())*speed
 velocity.x=move.x;velocity.z=move.z
 if not is_on_floor():velocity.y-=gravity*dt
 elif Input.is_action_just_pressed("ui_accept"):velocity.y=jump_speed;action_requested.emit("jump")
 move_and_slide()
 if is_instance_valid(runtime) and agent_id!="" and not runtime.agent(agent_id).is_empty():runtime.move_agent(agent_id,global_position)
