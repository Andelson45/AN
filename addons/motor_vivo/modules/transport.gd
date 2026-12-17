extends "../core/servicio.gd"
## Rutas con pasajeros y hora de llegada lógica; escena decide montura/carreta/barco.
signal arrived(id:String,route:String)
func setup(runtime:Node)->void:
 super.setup(runtime);key="transport";db().merge({"routes":{},"trips":{},"vehicles":{}})
func route(id:String,start:Vector3,end:Vector3,region_a:String,region_b:String,minutes:float,kind:String="road",capacity:int=4)->bool:
 if id.is_empty() or db().routes.has(id) or minutes<=0 or capacity<1:return false
 db().routes[id]={"start":start,"end":end,"from":region_a,"to":region_b,"duration":minutes,"kind":kind,"capacity":capacity};return true
func in_transit(id:String)->bool:return db().trips.has(id)
func depart(id:String,route_id:String,reverse:bool=false)->bool:
 var r:Dictionary=db().routes.get(route_id,{});var a:Dictionary=engine.agent(id)
 if r.is_empty() or a.is_empty() or not a.alive or in_transit(id):return false
 var start=r.end if reverse else r.start
 if a.position.distance_to(start)>4:return false
 var count=0
 for t in db().trips.values():
  if t.route==route_id:count+=1
 if count>=r.capacity:return false
 db().trips[id]={"route":route_id,"reverse":reverse,"start":float(engine.state.minute),"end":float(engine.state.minute)+float(r.duration)}
 engine.publish("depart",id,a.zone,[id],{"route":route_id});return true
func tick(_dt:float)->void:
 for id in db().trips.keys():
  var t:Dictionary=db().trips[id];var r:Dictionary=db().routes[t.route];var a:Dictionary=engine.agent(id)
  if a.is_empty() or not a.alive:db().trips.erase(id);continue
  var fraction=clampf((float(engine.state.minute)-t.start)/(t.end-t.start),0.0,1.0)
  var start:Vector3=r.end if t.reverse else r.start;var end:Vector3=r.start if t.reverse else r.end
  a.position=start.lerp(end,fraction);a.target=a.position
  if fraction>=1.0:
   a.zone=r.from if t.reverse else r.to;db().trips.erase(id);engine.publish("arrival",id,a.zone,[id],{"route":t.route});arrived.emit(id,t.route)
