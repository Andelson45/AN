extends "../core/servicio.gd"
## Perfiles optativos: decisiones por agente dentro del presupuesto y LOD original.
const Catalog=preload("../campo/catalogo.gd")
const ABILITIES={
 "aliento":{"mana":22.0,"range":7.0,"cooldown":20.0,"damage":18.0,"element":"fire"},
 "ola":{"mana":18.0,"range":6.0,"cooldown":15.0,"damage":12.0,"element":"water"},
 "rafaga":{"mana":15.0,"range":6.0,"cooldown":12.0,"damage":9.0,"element":"air"},
 "descarga":{"mana":24.0,"range":8.0,"cooldown":22.0,"damage":20.0,"element":"lightning"},
 "escudo":{"mana":15.0,"range":0.0,"cooldown":35.0,"defense":.55},
 "sanacion":{"mana":20.0,"range":4.0,"cooldown":60.0,"heal":18.0}
}
signal creature_action(id:String,action:String,detail:Dictionary)
func setup(runtime:Node)->void:
 super.setup(runtime);key="creatures"
 db().merge({"profiles":Catalog.PROFILES.duplicate(true),"agents":{},"vision_examples":[],"groups":{}})
func profile_of(id:String)->Dictionary:
 return db().profiles.get(db().agents.get(id,{}).get("profile",""),{})
func record(id:String)->Dictionary:
 return db().agents.get(id,{}).duplicate(true)
func define_profile(id:String,data:Dictionary)->bool:
 if id=="" or db().profiles.size()>=256 or db().profiles.has(id):return false
 if not (data.get("pattern") in ["human","vehicle","livestock","companion","prey","stalker","pack","territorial","aerial","guardian","aquatic","elemental"] and data.get("cycle") in ["day","night","any"] and data.get("kind") in ["human","vehicle","animal","myth","elemental"] and data.get("words") is Array and data.get("label") is String):return false
 if str(data.get("ability",""))!="" and not ABILITIES.has(data.ability):return false
 db().profiles[id]=data.duplicate(true);return true
func preview(ids:Array,description:String,default_level:int=5)->Dictionary:
 var proposal=Catalog.describe(description,default_level,db().profiles)
 var valid=[];var invalid=[];var previous={}
 for id in ids:
  var a:Dictionary=engine.agent(str(id))
  if a.is_empty() or a.get("canon",false) or a.get("mission_locked",false) or not a.alive:invalid.append(str(id))
  elif not str(id) in valid:valid.append(str(id));previous[str(id)]={"profile":record(str(id)).get("profile",""),"intelligence":record(str(id)).get("intelligence",0)}
 proposal.merge({"ids":valid,"invalid":invalid,"previous":previous});return proposal
func apply_preview(preview_data:Dictionary,chosen:String="",level:int=-1)->Dictionary:
 var id=str(preview_data.get("profile","")) if chosen=="" else chosen
 var rank=int(preview_data.get("intelligence",5)) if level<0 else level
 var ids=preview_data.get("ids",[])
 if not db().profiles.has(id) or not ids is Array or ids.is_empty() or ids.size()>engine.profile.simulation.agent_cap or rank<1 or rank>10 or not preview_data.get("invalid",[]).is_empty():return {"ok":false,"reason":"Revisa perfil, selección y nivel","count":0}
 for agent_id in ids:
  var a:Dictionary=engine.agent(str(agent_id))
  if a.is_empty() or not a.alive or a.get("canon",false) or a.get("mission_locked",false) or {"profile":record(str(agent_id)).get("profile",""),"intelligence":record(str(agent_id)).get("intelligence",0)}!=preview_data.get("previous",{}).get(str(agent_id),{}):
   return {"ok":false,"reason":"Selección cambió o NPC protegido; vuelve a previsualizar","count":0}
 for agent_id in ids:assign(str(agent_id),id,rank)
 return {"ok":true,"reason":"Perfiles asignados sin cambiar identidad ni malla","count":ids.size()}
func assign(id:String,profile_id:String,rank:int=5)->bool:
 var a:Dictionary=engine.agent(id)
 if a.is_empty() or not a.alive or a.get("canon",false) or a.get("mission_locked",false) or not db().profiles.has(profile_id) or rank<1 or rank>10:return false
 # LOD a.level se conserva; no es el nivel de inteligencia.
 var old:Dictionary=db().agents.get(id,{})
 var group_id=str(old.get("group",""))
 if group_id!="" and db().profiles[profile_id].pattern!="pack":
  var g:Dictionary=db().groups.get(group_id,{})
  if not g.is_empty():
   g.members.erase(id)
   if g.leader==id:
    if g.members.is_empty():db().groups.erase(group_id)
    else:g.leader=g.members[0]
  group_id=""
 db().agents[id]={"profile":profile_id,"intelligence":rank,"mana":float(old.get("mana",100.0)),"cooldown":old.get("cooldown",{}).duplicate(true),"last_action":"","threat":"","threat_until":0.0,"auto_cast":bool(old.get("auto_cast",false)),"group":group_id}
 a["intelligence"]=rank;a["creature_profile"]=profile_id
 return true
