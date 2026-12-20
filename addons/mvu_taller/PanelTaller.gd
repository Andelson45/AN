extends PanelContainer
const Motor = preload("./Taller.gd")
var escoger_color:ColorPickerButton
var finish:OptionButton
var rueda:OptionButton
var kit:OptionButton
var estado:Label
var aplicar:Button
var reparar:Button
var cerrar:Button
var _datos:Dictionary={}
signal orden(cambio:Dictionary,revision:int)
signal salida

func _ready()->void:
	var estilo:=StyleBoxFlat.new()
	estilo.bg_color=Color("#172832")
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left=15
	estilo.content_margin_right=15
	estilo.content_margin_top=12
	estilo.content_margin_bottom=12
	add_theme_stylebox_override("panel",estilo)
	var v:=VBoxContainer.new()
	add_child(v)
	v.add_theme_constant_override("separation",7)
	var t:=Label.new()
	t.text="TALLER DE MAREAS"
	t.add_theme_font_size_override("font_size",21)
	v.add_child(t)
	estado=Label.new()
	v.add_child(estado)
	var paleta:=OptionButton.new()
	paleta.add_item("Tonos preparados")
	for k:String in Motor.PALETAS:paleta.add_item(k.capitalize())
	v.add_child(paleta)
	escoger_color=ColorPickerButton.new()
	escoger_color.edit_alpha=false
	escoger_color.custom_minimum_size.y=32
	v.add_child(escoger_color)
	paleta.item_selected.connect(func(i):if i>0:escoger_color.color=Color("#"+Motor.PALETAS.values()[i-1]))
	finish=_seleccion(v,Motor.ACABADOS,["Brillante","Mate","Satinado"])
	rueda=_seleccion(v,Motor.LLANTAS,Motor.LLANTAS.values())
	kit=_seleccion(v,Motor.KITS,Motor.KITS.values())
	aplicar=_boton(v,"Aplicar pintura, llantas y kit",func():
		orden.emit({"color":escoger_color.color.to_html(false),"acabado":finish.get_item_metadata(finish.selected),
			"llantas":rueda.get_item_metadata(rueda.selected),"kit":kit.get_item_metadata(kit.selected)},int(_datos.get("revision",-1))))
	reparar=_boton(v,"Reparar al 100 %",func():orden.emit({"reparar":true},int(_datos.get("revision",-1))))
	cerrar=_boton(v,"Cerrar taller",func():salida.emit())

func _seleccion(v:Node,d:Dictionary,etiquetas:Array)->OptionButton:
	var a:=OptionButton.new()
	for i:int in etiquetas.size():
		a.add_item(etiquetas[i])
		a.set_item_metadata(i,d.keys()[i])
	v.add_child(a)
	return a

func _boton(v:Node,s:String,f:Callable)->Button:
	var b:=Button.new()
	b.text=s;b.pressed.connect(f)
	v.add_child(b);return b

func leer(f:Dictionary)->void:
	_datos=f
	if f.is_empty():
		estado.text="Párate junto a tu vehículo en el taller."
		aplicar.disabled=true
		reparar.disabled=true
		return
	estado.text="Estado %d %% · sin coste en esta demo"%f.salud
	aplicar.disabled=false
	reparar.disabled=f.salud>=100
	escoger_color.color=Color("#"+str(f.color))
	for x:Array in [[finish,f.acabado],[rueda,f.llantas],[kit,f.kit]]:
		for i:int in x[0].item_count:
			if x[0].get_item_metadata(i)==x[1]:x[0].select(i)
