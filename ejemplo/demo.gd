extends Node

const Memoria = preload("res://addons/ecosistema/memoria10.gd")
const Dialogo = preload("res://addons/narrativa/motor.gd")
var ia = Memoria.new()
var dialogo = Dialogo.new()
var resumen = Label.new()
var entorno = {"hora": 12, "situacion": "Calma"}
var noticia = 0

func _ready():
	RenderingServer.set_default_clear_color(Color("102324"))
	add_child(dialogo)
	var panel = VBoxContainer.new()
	panel.position = Vector2(70, 58)
	panel.add_theme_constant_override("separation", 22)
	add_child(panel)
	var titulo = Label.new()
	titulo.text = "El mercado    /    Memoria y diálogo"
	titulo.add_theme_font_size_override("font_size", 36)
	titulo.add_theme_color_override("font_color", Color("f4cc83"))
	panel.add_child(titulo)
	var texto = Label.new()
	texto.text = "Ayuda a Ada o comparte una noticia. Habla con cada personaje para comparar sus recuerdos."
	texto.add_theme_font_size_override("font_size", 22)
	panel.add_child(texto)
	panel.add_child(resumen)
	resumen.add_theme_font_size_override("font_size", 22)
	var fila = HBoxContainer.new()
	panel.add_child(fila)
	for opcion in [["Ayudar a Ada", ayudar], ["Avisar a Ada", avisar], ["Ada informa a Leo", compartir], ["Hablar con Ada", hablar.bind("Ada")], ["Hablar con Leo", hablar.bind("Leo")], ["Reiniciar", reiniciar]]:
		var boton = Button.new()
		boton.text = opcion[0]
		boton.custom_minimum_size = Vector2(174, 52)
		boton.pressed.connect(opcion[1])
		fila.add_child(boton)
	boton_escena(panel)
	reiniciar()

func boton_escena(panel):
	var boton = Button.new()
	boton.text = "Ver secuencia de ejemplo · P alterna el avance automático"
	boton.pressed.connect(mostrar_escena)
	panel.add_child(boton)

func mostrar_escena():
	dialogo.cerrar()
	dialogo.reproducir([
		{"voz": "Leo", "texto": "¿Oyes ese ruido?", "gesto": "preocupacion"},
		{"voz": "Ada", "texto": "¡Es la primera carreta del día!", "gesto": "alegria"}
	], true)

func reiniciar():
	dialogo.cerrar()
	dialogo.estado.erase("lecturas")
	dialogo.estado.historial.clear()
	ia = Memoria.new()
	ia.registrar("Ada", "Panadera", "Mercado", 0)
	ia.registrar("Leo", "Tendero", "Mercado", 0)
	ia.turno(12, {})
	noticia = 0
	actualizar()

func ayudar():
	dialogo.cerrar()
	if not ia.contexto("Ada").auxilio:
		ia.publicar("Ayuda", "Mercado", ["Ada"], 3, "Jugador", false)
	actualizar()

func avisar():
	dialogo.cerrar()
	if noticia == 0:
		noticia = ia.publicar("Tregua", "Mercado", ["Ada"], 0, "Consejo")
	actualizar()

func compartir():
	dialogo.cerrar()
	ia.compartir("Ada", "Leo")
	actualizar()

func hablar(id):
	dialogo.cerrar()
	var ficha = ia.contexto(id)
	var sabe = ficha.recuerdos.any(func(r): return r.id == noticia)
	entorno.situacion = "Tregua" if sabe else "Calma"
	dialogo.abrir(id, ficha, entorno)

func actualizar():
	var filas = PackedStringArray()
	for id in ["Ada", "Leo"]:
		var ficha = ia.contexto(id)
		var recuerdos = PackedStringArray()
		for evento in ficha.recuerdos:
			recuerdos.append("%s (%s)" % [evento.tipo, evento.fuente])
		var detalle = ", ".join(recuerdos) if not recuerdos.is_empty() else "Sin recuerdos"
		filas.append("%s    ·    Confianza %d    ·    %s" % [id, ficha.confianza, detalle])
	resumen.text = "\n".join(filas)
