extends "../core/servicio.gd"
## Agricultura y ganadería. Minutos del juego, registros persistentes, no nodos por cultivo.
signal farm_started(actor:String,action:String,target:String)
signal farm_action(actor:String,action:String,target:String,result:Dictionary)
const PLANTS={
 "manzano":{"seed":"semilla_manzano","fruit":"manzana","grow":240.0,"fruit_time":150.0,"yield":4},
 "peral":{"seed":"semilla_peral","fruit":"pera","grow":300.0,"fruit_time":180.0,"yield":4},
 "fresa":{"seed":"semilla_fresa","fruit":"fresa","grow":120.0,"fruit_time":90.0,"yield":3},
 "flor_luna":{"seed":"semilla_flor_luna","fruit":"baya_lunar","grow":180.0,"fruit_time":120.0,"yield":2}
}
const ANIMALS={"vaca":{"milk":"leche_vaca","rest":480.0,"yield":2},"cabra":{"milk":"leche_cabra","rest":360.0,"yield":1},"oveja":{"milk":"leche_oveja","rest":480.0,"yield":1}}
const ACTIONS={"plantar":.65,"regar":.45,"cosechar":.65,"alimentar":.5,"dar_agua":.5,"ordenar":.8}
var plant_cursor=0
var plot_ids:Array=[]
var last_clock=0.0
func setup(runtime:Node)->void:
 super.setup(runtime);key="campo"
 db().merge({"plots":{},"animals":{},"pending":{},"plant_profiles":PLANTS.duplicate(true),"animal_profiles":ANIMALS.duplicate(true)})
 for id in db().plant_profiles:
  var p=db().plant_profiles[id]
  if not engine.profile.items.has(p.seed):engine.profile.items[p.seed]={"name":str(p.seed).capitalize(),"weight":.05,"price":2}
  if not engine.profile.items.has(p.fruit):engine.profile.items[p.fruit]={"name":str(p.fruit).capitalize(),"weight":.2,"price":4}
 for id in db().animal_profiles:
  var p=db().animal_profiles[id]
  if not engine.profile.items.has(p.milk):engine.profile.items[p.milk]={"name":str(p.milk).capitalize(),"weight":.5,"price":5}
 engine.profile.skills.merge({"farming":[20,60,140,300],"husbandry":[20,60,140,300]},false)
 last_clock=engine.state.minute
func after_restore()->void:
 plant_cursor=0;plot_ids=db().plots.keys();last_clock=engine.state.minute
func plot(id:String,position:Vector3,zone:String,owner:String="")->bool:
 if id.is_empty() or db().plots.has(id) or db().plots.size()>=20000:return false
 db().plots[id]={"position":position,"zone":zone,"owner":owner,"species":"","growth":0.0,"fruit":0.0,"moisture":65.0,"last":float(engine.state.minute),"harvests":0}
 plot_ids.append(id)
 return true
func define_plant(id:String,seed:String,fruit:String,grow_minutes:float,fruit_minutes:float,quantity:int)->bool:
 if id.is_empty() or db().plant_profiles.has(id) or db().plant_profiles.size()>=256 or not engine.profile.items.has(seed) or not engine.profile.items.has(fruit) or not is_finite(grow_minutes) or not is_finite(fruit_minutes) or grow_minutes<=0 or fruit_minutes<=0 or quantity<1:return false
 db().plant_profiles[id]={"seed":seed,"fruit":fruit,"grow":grow_minutes,"fruit_time":fruit_minutes,"yield":quantity};return true
func define_livestock(id:String,milk:String,rest_minutes:float,quantity:int)->bool:
 if id.is_empty() or db().animal_profiles.has(id) or db().animal_profiles.size()>=128 or not engine.profile.items.has(milk) or not is_finite(rest_minutes) or rest_minutes<15 or quantity<1:return false
 db().animal_profiles[id]={"milk":milk,"rest":rest_minutes,"yield":quantity};return true
