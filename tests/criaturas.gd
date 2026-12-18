extends SceneTree
const Motor=preload("res://addons/motor_vivo/core/motor.gd")
const Catalog=preload("res://addons/motor_vivo/campo/catalogo.gd")
const Vision=preload("res://addons/motor_vivo/campo/vision.gd")
var checks=0
func _initialize():run.call_deferred()
func check(v:bool,s:String):
 if not v:push_error("FAIL "+s);quit(1);assert(v,s)
 checks+=1;print("PASS "+s)
func run():
 var m=Motor.new();root.add_child(m);m.running=false
 check(m.configure(m.make_profile("granja")),"Perfil granja ampliado")
 check(m.service("creatures")!=null and m.service("campo")!=null,"Servicios independientes")
 var c=m.service("creatures")
 for id in ["cow","fox","deer","fire","water","dragon","target","a","b","protected","air","light","shadow"]:
  m.register_agent(id,{"species":"npc","zone":"valle","position":Vector3(0,0,0),"home":Vector3(-2,0,0),"work":Vector3(2,0,0),"food":Vector3(1,0,0),"water":Vector3(0,0,2),"canon":id=="protected","controlled":id=="target"})
 var assigned={"cow":"vaca","fox":"zorro","deer":"ciervo","fire":"elemental_fuego","water":"elemental_agua","dragon":"dragon","air":"elemental_aire","light":"elemental_luz","shadow":"elemental_sombra"}
 for id in assigned:check(c.assign(id,assigned[id],6),"Perfil "+id)
 m.set_interest([Vector3.ZERO]);m.service("weather").override_weather("valle","clear")
 m.state.minute=600.0
 for id in assigned:c.evaluate_agent(m.agent(id),0)
 check(m.agent("cow").action=="pastar" and m.agent("fox").action=="descansar" and m.agent("deer").action=="forrajear","Instinto doméstico y silvestre diurno")
 check(m.agent("light").action=="irradiar" and m.agent("shadow").action=="refugiar","Luz y sombra")
 m.state.minute=1320.0
 for id in assigned:c.evaluate_agent(m.agent(id),0)
 check(m.agent("cow").action=="descansar" and m.agent("fox").action=="acechar","Ciclos nocturnos")
 m.service("weather").override_weather("valle","rain")
 for id in assigned:c.evaluate_agent(m.agent(id),0)
 check(m.agent("fire").action=="refugiar" and m.agent("water").action=="absorber_lluvia","Elementales con afinidad lluvia")
 check(m.agent("cow").action=="refugiar","Vaca busca abrigo")
 check(c.alert("deer","fox",30),"Percepción")
 c.evaluate_agent(m.agent("deer"),0)
 check(m.agent("deer").action=="huir","Presa huye de amenaza")
 check(c.alert("dragon","fox"),"Dragón percibe amenaza")
 c.evaluate_agent(m.agent("dragon"),0)
 check(m.agent("dragon").action=="defender_territorio","Criatura territorial")
 var hit=c.cast("dragon","target")
 check(hit.ok and m.agent("target").health<100 and c.record("dragon").mana<100,"Habilidad física lógica, maná y daño")
 check(not c.cast("dragon","target").ok,"Enfriamiento mágico")
 check(c.cast("fire","water").ok,"Interacción elemental")
 var desc=Catalog.describe("Un dragón territorial de nivel 9")
 check(desc.profile=="dragon" and desc.intelligence==9,"Texto en español")
 check(not Catalog.describe("Un objeto desconocido").recognized,"Descripción no reconocida")
 check(not Catalog.describe("vaca o zorro").recognized,"Descripción ambigua")
 var before=c.record("a");var proposal=c.preview(["a","b"],"elemental de agua, nivel 8")
 check(proposal.profile=="elemental_agua" and proposal.ids.size()==2 and c.record("a")==before,"Vista previa sin mutar")
 var lod_before=m.agent("a").level
 check(c.apply_preview(proposal,"elemental_aire",7).ok,"Corrección manual y confirmación múltiple")
 check(c.record("a").profile=="elemental_aire" and c.record("b").intelligence==7 and m.agent("a").level==lod_before,"Nivel independiente de LOD")
 check(not c.apply_preview(proposal).ok,"Rechaza vista previa obsoleta")
 check(not c.apply_preview(c.preview(["a","protected"],"vaca",6)).ok,"No cambia NPC protegido")
 var examples=[]
 for k in ["persona","vehiculo","vaca","zorro","dragon","elemental_fuego"]:
  var path="res://demo/referencias/"+k+".png"
  var e=Vision.load_example(path,k);check(not e.is_empty(),"Referencia local "+k);examples.append(e)
 for k in ["persona","vehiculo","vaca"]:
  var img=Vision.read_picture("res://demo/referencias/"+k+".png")
  var r=Vision.compare(img,examples);check(r.recognized and r.category==k,"Comparación "+k)
 var blank=Image.create(64,64,false,Image.FORMAT_RGBA8);blank.fill(Color.WHITE)
 check(not Vision.compare(blank,examples).recognized,"No reconocido: imagen vacía")
 m.register_agent("wolf1",{"species":"wolf","zone":"valle","position":Vector3.ZERO,"home":Vector3.ZERO,"work":Vector3(2,0,0)})
 m.register_agent("wolf2",{"species":"wolf","zone":"valle","position":Vector3(1,0,0)})
 check(c.assign("wolf1","lobo",6) and c.assign("wolf2","lobo",6),"Lobos")
 check(c.group("pack","wolf1",["wolf1","wolf2"]),"Manada registrada")
 c.evaluate_agent(m.agent("wolf2"),0)
 check(m.agent("wolf2").action=="seguir_manada","Miembro sigue al líder")
 check(c.group_alert("pack","fox")==2,"Aviso de manada")
 # Auto-ataque deshabilitado por defecto, se habilita sobre una amenaza explícita.
 m.register_agent("spirit",{"species":"elemental","zone":"valle","position":Vector3.ZERO})
 c.assign("spirit","elemental_tierra",8)
 check(c.set_auto_cast("spirit",true) and c.alert("spirit","fox"),"Defensa automática optativa")
 c.evaluate_agent(m.agent("spirit"),0)
 check(c.record("spirit").mana<100,"Habilidad defensiva ante amenaza")
 var snap=m.snapshot()
 check(m.restore_snapshot(snap) and c.record("a").profile=="elemental_aire","Perfiles persistentes")
 check(not c.cast("dragon","target").ok,"Enfriamiento persistente")
 print("CRIATURAS ",checks,"/",checks);quit()
