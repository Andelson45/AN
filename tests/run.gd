extends SceneTree
const Motor = preload("../addons/motor_vivo/core/motor.gd")
const Body2D = preload("../addons/motor_vivo/adapters/body_2d.gd")
const Body3D = preload("../addons/motor_vivo/adapters/body_3d.gd")
const Stream = preload("../addons/motor_vivo/adapters/scene_stream.gd")
var m: Node
var failures = 0
var count = 0
func check(ok: bool, message: String) -> void:
 count += 1
 if ok: print("PASS ",message)
 else: failures += 1; push_error("FAIL " + message)
func _initialize() -> void:
 call_deferred("_test")
func _test() -> void:
 m = Motor.new(); root.add_child(m); m.running = false
 check(m.configure(m.make_profile("minimo")), "perfil mínimo")
 check(m.modules.is_empty(), "módulos apagados no instanciados")
 var p: Dictionary = m.make_profile("rpg")
 p.id = "test_rpg"; p.gestation_days = 1; p.year_days = 1; p.tax_period_days = 1
 check(m.configure(p), "perfil RPG cargado")
 if m.modules.size() != 30: check(false,"30 módulos cargados"); quit(1); return
 check(m.modules.size() == 30, "30 módulos cargados")
 var player = {"name":"Alex","position": Vector3.ZERO,"controlled":true, "age_days": 30, "zone":"Valle"}
 var npc = {"name":"Iris","position":Vector3(2,0,0),"home":Vector3(2,0,0),"work":Vector3(3,0,1),"zone":"Valle","age_days":33,"profession":"panadera"}
 check(m.register_agent("player",player) and m.register_agent("iris",npc),"registro de agentes")
 check(not m.register_agent("iris",npc),"identidad única")
 check(m.register_agent("ana",{"name":"Ana", "position":Vector3(3,0,0),"zone":"Valle","age_days":29}),"segundo adulto")
 check(m.register_agent("far",{"name":"Lejano","position":Vector3(1000,0,1000),"home":Vector3(1000,0,1000),"work":Vector3(1001,0,1000),"zone":"Norte","age_days":30}),"NPC remoto")
 check(m.register_agent("orphan",{"name":"Nara","position":Vector3(2,0,1),"zone":"Valle","age_days":5}),"menor")
 m.set_interest([Vector3.ZERO])
 m.advance(0.2)
 check(m.agent("player").level == 0 and m.agent("far").level == 3,"LOD cerca/lejos")
 var far_initial = float(m.agent("far").hunger)
 for i in 65: m.advance(0.2)
 check(m.agent("far").hunger > far_initial and m.agent("far").action != "idle","IA remota continúa")
 var mind = m.service("mind"); var event: Dictionary = m.publish("aid","player","Valle",["iris"],{"description":"El viajero ayudó al pueblo."})
 check(m.service("dialogue").speak("iris","player","recuerdo",event.id).fact_id==event.id,"diálogo con testimonio")
 check(m.service("dialogue").speak("far","player","recuerdo",event.id).fact_id==-1,"NPC no inventa testimonio")
 check(mind.share("iris","ana",event.id),"rumor cercano")
 check(m.service("dialogue").speak("ana","player","recuerdo",event.id).intent=="recuerdo_indirecto","origen de rumor conservado")
 check(not mind.share("iris","far",event.id),"rumor no telepático")
 check(mind.learn("iris","trabajar",1.0) and m.agent("iris").preferences.trabajar > 0.0,"aprendizaje local")
 check(mind.plan(0,3,[{"nombre":"llave","requiere":0,"agrega":1,"coste":1},{"nombre":"abrir","requiere":1,"agrega":2,"coste":1}])==["llave","abrir"],"planificador previo recuperado")
 var weather = m.service("weather")
 weather.add_region("Valle"); weather.override_weather("Valle","storm")
 check(weather.current("Valle").severity==3,"clima regional")
 m.advance(1.0)
 check(m.agent("iris").action in ["refugiar", "huir"],"NPC reacciona a tormenta")
 weather.override_weather("Valle","clear")
 var family = m.service("social")
 check(family.add_household("family",["iris","ana"],"Valle"),"hogar")
 check(family.adopt("family","orphan"),"adopción")
 check(family.plan_birth("family"),"gestación")
 var inv = m.service("inventory"); var world = m.service("world")
 check(inv.add("player","axe",1),"inventario")
 check(not inv.add("player","wood",1000),"peso máximo")
 check(world.add_resource("tree",Vector3(1,0,0),"wood",3,"axe"),"árbol recolectable")
 var chunk: Dictionary = world.chunk(Vector2i(1,-3))
 check(chunk==world.chunk(Vector2i(1,-3)),"semilla procedural reproducible")
 var oid: String = chunk.objects[0].id
 world.set_delta(oid,{"removed":true})
 check(world.chunk(Vector2i(1,-3)).objects.size()==chunk.objects.size()-1,"delta procedural")
 for i in range(30): world.chunk(Vector2i(i,0))
 check(world.cache.size()<=int(p.chunk_cache),"caché limitada")
 var acts = m.service("actions"); var quests = m.service("quests")
 check(quests.register("logs","Leña",[{"event":"gather","match":{"item":"wood"}}],{"food":1}) and quests.begin("logs","player"),"misión de recolección")
 check(acts.start("player","chop",{"resource":"tree","amount":2}),"tala temporizada")
 check(not acts.start("player","chop",{"resource":"tree"}),"acción simultánea bloqueada")
 for i in range(6): m.advance(0.2)
 check(inv.count("player","wood")==2 and m.service("skills").experience("player","chop")==4.0,"tala y XP válidos")
 check(quests.claim("logs") and not quests.claim("logs"),"recompensa exactamente una vez")
 check(acts.start("player","craft",{"recipe":"plank"}),"receta temporizada")
 for i in range(5): m.advance(0.2)
 check(inv.count("player","plank")==1 and inv.count("player","wood")==0,"fabricación transaccional")
 check(world.add_resource("owned",Vector3.ZERO,"food",1,"","iris"),"propiedad")
 check(not world.take_resource("player","owned"),"robo requiere permiso explícito de reglas")
 check(world.take_resource("player","owned",1,true,["ana"]),"evento de hurto y testigos")
 var ec = m.service("economy")
 check(ec.open_account("player",100) and ec.open_account("iris",100) and ec.open_account("crown",0),"cuentas")
 check(ec.set_taxpayer("iris","crown",0.1),"registro tributario")
 inv.add("iris","food",2)
 check(ec.trade("player","iris","food",1,5) and ec.balance("player")==95,"compra transaccional")
 var combat = m.service("combat")
 m.move_agent("iris",Vector3(1,0,0))
 check(combat.defend("iris",0.5,1.0),"defensa")
 var hit: Dictionary = combat.attack("player","iris",10.0,2.0)
 check(hit.success and hit.damage==5.0,"daño y defensa")
 check(not combat.attack("player","iris").success,"enfriamiento de ataque")
 check(m.register_agent("horse",{"name":"Caballo","species":"horse","position":Vector3(1,0,1),"zone":"Valle","role":"animal"}),"fauna")
 var fauna = m.service("fauna")
 check(fauna.register("horse","herbivore","player",true) and fauna.mount("horse","player"),"propiedad y montura")
 check(not fauna.mount("horse","iris") and fauna.dismount("horse","player"),"montura única")
 var surv = m.service("survival")
 check(surv.track("player") and surv.consume("player","food"),"supervivencia")
 var time = m.service("timeline")
 check(time.register("intro",[{"at":0.0,"command":"camera"},{"at":0.3,"command":"fade"}]),"cronología")
 var results = []
 time.cue.connect(func(_id,cmd,_payload):results.append(cmd))
 check(time.play("intro"),"reproducir cronología")
 m.advance(0.2); m.advance(0.2)
 check(results==["camera","fade"],"señales de cinemática")
 # Saltar el reloj del laboratorio para cruzar el día, sin esperar horas reales.
 m.state.minute = 1440.0
 m.advance(0.2)
 check(family.db().births==1 and family.age("orphan")==6,"nacimiento y envejecimiento")
 check(ec.balance("crown")==10 and ec.collect(1)==0,"impuestos efectivamente recaudados (sin doble cobro)")
 var save = m.snapshot()
 check(m.save_game("test_suite")==OK,"guardado en disco")
 m.agent("player").health = 3.0
 check(m.load_game("test_suite") and m.agent("player").health==save.state.agents.player.health,"carga de estado")
 check(ec.balance("crown")==10 and ec.collect(1)==0,"impuestos persistentes")
 check(not m.restore_snapshot({"schema":99}),"rechaza formato inválido")
 check(m.save_game("../unsafe")!=OK,"ranura validada")
 # Ambas escenas físicas usan un solo registro.
 var body2 = Body2D.new(); root.add_child(body2)
 m.move_agent("iris",Vector3(1,0,2)); check(body2.attach(m,"iris"),"adaptador 2D"); check(body2.global_position==Vector2(24,48),"proyección 2D")
 body2.free()
 var body3 = Body3D.new(); root.add_child(body3)
 check(body3.attach(m,"iris") and body3.global_position==Vector3(1,0,2),"adaptador 3D"); body3.free()
 # Verificar los adaptadores opcionales y el importador de lectura.
 for path in ["res://addons/motor_vivo/adapters/weather_2d.gd","res://addons/motor_vivo/adapters/weather_3d.gd","res://addons/motor_vivo/adapters/wind_2d.gd"]:
  var script=load(path)
  check(script!=null and script.can_instantiate(),"carga "+path.get_file())
 # La escena se crea y destruye sin perder al personaje.
 m.running=false
 m.set_interest([Vector3.ZERO]); m.advance(0.2)
 var actor=Body2D.new(); var prefab=PackedScene.new(); prefab.pack(actor); actor.free()
 var stream=Stream.new(); stream.prefab=prefab; stream.attach(m); root.add_child(stream); stream.refresh()
 check(stream.instances.size()>0,"stream crea cuerpos próximos")
 m.set_interest([Vector3(10000,0,10000)]); stream.refresh()
 check(stream.instances.is_empty() and not m.agent("iris").is_empty(),"stream libera cuerpos y conserva IA")
 stream.free()
 # Prueba de carga acotada: registros sin escenas.
 var small: Dictionary = m.make_profile("plataformas"); small.simulation.updates_per_step = 32
 check(m.configure(small),"perfil plataformas")
 check(m.service("world")==null and m.service("economy")==null and m.service("weather")==null,"no carga sistemas RPG innecesarios")
 for k in range(4096): m.register_agent("bot"+str(k), {"position":Vector3(k*4,0,1000),"work":Vector3(k*4,0,1000),"home":Vector3(k*4,0,1000)})
 var start = Time.get_ticks_usec(); var max_step = 0.0; var bounded = true
 for k in range(180):
  m.advance(0.2); var stat: Dictionary = m.metrics(); max_step = maxf(max_step,stat.step_ms); bounded = bounded and stat.updates<=32
 check(bounded,"4096 NPC: presupuesto máximo 32 por paso")
 print("PERF 4096 registros, 180 pasos: ", (Time.get_ticks_usec()-start)/1000.0," ms totales; máximo de un paso: ",max_step," ms; sin gráficos")
 var big:Dictionary=m.make_profile("rpg");big.simulation.updates_per_step=32
 check(m.configure(big),"perfil RPG completo para estrés")
 for k in range(4096):
  var pos=Vector3(k*2,0,1000)
  m.register_agent("remote"+str(k),{"position":pos,"home":pos,"work":pos,"zone":"remoto"})
 m.set_interest([Vector3.ZERO]); start=Time.get_ticks_usec(); max_step=0.0; bounded=true
 for k in range(180):
  m.advance(.2); var stat:Dictionary=m.metrics(); max_step=maxf(max_step,stat.step_ms); bounded=bounded and stat.updates<=32
 check(bounded and m.agent("remote4000").action!="idle","4096 NPC RPG: actualizaciones acotadas y remotas")
 print("PERF RPG completo, 4096 registros: ",(Time.get_ticks_usec()-start)/1000.0," ms totales; máximo de un paso: ",max_step," ms; sin gráficos")
 print("RESULT ",count-failures,"/",count," pruebas correctas; errores: ",failures)
 m.free()
 quit(1 if failures else 0)
