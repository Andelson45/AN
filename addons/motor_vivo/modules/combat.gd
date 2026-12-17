extends "../core/servicio.gd"
func setup(runtime: Node) -> void:
 super.setup(runtime); key = "combat"
 db().merge({"cooldowns": {}, "defense": {}})
func defend(id: String, fraction: float = 0.5, seconds: float = 1.0) -> bool:
 var a: Dictionary = engine.agent(id)
 if a.is_empty() or not a.alive: return false
 db().defense[id] = {"fraction": clampf(fraction, 0.0, 0.9), "until": float(engine.state.seconds) + maxf(0.0, seconds)}
 return true
func attack(attacker: String, target: String, base_damage: float = 10.0, reach: float = 2.0, cooldown: float = 0.5, witnesses: Array = []) -> Dictionary:
 var a: Dictionary = engine.agent(attacker)
 var b: Dictionary = engine.agent(target)
 if attacker == target or a.is_empty() or b.is_empty() or not a.alive or not b.alive or base_damage <= 0.0 or reach <= 0.0 or a.position.distance_to(b.position) > reach or a.energy < 3.0 or float(db().cooldowns.get(attacker, 0.0)) > float(engine.state.seconds):
  return {"success": false}
 var skill = engine.service("skills").level(attacker, "combat")
 var defense: Dictionary = db().defense.get(target, {})
 var reduction = float(defense.get("fraction", 0.0)) if float(defense.get("until", 0.0)) >= float(engine.state.seconds) else 0.0
 var extra=0.0
 for name in ["equipment","progression","status"]:
  if engine.service(name)!=null:extra+=float(engine.service(name).modifier(attacker,"damage"))
 var damage = minf(float(b.health), maxf(0.1,base_damage+extra) * (1.0 + maxf(0.0, skill - 1) * 0.1) * (1.0 - reduction))
 b.health = maxf(0.0, float(b.health) - damage)
 b.alive = b.health > 0.0
 a.energy -= 3.0
 db().cooldowns[attacker] = float(engine.state.seconds) + maxf(0.05, cooldown)
 engine.service("skills").award(attacker, "combat", 3.0)
 var seen = witnesses.duplicate()
 if not target in seen: seen.append(target)
 engine.publish("attack", attacker, a.zone, seen, {"target": target, "damage": damage, "description": "Un ataque en " + a.zone})
 if not b.alive: engine.publish("defeat", attacker, a.zone, witnesses, {"target": target})
 return {"success": true, "damage": damage, "defeated": not b.alive}