func set_auto_cast(id:String,enabled:bool)->bool:
 if not db().agents.has(id):return false
 db().agents[id].auto_cast=enabled;return true
func group(id:String,leader:String,members:Array)->bool:
 if id=="" or members.size()>16 or not leader in members or db().groups.has(id):return false
 var unique=[]
 for member in members:
  if not db().agents.has(member) or profile_of(member).pattern!="pack" or str(db().agents[member].group)!="" or member in unique:return false
  unique.append(member)
 db().groups[id]={"leader":leader,"members":unique}
 for member in unique:db().agents[member].group=id
 return true
func group_alert(id:String,threat:String,minutes:float=20)->int:
 var g:Dictionary=db().groups.get(id,{});var seen=0
 for member in g.get("members",[]):
  if alert(member,threat,minutes):seen+=1
 return seen
func alert(id:String,threat_id:String,minutes:float=20.0)->bool:
 var r:Dictionary=db().agents.get(id,{})
 var a:Dictionary=engine.agent(id);var danger:Dictionary=engine.agent(threat_id)
 if id==threat_id or not is_finite(minutes) or r.is_empty() or a.is_empty() or danger.is_empty() or a.zone!=danger.zone or a.position.distance_to(danger.position)>5.0+float(r.intelligence)*1.5:return false
 r.threat=threat_id;r.threat_until=float(engine.state.minute)+maxf(1,minutes)
 return true
func _choose(id:String,action:String,reason:String,target:Vector3)->void:
 var r:Dictionary=db().agents[id]
 engine.decide(id,action,reason,target)
 if r.last_action!=action:
  r.last_action=action;creature_action.emit(id,action,{"reason":reason,"target":target})
func manages(id:String)->bool:
 var a:Dictionary=engine.agent(id)
 return not a.is_empty() and not a.get("mission_locked",false) and not a.get("controlled",false) and not a.get("canon",false) and not profile_of(id).is_empty() and profile_of(id).kind!="human"
