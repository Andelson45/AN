extends Node3D
const REC:=preload("res://addons/nudos_recorridos/recorridos.gd")
const INICIO:="res://demo/estudio_rapido.tscn"
const FILAS:Array[Array]=[
 ["paso_normal","Paso principal",-7.8,Vector3(3.4,2.4,0.),"normal",true,Color("7e9c94")],
 ["salto_junco","Corte estrecho",-2.6,Vector3(1.9,2.1,0.),"agilidad_junco",false,Color("c2a773")],
 ["planeo_tilo","Claro sin suelo",2.6,Vector3(2.8,2.1,0.),"planeo_tilo",false,Color("81a4c6")],
 ["hueco_tilo","Hueco bajo",7.8,Vector3(1.25,1.16,0.),"hueco_tilo",false,Color("a28ab5")]
]
var lectura:=REC.new()
var pendiente:=""
var informe:Dictionary={}
var estado:Label
var indicadores:Node3D
var selector:OptionButton
var camara:Camera3D
var cenital:=false
var _materiales:Dictionary={}

func _ready()->void:
 _luz()
 indicadores=Node3D.new();indicadores.name="Rayos de muestra";add_child(indicadores)
 _mundo()
 _interfaz()
 elegir(0)

func elegir(i:int)->void:
 if i<0 or i>=FILAS.size():return
 selector.select(i)
 pendiente=FILAS[i][0]

func _physics_process(_dt:float)->void:
 if pendiente.is_empty():return
 informe=lectura.sondear(pendiente,get_world_3d(),1,.45)
 pendiente=""
 _mostrar()

func _mundo()->void:
 var borde:=_caja("Bastidor inferior",Vector3(0.,-1.85,0.),Vector3(19.5,.42,20.3),Color("36454b"),false)
 borde.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for i in FILAS.size():
  var f:Array=FILAS[i]
  var z:float=f[2]
  var ancho:float=f[3].x
  var tono:Color=f[6]
  if i in [1,2]:
   var abertura:=.82 if i==1 else 5.2
   var lado:=(15.2-abertura)*.5
   _caja("Borde oeste",Vector3(-lado*.5-abertura*.5,-.18,z),Vector3(lado,.36,ancho),tono,true)
   _caja("Borde este",Vector3(lado*.5+abertura*.5,-.18,z),Vector3(lado,.36,ancho),tono,true)
  else:
   _caja("Tablero sólido",Vector3(0.,-.18,z),Vector3(15.2,.36,ancho if i!=3 else 2.8),tono,true)
  if i==3:
   _caja("Cubierta baja",Vector3(.3,1.67,z),Vector3(2.8,1.08,2.9),tono.darkened(.12),true)
   for sg in [-1.,1.]:
    _caja("Jamba baja",Vector3(.3,.58,z+sg*.67),Vector3(2.8,1.16,.37),tono.darkened(.24),true)
  var uno:=Marker3D.new();uno.name="Inicio "+str(f[0]);uno.position=Vector3(-6.9,.070,z)
  var dos:=Marker3D.new();dos.name="Final "+str(f[0]);dos.position=Vector3(6.9,.070,z)
  add_child(uno);add_child(dos)
  lectura.registrar({"id":f[0],"nombre":f[1],"desde":uno,"hasta":dos,
   "ancho":ancho,"despeje":1.31 if i==3 else f[3].y,"tags":[f[4]],"obligatoria":f[5]})
  for sg in [-1.,1.]:
   _caja("Marca de "+("inicio" if sg<0. else "meta"),Vector3(sg*6.9,.02,z),Vector3(.16,.032,ancho-.17),Color("e5ddae"),false)
  var cartel:=Label3D.new()
  cartel.text=str(f[1]);cartel.font_size=36;cartel.pixel_size=.023;cartel.outline_size=10
  cartel.position=Vector3(-8.25,.63,z);cartel.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  add_child(cartel)

func _caja(nombre:String,p:Vector3,t:Vector3,c:Color,solido:bool)->MeshInstance3D:
 var m:=MeshInstance3D.new();m.name=nombre;m.position=p
 var geo:=BoxMesh.new();geo.size=t;m.mesh=geo
 m.material_override=_material(c,true);add_child(m)
 if solido:
  var b:=StaticBody3D.new();b.name="Superficie probada";b.collision_layer=1;b.collision_mask=0
  var f:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=t
  f.shape=s;b.add_child(f);m.add_child(b)
 return m

func _material(c:Color,luces:bool)->StandardMaterial3D:
 var k:=c.to_html()+str(luces)
 if _materiales.has(k):return _materiales[k]
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.86
 if not luces:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 _materiales[k]=m
 return m

