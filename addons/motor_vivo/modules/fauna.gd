extends "../core/servicio.gd"
## Relación depredador/presa, domesticación y autorización de montura.
func setup(runtime: Node) -> void:
 super.setup(runtime); key = "fauna"
 db()["animals"] = {}
func register(id: String, diet: String = "herbivore", owner: String = "", rideable: bool = false) -> bool:
 var a: Dictionary = engine.agent(id)
 if a.is_empty() or a.species == "human" or db().animals.has(id): return false
 db().animals[id] = {"diet": diet, "owner": owner, "tame": 100.0 if owner != "" else 0.0, "rideable": rideable, "rider": "", "captured_by": "", "last_feed": -100000.0}
 return true
func find_prey(predator: String) -> Dictionary:
 var a: Dictionary = engine.agent(predator)
 if a.is_empty() or not db().animals.has(predator): return {}
 var closest = {}; var distance = 15.0
 for id in db().animals:
  if id == predator or db().animals[id].diet == "carnivore" or db().animals[id].captured_by != "": continue
  var b: Dictionary = engine.agent(id)
  if b.is_empty() or not b.alive or b.zone != a.zone or b.species == a.species: continue
  var d = a.position.distance_to(b.position)
  if d < distance: closest = b; distance = d
 return closest
func feed(id: String, caretaker: String) -> bool:
 var animal: Dictionary = db().animals.get(id, {}); var a: Dictionary = engine.agent(id); var c: Dictionary = engine.agent(caretaker)
 var inv = engine.service("inventory")
 if animal.is_empty() or a.is_empty() or c.is_empty() or not a.alive or not c.alive or a.position.distance_to(c.position) > 3.0 or animal.owner not in ["", caretaker] or inv == null or float(engine.state.minute) - float(animal.last_feed) < 10.0: return false
 if not inv.remove(caretaker, "food", 1): return false
 animal.last_feed = engine.state.minute
 a.hunger = maxf(0.0, float(a.hunger) - 30.0)
 animal.tame = minf(100.0, float(animal.tame) + 20.0)
 if animal.tame >= 100.0 and animal.owner == "": animal.owner = caretaker
 return true
func capture(id: String, caretaker: String) -> bool:
 var animal: Dictionary = db().animals.get(id, {}); var a: Dictionary = engine.agent(id); var c: Dictionary = engine.agent(caretaker)
 if animal.is_empty() or a.is_empty() or c.is_empty() or not a.alive or not c.alive or a.position.distance_to(c.position) > 2.5 or animal.owner not in ["", caretaker] or animal.rider != "" or animal.captured_by != "" or animal.rideable or not a.get("capturable", true): return false
 animal.captured_by = caretaker
 return true
func release(id: String, caretaker: String) -> bool:
 var animal: Dictionary = db().animals.get(id, {})
 if animal.get("captured_by") != caretaker: return false
 animal.captured_by = ""
 return true
func mount(id: String, rider: String) -> bool:
 var animal: Dictionary = db().animals.get(id, {}); var a: Dictionary = engine.agent(id); var r: Dictionary = engine.agent(rider)
 if animal.is_empty() or a.is_empty() or r.is_empty() or not a.alive or not r.alive or a.position.distance_to(r.position) > 3.0 or not animal.rideable or animal.owner != rider or animal.rider != "" or animal.captured_by != "" or a.energy < 20 or a.fear > 60: return false
 for x in db().animals.values():
  if x.rider == rider: return false
 animal.rider = rider
 return true
func dismount(id: String, rider: String) -> bool:
 var animal: Dictionary = db().animals.get(id, {})
 if animal.get("rider") != rider: return false
 animal.rider = ""
 return true

func is_held(id: String) -> bool:
 var a: Dictionary = db().animals.get(id, {})
 return not a.is_empty() and (a.captured_by != "" or a.rider != "")

func tick(_dt: float) -> void:
 for id in db().animals:
  var a: Dictionary = db().animals[id]
  if a.captured_by != "":
   var holder: Dictionary = engine.agent(a.captured_by)
   if holder.is_empty() or not holder.alive:
    a.captured_by = ""
   else:
    engine.move_agent(id,holder.position)
    engine.agent(id).target = holder.position
  if a.rider != "":
   var rider: Dictionary = engine.agent(a.rider)
   if rider.is_empty() or not rider.alive: a.rider = ""
   # Control físico del jinete se integra en la escena del juego, no aquí.
