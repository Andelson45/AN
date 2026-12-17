extends "../core/servicio.gd"
## Efectos ficticios de juegos: buff, debuff, enfermedad y recuperación.
func setup(runtime:Node)->void:
 super.setup(runtime);key="status";db().merge({"definitions":{},"active":{}})
func define(id:String,minutes:float,delta_health:float=0.0,delta_energy:float=0.0,modifiers:Dictionary={})->bool:
 if id.is_empty() or minutes<=0:return false
 db().definitions[id]={"duration":minutes,"hp":delta_health,"energy":delta_energy,"modifiers":modifiers.duplicate(true)};return true
func apply(id:String,effect:String)->bool:
 var d:Dictionary=db().definitions.get(effect,{})
 if engine.agent(id).is_empty() or d.is_empty():return false
 if not db().active.has(id):db().active[id]={}
 db().active[id][effect]={"until":float(engine.state.minute)+d.duration,"last":float(engine.state.minute)};return true
func cure(id:String,effect:String)->bool:
 if not db().active.get(id,{}).has(effect):return false
 db().active[id].erase(effect);return true
func modifier(id:String,stat:String)->float:
 var sum=0.0
 for effect in db().active.get(id,{}):sum+=float(db().definitions[effect].modifiers.get(stat,0.0))
 return sum
func tick(_dt:float)->void:
 for id in db().active.keys():
  var a:Dictionary=engine.agent(id)
  if a.is_empty() or not a.alive:db().active.erase(id);continue
  for effect in db().active[id].keys():
   var r:Dictionary=db().active[id][effect];var d:Dictionary=db().definitions[effect]
   var elapsed=maxf(0.0,minf(float(engine.state.minute),r.until)-float(r.last))
   r.last=engine.state.minute;a.health=clampf(float(a.health)+elapsed*d.hp,0.0,100.0);a.energy=clampf(float(a.energy)+elapsed*d.energy,0.0,100.0);a.alive=a.health>0
   if float(engine.state.minute)>=r.until:db().active[id].erase(effect)
  if db().active[id].is_empty():db().active.erase(id)
