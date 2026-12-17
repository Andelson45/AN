extends "../core/servicio.gd"
## Generador combinatorio offline. Las memorias privadas y canon no se inventan.
func setup(runtime: Node) -> void:
 super.setup(runtime)
 key = "dialogue"
 db()["turns"] = {}
func _choose(intent: String, turn: int) -> String:
 var options = engine.profile.dialogue.get(intent, [])
 if not options is Array or options.is_empty():
  return ""
 return str(options[posmod(turn, options.size())])
func _render(line: String, values: Dictionary) -> String:
 var s = line
 for k in values:
  s = s.replace("{" + str(k) + "}", str(values[k]))
 if s.contains("{") or s.contains("}"):
  return ""
 for term in engine.profile.lore.get("forbidden_terms", []):
  if not str(term).is_empty() and s.to_lower().contains(str(term).to_lower()):
   return ""
 return s.substr(0, 500)
func speak(speaker: String, listener: String = "", topic: String = "saludo", event_id: int = -1) -> Dictionary:
 var a: Dictionary = engine.agent(speaker)
 if a.is_empty() or not a.alive:
  return {}
 var other: Dictionary = engine.agent(listener)
 var turn = int(db().turns.get(speaker, 0))
 db().turns[speaker] = turn + 1
 var values = {"nombre": a.name, "oyente": other.get("name", "viajero"), "oficio": a.get("profession", a.role), "lugar": a.zone, "clima": "estable", "hecho": "", "fuente": ""}
 var kind = topic
 var fact = -1
 if engine.service("weather") != null:
  var w: Dictionary = engine.service("weather").current(a.zone)
  values.clima = {"clear": "despejado", "wind": "ventoso", "rain": "lluvioso", "storm": "tormentoso", "snow": "nevado", "blizzard": "en ventisca", "fog": "brumoso"}.get(w.kind, "variable")
 if topic == "rutina": kind = a.action
 if topic == "recuerdo":
  kind = "desconocido"
  for m in a.memory:
   if (event_id == -1 or m.id == event_id) and not m.details.get("private", false):
    kind = "recuerdo_directo" if m.source == "direct" else "recuerdo_indirecto"
    values.hecho = str(m.details.get("description", m.kind))
    values.fuente = str(engine.agent(m.source).get("name", m.source))
    fact = m.id
    break
 if a.species != "human" and not a.get("can_speak", false):
  kind = "animal"
  fact = -1
 var text = _render(_choose(kind, turn), values)
 if text.is_empty(): text = _render(_choose("desconocido", turn), values)
 if text.is_empty(): text = "…"
 var out = {"speaker": speaker, "listener": listener, "intent": kind, "text": text, "fact_id": fact, "source": "local_templates"}
 engine.dialogue_generated.emit(out.duplicate(true))
 return out
