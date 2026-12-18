extends Node
## Autoridad de simulación independiente de escenas. Cargar solo los módulos elegidos.
signal event_published(event: Dictionary)
signal decision_changed(id: String, action: String, reason: String)
signal action_completed(id: String, action: String, result: Dictionary)
signal profile_changed(profile: Dictionary)
signal dialogue_generated(context: Dictionary)
signal save_finished(slot: String, error: int)

const Profiles = preload("perfiles.gd")
const PATH = "res://addons/motor_vivo/modules/"
const REQUIRED = {"social": ["mind"], "dialogue": ["mind"], "actions": ["inventory", "skills"], "combat": ["skills"], "economy": ["inventory"], "fauna": ["mind"], "survival": ["mind", "inventory"], "behavior":["mind"], "interactions":["inventory"], "progression":["skills"], "equipment":["inventory"], "status":[], "factions":["social","economy","quests"], "transport":["world"], "puzzles":["inventory"], "encounters":["mind"], "terrain":["world"], "production":["inventory","economy"], "ecosystem":["fauna","world","weather"], "campo":["inventory","skills","fauna","weather"], "creatures":["mind","fauna","weather","combat"]}
var profile: Dictionary = {}
var modules: Dictionary = {}
var state: Dictionary = {}
var running = true
var interest: Array[Vector3] = []
var _agent_ids: Array[String] = []
var _cursor = 0
var _accumulator = 0.0
var _started = false
var _last_metrics = {"updates": 0, "step_ms": 0.0, "active": 0}
var _counts = [0, 0, 0, 0]
var _bodies = {}
var _last_autosave = 0.0
var _auto_index = 0
var _module_defaults:Dictionary={}

func _ready() -> void:
 if not _started:
  configure(Profiles.create("minimo"))

func load_profile(path: String = "res://motor_vivo_profile.json") -> bool:
 var f = FileAccess.open(path, FileAccess.READ)
 if f == null: return false
 var decoded = JSON.parse_string(f.get_as_text())
 f.close()
 if not decoded is Dictionary: return false
 return configure(decoded)

func make_profile(preset: String = "rpg") -> Dictionary:
 return Profiles.create(preset)

func configure(input: Dictionary) -> bool:
 var next = Profiles.merge(input)
 var enabled = next.get("modules", [])
 if not enabled is Array:
  return false
 for name in enabled:
  if not name in Profiles.MODULOS:
   return false
 if not next.get("simulation") is Dictionary or not next.get("roles") is Dictionary:
  return false
 var selected: Array = enabled.duplicate()
 var j = 0
 while j < selected.size():
  for dep in REQUIRED.get(selected[j], []):
   if not dep in selected:
    selected.append(dep)
  j += 1
 var loaded = {}
 for name in Profiles.MODULOS:
  if name in selected:
   var script = load(PATH + name + ".gd")
   if script == null or not script.can_instantiate():
    push_error("No se pudo cargar módulo " + name)
    return false
   loaded[name] = script.new()
 profile = next
 profile.modules = selected
 profile.simulation.step_seconds = clampf(float(profile.simulation.step_seconds), 0.05, 2.0)
 profile.simulation.minutes_per_second = clampf(float(profile.simulation.minutes_per_second), 0.01, 240.0)
 profile.simulation.updates_per_step = clampi(int(profile.simulation.updates_per_step), 1, 4096)
 profile.simulation.agent_cap = clampi(int(profile.simulation.agent_cap), 1, 50000)
 profile.simulation.memory_limit = clampi(int(profile.simulation.memory_limit), 1, 128)
 profile.simulation.event_limit = clampi(int(profile.simulation.event_limit), 1, 1024)
 if not profile.simulation.intervals is Array or profile.simulation.intervals.size() != 4:
  profile.simulation.intervals = [0.8, 2.0, 12.0, 45.0]
 profile.simulation.near = maxf(1.0, float(profile.simulation.near))
 profile.simulation.warm = maxf(profile.simulation.near + 1.0, float(profile.simulation.warm))
 profile.simulation.remote = maxf(profile.simulation.warm + 1.0, float(profile.simulation.remote))
 modules = loaded
 state = {"schema": 1, "minute": 480.0, "seconds": 0.0, "event_id": 0, "events": [], "agents": {}, "data": {}}
 _agent_ids.clear()
 _bodies.clear()
 interest.clear()
 _counts = [0, 0, 0, 0]
 _cursor = 0
 _accumulator = 0.0
 _last_autosave = 0.0
 for name in modules:
  state.data[name] = {}
  modules[name].setup(self)
 _module_defaults=state.data.duplicate(true)
 _started = true
 profile_changed.emit(profile.duplicate(true))
 return true

