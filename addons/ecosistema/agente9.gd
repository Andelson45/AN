@tool
extends Node2D
const Perfil=preload("res://addons/ecosistema/perfil.gd")
@export var perfil:Perfil=preload("res://addons/ecosistema/perfiles/mensajero.tres")
@export var hogar:NodePath
@export var trabajo:NodePath
@export_range(0,23) var entrada=8
@export_range(0,23) var salida=17
@export_range(0,100) var cautela=50
@export var buscar_refugio=true
@export var evitar_lluvia=false
@export var velocidad=4.
@export var diagnostico=false
var mente
var pueblo
var vida
var casa
var ruta=[]
var paso=0
var accion="Esperar"
var razon=""
var frente=Vector2.DOWN
var reloj=0.
var objetivo=Vector2.ZERO
var ultima=Vector2.ZERO
@export var escuadra=""
@export_range(1.,80.) var radio_aviso=14.
func _ready():
	if Engine.is_editor_hint(): return
	add_to_group("agentes9")
	casa=global_position
	objetivo=casa
	mente=preload("res://addons/ecosistema/cerebro.gd").new(perfil)
	var l=get_node_or_null("Ruta")
	if l is Line2D:
		for v in l.points: ruta.append(l.to_global(v))
		l.hide()
func sitio(path,base):
	var n=get_node_or_null(path) if not path.is_empty() else null
	return n.global_position if n is Node2D else base
func pensar(dt):
	var a=get_tree().get_first_node_in_group("ambiente2")
	var j=get_tree().get_first_node_in_group("jugador")
	var h=12
	var t="despejado"
	var vis=1.
	if a:
		var i=a.region(global_position)
		h=a.motor.hora
		t=a.motor.zonas[i].tipo
		vis=a.motor.deteccion(i)
	var d=global_position.distance_to(j.global_position) if j else INF
	mente.noche=h>=19 or h<5
	mente.avanzar(dt)
	if j:
		var v=j.global_position-global_position
		mente.detectar(Vector3.ZERO,Vector3(frente.x,0,frente.y),Vector3(v.x,0,v.y)/vis,0.)
		if mente.percepcion=="Vista": ultima=j.global_position
	match perfil.rol:
		0,1: mente.civil(perfil.rol==1,d<3,d,false)
		2: mente.aliado(false,false)
		3:
			var grupo=[self]
			if escuadra!="":
				for colega in get_tree().get_nodes_in_group("agentes9"):
					if colega==self or colega.perfil.rol!=3 or colega.escuadra!=escuadra: continue
					if global_position.distance_to(colega.global_position)>radio_aviso: continue
					grupo.append(colega)
					if mente.percepcion=="Vista" and perfil.compartir_alertas and colega.mente.percepcion!="Vista":
						colega.ultima=ultima
						colega.mente.memoria=maxf(colega.mente.memoria,1.5)
			grupo.sort_custom(func(u,v):return u.get_instance_id()<v.get_instance_id())
			mente.enemigo(d,2.,1.,grupo.size()>1)
			mente.coordinar(grupo.find(self),grupo.size(),grupo[0]!=self and grupo[0].accion=="Atacar")
	accion=mente.accion
	razon=mente.razon
	objetivo=global_position
	var turno=(h>=entrada and h<salida) if entrada<=salida else (h>=entrada or h<salida)
	if buscar_refugio and (t in ["tormenta","ventisca","tempestad arcana"] or (evitar_lluvia and t=="lluvia")):
		accion="Refugiarse"
		razon=t
		objetivo=sitio(hogar,casa)
	elif perfil.rol==0 and not turno:
		accion="Volver"
		razon="Fin del turno"
		objetivo=sitio(hogar,casa)
	elif perfil.rol==2 and j:
		if d>(1.85 if pueblo else 4.): objetivo=j.global_position
	elif j and (accion=="Huir" or (perfil.rol==1 and d<cautela*.12)):
		accion="Huir"
		razon="Distancia de seguridad"
		objetivo=global_position+j.global_position.direction_to(global_position)*12
	elif perfil.rol==3 and mente.memoria>0:
		if accion!="Atacar":
			var delta_obj=ultima-global_position
			var avance=mente.formacion(Vector3(delta_obj.x,0,delta_obj.y))
			objetivo=global_position+Vector2(avance.x,avance.z)
	elif accion in ["Saludar","Observar"]: pass
	elif perfil.rol==0 and not trabajo.is_empty():
		objetivo=sitio(trabajo,casa)
		accion="Trabajar"
		razon="Turno"
	elif not ruta.is_empty():
		if global_position.distance_to(ruta[paso])<1: paso=(paso+1)%ruta.size()
		objetivo=ruta[paso]
		accion="Patrullar" if perfil.rol==3 else "Pasear"
		razon="Ruta"
	else: objetivo=casa
	if vida:
		vida.actuar(self,h,t,d)
		vida.mundo.ia.decidir(self,h,t,d)
func _process(dt):
	if Engine.is_editor_hint(): return
	reloj-=dt
	if reloj<=0:
		pensar(.2)
		reloj=.2
		queue_redraw()
	if objetivo!=global_position:
		frente=global_position.direction_to(objetivo)
		var proximo=pueblo.paso(self,objetivo) if pueblo else objetivo
		global_position=global_position.move_toward(proximo,(7. if perfil.rol==2 else velocidad*perfil.ritmo)*dt)
		if pueblo: queue_redraw()
func _draw():
	if not perfil: return
	if not pueblo: draw_circle(Vector2.ZERO,5,Color("172c37"))
	if not pueblo: draw_circle(Vector2.ZERO,3.7,Color(["ffc668","c8e691","fff4cd","ea5752"][perfil.rol]))
	if pueblo and diagnostico:
		draw_set_transform(Vector2(0,-4.4),0,Vector2.ONE*.07)
	if diagnostico or Engine.is_editor_hint():
		draw_string(ThemeDB.fallback_font,Vector2(6,-6),str(name)+" · "+accion+" "+razon,HORIZONTAL_ALIGNMENT_LEFT,-1,11)
