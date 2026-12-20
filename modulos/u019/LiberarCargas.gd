extends Node
## Drena solicitudes aún activas tras salir del banco, sin esperar en la transición.
var pendientes: Array[String] = []
func anexar(rutas: Array) -> void:
	for ruta: String in rutas: pendientes.append(ruta)
func _process(_dt: float) -> void:
	for i in range(pendientes.size()-1,-1,-1):
		var ruta: String = pendientes[i]
		var estado := ResourceLoader.load_threaded_get_status(ruta)
		if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if estado != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(ruta)
		pendientes.remove_at(i)
	if pendientes.is_empty():queue_free()