func service(name: String):
 return modules.get(name)

func data(name: String) -> Dictionary:
 return state.data.get(name, {})

func register_agent(id: String, attributes: Dictionary = {}) -> bool:
 if id.is_empty() or state.agents.has(id) or _agent_ids.size() >= int(profile.simulation.agent_cap):
  return false
 var a = {"id": id, "name": id, "role": "civil", "profession": "", "species": "human", "zone": "default", "position": Vector3.ZERO, "target": Vector3.ZERO, "home": Vector3.ZERO, "work": Vector3.ZERO, "water": Vector3.ZERO, "food": Vector3.ZERO, "speed": 2.0, "age_days": 25 * int(profile.year_days), "canon": false, "health": 100.0, "energy": 100.0, "hunger": 10.0, "thirst": 8.0, "fatigue": 5.0, "fear": 0.0, "traits": {"courage": 0.5, "sociability": 0.5, "diligence": 0.6}, "action": "idle", "reason": "", "memory": [], "preferences": {}, "relations": {}, "last_minute": float(state.minute), "next_minute": float(state.minute), "level": 3, "alive": true}
 a.merge(attributes.duplicate(true), true)
 a.id = id
 for key in ["position", "target", "home", "work", "water", "food"]:
  if not a[key] is Vector3:
   return false
 a.target = a.position
 a.last_minute = float(state.minute)
 a.next_minute = float(state.minute)
 a.level = 3
 a.health = clampf(float(a.health), 0.0, 100.0)
 a.energy = clampf(float(a.energy), 0.0, 100.0)
 a.alive = a.health > 0.0
 state.agents[id] = a
 _agent_ids.append(id)
 _counts[3] += 1
 return true

func agent(id: String) -> Dictionary:
 return state.agents.get(id, {})

func consult(id: String) -> Dictionary:
 return agent(id).duplicate(true)

func move_agent(id: String, pos: Vector3) -> bool:
 var a = agent(id)
 if a.is_empty():
  return false
 a.position = pos
 return true

func bind_body(id: String, body: Node) -> bool:
 if agent(id).is_empty() or not is_instance_valid(body):
  return false
 _bodies[id] = weakref(body)
 return true

func unbind_body(id: String, body: Node) -> void:
 if _bodies.has(id) and _bodies[id].get_ref() == body:
  _bodies.erase(id)

func has_body(id: String) -> bool:
 if not _bodies.has(id):
  return false
 if not is_instance_valid(_bodies[id].get_ref()):
  _bodies.erase(id)
  return false
 return true

func set_interest(points: Array) -> void:
 interest.clear()
 for point in points:
  if point is Vector3: interest.append(point)

func lod(pos: Vector3) -> int:
 var distance = INF
 for point in interest:
  distance = minf(distance, pos.distance_to(point))
 if distance <= float(profile.simulation.near):
  return 0
 if distance <= float(profile.simulation.warm):
  return 1
 if distance <= float(profile.simulation.remote):
  return 2
 return 3

func publish(kind: String, actor: String = "", zone: String = "", witnesses: Array = [], details: Dictionary = {}) -> Dictionary:
 state.event_id += 1
 var event = {"id": int(state.event_id), "kind": kind, "actor": actor, "zone": zone, "minute": float(state.minute), "details": details.duplicate(true)}
 state.events.append(event)
 while state.events.size() > int(profile.simulation.event_limit):
  state.events.pop_front()
 if service("mind") != null:
  for id in witnesses:
   service("mind").remember(str(id), event, "direct")
 if service("quests") != null:
  service("quests").on_event(event)
 if service("behavior") != null: service("behavior").on_event(event)
 if service("audio") != null: service("audio").on_event(event)
 event_published.emit(event.duplicate(true))
 return event.duplicate(true)

