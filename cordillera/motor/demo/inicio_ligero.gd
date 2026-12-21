extends Control
## Menú de trabajo ligero: siete laboratorios independientes de Cordillera.
func _ready()->void:
 var bg:=ColorRect.new()
 bg.color=Color("#13282d")
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(bg)
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var centro:=CenterContainer.new()
 add_child(centro)
 centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var pila:=VBoxContainer.new()
 pila.custom_minimum_size.x=450.
 pila.add_theme_constant_override("separation",12)
 centro.add_child(pila)
 var marca:=Label.new()
 marca.text="JHEY ESTUDIO DR    /    CORDILLERA 0.8"
 marca.add_theme_color_override("font_color",Color("#a8cfc0"))
 pila.add_child(marca)
 var titulo:=Label.new()
 titulo.text="Motor Vivo · Laboratorios"
 titulo.add_theme_font_size_override("font_size",32)
 pila.add_child(titulo)
 var nota:=Label.new()
 nota.text="Edición ligera independiente. Esc vuelve a este menú."
 pila.add_child(nota)
 var a:=_boton(pila,"ProbarDesierto04","1   Probar desierto","res://demo/LaboratorioDesierto04.tscn")
 var b:=_boton(pila,"ProbarNaturaleza3D","2   Probar Flora Viva","res://demo/LaboratorioNaturaleza.tscn")
 var c:=_boton(pila,"ProbarHidrologia","3   Probar río y terreno","res://demo/LaboratorioHidrologia.tscn")
 var d:=_boton(pila,"ProbarMareasCosta","4   Mareas de costa","res://demo/LaboratorioMareasCosta.tscn")
 var e:=_boton(pila,"ProbarRecorridos06","5   Probar recorridos","res://demo/LaboratorioRecorridos06.tscn")
 var f:=_boton(pila,"ProbarEnlaces07","6   Conectar destinos de forma segura","res://demo/LaboratorioEnlaces07.tscn")
 var g:=_boton(pila,"ProbarNocturnos08","7   Encuentros nocturnos opcionales","res://demo/LaboratorioNocturnos08.tscn")
 var enfoque:Button=a
 if get_tree().has_meta("mvu_volver_naturaleza"):enfoque=b
 if get_tree().has_meta("mvu_volver_hidrologia03"):enfoque=c
 if get_tree().has_meta("mvu_volver_costa05"):enfoque=d
 if get_tree().has_meta("mvu_volver_recorridos06"):enfoque=e
 if get_tree().has_meta("mvu_volver_enlaces07"):enfoque=f
 if get_tree().has_meta("mvu_volver_nocturnos08"):enfoque=g
 for id in ["mvu_volver_nocturnos08","mvu_volver_enlaces07","mvu_volver_recorridos06","mvu_volver_desierto04","mvu_volver_naturaleza","mvu_volver_hidrologia03","mvu_volver_costa05"]:
  if get_tree().has_meta(id):get_tree().remove_meta(id)
 enfoque.grab_focus.call_deferred()

func _boton(p:Container,id:String,texto:String,ruta:String)->Button:
 var b:=Button.new()
 b.name=id
 b.text=texto
 b.custom_minimum_size.y=49.
 b.add_theme_font_size_override("font_size",19)
 b.pressed.connect(func():_ir(ruta))
 p.add_child(b)
 return b

func _ir(ruta:String)->void:
 get_tree().change_scene_to_file(ruta)

func _unhandled_key_input(e:InputEvent)->void:
 if not (e is InputEventKey and e.pressed and not e.echo):return
 match e.keycode:
  KEY_1:_ir.call_deferred("res://demo/LaboratorioDesierto04.tscn")
  KEY_2:_ir.call_deferred("res://demo/LaboratorioNaturaleza.tscn")
  KEY_3:_ir.call_deferred("res://demo/LaboratorioHidrologia.tscn")
  KEY_4:_ir.call_deferred("res://demo/LaboratorioMareasCosta.tscn")
  KEY_5:_ir.call_deferred("res://demo/LaboratorioRecorridos06.tscn")
  KEY_6:_ir.call_deferred("res://demo/LaboratorioEnlaces07.tscn")
  KEY_7:_ir.call_deferred("res://demo/LaboratorioNocturnos08.tscn")
  _:return
 get_viewport().set_input_as_handled()