func crop(id:String)->Dictionary:return db().plots.get(id,{}).duplicate(true)
func animal(id:String)->Dictionary:return db().animals.get(id,{}).duplicate(true)
func register_animal(id:String,species:String,owner:String="",female:bool=true,adult:bool=true,lactation_minutes:float=0.0)->bool:
 var a:Dictionary=engine.agent(id)
 if a.is_empty() or a.species=="human" or db().animals.has(id) or not db().animal_profiles.has(species):return false
 if owner!="" and engine.agent(owner).is_empty():return false
 var fauna=engine.service("fauna")
 if fauna.db().animals.has(id):
  if fauna.db().animals[id].owner!=owner:return false
 elif not fauna.register(id,"herbivore",owner):return false
 db().animals[id]={"species":species,"owner":owner,"female":female,"adult":adult,"lactation_until":float(engine.state.minute)+maxf(0,lactation_minutes) if female and adult else 0.0,"next_milk":float(engine.state.minute),"milkings":0,"last_feed":-1e9,"last_water":-1e9}
 return true
# El juego llama cuando ocurre el parto o una condición ficticia autorizada.
func start_lactation(id:String,minutes:float)->bool:
 var a:Dictionary=db().animals.get(id,{})
 if a.is_empty() or not a.female or not a.adult or minutes<=0 or not engine.agent(id).get("alive",false):return false
 a.lactation_until=float(engine.state.minute)+minutes
 return true
func stop_lactation(id:String)->bool:
 if not db().animals.has(id):return false
 db().animals[id].lactation_until=0.0;return true
func _near(actor:String,pos:Vector3,zone:String)->bool:
 var a:Dictionary=engine.agent(actor)
 return not a.is_empty() and a.alive and a.zone==zone and a.position.distance_to(pos)<=4.0
func _result(ok:bool,reason:String,extra:Dictionary={})->Dictionary:
 var r={"ok":ok,"reason":reason};r.merge(extra);return r
func inspect(actor:String,action:String,target:String,options:Dictionary={})->Dictionary:
 var inv=engine.service("inventory")
 if not ACTIONS.has(action):return _result(false,"Acción desconocida")
 if action in ["plantar","regar","cosechar"]:
  var p:Dictionary=db().plots.get(target,{})
  if p.is_empty() or not _near(actor,p.position,p.zone):return _result(false,"Acércate a la parcela")
  if p.owner not in ["",actor]:return _result(false,"Parcela ajena")
  if action=="plantar":
   var species=str(options.get("species","manzano"))
   if p.species!="":return _result(false,"Parcela ocupada")
   if not db().plant_profiles.has(species):return _result(false,"Especie desconocida")
   if inv.count(actor,db().plant_profiles[species].seed)<1:return _result(false,"Falta semilla")
  elif action=="regar":
   if p.species=="":return _result(false,"Primero planta")
   if p.moisture>=99:return _result(false,"Suelo húmedo")
   if inv.count(actor,"water")<1:return _result(false,"Falta agua")
  else:
   if p.species=="" or p.fruit<1.0:return _result(false,"Todavía no hay fruto maduro")
   var spec=db().plant_profiles[p.species]
   if not inv.can_add(actor,spec.fruit,spec.yield):return _result(false,"Inventario lleno")
 else:
  var care:Dictionary=db().animals.get(target,{})
  var a:Dictionary=engine.agent(target)
  if care.is_empty() or a.is_empty() or not a.alive or not _near(actor,a.position,a.zone):return _result(false,"Acércate a un animal vivo registrado")
  if care.owner not in ["",actor] or engine.service("fauna").db().animals.get(target,{}).get("owner","") not in ["",actor]:return _result(false,"Animal ajeno")
  var now=float(engine.state.minute)
  if action=="alimentar":
   if now-care.last_feed<15:return _result(false,"Espera antes de alimentar otra vez")
   if inv.count(actor,"food")<1:return _result(false,"Falta alimento")
  elif action=="dar_agua":
   if now-care.last_water<15:return _result(false,"Espera antes de dar agua otra vez")
   if inv.count(actor,"water")<1:return _result(false,"Falta agua")
  else:
   if not care.female or not care.adult or now>=care.lactation_until:return _result(false,"Sin lactancia activa")
   if now<care.next_milk:return _result(false,"Debe descansar %d min"%ceili(care.next_milk-now))
   if a.hunger>60 or a.thirst>60 or a.health<50:return _result(false,"Necesita alimento, agua o salud")
   var spec=db().animal_profiles[care.species]
   if not inv.can_add(actor,spec.milk,spec.yield):return _result(false,"Inventario lleno")
 return _result(true,"Disponible")