func decide(id: String, action: String, reason: String, target: Vector3) -> void:
 var a = agent(id)
 if a.is_empty():
  return
 var changed = a.action != action or a.reason != reason
 a.action = action
 a.reason = reason
 a.target = target
 if changed:
  decision_changed.emit(id, action, reason)

func _process(delta: float) -> void:
 if not running or not _started:
  return
 _accumulator = minf(_accumulator + delta, float(profile.simulation.step_seconds) * 4.0)
 var count = 0
 while _accumulator >= float(profile.simulation.step_seconds) and count < 4:
  var step = float(profile.simulation.step_seconds)
  _accumulator -= step
  advance(step)
  count += 1
 var auto: Dictionary = profile.get("autosave", {})
 if auto.get("enabled", false) and float(state.seconds) - _last_autosave >= maxf(10.0, float(auto.get("seconds", 120.0))):
  _last_autosave = float(state.seconds)
  var base = str(auto.get("slot", "auto"))
  var rotate = clampi(int(auto.get("rotate", 1)),1,3)
  var slot = base if rotate==1 else base + "_" + str(_auto_index % rotate)
  _auto_index += 1
  save_finished.emit(slot, save_game(slot))

func advance(real_seconds: float) -> void:
 if not _started or real_seconds <= 0.0:
  return
 var start = Time.get_ticks_usec()
 var dt = minf(real_seconds, 2.0)
 state.seconds += dt
 state.minute += dt * float(profile.simulation.minutes_per_second)
 for name in modules:
  modules[name].tick(dt)
 var updates = 0
 var budget = mini(_agent_ids.size(), int(profile.simulation.updates_per_step))
 for i in range(budget):
  if _agent_ids.is_empty():
   break
  _cursor %= _agent_ids.size()
  var id = _agent_ids[_cursor]
  _cursor += 1
  var a: Dictionary = agent(id)
  if a.is_empty() or not a.alive:
   continue
  var level = lod(a.position)
  var old_level = clampi(int(a.level), 0, 3)
  if level != old_level:
   _counts[old_level] = maxi(0, _counts[old_level] - 1)
   _counts[level] += 1
   a.level = level
   a.next_minute = minf(float(a.next_minute), float(state.minute))
  if float(state.minute) + 0.00001 < float(a.next_minute):
   continue
  var elapsed = maxf(0.0, float(state.minute) - float(a.last_minute))
  a.last_minute = state.minute
  a.next_minute = float(state.minute) + maxf(0.05, float(profile.simulation.intervals[level]))
  if service("transport")==null or not service("transport").in_transit(id):
   var managed = service("creatures")!=null and service("creatures").manages(id)
   if service("mind") != null: service("mind").update_agent(a, elapsed,managed)
   if service("behavior") != null and not managed: service("behavior").evaluate(a,elapsed)
   if managed: service("creatures").evaluate_agent(a,elapsed)
  if service("social") != null: service("social").encounter(a)
  # Sin representación activa, actualizar posición lógica; no instanciar nodos.
  if not a.get("controlled", false) and (service("fauna") == null or not service("fauna").is_held(id)) and (service("transport") == null or not service("transport").in_transit(id)) and (level != 0 or not has_body(id)):
   a.position = a.position.move_toward(a.target, maxf(0.0, float(a.speed)) * elapsed / float(profile.simulation.minutes_per_second))
  updates += 1
 _last_metrics = {"updates": updates, "step_ms": (Time.get_ticks_usec() - start) / 1000.0, "active": _counts[0]}

func metrics() -> Dictionary:
 var d = _last_metrics.duplicate()
 d.agents = _agent_ids.size()
 d.lod = _counts.duplicate()
 d.modules = modules.keys()
 d.minute = float(state.minute)
 d.static_memory = Performance.get_monitor(Performance.MEMORY_STATIC)
 d.fps = Engine.get_frames_per_second()
 return d

