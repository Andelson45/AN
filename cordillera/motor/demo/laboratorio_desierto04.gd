extends Node3D
## Ensayo nativo del contrato de Cordillera; no instancia el mapa del juego.
const Desierto:=preload("res://addons/nudos_desierto/desierto.gd")
const Flora:=preload("res://addons/nudos_naturaleza/naturaleza.gd")
const REGRESO:="res://demo/estudio_rapido.tscn"
var flora:=Flora.new()
var informe:Dictionary={}
var mando_viento:HSlider
var mando_humedad:HSlider
var mando_refugio:HSlider
var bioma:CheckButton
var estado:Label
var env:Environment
var arena:MultiMeshInstance3D
var material_arena:StandardMaterial3D
var reloj:=0.
var viento_muestra:=Vector2(.94,.34).normalized()

func _ready()->void:
 _escena()
 _menu()
 _leer()

func _terreno_y(x:float,z:float)->float:
 var borde:=maxf(smoothstep(2.5,6.,-x),smoothstep(2.,6.,z))
 return lerpf(-.28,-.72+.85*sin(x*.17+z*.11)+.43*cos(z*.32-x*.06),borde)

func _escena()->void:
 var cielo:=WorldEnvironment.new()
 env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("#c4b19b")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#eed9b2")
 env.ambient_light_energy=.74
 env.fog_enabled=true
 env.fog_light_color=Color("#dfb986")
 cielo.environment=env
 add_child(cielo)
 var sol:=DirectionalLight3D.new()
 sol.rotation_degrees=Vector3(-41.,-57.,0.)
 sol.light_color=Color("#ffe3b5")
 sol.light_energy=1.20
 sol.shadow_enabled=true
 add_child(sol)
 var cam:=Camera3D.new()
 cam.position=Vector3(12.,10.4,-19.)
 cam.fov=49.
 add_child(cam)
 cam.look_at(Vector3(-2.,2.,3.))
 cam.make_current()
 var onda:=SurfaceTool.new()
 onda.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in range(-25,33):
  for x in range(-32,33):
   var p:=Vector3(x,_terreno_y(x,z),z)
   var q:=Vector3(x+1,_terreno_y(x+1,z),z)
   var r:=Vector3(x,_terreno_y(x,z+1),z+1)
   var s:=Vector3(x+1,_terreno_y(x+1,z+1),z+1)
   for v:Vector3 in [p,q,r,q,s,r]:
    onda.set_color(Color("#be8a57").lerp(Color("#e2b67a"),clampf(.47+v.y*.28+.20*sin(v.z*.37+v.x*.1),0.,1.)))
    onda.add_vertex(v)
 onda.generate_normals()
 var suelo:=MeshInstance3D.new()
 suelo.mesh=onda.commit()
 var mat:=StandardMaterial3D.new()
 mat.roughness=.96
 mat.vertex_color_use_as_albedo=true
 suelo.material_override=mat
 add_child(suelo)
 # Escarpe y abrigo reconocibles. El control Refugio permite comparar sin mover la cámara.
 for lado in range(4):
  _bloque(Vector3(3.2+lado*1.12,.74,.3),Vector3(1.1,2.0,.62),Color("#98694a").lightened(float(lado)*.065))
  _bloque(Vector3(7.14,1.58+float(lado)*.18,.82+float(lado)*.69),Vector3(.58,2.2,.71),Color("#bc8e5b").darkened(float(lado)*.045))
 _bloque(Vector3(5.,2.32,1.2),Vector3(4.7,.28,2.25),Color("#e1bc88"))
 for i in 8:
  var rz:=12.+float(i%3)*2.4
  var rx:=-17.+float(i)*3.2
  var forma:=Vector3(2.2+1.1*sin(i),4.5+.8*cos(i),2.4)
  _bloque(Vector3(rx,forma.y*.33+_terreno_y(rx,rz),rz),forma,Color("#a97254"))
 add_child(flora)
 flora.configurar(615021)
 for d:Array in [["cactus_candelabro",-5.,4.],["agave_duna",1.7,2.3],["matorral_seco",-1.5,-4.],["cactus_candelabro",-11.,8.],["matorral_seco",-8.,-3.]]:
  var x:=float(d[1]);var z:=float(d[2])
  flora.plantar("seco/%s_%d"%[d[0],int(x)],str(d[0]),Vector3(x,_terreno_y(x,z),z),self)
 arena=MultiMeshInstance3D.new()
 var banda:=BoxMesh.new()
 banda.size=Vector3(.66,.025,.035)
 material_arena=StandardMaterial3D.new()
 material_arena.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material_arena.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material_arena.albedo_color=Color("#f4d4a8")
 banda.material=material_arena
 var formas:=MultiMesh.new()
 formas.transform_format=MultiMesh.TRANSFORM_3D
 formas.mesh=banda
 formas.instance_count=48
 arena.multimesh=formas
 add_child(arena)

