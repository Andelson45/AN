extends "../core/servicio.gd"
## Memoria limitada por testigo, utilidad y aprendizaje local acotado.
const Planner = preload("../legacy/planificador.gd")
const Adaptive = preload("../core/adaptive.gd")
var planner = Planner.new()

func setup(runtime: Node) -> void:
 super.setup(runtime)
 key = "mind"
 db()["decisions"] = 0
 db()["adaptive"] = true

func remember(id: String, event: Dictionary, source: String = "direct") -> bool:
 var a: Dictionary = engine.agent(id)
 if a.is_empty() or not a.alive:
  return false
 for m in a.memory:
  if m.id == event.id:
   return false
 var fact: Dictionary = event.duplicate(true)
 fact.source = source
 fact.confidence = 1.0 if source == "direct" else 0.55
 a.memory.push_front(fact)
 if source=="direct" and event.actor!=id and a.species=="human" and not event.details.get("private",false):
  var code = ""
  if event.kind in ["danger","theft","attack"]: code="risk"
  elif event.kind in ["aid","gift"]: code="help"
  if not code.is_empty() and (event.zone==a.zone or event.zone==""):
   if not a.has("experiences"): a.experiences=[]
   Adaptive.record(a.experiences,str(event.id),code,a.zone,float(event.minute)/60.0,event.actor)
 while a.memory.size() > int(engine.profile.simulation.memory_limit):
  a.memory.pop_back()
 if event.kind in ["danger", "attack"] and event.actor != id:
  a.fear = minf(100.0, float(a.fear) + 45.0 * float(fact.confidence))
 if event.kind in ["aid", "gift", "theft", "attack"] and event.actor != id and not event.actor.is_empty():
  var sign_value = 1.0 if event.kind in ["aid", "gift"] else -1.0
  a.relations[event.actor] = clampf(float(a.relations.get(event.actor, 0.0)) + sign_value * 0.2 * float(fact.confidence), -1.0, 1.0)
  while a.relations.size() > 64:
   a.relations.erase(a.relations.keys()[0])
 return true

func share(from: String, to: String, event_id: int) -> bool:
 var a: Dictionary = engine.agent(from)
 var b: Dictionary = engine.agent(to)
 if a.is_empty() or b.is_empty() or from == to or not a.alive or not b.alive or a.position.distance_to(b.position) > 8.0 or a.zone != b.zone:
  return false
 for m in a.memory:
  if m.id == event_id and not m.details.get("private", false):
   if float(engine.state.minute) - float(m.minute) > 3.0 * 1440.0:
    return false
   return remember(to, m, from)
 return false

func learn(id: String, action: String, reward: float) -> bool:
 var a: Dictionary = engine.agent(id)
 if a.is_empty() or action.is_empty() or not a.alive:
  return false
 if not a.preferences.has(action) and a.preferences.size() >= 32:
  return false
 var value = float(a.preferences.get(action, 0.0))
 a.preferences[action] = clampf(value * 0.9 + clampf(reward, -1.0, 1.0) * 0.1, -0.6, 0.6)
 return true

func plan(start: int, goal: int, actions: Array, limit: int = 128) -> Array:
 return planner.resolver(start, goal, actions, clampi(limit, 1, 256))

