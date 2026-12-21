extends Node3D
## Demostrador de una franja de costa, no un sistema de natación o navegación.
const ORILLA:=Color("#e4c891")
const MAREA:=preload("res://addons/nudos_marea/marea.gd")
const OLAS:=preload("res://demo/costa_lab.gdshader")
const CLARO:=Color("#e5f4ee")
const VERDE:=Color("#9ed6bd")
const SUELO_MUELLE:=2.42
const RANGO_X:=23.
const RANGO_MAR:=Vector2(-30.,25.)
const PUNTOS:Array[Dictionary]=[
 {"nombre":"Playa baja","x":-8.,"z":.04,"tipo":"playa"},
 {"nombre":"Muelle elevado","x":6.3,"z":-7.2,"tipo":"muelle"},
 {"nombre":"Mar costero","x":11.,"z":-17.,"tipo":"fondo"},
 {"nombre":"Duna alta","x":-4.,"z":12.,"tipo":"playa"}
]
var hora:=0.
var viento:=.42
var cenit:=false
var muestra_id:=0
var congelar:=true
var informe:Dictionary={}
var piso_mesh:MeshInstance3D
var agua_mesh:MeshInstance3D
var guia:MeshInstance3D
var banderin:MeshInstance3D
var cam:Camera3D
var mundo:Node3D
var texto:Label
var clave:Label
var barra_hora:HSlider
var barra_viento:HSlider
var play_reloj:Button
var grupo_puntos:=ButtonGroup.new()
var botones:Array[Button]=[]
var tono_agua:ShaderMaterial
var tono_piso:StandardMaterial3D
var repaso:=0.
var _ultimo_nivel:=INF

func _ready()->void:
 _ambiente()
 mundo=Node3D.new();mundo.name="TramoDeLaCosta";add_child(mundo)
 _geometria()
 _interfaz()
 elegir(0)
 fijar_hora(0.)
 _mirar()

func altura_fondo(x:float,z:float)->float:
 # Perfil didáctico independiente: la arena sube hacia +Z; hacia mar hay
 # un segundo perfil más suave. El muelle no sube el fondo bajo sus patas.
 return -.31+(z*.175 if z<0. else z*.184)+sin(x*.131+z*.045)*.14+sin(z*.21)*.05

func _ambiente()->void:
 var e:=Environment.new()
 e.background_mode=Environment.BG_COLOR;e.background_color=Color("#a4c8c0")
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e0f3e6");e.ambient_light_energy=.73
 e.fog_enabled=true;e.fog_light_color=Color("#b4d1c5");e.fog_density=.0027
 var we:=WorldEnvironment.new();we.environment=e;add_child(we)
 var luz:=DirectionalLight3D.new()
 luz.rotation_degrees=Vector3(-48.,-27.,0.);luz.light_color=Color("#ffe1a2")
 luz.light_energy=.96;luz.shadow_enabled=true;luz.directional_shadow_max_distance=95.
 add_child(luz)
 cam=Camera3D.new();add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=58.;cam.far=170.
 cam.make_current()

func _tono(c:Color)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.81
 return m

func _pieza(name0:String,p:Vector3,t:Vector3,c:Color,solida:=false)->MeshInstance3D:
 var v:=MeshInstance3D.new();v.position=p;v.name=name0
 var m:=BoxMesh.new();m.size=t;v.mesh=m;v.material_override=_tono(c)
 mundo.add_child(v)
 if solida:
  var b:=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0;v.add_child(b)
  var col:=CollisionShape3D.new();var forma:=BoxShape3D.new()
  forma.size=t;col.shape=forma;b.add_child(col)
 return v