func _bloque(pos:Vector3,tam:Vector3,c:Color)->void:
 var n:=MeshInstance3D.new()
 var forma:=BoxMesh.new()
 forma.size=tam
 n.mesh=forma
 var p:=StandardMaterial3D.new()
 p.albedo_color=c
 p.roughness=.97
 n.material_override=p
 n.position=pos
 add_child(n)

func _menu()->void:
 var ui:=CanvasLayer.new()
 add_child(ui)
 var panel:=PanelContainer.new()
 ui.add_child(panel)
 panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
 panel.offset_left=18;panel.offset_top=16;panel.offset_right=-18
 var t:=StyleBoxFlat.new()
 t.bg_color=Color("#24201af4")
 t.border_color=Color("#ae8764")
 t.set_border_width_all(1);t.set_corner_radius_all(11)
 t.content_margin_left=15.;t.content_margin_right=15.
 t.content_margin_top=10.;t.content_margin_bottom=10.
 panel.add_theme_stylebox_override("panel",t)
 var c:=VBoxContainer.new()
 panel.add_child(c)
 c.add_theme_constant_override("separation",10)
 var titulo:=Label.new();titulo.text="DESIERTO  /  BANCO DE MOTOR VIVO"
 titulo.add_theme_font_size_override("font_size",24)
 titulo.add_theme_color_override("font_color",Color("#f4d7a7"))
 c.add_child(titulo)
 estado=Label.new()
 estado.name="LecturaDesierto"
 c.add_child(estado)
 var mandos:=HFlowContainer.new()
 mandos.add_theme_constant_override("h_separation",13)
 c.add_child(mandos)
 mando_viento=_mando(mandos,"Viento","FuerzaDesierto",.85)
 mando_humedad=_mando(mandos,"Humedad","HumedadDesierto",.10)
 mando_refugio=_mando(mandos,"Refugio","RefugioDesierto",0.)
 bioma=CheckButton.new()
 bioma.name="BiomaDesierto"
 bioma.text="Dentro del desierto"
 bioma.button_pressed=true
 bioma.toggled.connect(func(_b:bool):_leer())
 mandos.add_child(bioma)
 var volver:=Button.new()
 volver.text="Volver"
 volver.name="VolverDesierto"
 volver.pressed.connect(_volver)
 mandos.add_child(volver)

func _mando(p:Container,nombre:String,id:String,inicio:float)->HSlider:
 var columna:=VBoxContainer.new();p.add_child(columna)
 var t:=Label.new();columna.add_child(t)
 var s:=HSlider.new()
 s.name=id;s.custom_minimum_size.x=145.
 s.min_value=0.;s.max_value=1.;s.step=.05;s.value=inicio
 s.value_changed.connect(func(v:float):t.text="%s: %d %%"%[nombre,roundi(v*100.)];_leer())
 t.text="%s: %d %%"%[nombre,roundi(inicio*100.)]
 columna.add_child(s)
 return s

func _leer()->void:
 if not is_instance_valid(bioma):return
 informe=Desierto.muestra(mando_humedad.value,mando_viento.value,viento_muestra,mando_refugio.value,bioma.button_pressed)
 var a:=float(informe.arena)
 env.fog_density=lerpf(.001,.130,a)
 env.fog_enabled=a>.003
 var alerta:=" · Tormenta de arena" if bool(informe.tormenta) else ""
 estado.text="Arena %d %%   ·   Visión %.0f m   ·   Marcha %d %%%s"%[roundi(a*100.),float(informe.vision_m),roundi(float(informe.marcha)*100.),alerta]
 flora.viento(viento_muestra,mando_viento.value*(1.-.72*mando_refugio.value))
 arena.visible=a>.005
 material_arena.albedo_color=Color(.96,.81,.60,.33*a)

func _process(dt:float)->void:
 if not is_instance_valid(arena) or not arena.visible:return
 reloj=fmod(reloj+dt,1000.)
 var rapidez:=3.+mando_viento.value*14.
 var rot:=Basis(Vector3.UP,-viento_muestra.angle())
 for i in arena.multimesh.instance_count:
  var fijado:=float(i)
  var x:=fposmod(fijado*6.421+reloj*rapidez,53.)-27.
  var z:=fposmod(fijado*7.729+reloj*rapidez*.34,43.)-16.
  var y:=.9+fposmod(fijado*.541,2.1)
  arena.multimesh.set_instance_transform(i,Transform3D(rot,Vector3(x,y,z)))

func _volver()->void:
 get_tree().set_meta("mvu_volver_desierto04",true)
 get_tree().change_scene_to_file(REGRESO)

func _unhandled_key_input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
  get_viewport().set_input_as_handled()
  _volver()
