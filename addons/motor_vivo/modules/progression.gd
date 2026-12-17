extends "../core/servicio.gd"
signal unlocked(id:String,ability:String)
func setup(runtime:Node)->void:
 super.setup(runtime);key="progression";db().merge({"abilities":{},"unlocked":{},"points":{}})
func define(id:String,requires:Array=[],skill:String="",level:int=1,cost:int=1,passive:Dictionary={})->bool:
 if id.is_empty() or db().abilities.has(id) or cost<0:return false
 db().abilities[id]={"requires":requires.duplicate(),"skill":skill,"level":level,"cost":cost,"passive":passive.duplicate(true)};return true
func grant_points(id:String,n:int)->bool:
 if n<=0:return false
 db().points[id]=int(db().points.get(id,0))+n;return true
func has(id:String,ability:String)->bool:return ability in db().unlocked.get(id,[])
func unlock(id:String,ability:String)->bool:
 var a:Dictionary=db().abilities.get(ability,{})
 if a.is_empty() or has(id,ability) or int(db().points.get(id,0))<a.cost:return false
 for requirement in a.requires:
  if not has(id,requirement):return false
 if a.skill!="" and engine.service("skills").level(id,a.skill)<a.level:return false
 if not db().unlocked.has(id):db().unlocked[id]=[]
 db().unlocked[id].append(ability);db().points[id]=int(db().points.get(id,0))-a.cost;unlocked.emit(id,ability);return true
func modifier(id:String,stat:String)->float:
 var total=0.0
 for ability in db().unlocked.get(id,[]):total+=float(db().abilities[ability].passive.get(stat,0))
 return total