func _geometria()->void:
 piso_mesh=MeshInstance3D.new();piso_mesh.name="TerrenoSinCambiar";mundo.add_child(piso_mesh)
 agua_mesh=MeshInstance3D.new();agua_mesh.name="MarVivo";mundo.add_child(agua_mesh)
 var mar:=PlaneMesh.new()
 mar.size=Vector2(RANGO_X*2.,RANGO_MAR.y-RANGO_MAR.x);mar.subdivide_width=49;mar.subdivide_depth=61
 agua_mesh.mesh=mar;agua_mesh.position.z=(RANGO_MAR.x+RANGO_MAR.y)*.5
 tono_agua=ShaderMaterial.new();tono_agua.shader=OLAS
 agua_mesh.material_override=tono_agua
 agua_mesh.extra_cull_margin=2.
 tono_piso=_tono(Color.WHITE);tono_piso.vertex_color_use_as_albedo=true;tono_piso.vertex_color_is_srgb=true
 # El tablero sí es un sólido independiente e inmóvil.
 _pieza("TableroSolido",Vector3(6.3,SUELO_MUELLE-.145,-6.1),Vector3(5.2,.29,20.7),Color("#75604a"),true)
 for j in range(16):
  var z:=4.-float(j)*1.32
  _pieza("Tabla",Vector3(6.3,SUELO_MUELLE+.015,z),Vector3(5.10,.03,1.23),Color("#bd9561") if j%3==0 else Color("#a37b53"))
 for x in [3.82,8.78]:
  for j in range(4):
   var z:=3.30-float(j)*6.05
   var y:=altura_fondo(x,z)-.18
   var tope:=SUELO_MUELLE+.99
   _pieza("PiloteDelMuelle",Vector3(x,(y+tope)*.5,z),Vector3(.25,tope-y,.31),Color("#5d523e"),true)
  _pieza("Pasamanos",Vector3(x,SUELO_MUELLE+.87,-6.1),Vector3(.14,.17,20.3),Color("#6a5c47"))
 _pieza("EscalonInicio",Vector3(6.3,SUELO_MUELLE-.24,4.61),Vector3(4.46,.41,.57),Color("#b29b71"))
 for i in range(7):
  var x:=-20.+float(i)*2.45
  var z:=13.+sin(float(i)*2.3)*2.
  var r:=.65+float(i%3)*.25
  var r0:=_pieza("RocaDeDuna",Vector3(x,altura_fondo(x,z)+r*.24,z),Vector3(r,r*.59,r*.74),Color("#827d56"))
  r0.rotation=Vector3(.18,float(i)*.61,.19)
 for i in range(5):
  var x:=-16.+float(i)*3.1
  var z:=11.6+float(i%2)*1.65
  for j in range(5):
   var y:=altura_fondo(x,z)
   var r:=_pieza("ErizoVegetal",Vector3(x+(j-2)*.13,y+.27,z),Vector3(.085,.57+float(j%2)*.26,.12),Color("#728961"))
   r.rotation.z=float(j-2)*.34
 var c:=CylinderMesh.new()
 c.top_radius=.22;c.bottom_radius=.31;c.height=.71;c.radial_segments=8
 guia=MeshInstance3D.new();guia.name="SondaDeLectura";guia.mesh=c
 guia.material_override=_tono(Color("#ffe18c"));mundo.add_child(guia)
 banderin=_pieza("IndicadorVisualDeBrisa",Vector3(1.4,4.38,10.95),Vector3(.76,.33,.062),Color("#d9754c"))
 var y:=altura_fondo(1.4,10.95)
 _pieza("Mastil",Vector3(1.4,(y+4.55)*.5,10.95),Vector3(.061,4.55-y,.061),Color("#645541"))

func _mirar()->void:
 cam.position=Vector3(14.,63.,26.) if cenit else Vector3(36.,42.,49.)
 cam.look_at(Vector3(-5.,.2,0.7))
 cam.size=60. if cenit else 56.0

func _vertice(s:SurfaceTool,p:Vector3,c:Color)->void:
 s.set_color(c);s.add_vertex(p)