func evaluate_agent(a:Dictionary,minutes:float)->void:
 if not manages(a.id) or engine.service("fauna").is_held(a.id):return
 var r:Dictionary=db().agents[a.id];var p:Dictionary=profile_of(a.id)
 if p.is_empty():return
 r.mana=minf(100.0,float(r.mana)+minutes*.13)
 if p.kind=="human":return
 if p.kind=="vehicle":_choose(a.id,"estacionado","sin orden del conductor",a.position);return
 var w:Dictionary=engine.service("weather").current(a.zone);var wet=w.kind in ["rain","storm","snow","blizzard"]
 var night=w.hour<6 or w.hour>=19
 var danger=engine.agent(str(r.threat))
 if float(engine.state.minute)<float(r.threat_until) and not danger.is_empty() and danger.alive and danger.zone==a.zone:
  if p.pattern in ["prey","livestock","companion","stalker"] or (p.pattern=="pack" and r.intelligence<4) or (r.intelligence>=7 and a.health<35):
   _choose(a.id,"huir","amenaza percibida",a.home);return
  _choose(a.id,"defender_territorio","amenaza percibida",a.home)
  if r.get("auto_cast",false) and p.kind in ["myth","elemental"] and not danger.get("canon",false) and not danger.get("mission_locked",false):cast(a.id,danger.id)
  return
 if p.kind!="elemental" and p.kind!="myth":
  if float(a.thirst)>65:_choose(a.id,"beber","sed prioritaria",a.water);return
  if float(a.hunger)>72:_choose(a.id,"comer","hambre prioritaria",a.food);return
 if r.intelligence>=3 and wet and (p.element=="fire" or p.pattern in ["livestock","companion","prey"]):
  _choose(a.id,"refugiar","lluvia; busca abrigo",a.home);return
 if p.kind=="elemental":
  match p.element:
   "fire":
    _choose(a.id,"absorber_calor" if not night else "mantener_llama","afinidad de fuego",a.work);return
   "water":
    _choose(a.id,"absorber_lluvia" if wet else "buscar_agua","afinidad acuática",a.water);return
   "earth":_choose(a.id,"custodiar","afinidad terrestre",a.home);return
   "air":
    _choose(a.id,"flotar_viento" if float(w.wind)>.4 else "patrullar_aire","afinidad aérea",a.work+Vector3.UP*2);return
   "ice":
    _choose(a.id,"cristalizar" if w.temperature<8 else "buscar_frio","afinidad fría",a.home);return
   "lightning":
    _choose(a.id,"cargar_tormenta" if w.kind=="storm" else "vagar","afinidad eléctrica",a.work);return
   "light":
    _choose(a.id,"irradiar" if not night else "descansar","afinidad luminosa",a.work if not night else a.home);return
   "shadow":
    _choose(a.id,"acechar" if night else "refugiar","afinidad nocturna",a.work if night else a.home);return
 if (p.cycle=="day" and night) or (p.cycle=="night" and not night):
  _choose(a.id,"descansar","ciclo de la especie",a.home);return
 match p.pattern:
  "livestock":_choose(a.id,"pastar","rutina doméstica",a.food)
  "companion":
   var owner_id=str(engine.service("fauna").db().animals.get(a.id,{}).get("owner",""))
   var owner:Dictionary=engine.agent(owner_id)
   var target=a.work
   if not owner.is_empty() and owner.alive and owner.zone==a.zone and owner.position.distance_to(a.position)<18:target=owner.position
   _choose(a.id,"seguir","vínculo doméstico",target)
  "prey":_choose(a.id,"forrajear","buscar alimento y vigilar",a.food)
  "stalker":_choose(a.id,"acechar","actividad nocturna",a.work)
  "pack":
   var g:Dictionary=db().groups.get(str(r.get("group","")),{})
   var leader:Dictionary=engine.agent(str(g.get("leader","")))
   if not leader.is_empty() and leader.id!=a.id and leader.alive and leader.zone==a.zone:
    var offset=Vector3(1.4,0,-1.4)*float(g.members.find(a.id)%3+1)
    _choose(a.id,"seguir_manada","seguir líder de manada",leader.position+offset)
   else:_choose(a.id,"patrullar_manada","instinto social",a.work)
  "territorial":_choose(a.id,"vigilar_territorio","proteger hábitat",a.work)
  "aerial":_choose(a.id,"sobrevolar","recorrer hábitat",a.work+Vector3.UP*2)
  "guardian":_choose(a.id,"custodiar","proteger lugar",a.home)
  "aquatic":_choose(a.id,"nadar","instinto acuático",a.water)
  _:_choose(a.id,"idle","sin objetivo",a.position)
func cast(id:String,target:String="")->Dictionary:
 var r:Dictionary=db().agents.get(id,{});var p:Dictionary=profile_of(id);var a:Dictionary=engine.agent(id)
 if r.is_empty() or a.is_empty() or not a.alive:return {"ok":false,"reason":"Criatura no disponible"}
 var ability=str(p.get("ability",""));var spec:Dictionary=ABILITIES.get(ability,{})
 var now=float(engine.state.minute)
 if spec.is_empty() or float(r.mana)<float(spec.mana) or now<float(r.cooldown.get(ability,0)):return {"ok":false,"reason":"Sin habilidad, maná insuficiente o descanso"}
 var combat=engine.service("combat")
 var success=false
 if spec.has("defense"):success=combat.defend(id,spec.defense,5.0)
 else:
  var b:Dictionary=engine.agent(target)
  if b.is_empty() or not b.alive or b.zone!=a.zone or a.position.distance_to(b.position)>float(spec.range):return {"ok":false,"reason":"Objetivo fuera de alcance"}
  if spec.has("heal"):
   if b.health>=100:return {"ok":false,"reason":"Objetivo sano"}
   b.health=minf(100,float(b.health)+float(spec.heal));success=true
  else:
   var factor=1.0;var other=profile_of(target)
   if other.get("element","")==spec.element:factor=.4
   elif [spec.element,other.get("element","")] in [["fire","ice"],["water","fire"],["fire","earth"]]:factor=1.4
   success=bool(combat.attack(id,target,float(spec.damage)*factor,float(spec.range),.5).get("success",false))
 if not success:return {"ok":false,"reason":"Acción rechazada"}
 r.mana-=float(spec.mana);r.cooldown[ability]=now+float(spec.cooldown)
 engine.publish("creature_ability",id,a.zone,[id],{"ability":ability,"target":target})
 creature_action.emit(id,"habilidad_"+ability,{"target":target,"ability":ability})
 return {"ok":true,"ability":ability,"mana":r.mana}
