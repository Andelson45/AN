extends "../core/servicio.gd"
## Catálogos por idioma, variables y plural, fallback sin cargar arte.
signal language_changed(id:String)
func setup(runtime:Node)->void:
 super.setup(runtime);key="localization";db().merge({"active":str(engine.profile.language),"catalogs":{},"fallback":"es"})
func add_catalog(locale:String,strings:Dictionary)->bool:
 if locale.is_empty():return false
 for id in strings:
  if not strings[id] is String and not strings[id] is Dictionary:return false
 db().catalogs[locale]=strings.duplicate(true);return true
func load_catalog(locale:String,path:String)->bool:
 var f=FileAccess.open(path,FileAccess.READ)
 if f==null:return false
 var obj=JSON.parse_string(f.get_as_text());f.close()
 return obj is Dictionary and add_catalog(locale,obj)
func select(locale:String)->bool:
 if not db().catalogs.has(locale):return false
 db().active=locale;language_changed.emit(locale);return true
func text(id:String,variables:Dictionary={},count:int=-1)->String:
 var v=db().catalogs.get(db().active,{}).get(id,db().catalogs.get(db().fallback,{}).get(id,id))
 if v is Dictionary:v=v.get("one" if count==1 else "other",id)
 var result=str(v)
 for k in variables:result=result.replace("{"+str(k)+"}",str(variables[k]))
 if count>=0:result=result.replace("{count}",str(count))
 return result
func missing(locale:String)->Array:
 var result=[]
 for id in db().catalogs.get(db().fallback,{}):
  if not db().catalogs.get(locale,{}).has(id):result.append(id)
 return result
