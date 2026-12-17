extends RefCounted
## Carga recursos JSON declarativos. Los errores se devuelven; no evalúa scripts.
const TYPES=["npc","behavior","quest","item","recipe","puzzle","localization","ability","animation"]
static func validate(d:Dictionary)->String:
 if not str(d.get("type","")) in TYPES:return "Tipo desconocido"
 var id=str(d.get("id",""))
 if id.is_empty() or id.length()>64:return "ID requerido (máx.64)"
 for c in id:
  if not c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-":return "ID inválido"
 if not d.get("data") is Dictionary:return "data debe ser un objeto"
 return ""
static func read(path:String)->Dictionary:
 var f=FileAccess.open(path,FileAccess.READ)
 if f==null:return {}
 var raw=JSON.parse_string(f.get_as_text());f.close()
 if raw is Dictionary and validate(raw)=="":return raw
 return {}
static func apply(runtime:Node,record:Dictionary)->bool:
 if validate(record)!="":return false
 var id=str(record.id);var d:Dictionary=record.data.duplicate(true)
 match record.type:
  "npc":
   for k in ["position","target","home","work","food","water"]:
    if d.get(k) is Array and d[k].size()==3:d[k]=Vector3(float(d[k][0]),float(d[k][1]),float(d[k][2]))
   return runtime.register_agent(id,d)
  "behavior":return runtime.service("behavior")!=null and runtime.service("behavior").register(id,d)
  "quest":return runtime.service("quests")!=null and runtime.service("quests").register(id,str(d.get("title",id)),d.get("steps",[]),d.get("reward",{}))
  "item":
   if float(d.get("weight",-1.0))<0 or int(d.get("price",-1))<0:return false
   runtime.profile.items[id]=d;return true
  "recipe":
   if not d.get("inputs") is Dictionary or not d.get("output") is Dictionary:return false
   runtime.profile.recipes[id]=d;return true
  "puzzle":return runtime.service("puzzles")!=null and runtime.service("puzzles").define(id,d.get("sequence",[]),str(d.get("key","")),bool(d.get("consume",false)))
  "localization":return runtime.service("localization")!=null and runtime.service("localization").add_catalog(id,d)
  "ability":return runtime.service("progression")!=null and runtime.service("progression").define(id,d.get("requires",[]),str(d.get("skill","")),int(d.get("level",1)),int(d.get("cost",1)),d.get("passive",{}))
  "animation":
   if not d.get("actions") is Dictionary:return false
   if not runtime.profile.has("animation_manifests"):runtime.profile.animation_manifests={}
   runtime.profile.animation_manifests[id]=d.duplicate(true);return true
 return false
