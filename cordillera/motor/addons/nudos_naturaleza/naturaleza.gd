extends Node
## Vegetación portátil de Cordillera y Motor Vivo. No necesita Atlas ni recursos externos.
signal cosecha(datos:Dictionary)
const PLANTA:=preload("./planta.gd")
const CAPACIDAD_ACTIVA:=64
const MAX_HISTORIAL:=4096
const MAX_FILE:=850000
const MAX_RELOJ:=10000000.
const VERSION:=1
const TIPOS:={
 "manzano":["Manzano de collado","templado","hoja",3.50,.24,1.21,"694d36","68884e",.095,"manzana",4,32.,"d14e3c",.19],
 "abeto":["Abeto de torre","frío","conifera",5.45,.28,1.36,"594b3c","315b4b",.060,"piña",3,56.,"967051",.19],
 "abedul":["Abedul plateado","frío","hoja",4.45,.22,1.02,"a19582","8baa57",.099,"",0,0.,"ffffff",.16],
 "sauce":["Sauce verdeagua","húmedo","sauce",3.85,.27,1.46,"5f5b3b","638550",.155,"",0,0.,"ffffff",.18],
 "aliso":["Aliso de orilla","húmedo","hoja",4.45,.28,1.22,"685343","4b785b",.107,"semilla_aliso",3,42.,"a18356",.15],
 "mangle":["Mangle de bruma","costero","mangle",2.90,.26,1.34,"654b3b","427d66",.125,"propagulo_mangle",3,48.,"a49953",.17],
 "palmera":["Palmera de ensenada","costero","palma",4.66,.24,1.51,"816745","5c8b45",.170,"coco",3,55.,"967348",.24],
 "arbol_nube":["Árbol nube","cielo","nube",4.50,.28,1.59,"756381","8496c4",.129,"perla_de_rocío",4,40.,"e6badf",.22],
 "hongo_lumbre":["Hongo de lumbre","subsuelo","hongo",1.80,.22,.88,"815e61","ae6761",.060,"espora_lumbre",5,20.,"f1b375",.14],
 "liquen_cueva":["Liquen de cueva","subsuelo","liquen",.62,.13,.53,"4e605c","749f97",.026,"fibra_líquen",3,25.,"9bbfac",.12],
 "sauce_nube":["Sauce de la nube","cielo","sauce",4.65,.28,1.65,"70658c","9da7c8",.168,"",0,0.,"ffffff",.18],
 "frutal_nube":["Frutal del balcón celeste","cielo","nube",3.48,.25,1.35,"72658b","a48bc6",.127,"fruta_nube",4,30.,"edc2c4",.23],
 "hierba_brisa":["Hierba de la brisa","templado","hierba",.53,0.,.44,"5b7553","9ba55b",.215,"",0,0.,"ffffff",.16],
 "musgo_hondo":["Musgo hondo","subsuelo","musgo",.18,0.,.63,"526849","638869",.016,"",0,0.,"ffffff",.16], 
 "cerezo":["Cerezo rosado","templado","flor_cerezo",4.15,.26,1.60,"785746","c9829f",.112,"cereza",6,35.,"c42d52",.23],
 "naranjo":["Naranjo brillante","templado","copa_naranjo",3.50,.26,1.36,"695438","397454",.079,"naranja",5,38.,"ec8936",.35],
 "peral":["Peral de aguja","templado","copa_peral",4.76,.27,1.40,"6f5540","71904a",.095,"pera",5,43.,"bbbc54",.37],
 "ciruelo":["Ciruelo de cobre","templado","copa_ciruelo",3.64,.25,1.47,"553f3d","713d4d",.100,"ciruela",5,36.,"8b56b0",.31],
 "granado":["Granado abierto","templado","copa_granado",2.69,.23,1.39,"825741","6d8250",.105,"granada",4,40.,"bf5143",.37],
 "duraznero":["Duraznero de otoño","templado","copa_durazno",3.42,.25,1.51,"805742","8c9e52",.125,"durazno",5,36.,"eca270",.36],
 "lavanda":["Lavanda de ladera","templado","mata_lavanda",.73,0.,.58,"64805b","8d70b3",.185,"",0,0.,"ffffff",.16],
 "retama":["Retama de flor fina","templado","mata_retama",1.04,0.,.76,"6b7c4a","dfbc57",.153,"",0,0.,"ffffff",.16],
 "hortensia":["Hortensia de jardín","húmedo","mata_hortensia",.91,0.,.81,"527c59","8b86c7",.085,"",0,0.,"ffffff",.16],
 "helecho":["Helecho de sombra","húmedo","mata_helecho",.69,0.,.84,"62894f","82a365",.138,"",0,0.,"ffffff",.16],
 "cactus_candelabro":["Cactus candelabro","árido","candelabro",3.86,.32,1.75,"387260","528f6d",.0,"",0,0.,"ffffff",.16],
 "agave_duna":["Agave de duna","árido","roseta_agave",.94,0.,1.08,"537a70","72968b",.031,"",0,0.,"ffffff",.16],
 "matorral_seco":["Matorral seco","árido","matorral_arido",.81,0.,.96,"745e42","958453",.061,"",0,0.,"ffffff",.16],
}
var hora:=0.
var _semilla:=0
var _archivo:=""
var _activas:Dictionary={}
var _registros:Dictionary={}
var _reloj_viento:=0.
var _acumulado:=0.
var _viento:=Vector2.RIGHT
var _fuerza:=0.
var _listo:=false

