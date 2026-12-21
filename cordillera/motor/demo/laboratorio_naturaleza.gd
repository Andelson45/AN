extends Node3D
## Banco propio del motor. No abre mapas o partidas de otros proyectos.
const NATURALEZA:=preload("res://addons/nudos_naturaleza/naturaleza.gd")
const STUDIO := "res://demo/estudio_rapido.tscn"
var controles:HFlowContainer
var estado:Label
var cam:Camera3D
var giro:=-PI*.33
var distancia:=41.
var focos:=Vector3(0,1.65,0)
const COLUMNAS:=6
const SEP_X:=6.30
const SEP_Z:=5.75
var naturaleza:=NATURALEZA.new()
var muestra:=Node3D.new()
var elegir:OptionButton
var ids:=PackedStringArray()
var cosechadas:=0
var intensidad:=.27
var seleccion:=""

func _ready()->void:
 _encuadre()
 _interfaz()
 _montar_ensayo()
 _mirar()

func _encuadre()->void:
 var entorno:=WorldEnvironment.new()
 var atmosfera:=Environment.new()
 atmosfera.background_mode=Environment.BG_COLOR
 atmosfera.background_color=Color("#b1c9d2")
 atmosfera.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 atmosfera.ambient_light_color=Color("#e5e6db")
 atmosfera.ambient_light_energy=.52
 entorno.environment=atmosfera
 add_child(entorno)
 var sol:=DirectionalLight3D.new()
 sol.rotation_degrees=Vector3(-51.,-34.,0.)
 sol.light_color=Color("#fff1d1")
 sol.light_energy=1.10
 sol.shadow_enabled=true
 add_child(sol)
 cam=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=44.
 cam.near=.10
 cam.far=195.
 add_child(cam)
 cam.make_current()

func _mirar()->void:
 cam.position=focos+Vector3(cos(giro),0.,sin(giro))*distancia+Vector3.UP*distancia*.54
 cam.look_at(focos)

func _interfaz()->void:
 var ui:=CanvasLayer.new()
 add_child(ui)
 var caja:=PanelContainer.new()
 caja.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
 caja.offset_left=18
 caja.offset_top=16
 caja.offset_right=-18
 var fondo:=StyleBoxFlat.new()
 fondo.bg_color=Color("#152c35f2")
 fondo.border_color=Color("#3e5d61")
 fondo.set_border_width_all(1)
 fondo.set_corner_radius_all(10)
 fondo.content_margin_left=17.
 fondo.content_margin_right=17.
 fondo.content_margin_top=12.
 fondo.content_margin_bottom=12.
 caja.add_theme_stylebox_override("panel",fondo)
 ui.add_child(caja)
 var lista:=VBoxContainer.new()
 lista.add_theme_constant_override("separation",8)
 caja.add_child(lista)
 var titulo:=Label.new()
 titulo.text="FLORA VIVA 3D   /   MOTOR VIVO"
 titulo.add_theme_font_size_override("font_size",24)
 titulo.add_theme_color_override("font_color",Color("#b5e4d4"))
 lista.add_child(titulo)
 estado=Label.new()
 estado.name="LecturaNaturaleza"
 estado.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 lista.add_child(estado)
 controles=HFlowContainer.new()
 controles.add_theme_constant_override("h_separation",7)
 lista.add_child(controles)
 _boton("Volver a Herramientas","VolverHerramientas",_volver)
 _boton("Girar vista","GirarVista",func():giro+=PI*.25;_mirar())

func _boton(titulo:String,id:String,accion:Callable)->Button:
 var b:=Button.new()
 b.name=id
 b.text=titulo
 b.pressed.connect(accion)
 controles.add_child(b)
 return b

func _volver()->void:
 get_tree().set_meta("mvu_volver_naturaleza",true)
 get_tree().change_scene_to_file(STUDIO)

func _unhandled_key_input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
  get_viewport().set_input_as_handled()
  _volver()

