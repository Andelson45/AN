extends "../core/servicio.gd"
const Grammar=preload("../core/grammar.gd")
## Generador combinatorio offline. Las memorias privadas y canon no se inventan.
func setup(runtime: Node) -> void:
 super.setup(runtime)
 key = "dialogue"
 db().merge({"turns":{},"unlocked_lore":{},"approved":[]})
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
 var raw=_choose(kind,turn)
 var grammar_config:Dictionary=engine.profile.get("grammar",{})
 if engine.profile.language=="es" or grammar_config.has(kind):
  if turn%2==1:
   var composed=Grammar.compose(kind,turn,grammar_config,"reserved" if float(a.traits.get("sociability",.5))<.25 else "neutral")
   if composed!="":raw=composed
 if topic=="rutina" and engine.profile.language=="es":
  var local_line=engine.service("mind").adaptive_line(a,listener,turn)
  if not local_line.is_empty():raw=local_line
 var text = _render(raw, values)
 if text.is_empty(): text = _render(_choose("desconocido", turn), values)
 if text.is_empty(): text = "…"
 var out = {"speaker": speaker, "listener": listener, "intent": kind, "text": text, "fact_id": fact, "source": "local_templates"}
 engine.dialogue_generated.emit(out.duplicate(true))
 return out

func unlock_lore(flag:String)->void:db().unlocked_lore[flag]=true
func speak_lore(speaker:String,fact_id:String,listener:String="")->Dictionary:
 var a:Dictionary=engine.agent(speaker)
 if a.is_empty() or not a.alive:return {}
 var fact:Dictionary=engine.profile.lore.get("facts",{}).get(fact_id,{})
 if fact.is_empty():return speak(speaker,listener,"desconocido")
 for flag in fact.get("requires",[]):
  if not db().unlocked_lore.get(flag,false):return speak(speaker,listener,"desconocido")
 if not fact.get("public",false) and not fact_id in a.get("known_lore",[]):return speak(speaker,listener,"desconocido")
 var t=_render(str(fact.get("text","")),{})
 if t.is_empty():return speak(speaker,listener,"desconocido")
 var out={"speaker":speaker,"listener":listener,"intent":"lore","text":t,"lore_id":fact_id,"fact_id":-1,"source":"approved_lore"}
 engine.dialogue_generated.emit(out.duplicate(true));return out
# Candidates for a local model to select; no generated text accepted unchecked.
func candidate_lines(speaker:String,listener:String,topic:String,event_id:int=-1,count:int=4)->Array:
 var res=[]
 for i in range(clampi(count,1,6)):
  var a=speak(speaker,listener,topic,event_id)
  if not a.is_empty() and not res.any(func(x):return x.text==a.text):res.append(a)
 return res

