@tool
extends EditorPlugin
var grafo
var panel
var menu
var aviso
var distancia
var nivel
var grupo
var resultado
var perfiles=[]
const DIR="res://addons/ecosistema/perfiles/"

func _enter_tree():
	add_tool_menu_item("IA 10 · Personalidades y memoria",ajustar_social)
	add_custom_type("Agente10","Node2D",preload("res://addons/ecosistema/agente9.gd"),get_editor_interface().get_base_control().get_theme_icon("Node2D","EditorIcons"))
	add_tool_menu_item("IA 10 · Crear agente con ruta",crear_agente)
	panel=VBoxContainer.new()
	panel.name="Ecosistema"
	panel.custom_minimum_size.x=230
	var titulo=Label.new()
	titulo.text="Ecosistema 10   ·   Perfiles"
	panel.add_child(titulo)
	menu=OptionButton.new()
	panel.add_child(menu)
	var archivos=DirAccess.get_files_at(DIR)
	archivos.sort()
	for nombre in archivos:
		if nombre.ends_with(".tres"):
			var perfil=load(DIR+nombre)
			if perfil:
				perfiles.append(perfil)
				menu.add_item(perfil.nombre)
	menu.item_selected.connect(editar)
	for accion in ["Editar en Inspector","Guardar perfil"]:
		var b=Button.new()
		b.text=accion
		panel.add_child(b)
		if accion.begins_with("Editar"): b.pressed.connect(func(): editar(menu.selected))
		else: b.pressed.connect(guardar)
	aviso=Label.new()
	aviso.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	aviso.text="Selecciona un personaje. Modifica su recurso y guarda antes de iniciar el juego. F2 muestra sus decisiones."
	panel.add_child(aviso)
	var opciones=MenuButton.new()
	opciones.text="Sociedad   ▾"
	panel.add_child(opciones)
	var pop=opciones.get_popup()
	pop.add_item("Editar sociedad en Inspector",0)
	pop.add_item("Guardar sociedad",1)
	pop.id_pressed.connect(func(id):
		if id==0: ver_social()
		else: guardar_social())
	panel.add_child(HSeparator.new())
	var cabecera=Label.new()
	cabecera.text="Simular una decisión"
	panel.add_child(cabecera)
	distancia=valor("Distancia al jugador (m)",3,50)
	nivel=valor("Hambre o daño recibido (%)",75,100)
	grupo=CheckBox.new()
	grupo.text="Con aliados o peligro"
	panel.add_child(grupo)
	var simular=Button.new()
	simular.text="Probar perfil"
	simular.pressed.connect(prueba)
	panel.add_child(simular)
	resultado=Label.new()
	resultado.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(resultado)
	add_control_to_dock(DOCK_SLOT_LEFT_BR,panel)
	grafo=preload("res://addons/ecosistema/grafo.gd").new()
	add_control_to_bottom_panel(grafo,"Reglas IA")
	grafo.iniciar()
	if perfiles.size(): grafo.abrir(perfiles[0])

func editar(i):
	if i<0: return
	EditorInterface.edit_resource(perfiles[i])
	grafo.abrir(perfiles[i])
	aviso.text=perfiles[i].resource_path.get_file()+" · Guarda y ejecuta con F5."

func guardar():
	var i=menu.selected
	if i<0: return
	var p=perfiles[i]
	var ok=ResourceSaver.save(p,p.resource_path)==OK
	if ok: menu.set_item_text(i,p.nombre)
	aviso.text="Perfil guardado. Reinicia la partida para aplicar." if ok else "No se pudo escribir el recurso."

func _exit_tree():
	remove_tool_menu_item("IA 10 · Personalidades y memoria")
	remove_tool_menu_item("IA 10 · Crear agente con ruta")
	remove_custom_type("Agente10")
	remove_control_from_bottom_panel(grafo)
	grafo.queue_free()
	remove_control_from_docks(panel)
	panel.queue_free()
	perfiles.clear()

func valor(nombre,inicial,tope):
	var l=Label.new()
	l.text=nombre
	panel.add_child(l)
	var s=SpinBox.new()
	s.max_value=tope
	s.value=inicial
	panel.add_child(s)
	return s

func prueba():
	if menu.selected<0: return
	var p=perfiles[menu.selected]
	var mente=preload("res://addons/ecosistema/cerebro.gd").new(p)
	var d=distancia.value
	mente.hambre=nivel.value
	mente.detectar(Vector3.ZERO,Vector3.BACK,Vector3.BACK*d,0.)
	match p.rol:
		0: mente.civil(false,d<3.4,d,false)
		1:
			if p.resource_path.ends_with("zorro.tres"):
				if d<p.distancia: mente.susto=p.memoria
				mente.silvestre(true,d,7. if grupo.button_pressed else INF,false,false)
			else: mente.civil(true,d<3.4,d,false)
		2: mente.aliado(grupo.button_pressed,nivel.value>=75)
		3: mente.enemigo(d,5.,1.-nivel.value/100.,grupo.button_pressed)
	resultado.text=mente.accion+" · "+mente.razon
	for clave in mente.notas: resultado.text+="\n%s   %.1f"%[clave,mente.notas[clave]]

var social=preload("res://addons/ecosistema/comunidad.tres")
func ver_social():
	EditorInterface.edit_resource(social)
	aviso.text="Ajusta los favores y las noticias en el Inspector. Usa Guardar sociedad."

func guardar_social():
	var ok=ResourceSaver.save(social,social.resource_path)==OK
	aviso.text="Sociedad guardada. Reinicia la partida para aplicar." if ok else "No se pudo guardar comunidad.tres."

func crear_agente():
	var root=EditorInterface.get_edited_scene_root()
	if not root is Node2D: return
	var a=preload("res://addons/ecosistema/agente9.gd").new()
	a.name="Habitante"
	if menu.selected>=0: a.perfil=perfiles[menu.selected]
	var sel=EditorInterface.get_selection()
	var nodos=sel.get_selected_nodes()
	var elegido=nodos[0] if nodos.size()==1 and nodos[0] is Node2D else root
	a.position=root.to_local(elegido.global_position)
	var l=Line2D.new()
	l.name="Ruta"
	l.points=PackedVector2Array([Vector2.ZERO,Vector2(90,30),Vector2(165,0)])
	l.width=3
	a.add_child(l)
	var u=get_undo_redo()
	u.create_action("Crear agente IA 10")
	u.add_do_method(root,"add_child",a,true)
	u.add_do_property(a,"owner",root)
	u.add_do_property(l,"owner",root)
	u.add_do_reference(a)
	u.add_undo_method(root,"remove_child",a)
	u.commit_action()
	sel.clear()
	sel.add_node(a)

func ajustar_social():
	EditorInterface.edit_resource(preload("res://addons/ecosistema/personalidades.tres"))
