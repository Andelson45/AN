extends "../core/servicio.gd"
func setup(runtime: Node) -> void:
 super.setup(runtime); key = "quests"
 db().merge({"entries": {}, "claims": {}})
func register(id: String, title: String, steps: Array, reward: Dictionary = {}) -> bool:
 if id.is_empty() or db().entries.has(id) or steps.is_empty(): return false
 for step in steps:
  if not step is Dictionary or not step.has("event"): return false
 db().entries[id] = {"title": title, "steps": steps.duplicate(true), "reward": reward.duplicate(true), "player": "", "index": 0, "status": "available", "last_event": -1}
 return true
func begin(id: String, player: String) -> bool:
 var q: Dictionary = db().entries.get(id, {})
 if q.is_empty() or q.status != "available" or engine.agent(player).is_empty(): return false
 q.player = player; q.status = "active"
 return true
func on_event(event: Dictionary) -> void:
 for id in db().entries:
  var q: Dictionary = db().entries[id]
  if q.status != "active" or event.id <= q.last_event or event.actor != q.player: continue
  var step: Dictionary = q.steps[q.index]
  if step.event != event.kind: continue
  var match_all = true
  for k in step.get("match", {}):
   if event.details.get(k) != step.match[k]:
    match_all = false; break
  if not match_all: continue
  q.index += 1; q.last_event = event.id
  if q.index >= q.steps.size(): q.status = "complete"
func claim(id: String) -> bool:
 var q: Dictionary = db().entries.get(id, {})
 if q.is_empty() or q.status != "complete" or db().claims.has(id): return false
 var inv = engine.service("inventory")
 if not q.reward.is_empty() and inv == null: return false
 var before = {}
 if inv != null:
  before = inv.bag(q.player).duplicate(true)
  for item in q.reward:
   if not inv.add(q.player, item, int(q.reward[item])):
    inv.db().bags[q.player] = before
    return false
 q.status = "claimed"; db().claims[id] = true
 return true