func _montar_ensayo()->void:
 add_child(naturaleza)
 add_child(muestra)
 if not naturaleza.configurar(615021):
  estado.text="No se pudo configurar la muestra."
  return
 var paleta:Dictionary={"templado":"756b43","frío":"64756f","húmedo":"5c724e","costero":"8a8550","cielo":"6b6f8f","subsuelo":"665371","árido":"b88555"}
 var especies:=NATURALEZA.especies()
 especies.sort()
 var filas:=ceili(float(especies.size())/float(COLUMNAS))
 _plinto(Vector3(0,-.72,0),Vector3(COLUMNAS*SEP_X+1.8,1.,filas*SEP_Z+2.),Color("#3e5346"))
 elegir=OptionButton.new()
 elegir.name="SeleccionarPlanta"
 controles.add_child(elegir)
 var i:=0
 for especie:String in especies:
  var perfil:=NATURALEZA.perfil(especie)
  var pos:=Vector3((float(i%COLUMNAS)-(COLUMNAS-1)*.5)*SEP_X,0.,(floorf(float(i)/float(COLUMNAS))-(filas-1)*.5)*SEP_Z)
  _plinto(pos-Vector3.UP*.22,Vector3(5.8,.42,4.90),Color(paleta.get(perfil.bioma,"7a7956")))
  var id:="muestra/"+especie
  if is_instance_valid(naturaleza.plantar(id,especie,pos,muestra)):
   ids.append(id)
   elegir.add_item(str(perfil.nombre))
   var nombre:=Label3D.new()
   nombre.text=str(perfil.nombre)
   nombre.billboard=BaseMaterial3D.BILLBOARD_ENABLED
   nombre.pixel_size=.012
   nombre.font_size=26
   nombre.outline_size=9
   nombre.position=pos+Vector3(0,.48,2.10)
   muestra.add_child(nombre)
  i+=1
 if ids.is_empty():
  estado.text="No hay plantas disponibles."
  return
 elegir.item_selected.connect(_seleccionar)
 var favorito:=ids.find("muestra/manzano")
 elegir.select(maxi(0,favorito))
 _seleccionar(maxi(0,favorito))
 _boton("Cosechar","CosecharNaturaleza",_cosechar)
 _boton("Avanzar 24 h","AvanzarRegeneracion",func():naturaleza.avanzar(24.);_lectura("Transcurrieron 24 h de prueba."))
 _boton("Cambiar viento","CambiarVientoNaturaleza",_viento)
 naturaleza.viento(Vector2(.8,.35),intensidad)

func _plinto(pos:Vector3,tam:Vector3,color:Color)->void:
 var malla:=MeshInstance3D.new()
 var bloque:=BoxMesh.new()
 bloque.size=tam
 malla.mesh=bloque
 var material:=StandardMaterial3D.new()
 material.albedo_color=color
 material.roughness=.97
 malla.material_override=material
 malla.position=pos
 muestra.add_child(malla)

func _seleccionar(indice:int)->void:
 if indice<0 or indice>=ids.size():return
 seleccion=ids[indice]
 _lectura()

func _lectura(ultimo:String="")->void:
 var f:=naturaleza.ficha(seleccion)
 if f.is_empty():return
 var producto:=("Sin cosecha" if str(f.producto).is_empty() else "%s: %d disponibles"%[f.producto,f.disponibles])
 var espera:=""
 if float(f.restante_horas)>0.:espera=" · Rebrote en %.1f h"%f.restante_horas
 estado.text="%d especies · %s · %s · %s%s | Viento %d %% · Reloj %.0f h · Recogidos %d\n%s"%[ids.size(),f.nombre,str(f.bioma).capitalize(),producto,espera,roundi(intensidad*100.),naturaleza.hora,cosechadas,ultimo]

func _cosechar()->void:
 var r:=naturaleza.cosechar(seleccion)
 if r.ok:
  cosechadas+=int(r.cantidad)
  _lectura("Recogiste %d × %s."%[r.cantidad,r.producto])
 else:_lectura("Todavía rebrotando." if r.motivo=="regenerando" else "Esta especie no da un producto.")
 
func _viento()->void:
 if intensidad<.01:intensidad=.27
 elif intensidad<.5:intensidad=.78
 else:intensidad=0.
 naturaleza.viento(Vector2(.8,.35),intensidad)
 _lectura("El viento mueve las copas; los troncos conservan su colisión.")
