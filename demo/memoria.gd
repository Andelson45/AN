extends Control
## Experimento aislado. No cambia ni guarda la partida del laboratorio.
const Motor=preload("../addons/motor_vivo/core/motor.gd")
const CREAM=Color("#f8eedc")
const GOLD=Color("#ffc373")
const MINT=Color("#90debd")
const DIM=Color("#adbdc2")
const INK=Color("#10252f")
var m=Motor.new()
var last=""
var phrase=""
var decision={}
var stops=[Vector2(148,268),Vector2(400,233),Vector2(545,367),Vector2(266,401)]
var names=["Casa","Panadería","Guardia","Plaza"]
var cursor=Vector2(292,308)
var end=Vector2(292,308)
var marked=0
var parent_running=false

func _ready():
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_STOP
 var parent=get_parent()
 if parent.has_method("_remember"):
  parent_running=parent.m.running
  parent.m.running=false
 add_child(m)
 m.running=false
 for j in 6:
  var btn=Button.new()
  btn.text=["Hurto","Ayuda al salir","Sin guardia","Pasar 9 horas","Reiniciar","Volver"][j]
  btn.position=Vector2(42+j*175,612)
  btn.size=Vector2(161,49)
  var st=StyleBoxFlat.new()
  st.bg_color=Color("#245055") if j<4 else Color("#243f4a")
  st.set_corner_radius_all(8)
  btn.add_theme_stylebox_override("normal",st)
  btn.add_theme_color_override("font_color",CREAM)
  btn.pressed.connect(_step.bind(j))
  add_child(btn)
 reset_trial()

func _exit_tree():
 if is_instance_valid(get_parent()) and get_parent().has_method("_remember"):
  get_parent().m.running=parent_running

func reset_trial():
 var profile=m.make_profile("rpg")
 profile.id="prueba_memoria"
 m.configure(profile)
 m.running=false
 m.register_agent("iris",{"name":"Iris","guardian_id":"guard","zone":"Valle","home":Vector3(-5,0,-2),"work":Vector3(4,0,-3)})
 m.register_agent("guard",{"role":"guardian","position":Vector3(6,0,3),"zone":"Valle"})
 m.register_agent("player",{"name":"Alex","position":Vector3(-2,0,3),"zone":"Valle","controlled":true})
 m.service("weather").add_region("Valle")
 m.service("weather").override_weather("Valle","clear")
 last="Todo en calma. Pulsa Hurto dos veces para ver cómo reacciona Iris."
 cursor=Vector2(292,308)
 _evaluate()

func _step(index):
 match index:
  0:
   m.publish("theft","ladron","Valle",["iris"])
   last="Iris ha presenciado un hurto en Valle. Cada pulsación crea un hecho distinto."
  1:
   m.state.minute=(floor(m.state.minute/1440.)*1440.+1140.)
   m.publish("aid","player","Valle",["iris"])
   last="Son las 19 h. Alex ayuda a Iris y está cerca de ella en la plaza."
  2:
   m.agent("guard").zone="Puerto"
   last="El guardia está en otro pueblo. Si hay peligro, Iris elegirá otra ruta."
  3:
   m.state.minute+=540
   last="Avanzó el reloj de la prueba. Las necesidades se mantienen fijas para aislar el efecto del tiempo."
  4:
   reset_trial()
   return
  5:
   queue_free()
   return
 _evaluate()

func _evaluate():
 var mind=m.service("mind")
 mind.update_agent(m.agent("iris"),0)
 decision=mind.explanation("iris")
 marked={"pedir_proteccion":2,"refugiar":0,"reunirse":3,"trabajar":1,"descansar":0}.get(decision.action,0)
 end=stops[marked]
 phrase=m.service("dialogue").speak("iris","player","rutina").text
 queue_redraw()

func _process(dt):
 if cursor!=end:
  cursor=cursor.move_toward(end,dt*180.)
  queue_redraw()

func _unhandled_key_input(e):
 if e.pressed and e.keycode==KEY_ESCAPE:
  get_viewport().set_input_as_handled()
  queue_free()

func _label_at(x,y,t,size_px,col,width=-1):
 draw_string(ThemeDB.fallback_font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,width,size_px,col)

func _block(x,y,t,w,size_px,col):
 draw_multiline_string(ThemeDB.fallback_font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,w,size_px,3,col)

func _draw():
 draw_rect(Rect2(0,0,1120,720),INK)
 _label_at(44,47,"MOTOR VIVO    /    1.1      •      PRUEBA AISLADA",15,MINT)
 _label_at(42,101,"¿Qué hará Iris?",39,CREAM)
 _label_at(889,92,"Día %d     %02d:00"%[1+int(m.state.minute/1440.),int(m.state.minute/60.)%24],21,GOLD)
 draw_rect(Rect2(42,137,594,350),Color("#183c40"))
 draw_rect(Rect2(650,137,426,350),Color("#193440"))
 _label_at(66,170,"VALLE    /    RECORRIDO ILUSTRATIVO",14,MINT)
 for j in 4:
  var a=stops[j]
  draw_line(a,Vector2(292,308),Color("#446861"),7,true)
  draw_circle(a,20,Color("#193039"))
  draw_arc(a,20,0,TAU,48,GOLD if j==marked else DIM,2,true)
  _label_at(a.x-8,a.y+6,str(j+1),17,CREAM)
  _label_at(a.x-33,a.y+47,names[j],17,GOLD if j==marked else DIM)
 draw_circle(cursor,13,GOLD)
 draw_circle(cursor,7,Color("#9b382a"))
 _label_at(675,174,"DECISIÓN DE IRIS",14,MINT)
 _label_at(675,211,decision.action.capitalize(),24,CREAM)
 _label_at(675,239,decision.reason,16,DIM,380)
 for j in 2:
  var value=[decision.risk,decision.trust][j]
  var y=276+39*j
  _label_at(675,y,["Riesgo","Confianza"][j],15,CREAM)
  draw_rect(Rect2(784,y-10,209,9),INK)
  draw_rect(Rect2(784,y-10,209*value/3.,9),GOLD if j==0 else MINT)
  _label_at(1009,y,"%.2f"%value,15,DIM)
 _block(675,369,"«"+phrase+"»",363,18,CREAM)
 _block(46,538,last,1015,19,CREAM)
 _label_at(44,694,"La ruta ilustra el destino que elige el motor. Reinicia antes de probar la ayuda por separado.",14,DIM)

