extends "../core/servicio.gd"
func setup(runtime:Node)->void:
 super.setup(runtime);key="equipment";db().merge({"slots":{},"definitions":{}})
func define(item:String,slot:String,durability:int,stats:Dictionary={})->bool:
 if not engine.profile.items.has(item) or slot.is_empty() or durability<=0:return false
 db().definitions[item]={"slot":slot,"durability":durability,"stats":stats.duplicate(true)};return true
func equipped(id:String)->Dictionary:
 if not db().slots.has(id):db().slots[id]={}
 return db().slots[id]
func equip(id:String,item:String)->bool:
 var d:Dictionary=db().definitions.get(item,{})
 if d.is_empty() or equipped(id).has(d.slot) or not engine.service("inventory").remove(id,item,1):return false
 equipped(id)[d.slot]={"item":item,"remaining":d.durability};return true
func unequip(id:String,slot:String)->bool:
 if not equipped(id).has(slot):return false
 var item=equipped(id)[slot]
 # Return only intact items; preventing wear reset via swapping requires per-item IDs.
 if item.remaining!=db().definitions[item.item].durability:return false
 if not engine.service("inventory").add(id,item.item,1):return false
 equipped(id).erase(slot);return true
func wear(id:String,slot:String,amount:int=1)->bool:
 if not equipped(id).has(slot) or amount<=0:return false
 equipped(id)[slot].remaining-=amount
 if equipped(id)[slot].remaining<=0:equipped(id).erase(slot)
 return true
func repair(id:String,slot:String,item:String,quantity:int=1)->bool:
 if not equipped(id).has(slot) or not engine.service("inventory").remove(id,item,quantity):return false
 var rec:Dictionary=equipped(id)[slot];rec.remaining=db().definitions[rec.item].durability;return true
func modifier(id:String,stat:String)->float:
 var sum=0.0
 for r in equipped(id).values():sum+=float(db().definitions[r.item].stats.get(stat,0.0))
 return sum
