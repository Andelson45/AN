extends RefCounted
## Reglas inventadas para videojuegos. No depende de escenas ni modifica rutinas externas.
signal cambio(caso_id: String, sujeto_id: String, estado: String)
const VERSION := 1
const REGLAS := {
	"choque": ["transito", "aviso"],
	"pelea": ["territorial", "custodia"],
	"robo_ficticio": ["territorial", "prision"],
}
const ESTADOS := ["abierto","alto","persecucion","contacto_perdido","aviso","detenido","custodia","prision","libre"]
var _actores: Dictionary = {}
var _grupos: Dictionary = {}
var _casos: Dictionary = {}
var _ocupadas: Dictionary = {}
var _retenidos: Dictionary = {}
var _zonas: Dictionary = {}
var _unidades: Dictionary = {}

func configurar(zonas: Dictionary, unidades: Dictionary) -> bool:
	if not _casos.is_empty(): return false
	if zonas.is_empty() or unidades.is_empty(): return false
	for u: Variant in unidades.values():
		if not u is Dictionary or not zonas.has(u.get("zona")) or str(u.get("agencia","")).is_empty(): return false
	_zonas = zonas.duplicate(true)
	_unidades = unidades.duplicate(true)
	return true

func actor(id: String, conducta: String = "coopera") -> bool:
	if id.is_empty() or _actores.has(id) or conducta not in ["coopera","no_coopera"]: return false
	_actores[id] = conducta
	return true

func grupo(id: String, miembros: Array) -> bool:
	if id.is_empty() or _grupos.has(id) or miembros.is_empty(): return false
	var inscritos: Dictionary = {}
	for m: Variant in miembros:
		if not m is Dictionary or not _actores.has(m.get("id")) or inscritos.has(m.id) or str(m.get("rol","")).is_empty(): return false
		inscritos[m.id] = true
	_grupos[id] = miembros.duplicate(true)
	return true

func abrir(id: String, tipo: String, zona: String) -> bool:
	if id.is_empty() or _casos.has(id) or not REGLAS.has(tipo) or not _zonas.has(zona): return false
	_casos[id] = {"tipo":tipo,"zona_original":zona,"sujetos":{}}
	return true

func confirmar(id: String, sujeto: String, evidencia: String) -> bool:
	if not _casos.has(id) or not _actores.has(sujeto) or evidencia.is_empty(): return false
	var caso: Dictionary = _casos[id]
	if caso.sujetos.has(sujeto): return false
	for s: Dictionary in caso.sujetos.values():
		if s.evidencia == evidencia: return false
	caso.sujetos[sujeto] = {"evidencia":evidencia,"zona":caso.zona_original,"estado":"abierto","lider":"","historial":["abierto"],"relevos":0}
	return true

func ficha(id: String, sujeto: String = "") -> Dictionary:
	if not _casos.has(id): return {}
	if sujeto.is_empty(): return _casos[id].duplicate(true)
	return _casos[id].sujetos.get(sujeto, {}).duplicate(true)

func _seleccionar(zona: String, tipo: String) -> String:
	var agencia: String = REGLAS[tipo][0]
	if agencia == "territorial": agencia = str(_zonas[zona])
	for preferida: String in [agencia, "provincial"]:
		for u: String in _unidades:
			if _unidades[u].agencia == preferida and _unidades[u].zona == zona and not _ocupadas.has(u): return u
	return ""

func _soltar(s: Dictionary) -> void:
	_ocupadas.erase(s.lider)
	s.lider = ""

func _pasar(id: String, sujeto: String, s: Dictionary, nuevo: String) -> bool:
	s.estado = nuevo
	s.historial.append(nuevo)
	cambio.emit(id, sujeto, nuevo)
	return true

func ordenar_alto(id: String, sujeto: String) -> bool:
	var s: Dictionary = _casos.get(id, {}).get("sujetos", {}).get(sujeto, {})
	if s.get("estado") not in ["abierto","contacto_perdido"] or _retenidos.has(sujeto): return false
	# Un actor no puede estar bajo dos órdenes/persecuciones al mismo tiempo.
	for otro: String in _casos:
		var f: Dictionary = _casos[otro].sujetos.get(sujeto,{})
		if f.get("estado") in ["alto","persecucion"]: return false
	var u := _seleccionar(s.zona, _casos[id].tipo)
	if u.is_empty(): return false
	s.lider = u
	_ocupadas[u] = [id,sujeto]
	return _pasar(id,sujeto,s,"alto")

func respuesta_npc(id: String, sujeto: String) -> bool:
	if not _actores.has(sujeto): return false
	return responder(id, sujeto, _actores[sujeto] == "coopera")

func responder(id: String, sujeto: String, coopera: bool) -> bool:
	var s: Dictionary = _casos.get(id, {}).get("sujetos", {}).get(sujeto, {})
	if s.get("estado") != "alto": return false
	if not coopera: return _pasar(id,sujeto,s,"persecucion")
	return resolver_contacto(id, sujeto, s.lider)