func update_agent(a: Dictionary, minutes: float, only_needs:bool=false) -> void:
 if not a.alive:
  return
 var h = minutes / 60.0
 a.hunger = clampf(float(a.hunger) + 6.0 * h, 0.0, 100.0)
 a.thirst = clampf(float(a.thirst) + 8.0 * h, 0.0, 100.0)
 a.fatigue = clampf(float(a.fatigue) + 5.0 * h, 0.0, 100.0)
 a.fear = maxf(0.0, float(a.fear) - 10.0 * h)
 var arrived = a.position.distance_to(a.target) <= 1.0
 if arrived:
  match a.action:
   "comer": a.hunger = maxf(5.0, float(a.hunger) - 85.0 * h)
   "beber": a.thirst = maxf(5.0, float(a.thirst) - 120.0 * h)
   "descansar":
    a.fatigue = maxf(0.0, float(a.fatigue) - 40.0 * h)
    a.energy = minf(100.0, float(a.energy) + 35.0 * h)
   "refugiar", "huir": a.fear = maxf(0.0, float(a.fear) - 30.0 * h)
   "cuidar":
    if engine.service("social") != null:
     engine.service("social").care(str(engine.service("social").db().parent_of.get(a.id, "")), a.id, maxf(0.001, 30.0 * h))
 if only_needs or a.get("controlled", false): return
 if engine.service("fauna") != null and engine.service("fauna").is_held(a.id): return
 var hour = fposmod(float(engine.state.minute) / 60.0, 24.0)
 var role: Dictionary = engine.profile.roles.get(a.role, engine.profile.roles.civil)
 var work_action = str(role.get("work_action", "trabajar"))
 var start = float(role.get("work_start",7))
 var end = float(role.get("work_end",18))
 var working = (hour>=start and hour<end) if start<=end else (hour>=start or hour<end)
 var severity = 0
 if engine.service("weather") != null:
  severity = engine.service("weather").current(a.zone).severity
 var courage = clampf(float(a.traits.get("courage", 0.5)), 0.0, 1.0)
 var diligence = clampf(float(a.traits.get("diligence", 0.5)), 0.0, 1.0)
 var options = [
  {"name": "idle", "score": 8.0, "target": a.position, "reason": "sin urgencias"},
  {"name": "beber", "score": float(a.thirst) * 1.2, "target": a.water, "reason": "sed"},
  {"name": "comer", "score": float(a.hunger) * 1.1, "target": a.food, "reason": "hambre"},
  {"name": "descansar", "score": float(a.fatigue) + (0.0 if working else 40.0), "target": a.home, "reason": "fatiga / horario"},
  {"name": work_action, "score": 38.0 + 12.0 * diligence if working else 0.0, "target": a.work, "reason": "horario del rol"},
  {"name": "refugiar", "score": float(severity) * 30.0, "target": a.home, "reason": "clima adverso"},
  {"name": "huir", "score": float(a.fear) * (1.9 - courage * 0.6), "target": a.home, "reason": "peligro recordado"}
 ]
 # Crianza y especies añaden objetivos sin requerir diálogo o escena.
 if engine.service("social") != null and engine.service("social").needs_care(a.id):
  options.append({"name": "cuidar", "score": 67.0, "target": a.home, "reason": "familia"})
 if engine.service("fauna") != null and a.role == "predator" and float(a.hunger) > 40.0 and int(a.level) <= 1:
  var prey: Dictionary = engine.service("fauna").find_prey(a.id)
  if not prey.is_empty():
   options.append({"name": "cazar", "score": 72.0, "target": prey.position, "reason": "presa cercana"})
 var adaptive = db().get("adaptive",true) and a.species=="human" and not a.get("canon",false)
 var behavior=engine.service("behavior")
 var history:Dictionary={}
 if adaptive and behavior!=null:
  history=behavior.db().habits.get(a.id,{})
 var band=str(int(float(engine.state.minute)/360.0)%4)+":"
 var permitted = adaptive and a.role!="guardian" and not a.get("fixed_duty",false) and not a.get("mission_locked",false) and a.role not in ["animal","predator"]
 if permitted and a.has("experiences") and a.fear<25 and severity<2 and a.hunger<55 and a.thirst<50 and a.fatigue<55:
  var signals=experience(a.id)
  if signals.risk>=1.35:
   var guard:Dictionary=engine.agent(str(a.get("guardian_id","")))
   if not guard.is_empty() and guard.id!=a.id and guard.role=="guardian" and guard.alive and guard.zone==a.zone and guard.position.distance_to(a.position)<=32.0:
    options.append({"name":"pedir_proteccion","score":64.0,"target":guard.position,"reason":"riesgo reciente · acudir a la guardia"})
   else:
    options.append({"name":"refugiar","score":64.0,"target":a.home,"reason":"riesgo reciente · resguardarse"})
  elif signals.risk<.3 and not working and hour>=6.0 and hour<21.0 and signals.trust>=.65 and not signals.friend.is_empty():
   var friend:Dictionary=engine.agent(signals.friend)
   if not friend.is_empty() and friend.alive and friend.zone==a.zone and a.position.distance_to(friend.position)<=8.0 and a.relations.get(friend.id,0)>0:
    options.append({"name":"reunirse","score":52.0,"target":friend.position,"reason":"confianza · ayuda reciente"})
 var best = options[0]
 var best_score = -INF
 for o in options:
  var score = float(o.score) + float(a.preferences.get(o.name, 0.0)) * 8.0 + (3.0 if a.action == o.name else 0.0)
  if permitted and not history.is_empty() and o.score>0 and (o.name==work_action or o.name=="descansar"):
   var bonus=minf(3.0,float(history.get(band+o.name,0.0))*.5)
   if bonus>0:
    score+=bonus
    if bonus>=1.0: o.reason+=" · hábito horario"
  if score > best_score:
   best = o
   best_score = score
 db().decisions += 1
 engine.decide(a.id, best.name, best.reason, best.target)

func experience(id:String)->Dictionary:
 var a:Dictionary=engine.agent(id)
 return Adaptive.read(a.get("experiences",[]),a.get("zone",""),float(engine.state.minute)/60.0)

func set_adaptive(value:bool)->void:
 db().adaptive=value

func explanation(id:String)->Dictionary:
 var a:Dictionary=engine.agent(id)
 if a.is_empty():return {}
 var r=experience(id)
 return {"action":a.action,"reason":a.reason,"target":a.target,"risk":r.risk,"trust":r.trust,"enabled":db().adaptive}

func adaptive_line(a:Dictionary,listener:String,turn:int)->String:
 if not db().adaptive or a.species!="human" or not a.has("experiences"):return ""
 var r=experience(a.id)
 if r.risk>=1.35 and a.reason.begins_with("riesgo reciente"):
  if a.action=="pedir_proteccion":
   return ["Voy a buscar a la guardia. No quiero hacer este tramo a solas.","Hablaré con la guardia antes de seguir mi ruta."][turn%2]
  if a.action=="refugiar":return ["Por ahora prefiero quedarme a cubierto.","Esperaré en casa hasta que vuelva la calma."][turn%2]
 if a.action=="reunirse" and a.reason.begins_with("confianza") and listener==r.friend and r.trust>=.65 and r.risk<.3:
  return ["Gracias por echarme una mano. ¿Caminamos juntos?","Me alegra verte de nuevo. Todavía recuerdo tu ayuda."][turn%2]
 return ""

