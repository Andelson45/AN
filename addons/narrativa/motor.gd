extends CanvasLayer

signal linea(id,frase)
signal gesto(id, expresion)
signal fin(id)
var retratos = {}
var contexto = {}
var actor=""
var datos={}
var estado={"historial":[],"velocidad":38}
var caja=Panel.new()
var nombre=Label.new()
var texto=Label.new()
var imagen=TextureRect.new()
var acciones=VBoxContainer.new()
var opciones=[]
var indice=0
var reloj=0.
var actual=""
var planos=[]
var plano=0
var automatico=false
var tiempo_plano=0.0

func estilo(fondo,borde):
 var e=StyleBoxFlat.new()
 e.bg_color=Color(fondo)
 e.border_color=Color(borde)
 e.set_border_width_all(2)
 e.set_corner_radius_all(9)
 return e
func ubicar(c,x,y,w,h):
 caja.add_child(c)
 c.position=Vector2(x,y)
 c.size=Vector2(w,h)
var banco=preload("banco.gd").new()
var cuento={}

func _ready():
 var error=banco.cargar()
 if error!="": push_warning(error)
 process_mode=Node.PROCESS_MODE_ALWAYS
 layer=90
 add_child(caja)
 caja.position=Vector2(52,480)
 caja.size=Vector2(1176,258)
 caja.add_theme_stylebox_override("panel",estilo("182e30fc","cea864"))
 ubicar(imagen,22,31,136,192)
 imagen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 imagen.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 ubicar(nombre,184,16,623,40)
 ubicar(texto,184,66,615,132)
 ubicar(acciones,824,17,330,220)
 acciones.add_theme_constant_override("separation",6)
 var pista=Label.new()
 ubicar(pista,184,210,635,32)
 pista.text="Espacio  ·  avanzar       ↑ ↓  ·  elegir       V · ritmo    L · letra    Esc · salir"
 for l in [nombre,texto,pista]:
  l.add_theme_font_size_override("font_size",30 if l==nombre else (26 if l==texto else 19))
  l.add_theme_color_override("font_color",Color("fff4d9" if l==texto else "e8c587"))
 texto.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 texto.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
 hide()

func abrir(id, ficha, entorno={}):
 if visible or not banco.indice.has(id): return false
 actor=id
 datos=ficha.duplicate(true)
 contexto=entorno.duplicate(true)
 nombre.text=actor
 show()
 siguiente()
 return true

func reproducir(secuencia, auto_avance=false):
 if visible or not secuencia is Array or secuencia.is_empty(): return false
 for toma in secuencia:
  if not toma is Dictionary or not toma.get("voz") is String or not toma.get("texto") is String: return false
  if toma.voz.strip_edges().is_empty() or toma.texto.strip_edges().is_empty(): return false
 planos=secuencia.duplicate(true)
 automatico=auto_avance
 show()
 mostrar_plano(0)
 return true

func mostrar_plano(numero):
 if numero>=planos.size():
  cerrar()
  return
 plano=maxi(0,numero)
 tiempo_plano=0.0
 actor=planos[plano].voz
 datos={}
 nombre.text=actor
 decir(planos[plano].texto,[["Continuar","avanzar"],["Anterior","retroceder"],["Omitir","fin"]])

func siguiente():
 var reglas=[]
 if datos.get("confianza",0)>=10: reglas.append("confianza")
 if datos.get("auxilio",false): reglas.append("auxilio")
 if datos.get("miedo",0)>=50: reglas.append("miedo")
 if datos.get("estado","")=="Herido": reglas.append("herido")
 var situacion=str(contexto.get("situacion","")).to_lower()
 if situacion in ["guerra","disputa","tregua"]: reglas.append(situacion)
 var hora=posmod(int(contexto.get("hora",datos.get("hora",12))),24)
 cuento=banco.tomar(actor,estado,hora,contexto.get("clima",""),reglas)
 var rutas=[["Otra frase","otra"],["Hasta luego","fin"]]
 if cuento.get("pregunta","")!="": rutas.push_front([cuento.pregunta,"respuesta"])
 decir(cuento.get("texto","Hoy prefiero escuchar."),rutas)

