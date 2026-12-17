extends "../core/servicio.gd"
## Árbol declarativo interpretado sin eval, puntuación de metas, reglas y recuerdos de hábitos.
func setup(runtime:Node)->void:
 super.setup(runtime);key="behavior";db().merge({"trees":{},"bindings":{},"habits":{},"flags":{},"outcomes":{},"trace":{}})
func register(id:String,tree:Dictionary)->bool:
 if id.is_empty() or tree.is_empty() or not _valid(tree,0):return false
 db().trees[id]=tree.duplicate(true);return true
func _valid(n:Dictionary,depth:int)->bool:
 if depth>10:return false
 if n.get("type") in ["selector","sequence"]:
  if not n.get("children") is Array or n.children.size()>16:return false
  for child in n.children:
   if not child is Dictionary or not _valid(child,depth+1):return false
  return true
 return n.get("type") in ["condition","action"]
func assign(agent_id:String,tree:String)->bool:
 if engine.agent(agent_id).is_empty() or not db().trees.has(tree):return false
 db().bindings[agent_id]=tree;return true
func flag(id:String,value:bool)->void:db().flags[id]=value
func _run(n:Dictionary,a:Dictionary,budget:Array,plan:Array)->bool:
 budget[0]-=1
 if budget[0]<0:return false
 match n.type:
  "condition":
   var value=a.get(str(n.get("field","")),db().flags.get(str(n.get("field","")),false))
   var expected=n.get("value",true)
   match n.get("op","eq"):
    "gt":return float(value)>float(expected)
    "lt":return float(value)<float(expected)
    "neq":return value!=expected
    _:return value==expected
  "action":
   var target=a.get(str(n.get("target","position")),a.position)
   if not target is Vector3:return false
   plan.append({"name":str(n.get("action","idle")),"target":target});return true
  "selector":
   for child in n.children:
    var temp=[]
    if _run(child,a,budget,temp):plan.append_array(temp);return true
   return false
  "sequence":
   var temp=[]
   for child in n.children:
    if not _run(child,a,budget,temp):return false
   plan.append_array(temp);return true
 return false
func evaluate(a:Dictionary,elapsed:float)->void:
 if a.get("controlled",false) or not a.alive:return
 if not db().habits.has(a.id):db().habits[a.id]={}
 var h:Dictionary=db().habits[a.id]
 if a.position.distance_to(a.target)<2.0:
  var k=str(int(float(engine.state.minute)/360.0)%4)+":"+a.action
  h[k]=minf(100.0,float(h.get(k,0))+elapsed/60.0)
  if h.size()>16:h.erase(h.keys()[0])
 # Los árboles pueden asumir el control mediante una opción explícita.
 if not db().bindings.has(a.id):return
 if not a.get("tree_overrides_safety",false) and (a.reason.begins_with("riesgo reciente") or a.reason.begins_with("confianza")):return
 var tree:Dictionary=db().trees.get(db().bindings[a.id],{})
 if tree.is_empty():return
 var plan=[];var budget=[48]
 if _run(tree,a,budget,plan) and not plan.is_empty():
  var choice=plan[0];engine.decide(a.id,choice.name,"árbol declarativo",choice.target)
  db().trace[a.id]=choice.name
func on_event(e:Dictionary)->void:
 if not e.actor.is_empty() and e.kind in ["gather","trade","defeat","aid","attack","theft"]:
  var a:Dictionary=engine.agent(e.actor)
  if not a.is_empty():
   engine.service("mind").learn(a.id,str(e.kind),-0.3 if e.kind in ["attack","theft"] else 0.4)

