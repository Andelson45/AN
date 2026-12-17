extends RefCounted
## Los módulos acceden a su estado por nombre (evita referencias obsoletas al restaurar).
var engine: Node
var key = ""
func setup(runtime: Node) -> void:
 engine = runtime
func db() -> Dictionary:
 return engine.data(key)
func tick(_dt: float) -> void:
 pass
func after_restore() -> void:
 pass
