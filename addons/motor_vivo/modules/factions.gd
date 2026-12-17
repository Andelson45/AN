extends "../core/servicio.gd"
## Eventos ficticios de bandidos, comercio interrumpido, recuperación y reputación.
func setup(runtime:Node)->void:
 super.setup(runtime);key="factions";db().merge({"groups":{},"incidents":{},"relations":{},"counter":0,"plans":{}})
func group(id:String,kind:String,region:String,members:Array=[])->bool:
 if id.is_empty() or db().groups.has(id):return false
 db().groups[id]={"kind":kind,"region":region,"members":members.duplicate(),"security":50,"resources":0};return true
func relation(a:String,b:String,value:int)->void:
 var keys=[a,b];keys.sort();db().relations["|".join(keys)]=clampi(value,-100,100)
func incident(group_id:String,victim:String,item:String,amount:int,witnesses:Array=[],minutes:float=120.0)->String:
 var group_state:Dictionary=db().groups.get(group_id,{})
 var v:Dictionary=engine.agent(victim)
 if group_state.is_empty() or group_state.kind!="criminal" or v.is_empty() or v.canon or amount<=0 or group_state.region!=v.zone:return ""
 for i in db().incidents.values():
  if i.status in ["open","reported"] and i.victim==victim:return ""
 var inv=engine.service("inventory")
 if not inv.remove(victim,item,amount):return ""
 db().counter+=1;var id="incident_"+str(db().counter)
 var record={"id":id,"group":group_id,"victim":victim,"item":item,"amount":amount,"region":v.zone,"status":"open","due":float(engine.state.minute)+maxf(1.0,minutes),"reporter":"","guard":""}
 db().incidents[id]=record
 var e:Dictionary=engine.publish("crime",group_id,v.zone,witnesses,{"incident":id,"description":"Mercancía perdida en "+v.zone,"victim":victim})
 record.event_id=e.id
 return id
func report(id:String,witness:String,guard:String)->bool:
 var r:Dictionary=db().incidents.get(id,{})
 if r.is_empty() or r.status!="open" or engine.agent(guard).get("role")!="guardian":return false
 var a:Dictionary=engine.agent(witness)
 if a.is_empty() or not a.memory.any(func(m):return m.id==r.event_id and m.source=="direct"):return false
 if not engine.service("mind").share(witness,guard,r.event_id):return false
 r.status="reported";r.reporter=witness;r.guard=guard
 return true
func resolve(id:String,helper:String,return_goods:bool=true)->bool:
 var r:Dictionary=db().incidents.get(id,{})
 if r.is_empty() or not r.status in ["open","reported"] or engine.agent(helper).is_empty():return false
 if return_goods and not engine.service("inventory").add(r.victim,r.item,r.amount):return false
 r.status="recovered" if return_goods else "closed"
 engine.publish("incident_resolved",helper,r.region,[r.victim],{"incident":id,"returned":return_goods})
 return true
func create_quest(id:String,player:String,reward:Dictionary={})->bool:
 var r:Dictionary=db().incidents.get(id,{})
 var q=engine.service("quests")
 if r.is_empty() or not r.status in ["reported","open"]:return false
 return q.register("quest_"+id,"Recuperar mercancía",[{"event":"incident_resolved","match":{"incident":id,"returned":true}}],reward) and q.begin("quest_"+id,player)
func plan_incidents(group_id:String,victims:Array,item:String,amount:int,period:float)->bool:
 if not db().groups.has(group_id) or victims.is_empty() or period<60.0 or amount<=0:return false
 db().plans[group_id]={"victims":victims.duplicate(),"item":item,"amount":amount,"period":period,"due":float(engine.state.minute)+period,"cursor":0}
 return true
func tick(_dt:float)->void:
 var served=0
 for group_id in db().plans:
  var p:Dictionary=db().plans[group_id]
  if float(engine.state.minute)<p.due or served>=8:continue
  p.due=float(engine.state.minute)+p.period
  var victim=str(p.victims[p.cursor%p.victims.size()]);p.cursor+=1;served+=1
  incident(group_id,victim,p.item,p.amount,[],p.period)
 # No duplicate debits; closed incidents may be pruned explicitly by creator.
 for r in db().incidents.values():
  if r.status=="open" and float(engine.state.minute)>float(r.due):r.status="expired"
