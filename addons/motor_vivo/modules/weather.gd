extends "../core/servicio.gd"
## Clima regional determinista, sin partículas ni luz asignadas por el núcleo.
func setup(runtime: Node) -> void:
 super.setup(runtime)
 key = "weather"
 db()["regions"] = {}
func add_region(id: String, biome: String = "temperate") -> void:
 db().regions[id] = {"biome": biome, "override": ""}
func override_weather(id: String, weather: String = "") -> bool:
 if not weather in ["", "clear", "rain", "storm", "wind", "snow", "blizzard", "fog"]:
  return false
 if not db().regions.has(id):
  add_region(id)
 db().regions[id].override = weather
 return true
func current(id: String = "default") -> Dictionary:
 var region: Dictionary = db().regions.get(id, {"biome": "temperate", "override": ""})
 var day = int(floor(float(engine.state.minute) / 1440.0))
 var hour = fposmod(float(engine.state.minute) / 60.0, 24.0)
 var season = int(day / maxi(1, int(engine.profile.season_days))) % 4
 var block = int(floor(float(engine.state.minute) / 360.0))
 var rng = RandomNumberGenerator.new()
 rng.seed = hash([int(engine.profile.seed), id, block])
 var roll = rng.randf()
 var cold = region.biome == "cold" or (region.biome != "desert" and season == 3)
 var kind = "clear"
 if roll < 0.08: kind = "blizzard" if cold else "storm"
 elif roll < 0.26: kind = "snow" if cold else "rain"
 elif roll < 0.43: kind = "wind"
 elif roll < 0.52: kind = "fog"
 if region.override != "": kind = region.override
 var severity = {"clear": 0, "rain": 1, "snow": 1, "fog": 1, "wind": 1, "storm": 3, "blizzard": 3}[kind]
 var light = clampf(sin((hour - 6.0) * PI / 12.0), 0.12, 1.0)
 return {"kind": kind, "hour": hour, "day": day, "season": season, "severity": severity, "daylight": light, "wind": rng.randf_range(0.0, 0.4) + float(severity) * 0.2, "direction": rng.randf_range(0.0, TAU), "temperature": (1.0 if cold else 20.0) + 8.0 * light - severity * 2.0}