func _ready()->void:set_process(false)

func configurar(semilla:int,archivo:String="")->bool:
 _limpiar_libres()
 if not _activas.is_empty():return false
 if not archivo.is_empty() and not _ruta_valida(archivo):return false
 var lectura:Dictionary={}
 if not archivo.is_empty() and (FileAccess.file_exists(archivo) or FileAccess.file_exists(archivo+".bak")):
  lectura=_leer(archivo,semilla)
  if lectura.is_empty():lectura=_leer(archivo+".bak",semilla)
  if lectura.is_empty():return false
 _semilla=semilla;_archivo=archivo;_listo=true
 hora=float(lectura.get("hora",0.))
 _registros=lectura.get("registros",{}).duplicate(true)
 return true

static func especies()->PackedStringArray:
 var e:=PackedStringArray(TIPOS.keys());e.sort()
 return e

static func perfil(id:String)->Dictionary:
 if not TIPOS.has(id):return {}
 var d:Array=TIPOS[id]
 return {"id":id,"nombre":d[0],"bioma":d[1],"forma":d[2],"alto":float(d[3]),
  "radio":float(d[4]),"copa":float(d[5]),"madera":Color(d[6]),"color":Color(d[7]),
  "flex":float(d[8]),"producto":d[9],"cantidad":int(d[10]),"rebrote":float(d[11]),
  "fruto_color":Color(d[12]),"tam_fruto":float(d[13]),"solida":float(d[4])>.0}

func plantar(id:String,especie:String,pos:Vector3,padre:Node3D)->Node3D:
 if not _listo or not _id_valido(id) or not pos.is_finite() or not is_instance_valid(padre) or not padre.is_inside_tree() or padre.is_queued_for_deletion():return null
 var datos:=perfil(especie)
 if datos.is_empty():return null
 _limpiar_libres()
 if _activas.has(id):
  var original:Node3D=_activas[id]
  return original if original.especie==especie and original.get_parent()==padre and original.position.is_equal_approx(pos) else null
 if _activas.size()>=CAPACIDAD_ACTIVA:return null
 if _registros.has(id) and str(_registros[id].especie)!=especie:return null
 var p:=PLANTA.new()
 p.name="Planta "+id.replace("/","_")
 p.position=pos
 p.construir(id,datos,hash("%d|%s|%s"%[_semilla,id,especie]))
 padre.add_child(p,true)
 _activas[id]=p
 p.mostrar_frutos(_cantidad(id,datos))
 p.mecer(_reloj_viento,_viento,_fuerza)
 if _fuerza>0. and is_inside_tree():set_process(true)
 return p

func retirar(id:String)->bool:
 if not _activas.has(id):return false
 var n:Variant=_activas[id]
 _activas.erase(id)
 if is_instance_valid(n):
  if is_instance_valid(n.get_parent()):n.get_parent().remove_child(n)
  n.queue_free()
 if _activas.is_empty():set_process(false)
 return true

func ficha(id:String)->Dictionary:
 var s:Variant=_activas.get(id)
 var especie:String=""
 if is_instance_valid(s) and not s.is_queued_for_deletion():especie=s.especie
 elif _registros.has(id):especie=str(_registros[id].especie)
 else:return {}
 var datos:=perfil(especie)
 datos["planta"]=id
 datos["disponibles"]=_cantidad(id,datos)
 datos["restante_horas"]=maxf(0.,float(_registros.get(id,{}).get("vuelve",hora))-hora)
 return datos

func cosechar(id:String)->Dictionary:
 if not _listo or not _activas.has(id) or not is_instance_valid(_activas[id]) or _activas[id].is_queued_for_deletion():
  return _no(id,"planta_no_activa")
 var f:=ficha(id)
 if int(f.cantidad)<=0:return _no(id,"sin_cosecha")
 if f.disponibles<=0:return _no(id,"regenerando")
 if not _registros.has(id) and _registros.size()>=MAX_HISTORIAL:return _no(id,"historial_lleno")
 var anterior:Variant=_registros.get(id)
 _registros[id]={"especie":f.id,"vuelve":minf(MAX_RELOJ,hora+float(f.rebrote))}
 if float(_registros[id].vuelve)<=hora:
  if anterior==null:_registros.erase(id)
  else:_registros[id]=anterior
  return _no(id,"reloj_fuera_de_rango")
 if not _archivo.is_empty() and not guardar():
  if anterior==null:_registros.erase(id)
  else:_registros[id]=anterior
  return _no(id,"guardado_no_disponible")
 _activas[id].mostrar_frutos(0)
 var r:Dictionary={"ok":true,"id":id,"especie":f.id,"producto":f.producto,"cantidad":int(f.disponibles),"motivo":"","vuelve":_registros[id].vuelve}
 cosecha.emit(r.duplicate(true))
 return r

