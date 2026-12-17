extends CharacterBody3D
signal landed
signal action_changed(action:String)
@export var speed=5.0
@export var gravity=18.0
@export var jump_speed=6.0
@export var acceleration=22.0
@export var max_jumps=1
@export var push_impulse=12.0
var intent=Vector3.ZERO
var facing=Vector3.FORWARD
var swimming=false
var climbing=false
var crouched=false
var jumps=0
var dash_left=0.0
var stamina=100.0
var runtime:Node
var actor=""
func attach(m:Node,id:String)->bool:
 if m.agent(id).is_empty():return false
 runtime=m;actor=id;m.agent(id).external_motion=true
 return m.bind_body(id,self)
func set_intent(direction:Vector3)->void:
 intent=direction.limit_length()
 var flat=Vector3(intent.x,0,intent.z)
 if flat.length_squared()>.001:facing=flat.normalized()
func request_jump()->bool:
 if not swimming and not climbing and (is_on_floor() or jumps<max_jumps):
  velocity.y=jump_speed;jumps+=1;action_changed.emit("saltar");return true
 return false
func request_dash()->bool:
 if dash_left>0 or stamina<8:return false
 dash_left=.32;stamina-=8;action_changed.emit("esquivar");return true
func _physics_process(dt:float)->void:
 var grounded=is_on_floor()
 var move=intent*speed*(.5 if crouched or swimming else 1.0)
 if dash_left>0:move=facing*speed*2;dash_left=maxf(0,dash_left-dt)
 velocity.x=move_toward(velocity.x,move.x,acceleration*dt)
 velocity.z=move_toward(velocity.z,move.z,acceleration*dt)
 if swimming or climbing:velocity.y=move_toward(velocity.y,move.y,acceleration*dt)
 else:velocity.y-=gravity*dt
 move_and_slide()
 if is_on_floor():
  jumps=0
  if not grounded:landed.emit()
 for i in get_slide_collision_count():
  var collision=get_slide_collision(i);var body=collision.get_collider()
  if body is RigidBody3D:body.apply_central_impulse(-collision.get_normal()*push_impulse*dt)
 stamina=minf(100,stamina+dt*4)
 if is_instance_valid(runtime):runtime.move_agent(actor,global_position)
func _exit_tree()->void:
 if is_instance_valid(runtime):runtime.unbind_body(actor,self)
