extends "../core/servicio.gd"
## Cola persistente por minuto, prioridad y orden de inserción, procesamiento acotado.
signal due(id: String, kind: String, data: Dictionary)
func setup(runtime:Node)->void:
 super.setup(runtime);key="scheduler";db().merge({"queue":[],"seq":0,"completed":0})
func _before(a:Dictionary,b:Dictionary)->bool:
 if a.minute!=b.minute:return a.minute<b.minute
 if a.priority!=b.priority:return a.priority>b.priority
 return a.seq<b.seq
func schedule(id:String,kind:String,minutes:float,payload:Dictionary={},priority:int=0,repeat:float=0.0)->bool:
 if id.is_empty() or kind.is_empty() or minutes<0.0 or repeat<0.0 or db().queue.size()>=8192:return false
 for t in db().queue:
  if t.id==id:return false
 db().seq+=1
 var t={"id":id,"kind":kind,"minute":float(engine.state.minute)+minutes,"data":payload.duplicate(true),"priority":priority,"repeat":repeat,"seq":db().seq}
 var lo=0;var hi=db().queue.size()
 while lo<hi:
  var mid=int((lo+hi)/2)
  if _before(db().queue[mid],t):lo=mid+1
  else:hi=mid
 db().queue.insert(lo,t);return true
func cancel(id:String)->bool:
 for i in range(db().queue.size()):
  if db().queue[i].id==id:db().queue.remove_at(i);return true
 return false
func tick(_dt:float)->void:
 for i in range(16):
  if db().queue.is_empty() or float(db().queue[0].minute)>float(engine.state.minute):break
  var t=db().queue.pop_front();db().completed+=1
  due.emit(t.id,t.kind,t.data.duplicate(true))
  engine.publish(t.kind,str(t.data.get("actor","")),str(t.data.get("zone","")),t.data.get("witnesses",[]),t.data)
  if float(t.repeat)>0:schedule(t.id,t.kind,float(t.repeat),t.data,t.priority,t.repeat)
