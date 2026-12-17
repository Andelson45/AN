extends RefCounted
## Puente entre fotogramas y consecuencias autoritativas del Motor Vivo.
var motor:Node
func attach(m:Node)->void:motor=m
func harvest(actor:String,id:String,position:Vector3,item:String,amount:int,tool:String="")->bool:
 var world=motor.service("world")
 if world==null:return false
 if world.resource(id).is_empty():
  if not world.add_resource(id,position,item,amount,tool):return false
 if not world.take_resource(actor,id,amount):return false
 var skills=motor.service("skills")
 if skills!=null:skills.award(actor,"gather" if tool=="" else "chop",3 if tool=="" else 4)
 return true
func attack(actor:String,target:String,damage:float=12.0)->bool:
 var c=motor.service("combat")
 if c==null:return false
 return bool(c.attack(actor,target,damage).get("success",false))
func transfer(actor:String,receiver:String,item:String,quantity:int=1)->bool:
 var a:Dictionary=motor.agent(actor);var b:Dictionary=motor.agent(receiver)
 if a.is_empty() or b.is_empty() or a.position.distance_to(b.position)>3:return false
 var inv=motor.service("inventory")
 if inv==null or inv.count(actor,item)<quantity or quantity<1:return false
 if not inv.add(receiver,item,quantity):return false
 if not inv.remove(actor,item,quantity):
  inv.remove(receiver,item,quantity);return false
 motor.publish("transfer_item",actor,a.zone,[actor,receiver],{"receiver":receiver,"item":item,"quantity":quantity})
 return true