func avanzar(horas:float)->void:
 if not _listo or not is_finite(horas) or horas<=0.:return
 hora=minf(MAX_RELOJ,hora+horas)
 _limpiar_libres()
 for id:String in _activas:
  var p:Node3D=_activas[id]
  p.mostrar_frutos(_cantidad(id,p.ficha))

func viento(direccion:Vector2,fuerza:float)->void:
 if not direccion.is_finite() or not is_finite(fuerza):return
 _viento=direccion.normalized()
 _fuerza=clampf(fuerza,0.,1.) if not _viento.is_zero_approx() else 0.
 _limpiar_libres()
 set_process(not _activas.is_empty() and _fuerza>0.)
 if _fuerza<=0.:
  for n:Node3D in _activas.values():n.mecer(_reloj_viento,Vector2.ZERO,0.)

func _process(dt:float)->void:
 _reloj_viento=fmod(_reloj_viento+dt,48000.)
 _acumulado+=dt
 if _acumulado<.058:return
 _acumulado=fmod(_acumulado,.058)
 _limpiar_libres()
 for n:Node3D in _activas.values():n.mecer(_reloj_viento,_viento,_fuerza)
 if _activas.is_empty():set_process(false)

func activas()->int:
 _limpiar_libres()
 return _activas.size()

func guardar()->bool:
 if not _listo:return false
 if _archivo.is_empty():return true
 var dir:=ProjectSettings.globalize_path(_archivo.get_base_dir())
 if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir)!=OK:return false
 var tmp:=_archivo+".tmp"
 var pp:=ProjectSettings.globalize_path(_archivo)
 var tp:=ProjectSettings.globalize_path(tmp)
 var bp:=ProjectSettings.globalize_path(_archivo+".bak")
 var f:=FileAccess.open(tmp,FileAccess.WRITE)
 if f==null:return false
 f.store_string(JSON.stringify({"v":VERSION,"semilla":str(_semilla),"hora":hora,"registros":_registros}))
 f.flush()
 var bien:=f.get_error()==OK
 f.close()
 if not bien:return false
 # Guarda el último fichero válido si una escritura se interrumpe.
 if FileAccess.file_exists(_archivo):
  if FileAccess.file_exists(_archivo+".bak") and DirAccess.remove_absolute(bp)!=OK:return false
  if DirAccess.rename_absolute(pp,bp)!=OK:return false
 if DirAccess.rename_absolute(tp,pp)!=OK:
  if FileAccess.file_exists(_archivo+".bak"):DirAccess.rename_absolute(bp,pp)
  return false
 return true

func _leer(path:String,semilla:int)->Dictionary:
 var f:=FileAccess.open(path,FileAccess.READ)
 if f==null or f.get_length()>MAX_FILE:return {}
 var x:Variant=JSON.parse_string(f.get_as_text())
 if not x is Dictionary or x.get("v")!=VERSION or x.get("semilla")!=str(semilla) or not x.get("registros") is Dictionary:return {}
 var t:Variant=x.get("hora")
 if not _numero(t,MAX_RELOJ) or x.registros.size()>MAX_HISTORIAL:return {}
 for id in x.registros:
  var d:Variant=x.registros[id]
  if not _id_valido(str(id)) or not d is Dictionary:return {}
  if not TIPOS.has(str(d.get("especie",""))) or not _numero(d.get("vuelve"),MAX_RELOJ):return {}
 return x

func _cantidad(id:String,f:Dictionary)->int:
 return int(f.cantidad) if hora>=float(_registros.get(id,{}).get("vuelve",0.)) else 0.

func _limpiar_libres()->void:
 for id in _activas.keys():
  var n:Variant=_activas[id]
  if not is_instance_valid(n) or n.is_queued_for_deletion() or not n.is_inside_tree():_activas.erase(id)

static func _id_valido(id:String)->bool:
 return not id.is_empty() and id==id.strip_edges() and id.length()<=96 and not id.contains("\n") and not id.contains("\r")

static func _ruta_valida(p:String)->bool:
 return (p.begins_with("user://") and p.ends_with(".json") and p.length()<=180
  and not p.contains("..") and not p.contains("\\") and not p.trim_prefix("user://").begins_with("/")
  and not p.trim_prefix("user://").contains(":"))

static func _numero(v:Variant,maximo:float)->bool:
 return (v is int or v is float) and is_finite(float(v)) and float(v)>=0. and float(v)<=maximo

static func _no(id:String,motivo:String)->Dictionary:
 return {"ok":false,"id":id,"especie":"","producto":"","cantidad":0,"motivo":motivo}
