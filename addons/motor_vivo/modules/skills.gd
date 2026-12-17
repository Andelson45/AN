extends "../core/servicio.gd"
func setup(runtime: Node) -> void:
 super.setup(runtime); key = "skills"
 db()["xp"] = {}
func experience(id: String, skill: String) -> float:
 return float(db().xp.get(id, {}).get(skill, 0.0))
func level(id: String, skill: String) -> int:
 if not engine.profile.skills.has(skill): return 0
 var result = 1
 for threshold in engine.profile.skills[skill]:
  if experience(id, skill) >= float(threshold): result += 1
 return result
func award(id: String, skill: String, points: float) -> bool:
 if not engine.profile.skills.has(skill) or points <= 0.0 or not is_finite(points): return false
 if not db().xp.has(id): db().xp[id] = {}
 var before = level(id, skill)
 db().xp[id][skill] = minf(100000000.0, experience(id, skill) + points)
 var after = level(id, skill)
 if after > before: engine.publish("skill_level", id, str(engine.agent(id).get("zone", "")), [id], {"skill": skill, "level": after})
 return true
