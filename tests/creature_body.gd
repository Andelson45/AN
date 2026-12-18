extends SceneTree
const Motor=preload("res://addons/motor_vivo/core/motor.gd")
const Body=preload("res://addons/motor_vivo/campo/creature_body_3d.gd")
func _initialize():run.call_deferred()
func run():
 var m=Motor.new();root.add_child(m);m.running=false
 m.configure(m.make_profile("fantasia"));m.set_interest([Vector3.ZERO])
 m.register_agent("bird",{"species":"griffin","zone":"default","speed":4.0,"work":Vector3(2,0,0)})
 m.service("weather").override_weather("default","clear")
 m.service("creatures").assign("bird","grifo",6)
 m.state.minute=600;m.advance(.2)
 var a=m.agent("bird");assert(a.action=="sobrevolar" and a.target.y==2)
 var b=Body.new();b.flight_enabled=true;root.add_child(b)
 var shape=CollisionShape3D.new();var sphere=SphereShape3D.new();sphere.radius=.25;shape.shape=sphere;b.add_child(shape)
 assert(b.attach(m,"bird"))
 for i in 50:await physics_frame
 assert(b.position.y>.8 and b.position.x>.8)
 assert(m.agent("bird").position.distance_to(b.global_position)<.1)
 m.agent("bird").level=3
 await physics_frame
 await physics_frame
 assert(not b.visible and b.collision_layer==0)
 print("CUERPO 3D: vuelo con movimiento nativo, sincronización y liberación colisión por distancia OK")
 quit()