func decir(frase,ops,emitir=true):
 if emitir:
  var expresion="atencion"
  if datos.get("miedo",0)>=50 or datos.get("confianza",0)<0: expresion="preocupacion"
  elif datos.get("confianza",0)>=10 or datos.get("auxilio",false): expresion="alegria"
  if frase.begins_with("¡"): expresion="sorpresa"
  if not planos.is_empty(): expresion=planos[plano].get("gesto",expresion)
  imagen.texture=retratos.get(actor,{}).get(expresion)
  gesto.emit(actor,expresion)
 actual=frase
 texto.text=frase
 reloj=0
 texto.visible_characters=0 if estado.velocidad else -1
 opciones=ops
 indice=0
 var grande=estado.get("lectura",false)
 texto.add_theme_font_size_override("font_size",29 if grande else 26)
 texto.add_theme_color_override("font_color",Color.WHITE if grande else Color("fff4d9"))
 caja.add_theme_stylebox_override("panel",estilo("090f16" if grande else "182e30fc","cea864"))
 for b in acciones.get_children(): b.hide()
 for i in ops.size():
  if i<acciones.get_child_count():
   var previo=acciones.get_child(i)
   previo.text=ops[i][0]
   previo.show()
   continue
  var b=Button.new()
  b.text=ops[i][0]
  b.focus_mode=Control.FOCUS_NONE
  b.custom_minimum_size.y=39
  b.add_theme_font_size_override("font_size",20)
  b.add_theme_color_override("font_color",Color("fff2d5"))
  b.add_theme_stylebox_override("hover",estilo("556550","edcc87"))
  b.pressed.connect(elegir.bind(i))
  acciones.add_child(b)
 pintar()
 if emitir:
  linea.emit(actor,frase)
func pintar():
 for i in acciones.get_child_count():
  acciones.get_child(i).add_theme_stylebox_override("normal",estilo("475948","f7ce7e") if i==indice else estilo("233c3c","52645a"))
func anotar(s):
 estado.historial.push_front(s)
 if estado.historial.size()>60: estado.historial.pop_back()
func elegir(i):
 if not visible or i<0 or i>=opciones.size(): return
 if texto.visible_characters>=0 and opciones[i][1] not in ["fin","retroceder"]:
  texto.visible_characters=-1
  return
 var op=opciones[i][1]
 anotar(actor+" · "+actual)
 match op:
  "avanzar": mostrar_plano(plano+1)
  "retroceder": mostrar_plano(plano-1)
  "fin": cerrar()
  "otra": siguiente()
  "respuesta":
   anotar("Jugador · "+opciones[i][0])
   decir(cuento.respuesta,[["Otra frase","otra"],["Hasta luego","fin"]])

func cerrar():
 if not visible: return
 planos.clear()
 hide()
 fin.emit(actor)

func _process(dt):
 if visible and not planos.is_empty() and automatico:
  tiempo_plano+=dt
  if tiempo_plano>=maxf(3.25,1.6+actual.length()/16.) and texto.visible_characters<0:
   mostrar_plano(plano+1)
 if visible and texto.visible_characters>=0:
  reloj+=dt*estado.velocidad
  texto.visible_characters=-1 if reloj>=actual.length() or not estado.velocidad else int(reloj)

func _input(e):
 if not visible or not e is InputEventKey or not e.pressed or e.echo: return
 match e.keycode:
  KEY_ESCAPE: cerrar()
  KEY_LEFT:
   if not planos.is_empty(): mostrar_plano(plano-1)
  KEY_P:
   if not planos.is_empty(): automatico=not automatico
  KEY_UP,KEY_W,KEY_DOWN,KEY_S:
   indice=posmod(indice+(-1 if e.keycode in [KEY_UP,KEY_W] else 1),opciones.size())
   pintar()
  KEY_L:
   estado.lectura=not estado.get("lectura",false)
   var cantidad=texto.visible_characters
   var seleccion=indice
   decir(actual,opciones,false)
   indice=seleccion
   pintar()
   texto.visible_characters=cantidad
  KEY_V:
   estado.velocidad={38:65,65:0,0:22,22:38}.get(estado.velocidad,38)
   if not estado.velocidad: texto.visible_characters=-1
  KEY_ENTER,KEY_SPACE,KEY_Q: elegir(indice)
  _: return
 get_viewport().set_input_as_handled()
