extends Node3D
## Banco de lectura geométrica. No hay nadador, barco ni dinámica de fluidos.
const RIO:=preload("../addons/nudos_hidrologia/rio_perfil.gd")
const ZONAS:=[Vector2(-76.,76.),Vector2(1917.,2073.)]
const X_RADIO:=63.
const FILAS:=51
const COLUMNAS:=58
var zona:=0
var cenital:=false
var z_muestra:=0.
var lateral:=0.
var camara:Camera3D
var vista:Node3D
var marcador:MeshInstance3D
var muestras:Label
var rango_z:HSlider
var rango_x:HSlider
var banco_terreno:MeshInstance3D
var banco_agua:MeshInstance3D
var botones_zona:Array[Button]=[]
var inventario:Dictionary={}
var informe:Dictionary={}

func _ready()->void:
 _ambiente()
 vista=Node3D.new();vista.name="Muestra de terreno y lámina";add_child(vista)
 _crea_sonda()
 _interfaz()
 seleccionar(0)

func altura_base(x:float,z:float)->float:
 var elev:=3.25+sin(z*.041)*1.30+cos(z*.018)*.47+cos(x*.073-z*.037)*.64
 var ribera:=z/400.
 var costa:=smoothstep(1932.,2032.,absf(z))
 return lerpf(elev+ribera,-3.4+sin(x*.047)*.42,costa)

func seleccionar(i:int)->void:
 zona=clampi(i,0,ZONAS.size()-1)
 var f:Vector2=ZONAS[zona]
 z_muestra=0. if zona==0 else 1991.
 lateral=0.
 rango_z.min_value=f.x;rango_z.max_value=f.y
 rango_z.set_value_no_signal(z_muestra)
 rango_x.set_value_no_signal(lateral)
 for j in botones_zona.size():botones_zona[j].set_pressed_no_signal(j==zona)
 inventario={"rio":0,"mar":0,"tierra":0}
 for n in vista.get_children():n.queue_free();vista.remove_child(n)
 _construir(f)
 _mostrar_muestra()
 _mirar()

func sondear(z:float,rel_x:float)->Dictionary:
 var f:Vector2=ZONAS[zona]
 z_muestra=clampf(z,f.x,f.y)
 lateral=clampf(rel_x,-X_RADIO,X_RADIO)
 rango_z.set_value_no_signal(z_muestra);rango_x.set_value_no_signal(lateral)
 return _mostrar_muestra()

func _mostrar_muestra()->Dictionary:
 var x:=RIO.centro(z_muestra)+lateral
 var dato:=RIO.muestra(x,z_muestra,altura_base)
 var y:=RIO.cauce(x,z_muestra,altura_base)
 var exacto_nivel:=float(dato.nivel)
 var y_placa:=maxf(exacto_nivel,y) if dato.profundidad>.01 else y
 marcador.position=Vector3(x,y_placa+.45,z_muestra)
 var nombre:String={"rio":"RÍO","mar":"MAR","tierra":"TIERRA"}.get(dato.tipo,str(dato.tipo).to_upper())
 var nivel:="%.2f m"%exacto_nivel if is_finite(exacto_nivel) else "—"
 var corriente:Vector2=dato.corriente
 muestras.text="%s    X %.1f m  ·  Z %.1f m     Lecho/suelo %.2f m   ·   Nivel %s   ·   Prof. %.2f m\nCorriente orientativa  (%.2f, %.2f)  ·  La vista no simula fluidos ni personajes."%[nombre,x,z_muestra,y,nivel,dato.profundidad,corriente.x,corriente.y]
 informe={"x":x,"z":z_muestra,"lecho":y,"posicion":marcador.position,"tipo":dato.tipo,
  "nivel":exacto_nivel,"profundidad":float(dato.profundidad),"corriente":corriente}
 return informe.duplicate(true)

