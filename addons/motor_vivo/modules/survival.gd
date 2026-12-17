extends "../core/servicio.gd"
func setup(runtime: Node) -> void:
 super.setup(runtime); key = "survival"
 db()["players"] = {}
func track(id: String, temperature: float = 37.0) -> bool:
 if engine.agent(id).is_empty(): return false
 db().players[id] = {"temperature": temperature, "insulation": 0.0, "shelter": false}
 return true
func shelter(id: String, sheltered: bool) -> bool:
 if not db().players.has(id): return false
 db().players[id].shelter = sheltered
 return true
func consume(id: String, item: String) -> bool:
 var a: Dictionary = engine.agent(id)
 if a.is_empty() or not a.alive or not item in ["food", "water"] or not engine.service("inventory").remove(id, item, 1): return false
 if item == "food": a.hunger = maxf(0.0, float(a.hunger) - 40.0)
 else: a.thirst = maxf(0.0, float(a.thirst) - 50.0)
 return true
func tick(dt: float) -> void:
 for id in db().players:
  var a: Dictionary = engine.agent(id)
  if a.is_empty() or not a.alive: continue
  var p: Dictionary = db().players[id]
  var ambient = 20.0
  if engine.service("weather") != null: ambient = float(engine.service("weather").current(a.zone).temperature)
  var target = 37.0 if p.shelter else clampf(37.0 + (ambient - 20.0) * 0.25 + float(p.insulation), 28.0, 40.0)
  p.temperature = move_toward(float(p.temperature), target, dt * 0.025)
  if a.hunger >= 99.0 or a.thirst >= 99.0 or p.temperature < 34.0:
   a.health = maxf(0.0, float(a.health) - dt * 0.3)
   a.alive = a.health > 0.0
