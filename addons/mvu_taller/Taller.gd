extends RefCounted
## Reglas ficticias del taller. No manipula dinero real, IP ni credenciales.
signal actualizado(id: String, ficha: Dictionary)
const PALETAS:={"oceano":"2b7191","cobre":"b46a49","bosque":"477358","crema":"e8cc9e","grafito":"38404b","vino":"812c48","violeta":"6d568b","amarillo":"dfad38"}
const ACABADOS:={"brillo":.26,"mate":.77,"satinado":.45}
const LLANTAS:={"serie":"Serie 5 radios","deportiva":"Deportiva 10 radios","clasica":"Clásica de acero"}
const KITS:={"serie":"De fábrica","calle":"Labio delantero","ruta":"Portaequipaje"}
var _coches:Dictionary={}
var _ocupado := false

func registrar(id:String,color:String)->bool:
	if id.is_empty() or _coches.has(id) or not _es_color(color): return false
	_coches[id] = {"salud":100,"color":color.to_lower(),"acabado":"brillo","llantas":"serie","kit":"serie","revision":0}
	return true

func ficha(id:String)->Dictionary:
	return _coches.get(id,{}).duplicate(true)

func _es_color(s:String)->bool:
	if s.length()!=6:return false
	for c:String in s.to_lower():
		if not c in "0123456789abcdef":return false
	return true

func _publicar(id:String,f:Dictionary)->void:
	_coches[id] = f
	_ocupado=true
	actualizado.emit(id,f.duplicate(true))
	_ocupado=false

func impacto(id:String,fuerza:float)->bool:
	if _ocupado or not _coches.has(id) or not is_finite(fuerza) or fuerza<2.1:return false
	var previo:Dictionary=_coches[id]
	if previo.salud==0:return false
	var nuevo:=previo.duplicate(true)
	nuevo.salud=maxi(0,previo.salud-clampi(roundi(fuerza*3.6),4,43))
	nuevo.revision+=1
	_publicar(id,nuevo)
	return true

func aplicar(id:String,cambio:Dictionary,autorizado:bool,revision:int)->Dictionary:
	if _ocupado or not autorizado or not _coches.has(id):return {"ok":false,"motivo":"no_autorizado"}
	var ahora:Dictionary=_coches[id]
	if ahora.revision!=revision:return {"ok":false,"motivo":"actualiza_vista"}
	if cambio.is_empty() or cambio.size()>5:return {"ok":false,"motivo":"orden_invalida"}
	var nuevo:=ahora.duplicate(true)
	for llave:Variant in cambio:
		var v:Variant=cambio[llave]
		match llave:
			"color":
				if not v is String:return {"ok":false,"motivo":"color_invalido"}
				var valor:String=str(PALETAS.get(v,v)).trim_prefix("#")
				if not _es_color(valor):return {"ok":false,"motivo":"color_invalido"}
				nuevo.color=valor.to_lower()
			"acabado":
				if not v is String or not ACABADOS.has(v):return {"ok":false,"motivo":"acabado_invalido"}
				nuevo.acabado=v
			"llantas":
				if not v is String or not LLANTAS.has(v):return {"ok":false,"motivo":"llantas_invalidas"}
				nuevo.llantas=v
			"kit":
				if not v is String or not KITS.has(v):return {"ok":false,"motivo":"kit_invalido"}
				nuevo.kit=v
			"reparar":
				if not v is bool or not v:return {"ok":false,"motivo":"reparacion_invalida"}
				nuevo.salud=100
			_:return {"ok":false,"motivo":"campo_desconocido"}
	if nuevo==ahora:return {"ok":true,"aplicado":false,"ficha":ficha(id)}
	nuevo.revision+=1
	_publicar(id,nuevo)
	return {"ok":true,"aplicado":true,"ficha":ficha(id)}

func snapshot()->Dictionary:
	return {"v":1,"coches":_coches.duplicate(true)}

func validar(d:Dictionary)->bool:
	if d.get("v")!=1 or not d.get("coches") is Dictionary or d.coches.size()!=_coches.size():return false
	for id:Variant in d.coches:
		var a:Variant=d.coches[id]
		if not _coches.has(id) or not a is Dictionary or a.size()!=6:return false
		if not a.get("salud") is int or not a.get("revision") is int or a.salud<0 or a.salud>100 or a.revision<0:return false
		if not a.get("color") is String or not _es_color(a.color):return false
		if not ACABADOS.has(a.get("acabado")) or not LLANTAS.has(a.get("llantas")) or not KITS.has(a.get("kit")):return false
	return true

func restaurar(d:Dictionary)->bool:
	if _ocupado or not validar(d):return false
	_coches=d.coches.duplicate(true)
	_ocupado=true
	for id:String in _coches:
		actualizado.emit(id,ficha(id))
	_ocupado=false
	return true
