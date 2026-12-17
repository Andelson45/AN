extends "../core/servicio.gd"
## Cronología de señales; el juego conecta cámaras, música, animaciones, etc.
signal cue(track: String, command: String, payload: Dictionary)
signal finished(track: String)
func setup(runtime: Node) -> void:
 super.setup(runtime); key = "timeline"
 db().merge({"playing": {}, "tracks": {}})
func register(id: String, cues: Array) -> bool:
 if id.is_empty() or cues.is_empty(): return false
 for c in cues:
  if not c is Dictionary or not c.has("at") or not c.has("command") or float(c.at) < 0.0: return false
 var sorted = cues.duplicate(true)
 sorted.sort_custom(func(a, b): return float(a.at) < float(b.at))
 db().tracks[id] = sorted
 return true
func play(id: String) -> bool:
 if not db().tracks.has(id) or db().playing.has(id): return false
 db().playing[id] = {"start": engine.state.seconds, "index": 0}
 return true
func tick(_dt: float) -> void:
 for id in db().playing.keys():
  if not db().tracks.has(id):
   db().playing.erase(id); continue
  var p: Dictionary = db().playing[id]
  var arr: Array = db().tracks[id]
  var n = 0
  while p.index < arr.size() and engine.state.seconds - p.start >= float(arr[p.index].at) and n < 8:
   var item: Dictionary = arr[p.index]
   p.index += 1; n += 1
   cue.emit(id, str(item.command), item.get("payload", {}).duplicate(true))
  if p.index >= arr.size():
   db().playing.erase(id)
   finished.emit(id)
