extends Node
## Instancia solo agentes L0. Liberación real de escenas; no detiene la IA remota.
@export var prefab: PackedScene
@export var check_interval = 0.2
@export var scan_budget = 128
@export var active_cap = 64
@export var load_per_check = 8
var runtime: Node
var instances: Dictionary = {}
var _cursor = 0
var _elapsed = 0.0
func attach(engine: Node) -> void:
 runtime = engine
func _ready() -> void:
 if runtime == null: runtime = get_node_or_null("/root/MotorVivo")
func _process(dt: float) -> void:
 _elapsed += dt
 if _elapsed < check_interval or not is_instance_valid(runtime): return
 _elapsed = fmod(_elapsed, maxf(0.05, check_interval))
 refresh()
func refresh() -> void:
 if prefab == null: return
 for id in instances.keys():
  var node = instances[id]
  var a: Dictionary = runtime.agent(id)
  if not is_instance_valid(node) or a.is_empty() or not a.alive or runtime.lod(a.position) != 0:
   if is_instance_valid(node):
    runtime.unbind_body(id, node)
    node.queue_free()
   instances.erase(id)
 var ids: Array = runtime._agent_ids
 if ids.is_empty(): return
 var created = 0
 var limit=active_cap
 if runtime.service("performance")!=null:limit=mini(limit,int(runtime.service("performance").settings().bodies))
 for i in range(mini(ids.size(), maxi(1, scan_budget))):
  _cursor %= ids.size()
  var id = ids[_cursor]; _cursor += 1
  if instances.has(id) or runtime.has_body(id) or instances.size() >= limit or created >= load_per_check: continue
  var a: Dictionary = runtime.agent(id)
  if not a.alive or runtime.lod(a.position) != 0: continue
  var body = prefab.instantiate()
  if not body.has_method("attach"):
   body.free(); push_warning("El prefab debe implementar attach(runtime, id)."); return
  add_child(body)
  if body.attach(runtime, id): instances[id] = body; created += 1
  else: body.queue_free()
func clear() -> void:
 for id in instances:
  if is_instance_valid(instances[id]):
   if is_instance_valid(runtime): runtime.unbind_body(id, instances[id])
   instances[id].queue_free()
 instances.clear()
func _exit_tree() -> void:
 clear()
