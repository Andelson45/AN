extends RefCounted
## Datos del videojuego. El núcleo no sabe qué género o personajes está simulando.

const BASE_MODULES = ["mind", "social", "weather", "world", "dialogue", "inventory", "skills", "actions", "combat", "economy", "quests", "fauna", "survival", "timeline", "scheduler", "behavior", "interactions", "progression", "equipment", "status", "factions", "transport", "puzzles", "encounters", "terrain", "localization", "audio", "performance", "production", "ecosystem"]
const MODULOS = BASE_MODULES + ["campo","creatures"]
const PRESETS = {
 "rpg": BASE_MODULES, "sandbox": BASE_MODULES,
 "granja": ["mind","social","weather","world","inventory","skills","fauna","campo","creatures","combat","dialogue","behavior","performance"],
 "plataformas": ["mind","inventory","skills","actions","combat","quests","timeline","scheduler","behavior","progression","status","puzzles","encounters","localization","audio","performance"],
 "fantasia": BASE_MODULES + ["creatures"],
 "supervivencia": ["mind","weather","world","inventory","skills","actions","combat","fauna","survival","scheduler","behavior","interactions","equipment","status","terrain","production","ecosystem","audio","performance"],
 "ciudad": ["mind","social","weather","world","dialogue","inventory","economy","quests","scheduler","behavior","interactions","factions","transport","terrain","localization","production","performance"],
 "aventura": ["mind","world","dialogue","inventory","actions","quests","timeline","scheduler","interactions","puzzles","terrain","localization","audio","performance"],
 "estrategia": ["mind","social","world","inventory","actions","combat","economy","scheduler","behavior","factions","transport","production","encounters","performance"],
 "carreras": ["actions","skills","inventory","timeline","scheduler","transport","audio","performance"],
 "puzles": ["actions","inventory","quests","timeline","puzzles","scheduler","audio","localization"],
 "minimo": []
}

static func create(preset: String = "rpg") -> Dictionary:
 var p = {
  "version": 1, "id": "universo_" + preset, "preset": preset, "dimension": "2d",
  "modules": PRESETS.get(preset, []).duplicate(),
  "simulation": {"step_seconds": 0.2, "minutes_per_second": 4.0, "updates_per_step": 32, "agent_cap": 4096, "near": 28.0, "warm": 64.0, "remote": 128.0, "intervals": [0.8, 2.0, 12.0, 45.0], "event_limit": 128, "memory_limit": 24, "auto_rumors": true},
  "autosave": {"enabled": false, "seconds": 120.0, "slot": "auto", "rotate": 3},
  "seed": 34193, "year_days": 32, "season_days": 8, "gestation_days": 24,
  "language": "es", "lore": {"setting": "mundo original", "places": {}, "public_facts": [], "forbidden_terms": []},
  "dialogue": {
   "saludo": ["Buen día, {oyente}. Soy {nombre}.", "Saludos, {oyente}. ¿En qué te ayudo?"],
   "trabajar": ["Debo ocuparme de mi oficio: {oficio}.", "Hoy tengo trabajo en {lugar}."],
   "descansar": ["Necesito descansar un poco."], "comer": ["Tengo hambre; buscaré comida."],
   "beber": ["Necesito encontrar agua."], "refugiar": ["El tiempo empeora. Buscaré refugio."],
   "huir": ["No es seguro quedarse aquí."], "patrullar": ["Estoy vigilando esta zona."],
   "cuidar": ["Hay pequeños que necesitan cuidado."], "cazar": ["Busco alimento."],
   "viajar": ["Voy de camino a {lugar}."], "idle": ["Por ahora todo va con calma."],
   "recuerdo_directo": ["Vi un hecho: {hecho}."], "recuerdo_indirecto": ["{fuente} me contó: {hecho}. No lo vi personalmente."],
   "desconocido": ["No sé nada de eso."], "clima": ["El tiempo está {clima}."],
   "animal": ["[El animal observa y mueve la cabeza.]"]
  },
  "roles": {"civil": {"work_action": "trabajar", "work_start": 7, "work_end": 18}, "guardian": {"work_action": "patrullar", "work_start": 6, "work_end": 22}, "predator": {"work_action": "cazar", "work_start": 5, "work_end": 22}, "animal": {"work_action": "viajar", "work_start": 7, "work_end": 18}},
  "items": {"wood": {"name": "Leña", "weight": 1.0, "price": 3}, "food": {"name": "Comida", "weight": 0.5, "price": 4}, "water": {"name": "Agua", "weight": 0.7, "price": 2}, "axe": {"name": "Hacha", "weight": 2.0, "price": 12}, "plank": {"name": "Tabla", "weight": 1.1, "price": 5}},
  "skills": {"gather": [20, 60, 140, 300], "chop": [20, 60, 140, 300], "combat": [20, 60, 140, 300], "craft": [20, 60, 140, 300], "dialogue": [20, 60, 140, 300]},
  "actions": {"gather": {"seconds": 0.4, "energy": 1.0, "skill": "gather", "xp": 3.0}, "chop": {"seconds": 0.9, "energy": 7.0, "skill": "chop", "xp": 4.0, "tool": "axe"}, "craft": {"seconds": 0.6, "energy": 2.0, "skill": "craft", "xp": 5.0}, "interact": {"seconds": 0.15, "energy": 0.0}, "jump":{"seconds":0.3,"energy":2.0},"dodge":{"seconds":0.3,"energy":4.0},"swim":{"seconds":0.5,"energy":2.0},"climb":{"seconds":0.7,"energy":3.0},"push":{"seconds":0.4,"energy":3.0},"use":{"seconds":0.2,"energy":0.0}},
  "recipes": {"plank": {"inputs": {"wood": 2}, "output": {"plank": 1}}},
  "tax_period_days": 7, "tax_rate": 0.05, "chunk_size": 32, "chunk_cache": 16,
  "generation_version": 1, "terrain_samples": 16, "terrain_cache": 8, "quality": "balanced", "population_cap": 4096, "max_children": 3, "auto_births": true, "birth_interval_days": 90
 }
 return p

static func merge(input: Dictionary) -> Dictionary:
 var result = create(str(input.get("preset", "rpg")))
 for key in input:
  if input[key] is Dictionary and result.get(key) is Dictionary:
   result[key].merge(input[key], true)
  else:
   result[key] = input[key]
 return result.duplicate(true)
