extends "../core/servicio.gd"
signal solved(id:String,player:String)
func setup(runtime:Node)->void:
 super.setup(runtime);key="puzzles";db().merge({"puzzles":{},"progress":{}})
func define(id:String,sequence:Array,key_item:String="",consume_key:bool=false)->bool:
 if id.is_empty() or db().puzzles.has(id) or sequence.is_empty():return false
 db().puzzles[id]={"sequence":sequence.duplicate(),"key":key_item,"consume":consume_key};return true
func input(id:String,player:String,token:String)->bool:
 var p:Dictionary=db().puzzles.get(id,{})
 if p.is_empty() or engine.agent(player).is_empty():return false
 var k=id+"|"+player
 if not db().progress.has(k):db().progress[k]={"index":0,"solved":false}
 var s:Dictionary=db().progress[k]
 if s.solved:return false
 if token!=p.sequence[s.index]:s.index=1 if token==p.sequence[0] else 0;return false
 if s.index+1==p.sequence.size() and p.key!="":
  var inv=engine.service("inventory")
  if inv.count(player,p.key)<1:return false
  if p.consume and not inv.remove(player,p.key,1):return false
 s.index+=1
 if s.index>=p.sequence.size():
  s.solved=true;solved.emit(id,player);engine.publish("puzzle_solved",player,str(engine.agent(player).zone),[player],{"puzzle":id})
 return true
func is_solved(id:String,player:String)->bool:return bool(db().progress.get(id+"|"+player,{}).get("solved",false))