func _piso(n:float)->void:
 var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES);s.set_material(tono_piso)
 for i in range(40):
  var xa:=lerpf(-RANGO_X,RANGO_X,i/40.);var xb:=lerpf(-RANGO_X,RANGO_X,(i+1)/40.)
  for j in range(44):
   var za:=lerpf(RANGO_MAR.x,RANGO_MAR.y,j/44.);var zb:=lerpf(RANGO_MAR.x,RANGO_MAR.y,(j+1)/44.)
   for q:Vector2 in [Vector2(xa,za),Vector2(xb,za),Vector2(xb,zb),Vector2(xa,za),Vector2(xb,zb),Vector2(xa,zb)]:
    var y:=altura_fondo(q.x,q.y)
    var c:=ORILLA.lerp(Color("#6f8f65"),smoothstep(3.9,15.3,q.y))
    if y<n+.15:c=c.lerp(Color("#897f5b"),clampf(.29+(n-y)*.10,.0,.74))
    c=c.darkened(.045*sin(q.x*.52+q.y*.35))
    _vertice(s,Vector3(q.x,y,q.y),c)
 s.generate_normals();s.index();piso_mesh.mesh=s.commit()

func _costera(x:float,z:float)->Vector2:return Vector2(x,z-2080.)
func _brisa()->Vector2:return Vector2(.876,-.482).normalized()*viento

func elegir(i:int)->Dictionary:
 muestra_id=clampi(i,0,PUNTOS.size()-1)
 if botones.size()==PUNTOS.size():botones[muestra_id].set_pressed_no_signal(true)
 return _sondear()

func fijar_hora(s:float)->Dictionary:
 hora=MAREA.reloj(s)
 if is_instance_valid(barra_hora):barra_hora.set_value_no_signal(hora)
 return _actualizar()

func fijar_viento(n:float)->Dictionary:
 viento=clampf(n,0.,1.)
 if is_instance_valid(barra_viento):barra_viento.set_value_no_signal(viento)
 return _actualizar()

func _actualizar()->Dictionary:
 if not is_instance_valid(tono_agua):return {}
 tono_agua.set_shader_parameter("segundos",hora)
 tono_agua.set_shader_parameter("brisa",_brisa())
 var m:=MAREA.nivel_marea(_costera(0.,0.),hora)
 if absf(m-_ultimo_nivel)>.038:
  _ultimo_nivel=m
  _piso(m)
 banderin.rotation.y=.21+viento*.67+.18*viento*sin(hora*5.7)
 return _sondear()

func _sondear()->Dictionary:
 var p:Dictionary=PUNTOS[muestra_id]
 var x:float=p.x
 var z:float=p.z
 var fundo:=altura_fondo(x,z)
 var deck:float=SUELO_MUELLE if p.tipo=="muelle" else -INF
 var dato:=MAREA.muestra(_costera(x,z),hora,_brisa(),fundo,deck)
 var apoyo:=maxf(fundo,deck)
 var vista_y:=maxf(apoyo,float(dato.nivel))
 guia.position=Vector3(x,vista_y+.40,z)
 var clave_estado:Dictionary={
  "seca":"SECO SOBRE EL APOYO", "orilla":"ORILLA MOJADA","vadeable":"PLAYA SUMERGIDA",
  "somera":"AGUA POCO PROFUNDA","profunda":"AGUA PROFUNDA"
 }
 var estado:String=clave_estado.get(str(dato.zona),str(dato.zona).to_upper())
 if is_instance_valid(clave):
  clave.text="%s  ·  %s"%[str(p.nombre).to_upper(),estado]
  clave.modulate=Color("#f1cb85") if dato.cubierta_seca else VERDE
  texto.text=("Ciclo costero  %.1f / %.0f s  ·  Viento  %d%%\n"%[hora,MAREA.PERIODO,roundi(viento*100.)]
    +"Nivel de marea  %+.2f m  ·  Ola  %+.2f m\n"%[dato.marea,dato.oleaje]
    +"Altura del agua  %+.2f m  ·  Fondo  %+.2f m\n"%[dato.nivel,fundo]
    +"Agua hasta el fondo  %.2f m  ·  Sobre apoyo  %.2f m\n"%[dato.profundidad,dato.profundidad_pies]
    +("Tablero firme a %.2f m; agua por debajo."%deck if dato.cubierta_seca else "La ola oscila sobre el nivel de marea."))
 informe=dato.duplicate()
 informe.merge({"muestra":muestra_id,"fondo":fundo,"tablero":deck,"apoyo":apoyo,"hora":hora,"viento":viento,"sonda":guia.position},true)
 return informe.duplicate()

