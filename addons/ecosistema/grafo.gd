@tool
extends VBoxContainer
const CONDICIONES=["Hambre alta","Cansancio","Confianza","Alarma","Ve al jugador","Oye al jugador","Con aliados","Herido","Peligro","De noche"]
const ACCIONES=[["Pasear","Comer","Descansar","Saludar","Observar"],["Pasear","Comer","Descansar","Seguir","Huir","Rastrear","Esperar","Volver"],["Acompañar","Avisar","Curar"],["Buscar","Acercarse","Rodear","Atacar","Retirarse"]]
var lienzo=GraphEdit.new()
var nombre=Label.new()
var actual
var condiciones
var salida
var bonus=SpinBox.new()
var nota=Label.new()
var borrador={}

func iniciar():
	custom_minimum_size=Vector2(530,350)
	var fila=HBoxContainer.new()
	add_child(fila)
	fila.add_child(nombre)
	nombre.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bonus.prefix="Prioridad +"
	bonus.max_value=80
	fila.add_child(bonus)
	for t in ["Deshacer cambios","Guardar reglas"]:
		var b=Button.new()
		b.text=t
		fila.add_child(b)
		if t.begins_with("Deshacer"): b.pressed.connect(func(): abrir(actual))
		else: b.pressed.connect(guardar)
	add_child(lienzo)
	lienzo.size_flags_vertical=Control.SIZE_EXPAND_FILL
	lienzo.right_disconnects=true
	lienzo.connection_request.connect(unir)
	lienzo.disconnection_request.connect(separar)
	add_child(nota)
	nota.text="Conecta una condición a una acción posible. Arrastra el extremo de entrada para quitarla."

func bloque(id,titulo,x,filas,entrada):
	var n=GraphNode.new()
	n.name=id
	n.title=titulo
	n.position_offset=Vector2(x,58)
	lienzo.add_child(n)
	for i in filas.size():
		var l=Label.new()
		l.text=filas[i]
		n.add_child(l)
		n.set_slot(i,entrada,0,Color("88f7c4"),not entrada,0,Color("ffcb70"))
	return n

func abrir(perfil):
	if not perfil: return
	actual=perfil
	nombre.text=perfil.nombre+"   ·   Reglas"
	bonus.value=perfil.incentivo
	lienzo.clear_connections()
	for n in [condiciones,salida]:
		if is_instance_valid(n):
			lienzo.remove_child(n)
			n.queue_free()
	condiciones=bloque("Condiciones","Cuando ocurra",35,CONDICIONES,false)
	salida=bloque("Acciones","Dar prioridad",405,ACCIONES[perfil.rol],true)
	borrador={}
	for clave in perfil.conexiones:
		var i=CONDICIONES.find(clave)
		var k=ACCIONES[perfil.rol].find(perfil.conexiones[clave])
		if i>=0 and k>=0: unir("Condiciones",i,"Acciones",k)
	nota.text="Cada condición admite una salida. Solo se refuerzan acciones disponibles."

func unir(origen,i,destino,k):
	if origen!="Condiciones" or destino!="Acciones": return
	var clave=CONDICIONES[i]
	if borrador.has(clave):
		var previo=ACCIONES[actual.rol].find(borrador[clave])
		lienzo.disconnect_node(origen,i,destino,previo)
	borrador[clave]=ACCIONES[actual.rol][k]
	lienzo.connect_node(origen,i,destino,k)
	nota.text="Regla pendiente   ·   "+clave+" → "+borrador[clave]

func separar(origen,i,destino,k):
	lienzo.disconnect_node(origen,i,destino,k)
	borrador.erase(CONDICIONES[i])
	nota.text="Regla eliminada. Guarda para aplicar."

func guardar():
	if not actual: return
	actual.conexiones=borrador.duplicate()
	actual.incentivo=bonus.value
	actual.emit_changed()
	nota.text="Reglas guardadas. Reinicia el juego." if ResourceSaver.save(actual,actual.resource_path)==OK else "No se pudo guardar el archivo."