func perform(actor:String,action:String,target:String,options:Dictionary={})->Dictionary:
 var check=inspect(actor,action,target,options)
 if not check.ok:return check
 var inv=engine.service("inventory");var now=float(engine.state.minute);var detail={}
 if action in ["plantar","regar","cosechar"]:
  var p:Dictionary=db().plots[target]
  match action:
   "plantar":
    p.species=str(options.get("species","manzano"));inv.remove(actor,db().plant_profiles[p.species].seed,1);p.growth=0.0;p.fruit=0.0;p.last=now
   "regar":inv.remove(actor,"water",1);p.moisture=minf(100,p.moisture+42)
   "cosechar":
    var spec=db().plant_profiles[p.species]
    if not inv.add(actor,spec.fruit,spec.yield):return _result(false,"Inventario lleno")
    p.fruit=0.0;p.harvests+=1;detail={"item":spec.fruit,"quantity":spec.yield}
  engine.service("skills").award(actor,"farming",3.0)
 else:
  var care:Dictionary=db().animals[target];var a:Dictionary=engine.agent(target)
  match action:
   "alimentar":
    inv.remove(actor,"food",1);a.hunger=maxf(0,a.hunger-45);care.last_feed=now
   "dar_agua":
    inv.remove(actor,"water",1);a.thirst=maxf(0,a.thirst-50);care.last_water=now
   "ordenar":
    var spec=db().animal_profiles[care.species]
    if not inv.add(actor,spec.milk,spec.yield):return _result(false,"Inventario lleno")
    care.next_milk=now+float(spec.rest);care.milkings+=1;detail={"item":spec.milk,"quantity":spec.yield}
  if action in ["alimentar","dar_agua"]:
   engine.publish("aid",actor,a.zone,[target],{"target":target,"description":"Cuidado del animal","care":action})
  engine.service("skills").award(actor,"husbandry",3.0)
 engine.publish("farm_"+action,actor,engine.agent(actor).zone,[actor],{"target":target,"product":detail})
 return _result(true,"Acción completada",detail)
func request(actor:String,action:String,target:String,options:Dictionary={})->Dictionary:
 if db().pending.has(actor):return _result(false,"Hay una acción en curso")
 var check=inspect(actor,action,target,options)
 if not check.ok:return check
 db().pending[actor]={"action":action,"target":target,"options":options.duplicate(true),"due":float(engine.state.seconds)+float(ACTIONS[action])}
 farm_started.emit(actor,action,target)
 return _result(true,"Acción iniciada")
func tick(_dt:float)->void:
 var now=float(engine.state.minute)
 var ids=plot_ids
 var weather_by_zone={}
 if not ids.is_empty():
  for i in mini(ids.size(),64):
   plant_cursor%=ids.size()
   var p:Dictionary=db().plots[ids[plant_cursor]];plant_cursor+=1
   var mins=maxf(0,now-float(p.last));p.last=now
   if p.species=="":continue
   var spec=db().plant_profiles.get(p.species,{})
   if spec.is_empty():continue
   if not weather_by_zone.has(p.zone):weather_by_zone[p.zone]=engine.service("weather").current(p.zone)
   var weather:Dictionary=weather_by_zone[p.zone]
   var rain=weather.kind in ["rain","storm"]
   var rate=.09 if not rain else -.45
   var wet_time=mins if rain else minf(mins,maxf(0,p.moisture-10.0)/rate)
   p.moisture=clampf(p.moisture-mins*rate,0,100)
   var factor=1.0 if weather.temperature>5 else .35
   var available=wet_time*factor*(.45 if weather.hour<6 or weather.hour>=19 else 1.0)
   if p.growth<1:
    var needed=(1-p.growth)*float(spec.grow)
    var spent=minf(needed,available)
    p.growth=minf(1,p.growth+spent/float(spec.grow));available-=spent
    if p.growth>0.999999:p.growth=1.0
   if p.growth>=1:p.fruit=minf(1,p.fruit+available/float(spec.fruit_time))
 for actor in db().pending.keys():
  var req=db().pending[actor]
  if float(engine.state.seconds)>=req.due:
   db().pending.erase(actor)
   var result=perform(actor,req.action,req.target,req.options)
   farm_action.emit(actor,req.action,req.target,result)
