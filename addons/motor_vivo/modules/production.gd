extends "../core/servicio.gd"
## Talleres, granjas, trabajos, salarios, precios y contratos con inventario.
func setup(runtime:Node)->void:
 super.setup(runtime);key="production";db().merge({"workshops":{},"jobs":{},"contracts":{},"next":0})
func workshop(id:String,owner:String,zone:String,inputs:Dictionary,outputs:Dictionary,minutes:float,salary:int=0)->bool:
 if id.is_empty() or db().workshops.has(id) or minutes<=0:return false
 for table in [inputs,outputs]:
  for item in table:
   if not engine.profile.items.has(item) or int(table[item])<1:return false
 db().workshops[id]={"owner":owner,"zone":zone,"inputs":inputs.duplicate(true),"outputs":outputs.duplicate(true),"period":minutes,"due":float(engine.state.minute)+minutes,"salary":maxi(0,salary),"cycles":0,"worker":""};return true
func assign(id:String,worker:String)->bool:
 var w:Dictionary=db().workshops.get(id,{})
 if w.is_empty() or engine.agent(worker).is_empty():return false
 w.worker=worker;db().jobs[worker]=id;return true
func price(owner:String,item:String)->int:
 var n=engine.service("inventory").count(owner,item);var p=int(engine.profile.items.get(item,{}).get("price",1))
 return maxi(1,roundi(float(p)*clampf(1.4-n*0.025,0.75,1.4)))
func cycle(id:String)->bool:
 var w:Dictionary=db().workshops.get(id,{})
 if w.is_empty() or w.worker=="" or not engine.agent(w.worker).get("alive",false):return false
 var inv=engine.service("inventory");var ec=engine.service("economy");var before=inv.bag(w.owner).duplicate(true)
 if w.salary>0 and ec.balance(w.owner)<w.salary:return false
 for item in w.inputs:
  if not inv.remove(w.owner,item,int(w.inputs[item])):inv.db().bags[w.owner]=before;return false
 for item in w.outputs:
  if not inv.add(w.owner,item,int(w.outputs[item])):inv.db().bags[w.owner]=before;return false
 if w.salary>0 and not ec.transfer(w.owner,w.worker,w.salary,"salary"):inv.db().bags[w.owner]=before;return false
 w.cycles+=1;engine.publish("production",w.worker,w.zone,[w.worker],{"workshop":id,"outputs":w.outputs});return true
func tick(_dt:float)->void:
 var n=0
 for id in db().workshops:
  var w:Dictionary=db().workshops[id]
  if float(engine.state.minute)>=w.due and n<16:
   w.due=float(engine.state.minute)+w.period;cycle(id);n+=1
