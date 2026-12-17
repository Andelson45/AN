extends "../core/servicio.gd"
## Hogares, nacimiento/adopción, crecimiento y facciones. Los canónicos no se alteran solos.
func setup(runtime: Node) -> void:
 super.setup(runtime)
 key = "social"
 db().merge({"households": {}, "parent_of": {}, "counter": 0, "day": int(engine.state.minute / 1440.0), "factions": {}, "care": {}, "births": 0, "adoptions": 0})
func age(id: String) -> int:
 return int(float(engine.agent(id).get("age_days", 0)) / maxi(1, int(engine.profile.year_days)))
func stage(id: String) -> String:
 var years = age(id)
 if years < 2: return "baby"
 if years < 12: return "child"
 if years < 18: return "teen"
 if years >= 65: return "elder"
 return "adult"
func add_household(id: String, guardians: Array, zone: String = "default", allow_births: bool = true) -> bool:
 if id.is_empty() or db().households.has(id) or guardians.is_empty(): return false
 for g in guardians:
  var a: Dictionary = engine.agent(g)
  if a.is_empty() or not a.alive or age(g) < 18 or db().parent_of.has(g): return false
 db().households[id] = {"guardians": guardians.duplicate(), "children": [], "zone": zone, "allow_births": allow_births, "birth_day": -1, "next_birth_day": int(db().day) + maxi(1,int(engine.profile.birth_interval_days)), "care": 75.0}
 for g in guardians: db().parent_of[g] = id
 return true
func plan_birth(id: String) -> bool:
 var home: Dictionary = db().households.get(id, {})
 if home.is_empty() or not home.allow_births or home.birth_day >= 0 or home.children.size() >= int(engine.profile.max_children) or home.guardians.size() < 2: return false
 for g in home.guardians:
  var a: Dictionary = engine.agent(g)
  if a.is_empty() or not a.alive or a.canon or age(g) < 18 or age(g) >= 65: return false
 home.birth_day = int(db().day) + maxi(1, int(engine.profile.gestation_days))
 return true
func adopt(home_id: String, child: String) -> bool:
 var home: Dictionary = db().households.get(home_id, {})
 var a: Dictionary = engine.agent(child)
 if home.is_empty() or a.is_empty() or not a.alive or a.canon or age(child) >= 18 or a.zone != home.zone or db().parent_of.has(child) or home.children.size() >= int(engine.profile.max_children): return false
 home.children.append(child)
 db().parent_of[child] = home_id
 db().adoptions += 1
 engine.publish("adoption", child, home.zone, home.guardians, {"description": a.name + " tiene un hogar."})
 return true
func needs_care(id: String) -> bool:
 var home_id = db().parent_of.get(id, "")
 var home: Dictionary = db().households.get(home_id, {})
 if home.is_empty() or not id in home.guardians: return false
 for child in home.children:
  if age(child) < 12 and float(home.care) < 64.0: return true
 return false
func care(home_id: String, guardian: String, amount: float) -> bool:
 var home: Dictionary = db().households.get(home_id, {})
 if home.is_empty() or not guardian in home.guardians or amount <= 0.0: return false
 home.care = minf(100.0, float(home.care) + amount)
 return true
func _birth(id: String, home: Dictionary) -> void:
 home.birth_day = -1
 home.next_birth_day = int(db().day) + maxi(1,int(engine.profile.birth_interval_days))
 if engine.state.agents.size() >= int(engine.profile.population_cap) or home.children.size() >= int(engine.profile.max_children): return
 var guardian: Dictionary = engine.agent(home.guardians[0])
 if guardian.is_empty() or not guardian.alive: return
 db().counter += 1
 var child = "child_%d" % db().counter
 while not engine.agent(child).is_empty():
  db().counter += 1
  child = "child_%d" % db().counter
 if engine.register_agent(child, {"name": "Hijo " + str(db().counter), "age_days": 0, "position": guardian.home, "home": guardian.home, "work": guardian.home, "food": guardian.food, "water": guardian.water, "zone": home.zone, "species": guardian.species, "role": "civil"}):
  home.children.append(child)
  db().parent_of[child] = id
  db().births += 1
  engine.publish("birth", child, home.zone, home.guardians, {"description": "Un nuevo integrante nació en la familia."})
func tick(_dt: float) -> void:
 var current = int(float(engine.state.minute) / 1440.0)
 # Bounded: a maximum of one historical day per update.
 if current <= int(db().day): return
 db().day += 1
 for id in engine.state.agents.keys():
  var a: Dictionary = engine.agent(id)
  if a.alive and (not a.canon or a.get("age_canon", false)):
   var before = stage(id)
   a.age_days += 1
   if before != stage(id): engine.publish("age_stage", id, a.zone, [id], {"stage": stage(id)})
 for id in db().households.keys():
  var home: Dictionary = db().households[id]
  home.care = maxf(0.0, float(home.care) - 2.0)
  if home.birth_day >= 0 and home.birth_day <= db().day: _birth(id, home)
  elif bool(engine.profile.get("auto_births", false)) and home.birth_day < 0 and int(home.get("next_birth_day", db().day + 1)) <= int(db().day) and float(home.care) >= 30.0:
   if not plan_birth(id): home.next_birth_day = int(db().day) + 7
func faction(id: String, kind: String = "civil") -> Dictionary:
 if not db().factions.has(id): db().factions[id] = {"kind": kind, "reputation": {}, "members": []}
 return db().factions[id]
func join_faction(id: String, agent_id: String) -> bool:
 if engine.agent(agent_id).is_empty(): return false
 var f = faction(id)
 if agent_id in f.members: return false
 f.members.append(agent_id)
 return true
func reputation(faction_id: String, agent_id: String, delta: float) -> float:
 var f = faction(faction_id)
 f.reputation[agent_id] = clampf(float(f.reputation.get(agent_id, 0.0)) + delta, -100.0, 100.0)
 return f.reputation[agent_id]
func report_crime(witness: String, guard: String, event_id: int) -> bool:
 var g: Dictionary = engine.agent(guard)
 if g.get("role") != "guardian": return false
 return engine.service("mind").share(witness, guard, event_id)

# A small per-zone meeting cache. No all-pairs scan per frame.
var meeting:Dictionary={}
func encounter(a:Dictionary)->void:
 if not engine.profile.simulation.get("auto_rumors",true) or a.get("controlled",false) or not a.alive or a.species!="human":return
 var zone_key=str(a.zone)+":"+str(floori(a.position.x/8.0))+":"+str(floori(a.position.z/8.0))
 var now=float(engine.state.minute)
 var previous:Dictionary=meeting.get(zone_key,{})
 meeting[zone_key]={"id":a.id,"minute":now}
 if meeting.size()>1024:meeting.erase(meeting.keys()[0])
 if previous.is_empty() or previous.id==a.id or now-float(previous.minute)>60.0:return
 if now-float(a.get("last_conversation",-99999.0))<30.0:return
 var other:Dictionary=engine.agent(previous.id)
 if other.is_empty() or not other.alive or other.position.distance_to(a.position)>8.0:return
 a.last_conversation=now;other.last_conversation=now
 # Pass only a remembered and shareable fact, with a source.
 for memory in a.memory:
  if engine.service("mind").share(a.id,other.id,memory.id):break
 for memory in other.memory:
  if engine.service("mind").share(other.id,a.id,memory.id):break
 a.relations[other.id]=clampf(float(a.relations.get(other.id,0.0))+.015,-1.0,1.0)
 if a.relations.size()>64:a.relations.erase(a.relations.keys()[0])
