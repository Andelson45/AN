extends SceneTree

var fallos = 0

func comprobar(valor, caso):
	if not valor:
		fallos += 1
		push_error(caso)
	else:
		print("OK ", caso)

func _initialize():
	probar.call_deferred()

func probar():
	var demo = load("res://ejemplo/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	var motor = demo.dialogo
	var ia = demo.ia
	comprobar(ia.contexto("Nadie").is_empty(), "ID desconocido")
	demo.hablar("Ada")
	comprobar(motor.cuento.condicion == "siempre", "Frase inicial")
	motor.elegir(0)
	comprobar(motor.texto.visible_characters == -1, "Completar texto")
	motor.elegir(0)
	comprobar(motor.actual == motor.cuento.respuesta, "Responder")
	demo.ayudar()
	demo.ayudar()
	demo.compartir()
	comprobar(ia.contexto("Ada").confianza == 3, "Ayuda única")
	comprobar(ia.contexto("Leo").recuerdos.is_empty(), "La ayuda privada queda entre sus participantes")
	demo.hablar("Ada")
	comprobar(motor.cuento.condicion == "auxilio", "Agradecimiento")
	demo.avisar()
	demo.hablar("Leo")
	comprobar(motor.cuento.condicion == "siempre", "Leo todavía desconoce la tregua")
	demo.compartir()
	demo.hablar("Leo")
	comprobar(motor.cuento.condicion == "tregua", "Noticia transmitida")
	comprobar(ia.contexto("Leo").recuerdos[0].fuente == "Ada", "Fuente identificada")
	comprobar(not ia.compartir("Ada","Leo"), "Evitar duplicados")
	var copia = ia.estado()
	ia.opinion("Ada", -50)
	ia.restaurar(copia)
	comprobar(ia.contexto("Ada").confianza == 3, "Restaurar memoria")
	var banco = motor.banco
	var fichas = banco.filas.duplicate(true)
	fichas.append(fichas.front())
	comprobar(banco.validar(fichas) != "", "Rechazar IDs repetidos")
	comprobar(banco.tomar("Ada", {}, 21, "").condicion == "noche", "Horario")
	comprobar(banco.tomar("Leo", {}, 12, "lluvia").condicion == "lluvia", "Clima")
	for condicion in ["disputa", "guerra", "herido", "miedo", "confianza"]:
		comprobar(banco.tomar("Leo", {}, 12, "", [condicion]).condicion == condicion, condicion)
	demo.reiniciar()
	comprobar(not motor.visible and demo.ia.contexto("Ada").recuerdos.is_empty(), "Reiniciar")
	demo.mostrar_escena()
	comprobar(motor.actor == "Leo" and motor.visible, "Inicio de secuencia")
	motor.mostrar_plano(1)
	comprobar(motor.actor == "Ada", "Cambio de hablante")
	motor.elegir(1)
	comprobar(motor.actor == "Leo", "Retroceso")
	motor.elegir(2)
	comprobar(not motor.visible and motor.planos.is_empty(), "Omitir")
	var agente = preload("res://addons/ecosistema/agente9.gd").new()
	root.add_child(agente)
	await process_frame
	agente.pensar(0.2)
	comprobar(agente.mente != null and agente.accion != "", "Agente 2D sin mapa externo")
	agente.queue_free()
	print("Fallos: ", fallos)
	quit(1 if fallos else 0)
