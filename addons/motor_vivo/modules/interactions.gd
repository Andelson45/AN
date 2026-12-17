extends "../core/servicio.gd"
## Puertas, interiores, llaves, cofres y objetos que se pueden tomar.
signal transitioned(id:String, location:String, position:Vector3)
signal used(id:String, object:String)
func setup(runtime:Node)->void:
 super.setup(runtime);key="interactions";db().merge({"doors":{},"containers":{},"places":{},"objects":{},"inside":{}})
func place(id:String,kind:String,pos:Vector3,zone:String,services:Array=[])->bool:
 if id.is_empty() or db().places.has(id):return false
 db().places[id]={"kind":kind,"position":pos,"zone":zone,"services":services.duplicate()};return true
func door(id:String,from_pos:Vector3,to_pos:Vector3,inside:String,owner:String="",key_item:String="")->bool:
 if db().doors.has(id) or id.is_empty():return false
 db().doors[id]={"entry":from_pos,"destination":to_pos,"place":inside,"owner":owner,"key":key_item,"locked":key_item!="","open":false};return true
func _near(id:String,pos:Vector3,distance:float=3.0)->bool:
 var a:Dictionary=engine.agent(id);return not a.is_empty() and a.alive and a.position.distance_to(pos)<=distance
func enter(id:String,door_id:String)->bool:
 var d:Dictionary=db().doors.get(door_id,{})
 if d.is_empty() or db().inside.has(id) or not _near(id,d.entry):return false
 if d.locked and d.owner!=id and engine.service("inventory").count(id,d.key)<1:return false
 d.open=true;db().inside[id]={"door":door_id,"place":d.place};engine.move_agent(id,d.destination)
 engine.agent(id).target=d.destination;transitioned.emit(id,d.place,d.destination)
 engine.publish("enter",id,str(engine.agent(id).zone),[id],{"place":d.place});return true
func leave(id:String)->bool:
 if not db().inside.has(id):return false
 var d:Dictionary=db().doors[db().inside[id].door];db().inside.erase(id);engine.move_agent(id,d.entry);engine.agent(id).target=d.entry;d.open=false;transitioned.emit(id,"outside",d.entry);return true
func chest(id:String,pos:Vector3,items:Dictionary,owner:String="")->bool:
 if id.is_empty() or db().containers.has(id):return false
 for k in items:
  if not engine.profile.items.has(k) or int(items[k])<0:return false
 db().containers[id]={"position":pos,"items":items.duplicate(true),"owner":owner};return true
func take(id:String,chest_id:String,item:String,amount:int,allow_theft:bool=false,witnesses:Array=[])->bool:
 var c:Dictionary=db().containers.get(chest_id,{})
 if c.is_empty() or not _near(id,c.position) or int(c.items.get(item,0))<amount or amount<=0:return false
 var theft=c.owner!="" and c.owner!=id
 if theft and not allow_theft:return false
 if not engine.service("inventory").add(id,item,amount):return false
 c.items[item]-=amount;engine.publish("theft" if theft else "take",id,str(engine.agent(id).zone),witnesses,{"item":item,"amount":amount,"owner":c.owner,"container":chest_id});return true
func object(id:String,pos:Vector3,kind:String)->bool:
 if id.is_empty() or db().objects.has(id):return false
 db().objects[id]={"position":pos,"kind":kind,"active":true};return true
func use(id:String,object_id:String)->bool:
 var obj:Dictionary=db().objects.get(object_id,{})
 if obj.is_empty() or not obj.active or not _near(id,obj.position):return false
 used.emit(id,object_id);engine.publish("interact",id,str(engine.agent(id).zone),[id],{"object":object_id,"kind":obj.kind});return true