func _construir(r:Vector2)->void:
 var col_suelo:=SurfaceTool.new();col_suelo.begin(Mesh.PRIMITIVE_TRIANGLES)
 var col_agua:=SurfaceTool.new();col_agua.begin(Mesh.PRIMITIVE_TRIANGLES)
 var puntos:Array[Dictionary]=[]
 for j in FILAS+1:
  var z:=lerpf(r.x,r.y,float(j)/float(FILAS))
  var centro:=RIO.centro(z)
  for i in COLUMNAS+1:
   var x:=centro+lerpf(-X_RADIO,X_RADIO,float(i)/float(COLUMNAS))
   var q:=RIO.muestra(x,z,altura_base)
   var y:=RIO.cauce(x,z,altura_base)
   var húmedo:=float(q.profundidad)>.011 and is_finite(float(q.nivel))
   inventario[str(q.tipo)]=int(inventario.get(str(q.tipo),0))+1
   var tierra:=Color("8b9872").lerp(Color("b4a27b"),clampf(.49+sin(z*.105+x*.095)*.36+cos(x*.19)*.11,0.,1.))
   if húmedo:tierra=Color("677c66").darkened(float(q.profundidad)*.031)
   elif absf(x-centro)<RIO.ancho(z)+6.0:tierra=tierra.lerp(Color("b1a57a"),.59)
   puntos.append({"p":Vector3(x,y,z),"color":tierra,"nivel":float(q.nivel),"humedo":húmedo,"tipo":str(q.tipo)})
 var cantidad_agua:=0
 for j in FILAS:
  for i in COLUMNAS:
   var a:=j*(COLUMNAS+1)+i
   var q:=[puntos[a],puntos[a+1],puntos[a+COLUMNAS+2],puntos[a+COLUMNAS+1]]
   for id in [0,2,1,0,3,2]:
    var m:Dictionary=q[id]
    col_suelo.set_color(m.color)
    col_suelo.add_vertex(m.p)
   if not q.all(func(x):return x.humedo and x.tipo=="mar"):continue
   for id in [0,2,1,0,3,2]:
    var m:Dictionary=q[id]
    var p:Vector3=m.p
    p.y=float(m.nivel)+.023
    col_agua.set_color(Color("427c90") if m.tipo=="mar" else Color("4a979f"))
    col_agua.add_vertex(p)
   cantidad_agua+=1
 # Borde de río exacto, sin convertir la cuadrícula de muestreo en orilla.
 var hasta:=minf(r.y,float(RIO.Z_FIN))
 var desde:=maxf(r.x,-float(RIO.Z_FIN))
 if hasta>desde:
  for j in FILAS:
   var u:=lerpf(desde,hasta,float(j)/float(FILAS))
   var v:=lerpf(desde,hasta,float(j+1)/float(FILAS))
   var a_x:=RIO.centro(u)
   var b_x:=RIO.centro(v)
   var a_w:=RIO.ancho(u)
   var b_w:=RIO.ancho(v)
   var a_y:=RIO.agua(u,altura_base)+.023
   var b_y:=RIO.agua(v,altura_base)+.023
   var quad:=[Vector3(a_x-a_w,a_y,u),Vector3(a_x+a_w,a_y,u),Vector3(b_x+b_w,b_y,v),Vector3(b_x-b_w,b_y,v)]
   for id in [0,2,1,0,3,2]:
    col_agua.set_color(Color("4a979f"))
    col_agua.add_vertex(quad[id])
   cantidad_agua+=1
 col_suelo.generate_normals()
 var mate:=StandardMaterial3D.new()
 mate.vertex_color_use_as_albedo=true;mate.cull_mode=BaseMaterial3D.CULL_DISABLED
 mate.roughness=.89
 banco_terreno=MeshInstance3D.new();banco_terreno.name="Geometría de suelo medida"
 banco_terreno.mesh=col_suelo.commit();banco_terreno.material_override=mate;vista.add_child(banco_terreno)
 if cantidad_agua>0:
  col_agua.generate_normals()
  var mojado:=StandardMaterial3D.new()
  mojado.vertex_color_use_as_albedo=true;mojado.cull_mode=BaseMaterial3D.CULL_DISABLED
  mojado.roughness=.35;mojado.metallic=.07;mojado.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mojado.albedo_color=Color(1.,1.,1.,.86)
  banco_agua=MeshInstance3D.new();banco_agua.name="Lámina renderizada desde el perfil"
  banco_agua.mesh=col_agua.commit();banco_agua.material_override=mojado;vista.add_child(banco_agua)
 if zona==0:
  for z in [-53.,-32.,-10.,12.,35.,55.]:
   _flecha_corriente(z)
 else:
  for z in [1935.,1964.,1983.,1996.]:
   _flecha_corriente(z)

func _flecha_corriente(z:float)->void:
 var x:=RIO.centro(z)
 var dato:=RIO.muestra(x,z,altura_base)
 var d:Vector2=dato.corriente
 if d.length_squared()<.001:return
 var desde:=Vector3(x,float(dato.nivel)+.08,z)
 var v:=Vector3(d.normalized().x,0.,d.normalized().y)
 var fin:=desde+v*5.
 var ort:=v.cross(Vector3.UP)
 var m:=ImmediateMesh.new();m.surface_begin(Mesh.PRIMITIVE_LINES)
 for p in [desde,fin,fin,fin-v*1.1+ort*.7,fin,fin-v*1.1-ort*.7]:m.surface_add_vertex(p)
 m.surface_end()
 var mate:=StandardMaterial3D.new();mate.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mate.albedo_color=Color("ceeddf")
 var n:=MeshInstance3D.new();n.mesh=m;n.material_override=mate;vista.add_child(n)

