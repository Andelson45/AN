extends RefCounted
## Reparto cambiante; el progreso y los recibos son independientes del actor.
signal actualizada(id: String)
var _ley: RefCounted
var _defs: Dictionary = {}
var _libro: Dictionary = {}

func conectar(ley: RefCounted) -> void:
	if _ley != null and _ley.cambio.is_connected(_al_cambiar):_ley.cambio.disconnect(_al_cambiar)
	_ley = ley
	if _ley != null:_ley.cambio.connect(_al_cambiar)

func definir(id: String, grupo: String, rol: String, preferido: String, etapas: Array[String]) -> bool:
	if _ley == null or id.is_empty() or _defs.has(id) or _defs.size()>=200 or grupo.is_empty() or rol.is_empty() or etapas.is_empty() or etapas.size()>32:return false
	var unicas: Dictionary = {}
	for e: String in etapas:
		if e.is_empty() or unicas.has(e): return false
		unicas[e] = true
	_defs[id] = {"grupo":grupo,"rol":rol,"preferido":preferido,"etapas":etapas.duplicate()}
	return true

func iniciar(id: String) -> bool:
	if not _defs.has(id) or _libro.has(id):return false
	_libro[id] = {"paso":0,"actor":"","recibos":{}}
	_refrescar(id)
	return true

func _refrescar(id: String) -> void:
	var m: Dictionary = _libro[id]
	var d: Dictionary = _defs[id]
	if m.paso >= d.etapas.size():return
	var p: String = m.actor if not m.actor.is_empty() else d.preferido
	var r: Dictionary = _ley.reparto(d.grupo,d.rol,p)
	if m.actor != r.id:
		m.actor = r.id
		actualizada.emit(id)

func _al_cambiar(_caso: String, _actor: String, estado: String) -> void:
	if estado not in ["detenido","custodia","prision","libre"]:return
	for id: String in _libro:
		_refrescar(id)

func estado(id: String) -> Dictionary:
	if not _libro.has(id):return {}
	var m: Dictionary = _libro[id]
	var d: Dictionary = _defs[id]
	var termino: bool = m.paso==d.etapas.size()
	return {"fase":"completa" if termino else ("pendiente" if not m.actor.is_empty() else "suspendida"),
		"paso":m.paso,"etapa":"" if termino else d.etapas[m.paso],"actor":m.actor,"hechas":m.recibos.size()}

func confirmar(id: String, etapa: String, actor: String, evento: String) -> Dictionary:
	if not _libro.has(id) or evento.is_empty() or evento.length()>96:return {"ok":false}
	var m: Dictionary = _libro[id]
	if m.recibos.has(evento):
		var r: Dictionary = m.recibos[evento]
		return {"ok":r.etapa==etapa and r.actor==actor,"aplicada":false}
	var est := estado(id)
	if est.fase!="pendiente" or est.etapa!=etapa or est.actor!=actor or not _ley.disponible(actor):return {"ok":false}
	m.recibos[evento] = {"etapa":etapa,"actor":actor,"indice":m.paso}
	m.paso += 1
	actualizada.emit(id)
	return {"ok":true,"aplicada":true}

func snapshot() -> Dictionary:
	return {"v":1,"misiones":_libro.duplicate(true)}

func validar(d: Dictionary, ley_autoridad: RefCounted) -> bool:
	if d.get("v")!=1 or not d.get("misiones") is Dictionary or d.misiones.size()>_defs.size():return false
	for id: Variant in d.misiones:
		if not _defs.has(id):return false
		var m: Variant = d.misiones[id]
		if not m is Dictionary or not m.get("paso") is int or not m.get("actor") is String or not m.get("recibos") is Dictionary:return false
		var etapas: Array = _defs[id].etapas
		if m.paso<0 or m.paso>etapas.size() or m.recibos.size()!=m.paso:return false
		if not m.actor.is_empty() and not ley_autoridad.conoce(m.actor):return false
		var indices: Dictionary = {}
		for evento: Variant in m.recibos:
			var r: Variant = m.recibos[evento]
			if not evento is String or evento.is_empty() or evento.length()>96 or not r is Dictionary or not r.get("indice") is int or r.indice<0 or r.indice>=m.paso or indices.has(r.indice):return false
			if r.get("etapa")!=etapas[r.indice] or not r.get("actor") is String or not ley_autoridad.conoce(r.actor):return false
			indices[r.indice]=true
	return true

func aplicar_validado(d: Dictionary) -> void:
	_libro = d.misiones.duplicate(true)
	for id: String in _libro:_refrescar(id)
