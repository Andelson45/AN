extends "../core/servicio.gd"
## Acciones temporizadas. Validación al iniciar y completar; XP solo con resultado.
func setup(runtime: Node) -> void:
 super.setup(runtime); key = "actions"
 db().merge({"active": {}, "completed": 0})
func busy(id: String) -> bool:
 return db().active.has(id)
func start(id: String, action: String, params: Dictionary = {}) -> bool:
 var a: Dictionary = engine.agent(id)
 var definition: Dictionary = engine.profile.actions.get(action, {})
 if a.is_empty() or not a.alive or busy(id) or definition.is_empty(): return false
 var cost = maxf(0.0, float(definition.get("energy", 0.0)))
 if a.energy < cost: return false
 var tool = str(definition.get("tool", ""))
 if tool != "" and engine.service("inventory").count(id, tool) < 1: return false
 if action in ["gather", "chop"]:
  if engine.service("world") == null: return false
  var r: Dictionary = engine.service("world").resource(str(params.get("resource", "")))
  if r.is_empty() or r.amount < 1 or a.position.distance_to(r.position) > 3.0: return false
  if r.owner != "" and r.owner != id and not params.get("allow_theft", false): return false
 if action == "craft" and not engine.profile.recipes.has(str(params.get("recipe", ""))): return false
 a.energy -= cost
 db().active[id] = {"action": action, "params": params.duplicate(true), "finish": float(engine.state.seconds) + clampf(float(definition.get("seconds", 0.2)), 0.05, 300.0), "cost": cost}
 return true
func cancel(id: String) -> bool:
 if not busy(id): return false
 db().active.erase(id)
 return true
func tick(_dt: float) -> void:
 for id in db().active.keys():
  var op: Dictionary = db().active[id]
  if op.finish > float(engine.state.seconds): continue
  db().active.erase(id)
  var a: Dictionary = engine.agent(id)
  var success = not a.is_empty() and a.alive
  var result = {"success": false}
  var definition: Dictionary = engine.profile.actions.get(op.action, {})
  if success:
   match op.action:
    "gather", "chop":
     success = engine.service("world") != null and engine.service("world").take_resource(id, str(op.params.get("resource", "")), int(op.params.get("amount", 1)), bool(op.params.get("allow_theft", false)), op.params.get("witnesses", []))
    "craft":
     success = engine.service("inventory").craft(id, str(op.params.get("recipe", "")))
    _:
     engine.publish("action", id, a.zone, [id], {"action": op.action, "params": op.params})
   if success:
    db().completed += 1
    engine.service("skills").award(id, str(definition.get("skill", "")), float(definition.get("xp", 0)))
    if engine.service("mind") != null: engine.service("mind").learn(id, op.action, 1.0)
  result.success = success
  engine.action_completed.emit(id, op.action, result)