func _crea_sonda()->void:
 marcador=MeshInstance3D.new();marcador.name="Sonda de lectura"
 var esfera:=SphereMesh.new();esfera.radius=.66;esfera.height=1.32
 marcador.mesh=esfera
 var mate:=StandardMaterial3D.new();mate.albedo_color=Color("edb65a");mate.emission_enabled=true;mate.emission=Color("886221");mate.roughness=.81
 marcador.material_override=mate
 add_child(marcador)

func _ambiente()->void:
 var e:=WorldEnvironment.new()
 e.environment=Environment.new()
 e.environment.background_mode=Environment.BG_COLOR
 e.environment.background_color=Color("9bb3b4")
 e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 e.environment.ambient_light_color=Color("e3efdb")
 e.environment.ambient_light_energy=.69
 add_child(e)
 var luz:=DirectionalLight3D.new();luz.rotation_degrees=Vector3(-58.,-27.,0.)
 luz.light_color=Color("f6e4be");luz.light_energy=.80;add_child(luz)
 camara=Camera3D.new();camara.projection=Camera3D.PROJECTION_ORTHOGONAL;camara.size=153.;camara.far=480.
 add_child(camara);camara.make_current()

func _mirar()->void:
 var z:float=(ZONAS[zona].x+ZONAS[zona].y)*.5
 var foco:=Vector3(RIO.centro(z),.4,z)
 camara.position=foco+(Vector3(0.,144.,.1) if cenital else Vector3(75.,123.,95.))
 camara.look_at(foco)
 camara.size=179. if cenital else 167.

func _interfaz()->void:
 var capa:=CanvasLayer.new();add_child(capa)
 var panel:=PanelContainer.new();panel.position=Vector2(16.,16.);panel.custom_minimum_size.x=530.
 capa.add_child(panel)
 var estilo:=StyleBoxFlat.new();estilo.bg_color=Color("182c33ef");estilo.border_color=Color("628b8d")
 estilo.set_border_width_all(1);estilo.set_corner_radius_all(11)
 estilo.content_margin_left=16.;estilo.content_margin_right=16.;estilo.content_margin_top=13.;estilo.content_margin_bottom=13.
 panel.add_theme_stylebox_override("panel",estilo)
 var caja:=VBoxContainer.new();caja.add_theme_constant_override("separation",7);panel.add_child(caja)
 var titulo:=Label.new();titulo.text="MOTOR VIVO  /  RÍO Y TERRENO";titulo.add_theme_font_size_override("font_size",22);caja.add_child(titulo)
 var aviso:=Label.new();aviso.text="Inspecciona la sección del cauce o su desembocadura.";aviso.modulate=Color("a1c7c7");caja.add_child(aviso)
 var acciones:=HBoxContainer.new();caja.add_child(acciones)
 for i in ZONAS.size():
  var b:=Button.new();b.name="Ribera" if i==0 else "Desembocadura"
  b.text="Tramo de río" if i==0 else "Desembocadura";b.toggle_mode=true;acciones.add_child(b);botones_zona.append(b)
  b.pressed.connect(func():seleccionar(i))
 var alt:=Button.new();alt.name="CamaraRibera";alt.text="Alternar cámara";acciones.add_child(alt)
 alt.pressed.connect(func():cenital=not cenital;_mirar())
 var salir:=Button.new();salir.name="VolverDeHidrologia";salir.text="Volver (Esc)";acciones.add_child(salir);salir.pressed.connect(_volver)
 rango_z=_control(caja,"Estación longitudinal · Z",.1)
 rango_z.value_changed.connect(func(v):z_muestra=v;_mostrar_muestra())
 rango_x=_control(caja,"Desplazamiento lateral · X",.1)
 rango_x.min_value=-X_RADIO;rango_x.max_value=X_RADIO
 rango_x.value_changed.connect(func(v):lateral=v;_mostrar_muestra())
 muestras=Label.new();muestras.add_theme_font_size_override("font_size",14);caja.add_child(muestras)

func _control(caja:VBoxContainer,nombre:String,paso:float)->HSlider:
 var fila:=HBoxContainer.new();caja.add_child(fila)
 var etiqueta:=Label.new();etiqueta.custom_minimum_size.x=229.;etiqueta.text=nombre;fila.add_child(etiqueta)
 var s:=HSlider.new();s.step=paso;s.size_flags_horizontal=Control.SIZE_EXPAND_FILL;s.custom_minimum_size.y=17.;fila.add_child(s)
 return s

func _volver()->void:
 get_tree().set_meta("mvu_volver_hidrologia03",true)
 get_tree().change_scene_to_file("res://demo/estudio_rapido.tscn")

func _unhandled_key_input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
  get_viewport().set_input_as_handled()
  _volver()
