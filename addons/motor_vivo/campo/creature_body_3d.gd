extends CharacterBody3D
## Adaptador autónomo optativo para mallas 3D del juego. Usa física nativa y objetivo del motor.
## La escena configura colliders, navmesh y volúmenes de agua/vuelo; no los infiere del perfil.
signal motion(action:String,moving:bool,velocity:Vector3)
@export var actor_id:String
@export var navigation:NavigationAgent3D
@export var mesh_pivot:Node3D
@export var flight_enabled=false
@export var swim_enabled=false
@export var gravity=14.0
@export var acceleration=12.0
var runtime:Node
var active=true
var base_layer=1
var base_mask=1
var last_destination=Vector3.INF
func attach(m:Node,id:String)->bool:
 if m.agent(id).is_empty() or not m.bind_body(id,self):return false
 runtime=m;actor_id=id
 global_position=m.agent(id).position
 base_layer=collision_layer;base_mask=collision_mask
 return true
func _ready():
 if runtime==null and actor_id!="":
  var m=get_node_or_null("/root/MotorVivo")
  if m!=null:attach(m,actor_id)
func _exit_tree():
 if is_instance_valid(runtime):runtime.unbind_body(actor_id,self)
func _physics_process(dt:float):
 if not is_instance_valid(runtime):return
 var a:Dictionary=runtime.agent(actor_id)
 if a.is_empty():return
 if not a.alive or int(a.level)!=0:
  if active:
   active=false;hide();collision_layer=0;collision_mask=0;velocity=Vector3.ZERO
  return
 if not active:
  active=true;show();collision_layer=base_layer;collision_mask=base_mask;global_position=a.position
 var action=str(a.action)
 var flying=flight_enabled and action in ["sobrevolar","patrullar_aire","flotar_viento"]
 var swimming=swim_enabled and action in ["nadar","buscar_agua","absorber_lluvia"]
 motion_mode=CharacterBody3D.MOTION_MODE_FLOATING if flying or swimming else CharacterBody3D.MOTION_MODE_GROUNDED
 var target:Vector3=a.target
 if not (flying or swimming) and navigation!=null and NavigationServer3D.map_get_iteration_id(navigation.get_navigation_map())>0:
  if target.distance_to(last_destination)>.15:navigation.target_position=target;last_destination=target
  target=navigation.get_next_path_position()
 var direction=target-global_position
 if not (flying or swimming):direction.y=0
 var desired=direction.normalized()*minf(float(a.speed),direction.length()/maxf(dt,.001))
 if flying or swimming:velocity=velocity.move_toward(desired,acceleration*dt)
 else:
  velocity.x=move_toward(velocity.x,desired.x,acceleration*dt);velocity.z=move_toward(velocity.z,desired.z,acceleration*dt)
  velocity.y=0.0 if is_on_floor() else velocity.y-gravity*dt
 move_and_slide()
 runtime.move_agent(actor_id,global_position)
 if mesh_pivot!=null and Vector2(velocity.x,velocity.z).length_squared()>.01:
  mesh_pivot.rotation.y=lerp_angle(mesh_pivot.rotation.y,atan2(-velocity.x,-velocity.z),minf(1,dt*7))
 motion.emit(action,velocity.length_squared()>.02,velocity)
