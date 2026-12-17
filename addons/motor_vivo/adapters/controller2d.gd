extends CharacterBody2D
## Control lateral, cenital e isométrico. InputMap personalizable por proyecto.
signal action_requested(action:String)
@export_enum("topdown","platformer","isometric") var mode="topdown"
@export var speed=180.0
@export var jump_speed=340.0
@export var gravity=900.0
@export var double_jump=false
@export var agent_id=""
@export var pixels_per_unit=24.0
@export var sprite:AnimatedSprite2D
var jumps=0
var facing="S"
var runtime:Node
func _ready()->void:
 runtime=get_node_or_null("/root/MotorVivo")
func _physics_process(dt:float)->void:
 var input=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 if mode=="platformer":
  velocity.x=input.x*speed
  if is_on_floor():jumps=0
  else:velocity.y+=gravity*dt
  if Input.is_action_just_pressed("ui_accept") and (is_on_floor() or (double_jump and jumps<2)):
   velocity.y=-jump_speed;jumps+=1;action_requested.emit("jump")
 elif mode=="isometric":velocity=Vector2(input.x-input.y,(input.x+input.y)*.55).limit_length()*speed
 else:velocity=input*speed
 move_and_slide()
 if is_instance_valid(runtime) and agent_id!="" and not runtime.agent(agent_id).is_empty():
  var a:Dictionary=runtime.agent(agent_id);runtime.move_agent(agent_id,Vector3(global_position.x/pixels_per_unit,a.position.y,global_position.y/pixels_per_unit))
 if sprite!=null and sprite.sprite_frames!=null:
  if input.length_squared()>.01:
   facing=["E","SE","S","SW","W","NW","N","NE"][posmod(roundi(atan2(input.y,input.x)/(PI/4.0)),8)]
  var name="jump" if mode=="platformer" and not is_on_floor() else ("walk" if input.length_squared()>.01 else "idle")
  var directional=name+"_"+facing
  if sprite.sprite_frames.has_animation(directional):name=directional
  if sprite.sprite_frames.has_animation(name) and (sprite.animation!=name or not sprite.is_playing()):sprite.play(name)