func jurisdiccion(id: String, sujeto: String, zona: String) -> bool:
	var s: Dictionary = _casos.get(id, {}).get("sujetos", {}).get(sujeto, {})
	if s.get("estado") != "persecucion" or not _zonas.has(zona) or s.zona == zona: return false
	var relevo := _seleccionar(zona, _casos[id].tipo)
	if relevo.is_empty(): return false # La unidad anterior conserva el caso hasta un relevo válido.
	_soltar(s)
	s.zona = zona
	s.lider = relevo
	s.relevos += 1
	s.historial.append("relevo:"+zona)
	_ocupadas[relevo] = [id,sujeto]
	cambio.emit(id,sujeto,"relevo")
	return true

func perder_contacto(id: String, sujeto: String, unidad: String) -> bool:
	var s: Dictionary = _casos.get(id, {}).get("sujetos", {}).get(sujeto, {})
	if s.get("estado") != "persecucion" or s.lider != unidad: return false
	_soltar(s)
	return _pasar(id,sujeto,s,"contacto_perdido")

func resolver_contacto(id: String, sujeto: String, unidad: String) -> bool:
	var s: Dictionary = _casos.get(id, {}).get("sujetos", {}).get(sujeto, {})
	if s.get("estado") not in ["alto","persecucion"] or s.lider != unidad or _retenidos.has(sujeto): return false
	_soltar(s)
	if REGLAS[_casos[id].tipo][1] == "aviso": return _pasar(id,sujeto,s,"aviso")
	_retenidos[sujeto] = id
	return _pasar(id,sujeto,s,"detenido")

func ingresar(id: String, sujeto: String) -> bool:
	var s: Dictionary = _casos.get(id, {}).get("sujetos", {}).get(sujeto, {})
	if s.get("estado") != "detenido" or _retenidos.get(sujeto) != id: return false
	return _pasar(id,sujeto,s,"custodia")

func cerrar_revision(id: String, sujeto: String, confirmada: bool) -> bool:
	var s: Dictionary = _casos.get(id, {}).get("sujetos", {}).get(sujeto, {})
	if s.get("estado") != "custodia": return false
	if confirmada and REGLAS[_casos[id].tipo][1] == "prision": return _pasar(id,sujeto,s,"prision")
	return liberar(sujeto)

func liberar(sujeto: String) -> bool:
	var id: String = _retenidos.get(sujeto,"")
	if id.is_empty(): return false
	var s: Dictionary = _casos[id].sujetos[sujeto]
	if s.estado not in ["custodia","prision"]: return false
	_retenidos.erase(sujeto)
	return _pasar(id,sujeto,s,"libre")

func conoce(sujeto: String) -> bool:
	return _actores.has(sujeto)

func disponible(sujeto: String) -> bool:
	return _actores.has(sujeto) and not _retenidos.has(sujeto)

func reparto(grupo_id: String, rol: String, preferido: String = "") -> Dictionary:
	var miembros: Array = _grupos.get(grupo_id,[])
	for objetivo: String in [preferido, ""]:
		for m: Dictionary in miembros:
			if m.rol == rol and (objetivo.is_empty() or m.id == objetivo) and disponible(m.id):
				return {"estado":"disponible" if preferido.is_empty() or m.id == preferido else "relevo", "id":m.id}
	return {"estado":"suspendida","id":""}

func snapshot() -> Dictionary:
	return {"v":VERSION,"actores":_actores.duplicate(true),"grupos":_grupos.duplicate(true),"casos":_casos.duplicate(true)}

func restaurar(datos: Dictionary) -> bool:
	if datos.get("v") != VERSION: return false
	if not datos.get("actores") is Dictionary or not datos.get("grupos") is Dictionary or not datos.get("casos") is Dictionary: return false
	var candidato = get_script().new()
	if not candidato.configurar(_zonas,_unidades): return false
	for a: Variant in datos.actores:
		if not a is String or not datos.actores[a] is String or not candidato.actor(a,datos.actores[a]): return false
	for g: Variant in datos.grupos:
		if not g is String or not datos.grupos[g] is Array or not candidato.grupo(g,datos.grupos[g]): return false
	var activos: Dictionary = {}
	for id: Variant in datos.casos:
		var c: Variant = datos.casos[id]
		if not id is String or not c is Dictionary or not c.get("sujetos") is Dictionary or not candidato.abrir(id,str(c.get("tipo","")),str(c.get("zona_original",""))): return false
		for a: Variant in c.sujetos:
			var s: Variant = c.sujetos[a]
			if not a is String or not s is Dictionary or not candidato.confirmar(id,a,str(s.get("evidencia",""))): return false
			var estado: Variant = s.get("estado")
			var lider: Variant = s.get("lider")
			if estado not in ESTADOS or not _zonas.has(s.get("zona")) or not lider is String or not s.get("historial") is Array or s.historial.is_empty() or not s.get("relevos") is int or s.relevos < 0: return false
			if estado in ["alto","persecucion"]:
				if not _unidades.has(lider) or _unidades[lider].zona != s.zona or candidato._ocupadas.has(lider) or activos.has(a) or candidato._retenidos.has(a): return false
				candidato._ocupadas[lider] = [id,a]
				activos[a] = true
			elif not lider.is_empty(): return false
			if estado in ["detenido","custodia","prision"]:
				if candidato._retenidos.has(a) or activos.has(a): return false
				candidato._retenidos[a] = id
			candidato._casos[id].sujetos[a] = s.duplicate(true)
	_actores = candidato._actores
	_grupos = candidato._grupos
	_casos = candidato._casos
	_ocupadas = candidato._ocupadas
	_retenidos = candidato._retenidos
	return true
