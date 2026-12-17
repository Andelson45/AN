extends "../addons/motor_vivo/adapters/body_3d.gd"
var model: Node3D
var head: MeshInstance3D
var legs = []
var phase = 0.0
func _ready() -> void:
 model=Node3D.new();add_child(model);orient_mesh=model
 _mesh(Vector3(0,0.75,0),Vector3(.45,.65,.32), Color("#7db8a1"))
 head=_mesh(Vector3(0,1.23,0),Vector3(.34,.34,.34), Color("#f2ddbd"))
 legs.append(_mesh(Vector3(-.13,.28,0),Vector3(.16,.55,.18),Color("#2b4751")))
 legs.append(_mesh(Vector3(.13,.28,0),Vector3(.16,.55,.18),Color("#2b4751")))
 motion_changed.connect(_motion)
func _mesh(p:Vector3,s:Vector3,c:Color)->MeshInstance3D:
 var n=MeshInstance3D.new(); var box=BoxMesh.new(); box.size=s;n.mesh=box
 var mat=StandardMaterial3D.new(); mat.albedo_color=c; n.material_override=mat; model.add_child(n);n.position=p; return n
func _motion(_direction:Vector3,moving:bool)->void:
 if legs.is_empty():return
 if moving: phase+=.18
 legs[0].rotation.x=sin(phase)*.45 if moving else 0.0
 legs[1].rotation.x=-sin(phase)*.45 if moving else 0.0
