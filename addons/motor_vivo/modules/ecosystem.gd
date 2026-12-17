extends "../core/servicio.gd"
## Reproducción y migraciones de especies por región, población agregada para lo remoto.
func setup(runtime:Node)->void:
 super.setup(runtime);key="ecosystem";db().merge({"species":{},"habitats":{},"date":int(engine.state.minute/1440.0),"counts":{},"newborns":0,"materialized":{}})
func species(id:String,diet:String,days:int,cap:int=40,migrate:bool=false)->bool:
 if id.is_empty() or days<1 or cap<1:return false
 db().species[id]={"diet":diet,"birth_days":days,"cap":cap,"migrate":migrate};return true
func habitat(id:String,zone:String,pos:Vector3,capacity:int,neighbor:String="")->bool:
 if id.is_empty() or capacity<=0:return false
 db().habitats[id]={"zone":zone,"position":pos,"capacity":capacity,"neighbor":neighbor};return true
func population(species_id:String,habitat_id:String,number:int)->bool:
 if not db().species.has(species_id) or not db().habitats.has(habitat_id) or number<0:return false
 db().counts[species_id+"|"+habitat_id]={"species":species_id,"habitat":habitat_id,"count":mini(number,int(db().habitats[habitat_id].capacity)),"births":0};return true
func tick(_dt:float)->void:
 var day=int(engine.state.minute/1440.0)
 if day<=db().date:return
 db().date+=1
 for k in db().counts.keys():
  var p:Dictionary=db().counts[k];var s:Dictionary=db().species[p.species];var h:Dictionary=db().habitats[p.habitat]
  if db().date%int(s.birth_days)==0 and p.count>=2:
   var births=clampi(int(p.count/4),0,maxi(0,mini(int(h.capacity),int(s.cap))-p.count))
   p.count+=births;p.births+=births;db().newborns+=births
  var w:Dictionary=engine.service("weather").current(h.zone)
  if s.migrate and w.severity>=3 and db().habitats.has(h.neighbor):
   var target=p.species+"|"+h.neighbor
   if not db().counts.has(target):continue
   var dest:Dictionary=db().counts[target];var n=mini(maxi(0,int(p.count/5)),maxi(0,int(db().habitats[h.neighbor].capacity)-dest.count));p.count-=n;dest.count+=n

func materialize(species_id:String,habitat_id:String,maximum:int=8)->Array:
 var k=species_id+"|"+habitat_id
 var p:Dictionary=db().counts.get(k,{})
 if p.is_empty():return []
 if not db().materialized.has(k):db().materialized[k]=[]
 var result:Array=db().materialized[k];var h:Dictionary=db().habitats[habitat_id];var s:Dictionary=db().species[species_id]
 if engine.lod(h.position)>1:return result.duplicate()
 var limit=mini(int(p.count),clampi(maximum,0,32))
 while result.size()<limit:
  var id="animal_"+species_id+"_"+habitat_id+"_"+str(result.size())
  var pos:Vector3=h.position+Vector3(result.size()%4,0,int(result.size()/4))
  if not engine.register_agent(id,{"species":species_id,"name":species_id,"role":"predator" if s.diet=="carnivore" else "animal","zone":h.zone,"position":pos,"home":pos,"work":pos,"food":pos,"water":pos}):break
  engine.service("fauna").register(id,s.diet);result.append(id)
 return result.duplicate()
