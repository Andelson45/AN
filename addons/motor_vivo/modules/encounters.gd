extends "../core/servicio.gd"
## Director de encuentros con límite de aparición, zona, fases y cierre persistente.
signal spawned(id:String,zone:String)
signal boss_phase(id:String,index:int)
func setup(runtime:Node)->void:
 super.setup(runtime);key="encounters";db().merge({"definitions":{},"active":{},"bosses":{},"counter":0,"completed":{}})
func define(id:String,zone:String,templates:Array,limit:int=4)->bool:
 if id.is_empty() or templates.is_empty() or limit<1 or limit>64:return false
 db().definitions[id]={"zone":zone,"templates":templates.duplicate(true),"limit":limit};return true
func start(id:String,origin:Vector3)->bool:
 var d:Dictionary=db().definitions.get(id,{})
 if d.is_empty() or db().active.has(id) or db().completed.has(id):return false
 var agents=[]
 for i in range(mini(d.limit,d.templates.size())):
  var t:Dictionary=d.templates[i].duplicate(true)
  db().counter+=1;var aid="encounter_"+str(db().counter)
  t.zone=d.zone;t.position=origin+Vector3(i*1.5,0,0);t.home=t.position;t.work=t.position
  if engine.register_agent(aid,t):agents.append(aid);spawned.emit(aid,d.zone)
 if agents.is_empty():return false
 db().active[id]={"agents":agents,"zone":d.zone};return true
func boss(id:String,thresholds:Array)->bool:
 if engine.agent(id).is_empty() or thresholds.is_empty():return false
 var values=thresholds.duplicate();values.sort();values.reverse();db().bosses[id]={"thresholds":values,"phase":0};return true
func tick(_dt:float)->void:
 for id in db().bosses.keys():
  var b:Dictionary=db().bosses[id];var a:Dictionary=engine.agent(id)
  if a.is_empty() or not a.alive:db().bosses.erase(id);continue
  if b.phase<b.thresholds.size() and float(a.health)<=float(b.thresholds[b.phase]):b.phase+=1;boss_phase.emit(id,b.phase)
 for id in db().active.keys():
  var r:Dictionary=db().active[id]
  if r.agents.all(func(a):return not engine.agent(a).get("alive",false)):
   db().active.erase(id);db().completed[id]=true;engine.publish("encounter_complete","",r.zone,[],{"encounter":id})
