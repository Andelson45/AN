extends RefCounted
## Dos archivos locales alternos. Nunca se escribe encima del último válido.
const MAGIC := 0x4d565531
const FORMATO := 1
const MAX_BYTES := 8*1024*1024
const CABECERA := 20
const LONG_HUELLA := 32
var recuperado := false
var generacion := 0

func _huella(b: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(b)
	return ctx.finish()

func _leer(nombre: String) -> Dictionary:
	var f := FileAccess.open(nombre,FileAccess.READ)
	if f == null or f.get_length() < CABECERA+LONG_HUELLA or f.get_length() > MAX_BYTES+CABECERA+LONG_HUELLA: return {}
	if f.get_32() != MAGIC or f.get_32() != FORMATO: return {}
	var seq := f.get_64()
	var largo := f.get_32()
	if seq <= 0 or seq > 2147483647 or largo <= 0 or largo+LONG_HUELLA+CABECERA != f.get_length(): return {}
	var bytes := f.get_buffer(largo)
	if bytes.size() != largo or _huella(bytes) != f.get_buffer(LONG_HUELLA): return {}
	var d: Variant = bytes_to_var(bytes) # Nunca reconstruye objetos.
	return {"generacion":seq,"datos":d,"ruta":nombre} if d is Dictionary else {}

func _candidatos(base: String) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for id: String in [".a.mvsave",".b.mvsave"]:
		var d := _leer(base+id)
		if not d.is_empty():r.append(d)
	r.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.generacion>b.generacion)
	return r

func guardar(base: String, datos: Dictionary) -> bool:
	if not base.begins_with("user://"):return false
	var versiones := _candidatos(base)
	var seq: int = 1 if versiones.is_empty() else versiones[0].generacion+1
	if seq > 2147483647: return false
	var destino := base+(".a.mvsave" if versiones.is_empty() or versiones[0].ruta.ends_with(".b.mvsave") else ".b.mvsave")
	var temp := destino+".tmp"
	var b := var_to_bytes(datos)
	if b.is_empty() or b.size()>MAX_BYTES: return false
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if f == null: return false
	f.store_32(MAGIC)
	f.store_32(FORMATO)
	f.store_64(seq)
	f.store_32(b.size())
	f.store_buffer(b)
	f.store_buffer(_huella(b))
	f.flush()
	var resultado := f.get_error()
	f.close()
	if resultado != OK or _leer(temp).get("generacion") != seq: return false
	if DirAccess.rename_absolute(temp,destino) != OK: return false
	generacion = seq
	return true

func cargar(base: String, aplicar: Callable) -> bool:
	if not base.begins_with("user://") or not aplicar.is_valid():return false
	recuperado = false
	var candidatos := _candidatos(base)
	var existentes := int(FileAccess.file_exists(base+".a.mvsave"))+int(FileAccess.file_exists(base+".b.mvsave"))
	for i: int in candidatos.size():
		var d: Dictionary = candidatos[i]
		if aplicar.call(d.datos) == true:
			generacion = d.generacion
			recuperado = i>0 or candidatos.size()<existentes
			return true
	return false
