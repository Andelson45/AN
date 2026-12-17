extends SceneTree
const Motor=preload("../addons/motor_vivo/core/motor.gd")
const Loader=preload("../addons/motor_vivo/core/content_loader.gd")
var m:Node
var failed=0
var total=0
func check(v:bool,t:String)->void:
 total+=1;print("PASS " if v else "FAIL ",t)
 if not v:failed+=1
func _initialize()->void:run.call_deferred()
func run()->void:
 m=Motor.new();root.add_child(m);m.running=false
 var p:Dictionary=m.make_profile("rpg");p.id="advanced";p.simulation.auto_rumors=false;p.lore.facts={"secret":{"text":"La torre custodia el sello.","public":true,"requires":["chapter4"]}}
 check(m.configure(p) and m.modules.size()==30,"Perfil 30 módulos")
 for id in ["player","iris","guard","criminal"]:
  m.register_agent(id,{"position":Vector3.ZERO,"home":Vector3.ZERO,"work":Vector3(5,0,0),"controlled":id=="player","zone":"Pueblo","role":"guardian" if id=="guard" else "civil"})
 m.set_interest([Vector3.ZERO])
 var sch=m.service("scheduler");var seen=[]
 sch.due.connect(func(id,_kind,_data):seen.append(id))
 check(sch.schedule("first","hello",1,{},2) and sch.schedule("second","hello",1,{},1),"Scheduler ordenado")
 m.advance(.5)
 check(seen==["first","second"],"Prioridad de eventos")
 var behavior=m.service("behavior")
 var tree={"type":"selector","children":[{"type":"sequence","children":[{"type":"condition","field":"fear","op":"gt","value":60},{"type":"action","action":"huir","target":"home"}]},{"type":"action","action":"trabajar","target":"work"}]}
 check(behavior.register("test",tree) and behavior.assign("iris","test"),"Árbol de comportamiento")
 m.agent("iris").fear=90;m.advance(1)
 check(m.agent("iris").action=="huir","Condiciones del árbol")
 var dial=m.service("dialogue")
 check(dial.speak_lore("iris","secret").intent=="desconocido","Bloqueo de spoilers")
 dial.unlock_lore("chapter4")
 check(dial.speak_lore("iris","secret").intent=="lore","Lore autorizado")
 check(dial.candidate_lines("iris","player","saludo",-1,6).size()>2,"Diálogo composicional")
 var inv=m.service("inventory");var interaction=m.service("interactions")
 check(interaction.place("chapel","temple",Vector3.ZERO,"Pueblo",["rest"]) and interaction.door("d",Vector3.ZERO,Vector3(20,0,0),"chapel","","axe"),"Templo y puerta")
 check(not interaction.enter("player","d"),"Llave requerida")
 inv.add("player","axe",1)
 check(interaction.enter("player","d") and m.agent("player").position==Vector3(20,0,0) and interaction.leave("player"),"Entrar y salir interior")
 check(interaction.chest("box",Vector3.ZERO,{"wood":3},"iris"),"Cofre")
 check(not interaction.take("player","box","wood",1) and interaction.take("player","box","wood",2,true,["guard"]) and inv.count("player","wood")==2,"Propiedad y transferencia")
 var prog=m.service("progression");prog.define("sword",[],"combat",1,1,{"damage":3});prog.grant_points("player",1)
 check(prog.unlock("player","sword") and prog.modifier("player","damage")==3,"Árbol de habilidades")
 var eq=m.service("equipment");eq.define("axe","hand",3,{"damage":1})
 check(eq.equip("player","axe") and eq.wear("player","hand") and not eq.unequip("player","hand") and eq.repair("player","hand","wood"),"Equipo, desgaste y reparación")
 var status=m.service("status");status.define("tired",2,-.5,-.25,{"damage":-1});status.apply("player","tired")
 var hp=m.agent("player").health;m.advance(.5)
 check(m.agent("player").health<hp and not status.db().active.has("player"),"Estado temporal")
 var ec=m.service("economy")
 ec.open_account("iris",20);ec.open_account("player",0)
 inv.add("iris","wood",4)
 var prod=m.service("production")
 check(prod.workshop("shop","iris","Pueblo",{"wood":2},{"plank":1},4,3) and prod.assign("shop","player") and prod.cycle("shop"),"Taller y salario")
 check(inv.count("iris","plank")==1 and ec.balance("player")==3,"Saldo y producción")
 var factions=m.service("factions");factions.group("band","criminal","Pueblo",["criminal"])
 inv.add("iris","food",3)
 var incident=factions.incident("band","iris","food",2,["player"])
 check(incident!="" and inv.count("iris","food")==1 and factions.incident("band","iris","food",1)== "","Incidente único")
 check(factions.report(incident,"player","guard") and factions.create_quest(incident,"player",{"water":1}),"Denuncia con testigo y misión emergente")
 check(factions.resolve(incident,"player") and not factions.resolve(incident,"player") and m.service("quests").claim("quest_"+incident),"Restitución y recompensa única")
 var tr=m.service("transport");tr.route("ferry",Vector3.ZERO,Vector3(20,0,0),"Pueblo","Puerto",4,"sea")
 check(tr.depart("player","ferry"),"Viaje marítimo")
 m.advance(1.0);check(m.agent("player").zone=="Puerto" and not tr.in_transit("player") and m.agent("player").position==Vector3(20,0,0),"Llegada lógica")
 var puzzle=m.service("puzzles");puzzle.define("orden",["a","b","c"])
 puzzle.input("orden","player","a");puzzle.input("orden","player","c")
 puzzle.input("orden","player","a");puzzle.input("orden","player","b")
 check(puzzle.input("orden","player","c") and puzzle.is_solved("orden","player") and not puzzle.input("orden","player","c"),"Puzle secuencial idempotente")
 var enc=m.service("encounters");enc.define("wave","Puerto",[{"name":"rival","health":30}],1)
 check(enc.start("wave",Vector3(20,0,0)) and not enc.start("wave",Vector3.ZERO),"Encuentro acotado")
 var boss=enc.db().active.wave.agents[0];enc.boss(boss,[20,10]);m.agent(boss).health=15;m.advance(.2)
 check(enc.db().bosses[boss].phase==1,"Jefe por fases")
 m.agent(boss).alive=false;m.advance(.2)
 check(enc.db().completed.wave,"Cierre de encuentro")
 var terrain=m.service("terrain");var a:Dictionary=terrain.describe(Vector2i(0,0));var b:Dictionary=terrain.describe(Vector2i(1,0));var n:int=a.samples;var seam=true
 for row in range(n+1):
  seam=seam and a.heights[row*(n+1)+n]==b.heights[row*(n+1)]
 check(seam and a.roads.east==b.roads.west,"Bordes continuos en terreno y rutas")
 terrain.protect(Vector2i(5,5),"valle")
 check(terrain.describe(Vector2i(5,5)).protected,"Mapa artesanal protegido")
 var locale=m.service("localization");locale.add_catalog("es",{"food":{"one":"{count} comida","other":"{count} comidas"}});locale.add_catalog("en",{"food":{"one":"{count} meal","other":"{count} meals"}})
 check(locale.select("en") and locale.text("food",{},2)=="2 meals","Localización plurales")
 var audio=m.service("audio");var cues=[]
 audio.cue.connect(func(id,_p,_prio):cues.append(id))
 check(audio.play("step",Vector3.ZERO,1,1) and not audio.play("step",Vector3.ZERO,1,1) and cues==["step"],"Audio con límite de repetición")
 var eco=m.service("ecosystem");eco.species("deer","herbivore",1,12);eco.habitat("forest","Pueblo",Vector3.ZERO,12);eco.population("deer","forest",8)
 m.state.minute=1440;m.advance(.2)
 check(eco.db().counts["deer|forest"].count==10,"Reproducción agregada")
 check(eco.materialize("deer","forest",3).size()==3 and eco.materialize("deer","forest",3).size()==3,"Fauna materializada sin duplicación")
 check(Loader.apply(m,{"type":"npc","id":"designer","data":{"position":[1,0,2]}}) and m.agent("designer").position==Vector3(1,0,2),"Ficha JSON de editor")
 check(m.service("performance").set_quality("low") and m.service("performance").settings().bodies==24,"Perfil de presupuesto bajo")
 check(m.save_game("advanced_v2")==OK,"Guardado SHA-256")
 var state=m.snapshot()
 check(m.load_game("advanced_v2") and m.snapshot().state==state.state,"Restauración 30 módulos")
 # Legacy progression: state from an earlier profile gets new empty services.
 var older=state.duplicate(true);older.modules=["mind","social","weather","world","dialogue","inventory","skills","actions","combat","economy","quests","fauna","survival","timeline"]
 for k in older.state.data.keys():
  if not k in older.modules:older.state.data.erase(k)
 check(m.restore_snapshot(older) and m.service("terrain").db().has("version"),"Migración de servicios nuevos")
 var adapters=["local_model","terrain_2d","terrain_3d","terrain_stream","asset_cache","controller2d","controller3d","audio_player"]
 for name in adapters:
  var script=load("res://addons/motor_vivo/adapters/"+name+".gd")
  check(script!=null and script.can_instantiate(),"Compila "+name)
 var model_script=load("res://addons/motor_vivo/adapters/local_model.gd");var model=model_script.new();root.add_child(model);var choices=[]
 model.completed.connect(func(d):choices.append(d))
 check(model.choose([{"text":"autorizado"}]) and choices[0].text=="autorizado","Modelo opcional apagado: fallback local")
 model.free()
 var mesh_script=load("res://addons/motor_vivo/adapters/terrain_3d.gd");var node=mesh_script.new();root.add_child(node)
 check(node.build(a) and node.mesh.get_surface_count()==1,"Malla 3D real");node.free()
 var ui=load("res://addons/motor_vivo/presentation/start_menu.gd")
 check(ui!=null and ui.can_instantiate(),"Menú reutilizable")
 print("ADVANCED ",total-failed,"/",total,"; fallos=",failed)
 m.free();quit(failed)
