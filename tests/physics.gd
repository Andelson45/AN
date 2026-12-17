extends SceneTree
const Atlas=preload("res://addons/motor_vivo/physics/atlas.gd")
const Clock=preload("res://addons/motor_vivo/physics/action_clock.gd")
const Motion=preload("res://addons/motor_vivo/physics/ground_motion.gd")
const Grid=preload("res://addons/motor_vivo/physics/spatial_grid.gd")
const Interaction=preload("res://addons/motor_vivo/physics/interaction.gd")
const Projectile=preload("res://addons/motor_vivo/physics/projectile.gd")
const Body2=preload("res://addons/motor_vivo/physics/character_2d.gd")
const Body3=preload("res://addons/motor_vivo/physics/character_3d.gd")
const Motor=preload("res://addons/motor_vivo/core/motor.gd")
var events=[]
func _initialize():run.call_deferred()
func run():
 var a=Atlas.new()
 assert(a.load_catalog({"celda":160,"pivote":[80,140],"acciones":[{"id":"recoger","fps":10,"eventos_sugeridos":{"tomar":[4.0]}}]}))
 for i in 8:assert(a.direction(Vector2.RIGHT.rotated(i*PI/4))==i)
 assert(a.rect(4,3)==Rect2(480,640,160,160))
 var c=Clock.new();c.marker.connect(func(_a,e,_f,_ctx):events.append(e))
 assert(c.start("recoger",a.clips.recoger))
 c.advance(.39);assert(events.is_empty());c.advance(.5);assert(events==["tomar"] and c.finished);c.advance(.5);assert(events.size()==1)
 var m=Motion.new();var g=Grid.new();g.add("wall",Vector2(2,0),.75)
 var out=m.sweep(Vector2.ZERO,Vector2(5,0),func(p):return not g.blocked(p))
 assert(out.x<1.26 and out.x>0)
 assert(g.nearby(Vector2(2,0),1).size()==1)
 assert(m.jump() and not m.jump());var peak=0.0;var lands=0
 for i in 70:
  if m.tick(.016):lands+=1
  peak=maxf(peak,m.height)
 assert(peak>.6 and lands==1 and m.height==0)
 var eng=Motor.new();root.add_child(eng);eng.configure(eng.make_profile("rpg"));eng.running=false
 assert(eng.register_agent("a",{"controlled":true}))
 assert(eng.register_agent("b",{"position":Vector3(1,0,0),"external_motion":true}))
 var inter=Interaction.new();inter.attach(eng)
 assert(eng.service("inventory").add("a","axe",1))
 assert(inter.harvest("a","oak",Vector3(1,0,0),"wood",3,"axe"))
 assert(not inter.harvest("a","oak",Vector3(1,0,0),"wood",3,"axe"))
 assert(eng.service("inventory").count("a","wood")==3)
 assert(eng.service("skills").experience("a","chop")==4)
 assert(inter.transfer("a","b","wood",1))
 assert(inter.attack("a","b") and eng.agent("b").health<100)
 var shot=Projectile.new();shot.hit.connect(func(id,_p):events.append(id))
 assert(shot.launch(Vector3.ZERO,Vector3.RIGHT,10))
 shot.advance(.2,func(_from,to):return "target" if to.x>=1.5 else "")
 assert(not shot.active and events.back()=="target")
 var b2=Body2.new();root.add_child(b2);b2.set_intent(Vector2.RIGHT);assert(b2.request_jump())
 var b3=Body3.new();root.add_child(b3);b3.set_intent(Vector3.RIGHT);assert(b3.request_jump())
 await physics_frame
 await physics_frame
 assert(b2.global_position.x>0 and b3.global_position.x>0)
 # Colisión nativa contra paredes con formas reales, sin render.
 var wall2=StaticBody2D.new()
 var wall_shape=CollisionShape2D.new();var rect=RectangleShape2D.new();rect.size=Vector2(12,100);wall_shape.shape=rect
 wall2.add_child(wall_shape);wall2.position=Vector2(40,0);root.add_child(wall2)
 var shape2=CollisionShape2D.new();var circ=CircleShape2D.new();circ.radius=5;shape2.shape=circ;b2.add_child(shape2)
 b2.position=Vector2.ZERO;b2.velocity=Vector2.ZERO
 var wall3=StaticBody3D.new();var ws=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(.4,30,4);ws.shape=box
 wall3.add_child(ws);wall3.position=Vector3(1.5,0,0);root.add_child(wall3)
 var shape3=CollisionShape3D.new();var sphere=SphereShape3D.new();sphere.radius=.25;shape3.shape=sphere;b3.add_child(shape3)
 b3.position=Vector3.ZERO;b3.velocity=Vector3.ZERO;b3.swimming=true
 for i in 45:await physics_frame
 assert(b2.position.x<30.0 and b2.position.x>10)
 assert(b3.position.x<1.1 and b3.position.x>.5)
 print("OK física: 8 direcciones, 12 grupos de comprobaciones (colisión, relojes, salto, inventario, combate, proyectil, 2D y 3D)")
 quit()
