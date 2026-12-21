extends Node3D
const L=preload("res://addons/motor_vivo_enlaces/enlaces.gd")
var enlaces:=L.new()
var usuario:Node3D
var obstaculo:StaticBody3D
var estado:=&"costa"
var informe:Label

func _ready()->void:
 var ambiente:=WorldEnvironment.new()
 ambiente.environment=Environment.new()
 ambiente.environment.background_mode=Environment.BG_COLOR
 ambiente.environment.background_color=Color("14333b")
 ambiente.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 ambiente.environment.ambient_light_color=Color("f4e8cf")
 ambiente.environment.ambient_light_energy=.79
 add_child(ambiente)
 var sol:=DirectionalLight3D.new()
 sol.rotation_degrees=Vector3(-64,-28,0)
 sol.light_energy=1.05
 sol.shadow_enabled=true
 add_child(sol)
 var cam:=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=19.
 add_child(cam)
 cam.look_at_from_position(Vector3(8,17,15),Vector3(0,0,0),Vector3.UP)
 cam.make_current()
 _caja(Vector3(0,-.58,0),Vector3(23,.12,13),Color("21677b"),false)
 _caja(Vector3(-5,-.23,0),Vector3(5.4,.46,5.2),Color("b38c61"),true)
 _caja(Vector3(5,-.23,0),Vector3(5.4,.46,5.2),Color("72958a"),true)
 var a:=_marca(Vector3(-5,0,0),"Costa")
 var b:=_marca(Vector3(5,0,0),"Isla")
 var noray:=_marca(Vector3(6,0,1.8),"Amarre: no es una llegada")
 enlaces.registrar(&"costa",a)
 enlaces.registrar(&"isla",b,null,noray)
 enlaces.conectar(&"costa",&"isla")
 usuario=_caja(Vector3(-5,.65,0),Vector3(.47,1.25,.47),Color("f8cc70"),false)
 _interfaz()

func _marca(p:Vector3,n:String)->Marker3D:
 var m:=Marker3D.new()
 m.position=p
 add_child(m)
 var cartel:=Label3D.new()
 cartel.text=n
 cartel.position=Vector3(0,1.35,-1.10)
 cartel.font_size=38
 cartel.pixel_size=.007
 cartel.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 cartel.outline_size=6
 m.add_child(cartel)
 return m

func _caja(p:Vector3,s:Vector3,c:Color,solida:bool)->Node3D:
 var n:Node3D=StaticBody3D.new() if solida else Node3D.new()
 n.position=p
 add_child(n)
 var v:=MeshInstance3D.new()
 var mesh:=BoxMesh.new()
 mesh.size=s
 v.mesh=mesh
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=c
 mat.roughness=.89
 v.material_override=mat
 n.add_child(v)
 if solida:
  var cs:=CollisionShape3D.new()
  var forma:=BoxShape3D.new()
  forma.size=s
  cs.shape=forma
  n.add_child(cs)
 return n

func _interfaz()->void:
 var hud:=CanvasLayer.new();add_child(hud)
 var panel:=PanelContainer.new()
 panel.position=Vector2(19,14)
 hud.add_child(panel)
 var v:=VBoxContainer.new()
 panel.add_child(v)
 var titulo:=Label.new()
 titulo.text="Motor Vivo · Laboratorio de enlaces"
 titulo.add_theme_font_size_override("font_size",27)
 v.add_child(titulo)
 informe=Label.new()
 informe.text="Costa lista. Prueba el cruce y después bloquea el destino."
 v.add_child(informe)
 var botones:=HBoxContainer.new()
 v.add_child(botones)
 var salto:=Button.new();salto.text="E · Probar viaje";botones.add_child(salto)
 salto.pressed.connect(_viajar)
 var bloqueo:=Button.new();bloqueo.text="B · Bloquear o liberar destino";botones.add_child(bloqueo)
 bloqueo.pressed.connect(_bloquear)
 var regreso:=Button.new();regreso.text="Esc · Laboratorios";botones.add_child(regreso)
 regreso.pressed.connect(_volver)

func _viajar()->void:
 var destino:=enlaces.destino_desde(estado)
 var marca:=enlaces.llegada_de(destino)
 if marca==null:
  informe.text="Falta el destino. No se movió la sonda."
  return
 var dato:=enlaces.validar_apoyo(get_world_3d().direct_space_state,marca.global_position,[])
 if not dato.ok:
  informe.text="Viaje rechazado: %s. La sonda sigue en origen."%dato.causa
  return
 usuario.position=dato.p+Vector3.UP*.61
 estado=destino
 informe.text="Llegada segura a %s. El enlace de regreso sigue activo."%estado

func _bloquear()->void:
 if is_instance_valid(obstaculo):
  remove_child(obstaculo)
  obstaculo.queue_free()
  obstaculo=null
  informe.text="Se retiró el obstáculo. El siguiente viaje puede continuar."
  return
 var m:=enlaces.llegada_de(enlaces.destino_desde(estado))
 if m==null:return
 obstaculo=_caja(m.global_position+Vector3.UP*.87,Vector3(.9,.57,.9),Color("de8270"),true) as StaticBody3D
 informe.text="Hay un obstáculo sobre la llegada, por debajo del techo."

func _volver()->void:
 get_tree().set_meta("mvu_volver_enlaces07",true)
 get_tree().change_scene_to_file("res://demo/estudio_rapido.tscn")

func _unhandled_key_input(e:InputEvent)->void:
 if not (e is InputEventKey and e.pressed and not e.echo):return
 if e.keycode==KEY_E:_viajar.call_deferred()
 elif e.keycode==KEY_B:_bloquear.call_deferred()
 elif e.keycode==KEY_ESCAPE:_volver.call_deferred()
