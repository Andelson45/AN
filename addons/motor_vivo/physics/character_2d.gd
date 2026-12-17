extends CharacterBody2D
signal landed
signal action_changed(action:String)
@export_enum("topdown","platformer","isometric") var mode="topdown"
@export var speed=180.0
@export var acceleration=1200.0
@export var gravity=980.0
@export var jump_speed=350.0
@export var max_jumps=1
@export var push_impulse=12.0
@export var pixels_per_unit=24.0
var motion=preload("ground_motion.gd").new()
var directional=Vector2.DOWN
var swimming=false
var climbing=false
var crouched=false
var jumps=0
var intent=Vector2.ZERO
var runtime:Node
var actor=""
func attach(m:Node,id:String)->bool:
 if m.agent(id).is_empty():return false
 runtime=m;actor=id;m.agent(id).external_motion=true
 return m.bind_body(id,self)
func set_intent(direction:Vector2)->void:
 intent=direction.limit_length()
 if not intent.is_zero_approx():directional=intent.normalized()
func request_jump()->bool:
 if mode!="platformer":return motion.jump()
 if not swimming and not climbing and (is_on_floor() or jumps<max_jumps):
  velocity.y=-jump_speed;jumps+=1;action_changed.emit("saltar");return true
 return false
func request_dash()->bool:
 if not motion.dash(directional):return false
 action_changed.emit("esquivar");return true
func _physics_process(dt:float)->void:
 var grounded=is_on_floor()
 var target=intent*speed*(.5 if crouched or swimming else 1.0)
 if motion.dash_left>0:target=motion.dash_direction*speed*2
 if mode=="platformer":
  velocity.x=move_toward(velocity.x,target.x,acceleration*dt)
  if swimming or climbing:velocity.y=move_toward(velocity.y,target.y,acceleration*dt)
  else:velocity.y+=gravity*dt
 else:
  if mode=="isometric":target=Vector2(target.x-target.y,(target.x+target.y)*.55).limit_length(speed)
  velocity=velocity.move_toward(target,acceleration*dt)
  if motion.tick(dt):landed.emit()
 if mode=="platformer":motion.tick(dt)
 move_and_slide()
 if mode=="platformer" and is_on_floor():
  jumps=0
  if not grounded:landed.emit()
 for i in get_slide_collision_count():
  var collision=get_slide_collision(i);var body=collision.get_collider()
  if body is RigidBody2D:body.apply_central_impulse(-collision.get_normal()*push_impulse*dt)
 if is_instance_valid(runtime):runtime.move_agent(actor,Vector3(global_position.x/pixels_per_unit,motion.height,global_position.y/pixels_per_unit))
func _exit_tree()->void:
 if is_instance_valid(runtime):runtime.unbind_body(actor,self)
