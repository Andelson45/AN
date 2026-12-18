extends SceneTree
const Motor=preload("res://addons/motor_vivo/core/motor.gd")
func _initialize():run.call_deferred()
func run():
 var m=Motor.new();root.add_child(m);m.running=false
 var p=m.make_profile("granja");p.simulation.agent_cap=4096;p.simulation.updates_per_step=32;p.simulation.minutes_per_second=60;p.auto_births=false
 assert(m.configure(p));m.set_interest([Vector3.ZERO])
 var c=m.service("campo");var creatures=m.service("creatures")
 m.service("weather").override_weather("valle","rain")
 for i in 4096:
  var pos=Vector3(500+i,0,500)
  var id="npc_%d"%i
  assert(m.register_agent(id,{"species":"deer","zone":"valle","position":pos,"home":pos,"work":pos,"food":pos,"water":pos}))
  assert(creatures.assign(id,"ciervo",5))
 for i in 1024:
  var id="parcela_%d"%i
  assert(c.plot(id,Vector3(i,0,0),"valle"))
  c.db().plots[id].species="manzano"
 var start=Time.get_ticks_usec();var peak=0.0
 for i in 192:
  m.advance(.2)
  assert(m.metrics().updates<=32);peak=maxf(peak,m.metrics().step_ms)
 assert(c.crop("parcela_1023").growth>0 and c.crop("parcela_0").growth>0)
 print("PRESUPUESTO: 4096 agentes + 1024 parcelas, 192 pasos, max 32 agentes/paso; %.2f ms acumulados, pico %.2f ms (solo CPU, sin render)"%[(Time.get_ticks_usec()-start)/1000.0,peak])
 quit()