func _rotulo(p:Control,s:String,t:int,c:Color)->Label:
 var l:=Label.new();l.text=s;l.add_theme_font_size_override("font_size",t)
 l.modulate=c;p.add_child(l);return l

func _boton(p:Container,id:String,s:String,accion:Callable)->Button:
 var b:=Button.new();b.name=id;b.text=s;b.custom_minimum_size.y=32.
 b.pressed.connect(accion);p.add_child(b);return b

func _deslizador(p:VBoxContainer,id:String,l:String,limite:float,paso:float,inicial:float,accion:Callable)->HSlider:
 _rotulo(p,l,14,VERDE)
 var s:=HSlider.new();s.name=id;s.max_value=limite;s.step=paso;s.value=inicial;s.custom_minimum_size=Vector2(402.,19.)
 s.value_changed.connect(accion);p.add_child(s);return s

func _detener_reloj()->void:
 congelar=true
 repaso=0.
 if is_instance_valid(play_reloj):play_reloj.set_pressed_no_signal(false)

func _interfaz()->void:
 var capa:=CanvasLayer.new();add_child(capa)
 var panel:=PanelContainer.new();panel.position=Vector2(18,18)
 var aspecto:=StyleBoxFlat.new();aspecto.bg_color=Color("#152d34ef");aspecto.set_corner_radius_all(11)
 for lado in [SIDE_LEFT,SIDE_RIGHT]:aspecto.set_content_margin(lado,15.)
 for lado in [SIDE_TOP,SIDE_BOTTOM]:aspecto.set_content_margin(lado,12.)
 panel.add_theme_stylebox_override("panel",aspecto);capa.add_child(panel)
 var p:=VBoxContainer.new();p.add_theme_constant_override("separation",5);panel.add_child(p)
 _rotulo(p,"CORDILLERA 0.5   /   PRÁCTICA 4",14,VERDE)
 _rotulo(p,"Mareas de costa",29,CLARO)
 _rotulo(p,"Mueve la sonda y compara una orilla con un tablero.",15,CLARO)
 var fila:=HBoxContainer.new();p.add_child(fila)
 _boton(fila,"Bajamar","Bajamar",func():_detener_reloj();fijar_hora(MAREA.PERIODO*.5))
 _boton(fila,"Pleamar","Pleamar",func():_detener_reloj();fijar_hora(0.))
 play_reloj=_boton(fila,"Reloj","Avanzar reloj",func():congelar=not congelar)
 play_reloj.toggle_mode=true
 _boton(fila,"Camara","V · Vista",func():cenit=not cenit;_mirar())
 barra_hora=_deslizador(p,"Fase","Tiempo del ciclo (segundos)",MAREA.PERIODO-.1,.10,0.,func(v):_detener_reloj();fijar_hora(v))
 barra_viento=_deslizador(p,"Viento","Viento sobre el oleaje",1.,.01,viento,func(v):fijar_viento(v))
 for i in PUNTOS.size():
  var b:=_boton(p,"Sonda"+str(i+1),"%d · %s"%[i+1,PUNTOS[i].nombre],func():elegir(i))
  b.toggle_mode=true;b.button_group=grupo_puntos;botones.append(b)
 clave=_rotulo(p,"",15,VERDE)
 texto=_rotulo(p,"",15,CLARO)
 _rotulo(p,"Esc: menú   ·   1–4: sonda   ·   Sin natación ni botes.",14,Color("#acc6be"))

func _process(dt:float)->void:
 if congelar:return
 repaso+=dt
 if repaso<.055:return
 fijar_hora(hora+repaso)
 repaso=0.

func _unhandled_key_input(e:InputEvent)->void:
 if not (e is InputEventKey and e.pressed and not e.echo):return
 match e.keycode:
  KEY_ESCAPE:
   get_tree().set_meta("mvu_volver_costa05",true)
   get_tree().change_scene_to_file.call_deferred("res://demo/estudio_rapido.tscn")
  KEY_V:cenit=not cenit;_mirar()
  KEY_1,KEY_2,KEY_3,KEY_4:elegir(e.keycode-KEY_1)
  _:return
 get_viewport().set_input_as_handled()