func _luz()->void:
 var w:=WorldEnvironment.new();w.environment=Environment.new()
 w.environment.background_mode=Environment.BG_COLOR;w.environment.background_color=Color("32494e")
 w.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 w.environment.ambient_light_color=Color("edf0dc");w.environment.ambient_light_energy=.68
 add_child(w)
 var sol:=DirectionalLight3D.new()
 sol.light_energy=.96;sol.rotation_degrees=Vector3(-56.,-20.,0.);sol.shadow_enabled=true
 add_child(sol)
 camara=Camera3D.new();camara.projection=Camera3D.PROJECTION_ORTHOGONAL;camara.size=24.
 add_child(camara);camara.make_current();_mirar()

func _mirar()->void:
 camara.position=Vector3(.0,31.5,.1) if cenital else Vector3(15.,22.,23.)
 camara.look_at(Vector3(0.,.13,.0))

func _interfaz()->void:
 var capa:=CanvasLayer.new();add_child(capa)
 var marco:=PanelContainer.new();marco.position=Vector2(15.,14.)
 var fondo:=StyleBoxFlat.new();fondo.bg_color=Color("172b34ee");fondo.border_color=Color("6a8c91")
 fondo.set_corner_radius_all(10);fondo.set_border_width_all(1)
 fondo.content_margin_left=14.;fondo.content_margin_right=14.;fondo.content_margin_top=10.;fondo.content_margin_bottom=10.
 marco.add_theme_stylebox_override("panel",fondo);capa.add_child(marco)
 var caja:=VBoxContainer.new();caja.add_theme_constant_override("separation",7);marco.add_child(caja)
 var titulo:=Label.new();titulo.text="RECORRIDOS · MEDIDAS Y ACCESO";titulo.add_theme_font_size_override("font_size",21);caja.add_child(titulo)
 var acciones:=HBoxContainer.new();caja.add_child(acciones)
 selector=OptionButton.new();selector.name="SeleccionarRecorrido"
 for f in FILAS:selector.add_item(f[1])
 acciones.add_child(selector);selector.item_selected.connect(elegir)
 var cam:=Button.new();cam.text="Cámara";acciones.add_child(cam)
 cam.pressed.connect(func():cenital=not cenital;_mirar())
 var volver:=Button.new();volver.name="VolverRecorridos";volver.text="Volver (Esc)";acciones.add_child(volver);volver.pressed.connect(_volver)
 estado=Label.new();estado.name="LecturaRecorrido";estado.add_theme_font_size_override("font_size",14);caja.add_child(estado)

func _mostrar()->void:
 for hijo in indicadores.get_children():hijo.queue_free();indicadores.remove_child(hijo)
 if not informe.get("ok",false):estado.text="No se pudo sondear esta ruta.";return
 var f:Dictionary=informe.ficha
 var suelo:PackedVector3Array=informe.pisos;var huecos:PackedVector3Array=informe.huecos
 var minimo_ancho:="—" if informe.ancho_sondeado<0. else ("≥" if informe.ancho_acotado_por_sondeo else "")+"%.2f m"%informe.ancho_sondeado
 var minimo_alto:="—" if informe.despeje_sondeado<0. else ("≥%.0f m"%informe.tope_despeje if is_inf(informe.despeje_sondeado) else "%.2f m"%informe.despeje_sondeado)
 var nota:="Sin habilidad requerida." if f.requisitos.is_empty() else "Habilidad no comprobada: "+", ".join(f.requisitos)
 estado.text="%s · %s\nAutoría %.2f × %.2f m    |    Sondeo %s × %s\n%d/%d muestras de suelo firme. %s"%[
  f.nombre,"principal (obligatoria)" if f.obligatoria else "alternativa (opcional)",
  f.ancho_declarado,f.despeje_declarado,minimo_ancho,minimo_alto,
  informe.muestras_firmes,informe.muestras,nota]
 if "ancho_menor_al_declarado" in informe.advertencias or "despeje_menor_al_declarado" in informe.advertencias:
  estado.text+="\nEl tramo es más estrecho o bajo de lo declarado."
 _marcas(suelo,Color("d0ecd4"))
 _marcas(huecos,Color("e5846d"))

func _marcas(pos:PackedVector3Array,c:Color)->void:
 if pos.is_empty():return
 var geo:=ImmediateMesh.new();geo.surface_begin(Mesh.PRIMITIVE_LINES)
 for p in pos:
  geo.surface_add_vertex(p+Vector3(-.074,.045,0.))
  geo.surface_add_vertex(p+Vector3(.074,.045,0.))
  geo.surface_add_vertex(p+Vector3(0.,.045,-.105))
  geo.surface_add_vertex(p+Vector3(0.,.045,.105))
 geo.surface_end()
 var n:=MeshInstance3D.new();n.mesh=geo;n.material_override=_material(c,false);indicadores.add_child(n)

func _volver()->void:
 get_tree().set_meta("mvu_volver_recorridos06",true)
 get_tree().change_scene_to_file(INICIO)

func _unhandled_key_input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
  get_viewport().set_input_as_handled()
  _volver.call_deferred()
