extends "../core/servicio.gd"
## Sectores virtuales deterministas + deltas persistentes. El juego decide su arte.
var cache: Dictionary = {}
var recent: Array[String] = []
func setup(runtime: Node) -> void:
 super.setup(runtime)
 key = "world"
 db()["deltas"] = {}
 db()["resources"] = {}
 db()["regions"] = {}
func after_restore() -> void:
 cache.clear()
 recent.clear()
func chunk_coordinate(p: Vector3) -> Vector2i:
 var s = maxi(8, int(engine.profile.chunk_size))
 return Vector2i(floori(p.x / s), floori(p.z / s))
func chunk(coord: Vector2i) -> Dictionary:
 var id = "%d:%d" % [coord.x, coord.y]
 if not cache.has(id):
  var rng = RandomNumberGenerator.new()
  rng.seed = hash([int(engine.profile.seed), coord.x, coord.y])
  var objects = []
  var s = maxi(8, int(engine.profile.chunk_size))
  for i in range(rng.randi_range(3, 12)):
   var oid = id + "/" + str(i)
   objects.append({"id": oid, "kind": ["tree", "stone", "plant"][rng.randi_range(0, 2)], "x": coord.x * s + rng.randf_range(0.0, s), "z": coord.y * s + rng.randf_range(0.0, s)})
  cache[id] = {"id": id, "coordinate": coord, "biome": ["grassland", "forest", "hills", "wetland"][rng.randi_range(0, 3)], "objects": objects}
 recent.erase(id)
 recent.append(id)
 while recent.size() > clampi(int(engine.profile.chunk_cache), 1, 128):
  cache.erase(recent.pop_front())
 var result: Dictionary = cache[id].duplicate(true)
 for i in range(result.objects.size() - 1, -1, -1):
  if db().deltas.get(result.objects[i].id, {}).get("removed", false):
   result.objects.remove_at(i)
 result["changes"] = db().deltas.get(id, {}).duplicate(true)
 return result
func set_delta(id: String, change: Dictionary) -> void:
 db().deltas[id] = change.duplicate(true)
func add_resource(id: String, position: Vector3, item: String, amount: int, tool: String = "", owner: String = "") -> bool:
 if db().resources.has(id) or amount <= 0 or not engine.profile.items.has(item):
  return false
 db().resources[id] = {"position": position, "item": item, "amount": amount, "tool": tool, "owner": owner}
 return true
func resource(id: String) -> Dictionary:
 return db().resources.get(id, {})
func take_resource(agent_id: String, id: String, amount: int = 1, allow_theft: bool = false, witnesses: Array = []) -> bool:
 var a: Dictionary = engine.agent(agent_id)
 var r = resource(id)
 var inv = engine.service("inventory")
 if a.is_empty() or not a.alive or r.is_empty() or inv == null or amount <= 0 or amount > r.amount or a.position.distance_to(r.position) > 3.0:
  return false
 if not r.tool.is_empty() and inv.count(agent_id, r.tool) < 1:
  return false
 var theft = r.owner != "" and r.owner != agent_id
 if theft and not allow_theft: return false
 if not inv.add(agent_id, r.item, amount): return false
 r.amount -= amount
 if r.amount == 0: set_delta(id, {"removed": true})
 engine.publish("theft" if theft else "gather", agent_id, a.zone, witnesses, {"item": r.item, "quantity": amount, "resource": id, "owner": r.owner})
 return true
