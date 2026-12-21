extends Control
## Banco de decisiones. No instancia NPC ni depende del jugador o mapa de Cordillera.
const POLITICA:=preload("res://addons/motor_vivo_nocturnos/politica.gd")
const MENU:="res://demo/estudio_rapido.tscn"
var politica:=POLITICA.new()
var reloj:SpinBox
var distancia:SpinBox
var terreno:OptionButton
var exterior:CheckBox
var progreso:CheckBox
var segura:CheckBox
var encendido:CheckBox
var elegir:Button
var salir:Button
var informe:Label
var resumen:Label
var sugerido:=&""
var _sitios:Dictionary={&"ladera_norte":Vector3.ZERO,&"duna_quebrada":Vector3(0,0,100)}
const _BIOMAS:Array[StringName]=[&"herbazal",&"dunas",&"costa"]
const _SITIO_POR_TERRENO:Array[StringName]=[&"ladera_norte",&"duna_quebrada",&""]

func _ready()->void:
 politica.registrar(&"ladera_norte",&"centinela_de_prueba",_sitios[&"ladera_norte"],&"herbazal")
 politica.registrar(&"duna_quebrada",&"rondador_de_prueba",_sitios[&"duna_quebrada"],&"dunas")
 var fondo:=ColorRect.new()
 fondo.color=Color("#13282d")
 fondo.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(fondo)
 fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var centro:=CenterContainer.new()
 add_child(centro)
 centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var pila:=VBoxContainer.new()
 pila.custom_minimum_size.x=590.
 pila.add_theme_constant_override("separation",12)
 centro.add_child(pila)
 _texto(pila,"JHEY ESTUDIO DR    /    MOTOR VIVO LIGERO 0.8",16,Color("#a8cfc0"))
 _texto(pila,"Encuentros nocturnos opcionales",32)
 _texto(pila,"Simulador de decisiones: ningún enemigo aparece en esta escena.",16)
 var controles:=GridContainer.new()
 controles.columns=2
 controles.add_theme_constant_override("h_separation",14)
 controles.add_theme_constant_override("v_separation",8)
 pila.add_child(controles)
 _texto(controles,"Hora del mundo",17)
 reloj=_numero(controles,"Hora",23.75,0.25,12.)
 _texto(controles,"Terreno",17)
 terreno=OptionButton.new()
 terreno.name="Terreno"
 for opcion:String in ["Herbazal · Ladera Norte","Dunas · Duna Quebrada","Costa · sin encuentro asignado"]:
  terreno.add_item(opcion)
 controles.add_child(terreno)
 _texto(controles,"Distancia al sitio",17)
 distancia=_numero(controles,"Distancia",70.,1.,30.)
 _texto(controles,"Reglas",17)
 var reglas:=VBoxContainer.new()
 controles.add_child(reglas)
 exterior=_activar(reglas,"Exterior","Al aire libre",true)
 progreso=_activar(reglas,"Progreso","Historia: desbloqueado",true)
 segura=_activar(reglas,"Segura","Zona segura",false)
 encendido=_activar(reglas,"Habilitado","Sistema habilitado",true)
 var acciones:=HBoxContainer.new()
 acciones.add_theme_constant_override("separation",12)
 pila.add_child(acciones)
 elegir=_boton(acciones,"Reservar","Reservar encuentro",_reservar)
 salir=_boton(acciones,"Liberar","Finalizar encuentro",_liberar)
 _boton(acciones,"Volver","Esc · Volver",_volver)
 resumen=_texto(pila,"",17,Color("#e5ce84"))
 informe=_texto(pila,"",17,Color("#a8cfc0"))
 informe.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 reloj.value_changed.connect(func(_valor:float):_refrescar())
 distancia.value_changed.connect(func(_valor:float):_refrescar())
 terreno.item_selected.connect(func(_indice:int):_refrescar())
 _refrescar()
 terreno.grab_focus.call_deferred()

func _texto(padre:Control,contenido:String,tamano:int,tinta:Color=Color.WHITE)->Label:
 var etiqueta:=Label.new()
 etiqueta.add_theme_font_size_override("font_size",tamano)
 etiqueta.add_theme_color_override("font_color",tinta)
 etiqueta.text=contenido
 padre.add_child(etiqueta)
 return etiqueta

func _numero(padre:Control,id:String,maximo:float,paso:float,valor:float)->SpinBox:
 var n:=SpinBox.new()
 n.name=id
 n.max_value=maximo
 n.step=paso
 n.value=valor
 padre.add_child(n)
 return n

func _activar(padre:Control,id:String,titulo:String,valor:bool)->CheckBox:
 var b:=CheckBox.new()
 b.name=id
 b.text=titulo
 b.button_pressed=valor
 padre.add_child(b)
 b.toggled.connect(func(_activado:bool):_refrescar())
 return b

func _boton(padre:Control,id:String,titulo:String,accion:Callable)->Button:
 var b:=Button.new()
 b.name=id
 b.text=titulo
 b.custom_minimum_size.y=40
 padre.add_child(b)
 b.pressed.connect(accion)
 return b

func _refrescar()->void:
 politica.habilitado=encendido.button_pressed
 var es_noche:bool=politica.hora(reloj.value)
 var id_sitio:=_SITIO_POR_TERRENO[terreno.selected]
 var punto:Vector3=_sitios.get(id_sitio,Vector3.ZERO)
 punto.x+=distancia.value
 sugerido=politica.candidato(punto,_BIOMAS[terreno.selected],exterior.button_pressed,progreso.button_pressed,segura.button_pressed)
 elegir.disabled=sugerido==&""
 salir.disabled=politica.activo==&""
 resumen.text="%s · Activo: %s · Visitados esta noche: %d" % [
  "Noche" if es_noche else "Día",politica.activo if politica.activo!=&"" else "ninguno",politica.visitas.size()]
 if sugerido!=&"":
  informe.text="Candidato: %s · ficha de prueba: %s." % [sugerido,politica.fichas[sugerido]["perfil"]]
 elif politica.activo!=&"":informe.text="No se propone otro encuentro hasta finalizar el actual."
 elif not politica.habilitado:informe.text="Sistema deshabilitado."
 elif not es_noche:informe.text="Fuera del tramo nocturno (20:00–05:00)."
 elif not exterior.button_pressed:informe.text="En interior: no se propone un encuentro."
 elif not progreso.button_pressed:informe.text="La historia aún no desbloqueó los encuentros."
 elif segura.button_pressed:informe.text="Zona segura: no se propone un encuentro."
 elif id_sitio==&"":informe.text="No hay un sitio asignado a este terreno."
 elif politica.visitas.has(id_sitio):informe.text="Sitio ya visitado esta noche. Pasa por el día y vuelve a la noche."
 else:informe.text="Fuera de alcance: acércate a una distancia de 17 a 55 m."

func _reservar()->void:
 if sugerido!=&"":politica.reservar(sugerido)
 _refrescar()

func _liberar()->void:
 politica.liberar(politica.activo)
 _refrescar()

func _volver()->void:
 get_tree().set_meta("mvu_volver_nocturnos08",true)
 get_tree().change_scene_to_file(MENU)

func _unhandled_key_input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
  _volver.call_deferred()
  get_viewport().set_input_as_handled()
