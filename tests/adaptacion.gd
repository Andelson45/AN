extends SceneTree
const Motor=preload("../addons/motor_vivo/core/motor.gd")
const Memory=preload("../addons/motor_vivo/core/adaptive.gd")
var passed=0
var total=0
var m
var mind
var a
func check(value:bool,title:String):
 total+=1
 if value:
  passed+=1
  print("OK ",title)
 else:push_error("FALLO "+title)
func _initialize():test.call_deferred()
func tick():
 mind.update_agent(a,0)
 return a.action
func test():
 m=Motor.new()
 root.add_child(m)
 m.running=false
 var profile=m.make_profile("rpg")
 profile.id="adaptation_11"
 profile.roles["night"]={"work_action":"vigilar","work_start":21,"work_end":6}
 m.configure(profile)
 mind=m.service("mind")
 for id in ["c","g","player","other","student"]:
  m.register_agent(id,{"name":id,"zone":"Valle","guardian_id":"g","home":Vector3(-3,0,0),"work":Vector3(3,0,0)})
 a=m.agent("c")
 var g=m.agent("g")
 g.role="guardian"
 g.position=Vector3(5,0,2)
 m.agent("player").controlled=true
 m.service("weather").add_region("Valle")
 m.service("weather").override_weather("Valle","clear")
 check(tick()=="trabajar","Inicio sin cambios")
 var old=m.snapshot()
 var e=m.publish("theft","thief","Valle",["c","c"])
 check(tick()=="trabajar" and mind.experience("c").risk==1.0,"Un hurto y testigo duplicado")
 check(not mind.remember("c",e),"Hecho repetido rechazado")
 check(mind.share("c","other",e.id) and mind.experience("other").risk==0,"Rumor sin alarma directa")
 m.publish("theft","thief","Valle",["c"],{"private":true})
 check(mind.experience("c").risk==1,"El registro público excluye secretos")
 m.publish("theft","thief","Valle",["c"])
 check(tick()=="pedir_proteccion" and a.target==g.position,"Segundo hurto, busca guardia cercano")
 check("guardia" in m.service("dialogue").speak("c","player","rutina").text,"Explicación en diálogo")
 check(mind.experience("student").risk==0,"Sin testigo no aprende")
 g.zone="Puerto"
 check(tick()=="refugiar" and a.target==a.home,"Guardia ausente, vuelve a casa")
 a.zone="Puerto"
 check(tick()=="trabajar","Riesgo ligado al lugar")
 a.zone="Valle"
 a.thirst=94
 check(tick()=="beber","Sed urgente")
 a.thirst=0
 a.fear=90
 check(tick()=="huir","Peligro inmediato")
 a.fear=0
 a.fixed_duty=true
 check(tick()=="trabajar","Puesto fijo")
 a.fixed_duty=false
 a.mission_locked=true
 check(tick()=="trabajar","Bloqueo de misión")
 a.mission_locked=false
 a.canon=true
 check(tick()=="trabajar","Protección de canon")
 a.canon=false
 mind.set_adaptive(false)
 check(tick()=="trabajar","Desactivar")
 mind.set_adaptive(true)
 check(tick()=="refugiar","Reactivar")
 check(m.save_game("verificar_11")==OK,"Guardado local")
 m.state.minute+=540.
 check(tick()=="trabajar","Olvida el peligro y vuelve al trabajo")
 check(m.load_game("verificar_11"),"Carga local")
 a=m.agent("c")
 check(tick()=="refugiar","Conserva memoria tras cargar")
 check(m.restore_snapshot(old),"Estado previo sin experiencias")
 a=m.agent("c")
 check(mind.experience("c").risk==0,"No arrastra recuerdos de otra partida")
 m.state.minute=1140
 m.publish("aid","player","Valle",["c"])
 check(tick()=="reunirse","Ayuda al acabar turno")
 check("Gracias" in m.service("dialogue").speak("c","player","rutina").text,"Reconoce al benefactor")
 check(not "Gracias" in m.service("dialogue").speak("c","other","rutina").text,"No confunde al oyente")
 m.agent("player").position=Vector3(30,0,0)
 check(tick()=="descansar","Respeta distancia")
 a.role="night"
 m.state.minute=1380
 check(tick()=="vigilar","Turno nocturno antes de medianoche")
 m.state.minute=1500
 check(tick()=="vigilar","Turno nocturno después de medianoche")
 m.state.minute=3*1440.+1140.
 check(mind.experience("c").trust==0,"Confianza temporal")
 a.role="civil"
 m.state.minute=540
 a.action="idle"
 a.fatigue=46
 m.service("behavior").db().habits.c={"1:trabajar":8.0}
 check(tick()=="trabajar" and "hábito" in a.reason,"El hábito horario desempata")
 mind.set_adaptive(false)
 a.action="idle"
 check(tick()=="descansar","Sin el hábito gana la fatiga")
 mind.set_adaptive(true)
 a.fatigue=0
 var rows=[]
 for i in 70:Memory.record(rows,str(i),"risk","Valle",8)
 check(rows.size()==24 and Memory.read(rows,"Valle",8).risk==3,"Historial y riesgo acotados")
 m.free()
 var lab=load("res://demo/laboratorio.tscn").instantiate()
 root.add_child(lab)
 lab._memoria()
 var trial=lab.get_node("Memoria")
 await process_frame
 trial._step(0)
 trial._step(0)
 check(trial.decision.action=="pedir_proteccion","Demostración de protección")
 trial._step(2)
 check(trial.decision.action=="refugiar","Demostración sin guardia")
 trial._step(4)
 trial._step(1)
 check(trial.decision.action=="reunirse","Demostración de ayuda")
 trial._step(5)
 await process_frame
 check(lab.m.running and not lab.has_node("Memoria"),"Regresa al laboratorio")
 lab.free()
 print("ADAPTACIÓN ",passed,"/",total)
 quit(0 if passed==total else 1)