func snapshot() -> Dictionary:
 return {"format": "motor_vivo", "schema": 1, "profile_id": profile.id, "modules": profile.modules.duplicate(), "state": state.duplicate(true)}

func restore_snapshot(payload: Dictionary) -> bool:
 if payload.get("format") != "motor_vivo" or int(payload.get("schema", 0)) != 1 or payload.get("profile_id") != profile.id or not payload.get("state") is Dictionary:
  return false
 var s: Dictionary = payload.state
 if not s.get("agents") is Dictionary or not s.get("data") is Dictionary or not s.get("events") is Array or not s.has("minute") or not s.has("seconds") or not s.has("event_id"):
  return false
 if s.agents.size() > int(profile.simulation.agent_cap) or not payload.get("modules") is Array:
  return false
 for name in payload.modules:
  if name in modules and not s.data.get(name) is Dictionary:return false
 for name in modules:
  if s.data.has(name) and not s.data[name] is Dictionary:return false
 for id in s.agents:
  var a = s.agents[id]
  if not id is String or not a is Dictionary or not a.get("position") is Vector3 or not a.get("target") is Vector3 or not a.has_all(["id", "level", "alive", "last_minute", "next_minute", "speed", "memory", "relations", "preferences", "health", "energy", "hunger", "thirst", "fatigue", "fear", "action", "role", "home", "food", "water", "work"]):
   return false
 state = s.duplicate(true)
 for name in modules:
  var defaults:Dictionary=_module_defaults.get(name,{}).duplicate(true)
  defaults.merge(state.data.get(name,{}),true)
  state.data[name]=defaults
 _agent_ids.clear()
 _counts = [0, 0, 0, 0]
 for id in state.agents:
  _agent_ids.append(id)
  _counts[clampi(int(state.agents[id].level), 0, 3)] += 1
 _cursor = 0
 _last_autosave = float(state.seconds)
 for name in modules:
  modules[name].after_restore()
 return true

func _slot_path(slot: String) -> String:
 if slot.is_empty() or slot.length() > 50:
  return ""
 for c in slot:
  if not c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-":
   return ""
 return "user://motor_vivo_" + slot + ".sav"

func save_game(slot: String = "auto") -> Error:
 var path = _slot_path(slot)
 if path.is_empty():
  return ERR_INVALID_PARAMETER
 var f = FileAccess.open(path + ".tmp", FileAccess.WRITE)
 if f == null:
  return FileAccess.get_open_error()
 var binary = var_to_bytes(snapshot())
 var h = HashingContext.new()
 h.start(HashingContext.HASH_SHA256); h.update(binary)
 f.store_var({"magic":"MVU2","hash":h.finish(),"payload":binary}, false)
 f.flush()
 var err = f.get_error()
 f.close()
 if err != OK:
  return err
 var absolute = ProjectSettings.globalize_path(path)
 if FileAccess.file_exists(path):
  var backup = DirAccess.copy_absolute(absolute, absolute + ".bak")
  if backup != OK:
   return backup
 return DirAccess.rename_absolute(absolute + ".tmp", absolute)

func load_game(slot: String = "auto") -> bool:
 var path = _slot_path(slot)
 if path.is_empty():
  return false
 for candidate in [path, path + ".bak"]:
  var f = FileAccess.open(candidate, FileAccess.READ)
  if f != null:
   var value = f.get_var(false)
   f.close()
   if value is Dictionary:
    if value.get("magic")=="MVU2":
     if not value.get("payload") is PackedByteArray or not value.get("hash") is PackedByteArray:continue
     var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(value.payload)
     if h.finish()!=value.hash:continue
     value=bytes_to_var(value.payload)
    if value is Dictionary and restore_snapshot(value):return true
 return false

func load_latest_auto(base: String = "auto") -> bool:
 var newest: Array = []
 for slot in [base,base+"_0",base+"_1",base+"_2"]:
  var path = _slot_path(slot)
  if path != "" and FileAccess.file_exists(path):newest.append({"slot":slot,"time":FileAccess.get_modified_time(path)})
 newest.sort_custom(func(a,b):return a.time>b.time)
 for x in newest:
  if load_game(x.slot):return true
 return false
