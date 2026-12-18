# API base de Motor Vivo · Edición 1.2

El singleton MotorVivo es un Node. También se puede instanciar core/motor.gd en un laboratorio aislado. Los métodos de los servicios se acceden por service("nombre"). Los perfiles y consultas retornan copias salvo agent() y data(), que son referencias internas de uso avanzado: no modificarlas en producción sin un contrato. Algunas operaciones devuelven bool, otras Dictionary.

## Núcleo
- make_profile(preset): rpg, plataformas, supervivencia, ciudad, aventura, estrategia, carreras, puzles, sandbox, minimo. Selecciones de módulos, no géneros de juegos completos.
- configure(profile): reinicializa todo. load_profile(path): lee JSON; ambos devuelven bool.
- register_agent(id, attributes); consult(id); move_agent(id, Vector3); set_interest([Vector3]).
- publish(kind, actor, zone, witnesses, details): evento con ID incremental; solo los testigos indicados lo recuerdan. details.private evita difusión por conversación.
- decide(id, action, reason, target): objetivo semántico + posición.
- snapshot(), restore_snapshot(payload), save_game(slot), load_game(slot). Guardado versionado por perfil, temp y respaldo. Ranuras restringidas a letras, números, guion y guion bajo.
- metrics(): cantidad de agentes y LOD, CPU del último paso, memoria estática reportada por Godot, FPS reportado por el motor. En modo headless no mide render.
- señales event_published, decision_changed, action_completed, profile_changed, dialogue_generated, save_finished.
- running=false para simulación manual; advance(real_seconds) procesa como máximo 2 segundos por llamada.

## Inteligencia / mundo / narrativa
```gdscript
var mind = MotorVivo.service("mind")
var e = MotorVivo.publish("aid", "player", "pueblo", ["ana"], {
    "description": "El viajero reparó el puente"
})
mind.share("ana", "vecino", e.id) # mismo lugar y próximos
mind.learn("ana", "trabajar", 0.8)
var habla = MotorVivo.service("dialogue").speak("ana", "player", "recuerdo", e.id)
print(habla.text)
```
- mind.update_agent(): utilidad con horario, hambre, sed, peligro, fatiga y clima; personalizar profile.roles y traits. mind.plan(start,goal,actions,limit) busca un plan de bits, independiente del decisor de utilidad.
- dialogue.speak(speaker,listener,topic,event_id) soporta plantillas de saludo, rutina, clima, recuerdo y otros intents presentes en profile.dialogue; devuelve texto/fact_id/source, no genera con LLM. El perfil incluye términos de exclusión.
- social.add_household(id,guardians,zone,allow_births); plan_birth(id); adopt(household,child); age(id); stage(id); care(); faction(); join_faction(); reputation(); report_crime(). year_days, gestation_days, population_cap y auto_births son configurables.
- weather.add_region(id,biome); current(id); override_weather(id,kind). Tipos clear,rain,storm,wind,snow,blizzard,fog; "" vuelve a semilla.
- world.chunk(Vector2i), chunk_coordinate(Vector3), set_delta(id,change), add_resource(id,position,item,amount,tool,owner), resource(id), take_resource(id,resource,amount,allow_theft,witnesses). Las semillas reproducen descriptores, no geometría, y las modificaciones se guardan.

## Acciones y progresión
```gdscript
var inv = MotorVivo.service("inventory")
inv.add("player", "axe", 1)
var world = MotorVivo.service("world")
world.add_resource("arbol_1", Vector3(1,0,0), "wood", 5, "axe")
MotorVivo.service("actions").start("player", "chop", {"resource": "arbol_1", "amount": 1})
# action_completed avisa al terminar; el resultado revalida alcance y capacidad.
```
- inventory.bag(id), count(id,item), weight(id), capacity(id), set_capacity, add, remove, transfer, craft(id,recipe).
- skills.experience(), level(), award(). Modifica profile.skills para tus umbrales.
- actions.start(id,action,params), cancel(id), busy(id). Las acciones personalizadas publican un evento; el juego debe implementar sus efectos físicos específicos. Las acciones de tala, recoger y fabricación sí modifican datos.
- combat.attack(attacker,target,base_damage,reach,cooldown,witnesses), defend(id,fraction,seconds). Valida distancia, costes y tiempo, no raycast de golpe; las escenas definen colisión/ataque visual.
- survival.track(id), shelter(id,bool), consume(id,"food"/"water"). 
- fauna.register(id,diet,owner,rideable), find_prey(predator), feed(id,caretaker), capture(id,caretaker), release, mount, dismount. La montura autoriza el vínculo, requiere controlador físico del juego.

## Impuestos y misiones
```gdscript
var e = MotorVivo.service("economy")
e.open_account("iris", 100)
e.open_account("reino", 0)
e.set_taxpayer("iris", "reino", 0.1)
# Cuando cruza tax_period_days, recauda automáticamente.
# La misma persona no tributa dos veces en el mismo período.
var q = MotorVivo.service("quests")
q.register("madera", "Una casa nueva", [{"event":"gather","match":{"item":"wood"}}], {"food":1})
q.begin("madera", "player")
# Tras publicar el evento real del jugador:
q.claim("madera")
```
- economy.balance(id), trade(buyer,seller,item,amount,price), transfer, collect(period).
- quests.register(id,title,steps,reward), begin(id,player), claim(id).
- timeline.register(id,[{"at":0.0,"command":"camera","payload":{}}]); timeline.play(id); conecta cue y finished a cámaras/diálogo/animación de tu escena.

## Adaptadores
- body_2d.gd / body_3d.gd: asignar agent_id, navigation, animated_sprite o animation_player. attach(engine,id) conecta. En 2D, configurar pixels_per_unit.
- scene_stream.gd: prefab, active_cap, scan_budget, load_per_check. attach(engine), refresh(), clear(). El prefab debe tener attach. Para recursos por tipo crear controladores/prefabs adicionales según el diseño del juego (el de esta versión usa un prefab).
- weather_2d.gd: región, particle_cap, darken. Admite CanvasModulate y partículas de dibujo ligeras.
- wind_2d.gd: asignar al pivote de molino/ramas, choose sway para vegetación. Si el actor está lejos, su escena debe estar descargada.
- weather_3d.gd: referencias al DirectionalLight3D, CPUParticles3D de lluvia/nieve, pivote de viento. El juego aporta partículas y materiales.
