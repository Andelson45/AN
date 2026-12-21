extends RefCounted
## Autoría y verificación de recorridos. No mueve actores ni otorga habilidades.
const TAGS_GUIA:={"agilidad_junco":"agilidad_junco","planeo_tilo":"planeo_tilo","hueco_tilo":"hueco_tilo"}
const MAX_RUTAS:=128
const MAX_PUNTOS:=18
const MAX_LARGO:=250.
const MAX_MUESTRAS:=256
const TECHO_BUSQUEDA:=6.
const PASO_LADO:=.12
const PENDIENTE_MIN:=.61
const CAIDA_SONDA:=.68
const SUBIDA_SONDA:=.35
const LADO_DESNIVEL:=.24
const DIF_MEDIDA:=.135
var _rutas:Dictionary={}

func registrar(def:Dictionary)->bool:
 var id:=str(def.get("id",""))
 if not _id_valido(id) or _rutas.has(id) or _rutas.size()>=MAX_RUTAS:return false
 var d:Variant=def.get("desde")
 var h:Variant=def.get("hasta")
 if not _es_punto(d) or not _es_punto(h):return false
 var w:Variant=def.get("ancho")
 var y:Variant=def.get("despeje")
 if not _medida(w) or not _medida(y):return false
 var v:Variant=def.get("via",[])
 if not v is Array and not v is PackedVector3Array:return false
 if v.size()>MAX_PUNTOS-2:return false
 var via:Array=[]
 for p in v:
  if not _es_punto(p):return false
  via.append(p)
 var t:=_etiquetas(def.get("tags",["normal"]))
 if t.is_empty():return false
 var requisitos:=PackedStringArray()
 if def.has("requisitos"):
  var entrada:Variant=def.requisitos
  if not (entrada is Array or entrada is PackedStringArray) or entrada.size()>8:return false
  requisitos=_etiquetas(entrada)
  if entrada.size()>0 and requisitos.is_empty():return false
 # Las etiquetas conocidas siempre conservan su requisito, aun si una
 # lista explícita de requisitos de autor está vacía o añade otra capacidad.
 for k in t:
  if TAGS_GUIA.has(k) and TAGS_GUIA[k] not in requisitos:requisitos.append(TAGS_GUIA[k])
 var nombre:=str(def.get("nombre",id)).strip_edges().left(96)
 var oblig:Variant=def.get("obligatoria",false)
 if not oblig is bool:return false
 _rutas[id]={"id":id,"nombre":nombre if not nombre.is_empty() else id,"desde":d,"hasta":h,"via":via,
  "ancho":float(w),"despeje":float(y),"obligatoria":oblig,"tags":t,"requisitos":requisitos}
 return true

func ids()->PackedStringArray:
 var orden:=PackedStringArray(_rutas.keys())
 orden.sort()
 return orden

func ficha(id:String,habilidades:Variant=[])->Dictionary:
 if not _rutas.has(id):return {}
 var r:Dictionary=_rutas[id]
 var x:=_resolver(r.desde)
 var y:=_resolver(r.hasta)
 var points:=PackedVector3Array()
 if x.is_finite():points.append(x)
 var lista:=x.is_finite() and y.is_finite()
 for p in r.via:
  var vp:=_resolver(p)
  if not vp.is_finite():lista=false
  else:points.append(vp)
 if y.is_finite():points.append(y)
 var hab:=_etiquetas(habilidades)
 var faltantes:=PackedStringArray()
 for k:String in r.requisitos:
  if k not in hab:faltantes.append(k)
 var l:=0.
 if lista:
  for i in range(1,points.size()):
   l+=points[i-1].distance_to(points[i])
 var advertencias:=PackedStringArray()
 if not lista:advertencias.append("marcador_fuera_de_escena")
 if lista and (l<.05 or l>MAX_LARGO):advertencias.append("longitud_fuera_de_rango")
 if not faltantes.is_empty():
  advertencias.append("obligatoria_habilidad_no_confirmada" if r.obligatoria else "opcional_habilidad_no_confirmada")
 return {"id":id,"nombre":r.nombre,"desde":x,"hasta":y,"puntos":points,
  "geometria_valida":lista and l>=.05 and l<=MAX_LARGO,"longitud":l,
  "tags":r.tags.duplicate(),"requisitos":r.requisitos.duplicate(),"faltantes":faltantes,
  "requisitos_confirmados":faltantes.is_empty(),"obligatoria":r.obligatoria,"opcional":not r.obligatoria,
  "ancho_declarado":r.ancho,"despeje_declarado":r.despeje,"advertencias":advertencias}

func sondear(id:String,mundo:World3D,mascara:int=1,paso:float=.45,habilidades:Variant=[])->Dictionary:
 var r:=ficha(id,habilidades)
 if r.is_empty():return {"ok":false,"motivo":"id_desconocido"}
 if not r.geometria_valida:return {"ok":false,"motivo":"geometria_invalida","ficha":r}
 if not is_instance_valid(mundo) or mascara<=0:return {"ok":false,"motivo":"sin_mundo_o_mascara","ficha":r}
 for origen in [_rutas[id].desde,_rutas[id].hasta]+_rutas[id].via:
  if origen is Marker3D and origen.get_world_3d()!=mundo:return {"ok":false,"motivo":"marcador_en_otro_mundo","ficha":r}
 var espacio:=mundo.direct_space_state
 if not is_instance_valid(espacio):return {"ok":false,"motivo":"fisica_no_disponible","ficha":r}
 var dt:=clampf(paso,.18,2.0) if is_finite(paso) else .45
 dt=maxf(dt,float(r.longitud)/float(MAX_MUESTRAS-MAX_PUNTOS-1))
 var ancho:=INF
 var despeje:=INF
 var muestras:=0
 var secas:=0
 var sin_suelo:=PackedVector3Array()
 var piso_vertices:=PackedVector3Array()
 var hay_tope_anchura:=false
 var medio:=clampf(float(r.ancho_declarado)*.5+.79,1.0,5.)
 var puntos:PackedVector3Array=r.puntos
 for i in range(1,puntos.size()):
  var a:=puntos[i-1]
  var b:=puntos[i]
  var delta:=b-a
  var h:=Vector3(delta.x,0.,delta.z)
  if h.length_squared()<.000002:
   # Un desplazamiento vertical deliberado no demuestra que se pueda subir.
   muestras+=1
   sin_suelo.append(a.lerp(b,.5))
   continue
  var lado:=h.normalized().cross(Vector3.UP)
  var partes:=maxi(1,ceili(delta.length()/dt))
  for j in range(0 if i==1 else 1,partes+1):
   var p:=a.lerp(b,float(j)/float(partes))
   muestras+=1
   var pie:=_suelo(espacio,p,mascara)
   if not pie.is_finite():
    sin_suelo.append(p)
    continue
   secas+=1
   piso_vertices.append(pie)
   var arriba:=espacio.intersect_ray(PhysicsRayQueryParameters3D.create(pie+Vector3.UP*.045,pie+Vector3.UP*TECHO_BUSQUEDA,mascara))
   if not arriba.is_empty():
    despeje=minf(despeje,maxf(0.,Vector3(arriba.position).y-pie.y))
   var a_lado:=_lateral(espacio,pie,lado,medio,mascara)
   var b_lado:=_lateral(espacio,pie,-lado,medio,mascara)
   var ancho_local:=a_lado+b_lado
   var acotado:=a_lado>=medio-.001 or b_lado>=medio-.001
   if ancho_local<ancho-.0001:
    ancho=ancho_local;hay_tope_anchura=acotado
   elif is_equal_approx(ancho_local,ancho) and not acotado:hay_tope_anchura=false
 var avisos:PackedStringArray=r.advertencias.duplicate()
 if not sin_suelo.is_empty():avisos.append("sondeo_sin_suelo_continuo")
 if secas<=0:avisos.append("ninguna_muestra_firme")
 if is_finite(ancho) and not hay_tope_anchura and ancho+DIF_MEDIDA<float(r.ancho_declarado):avisos.append("ancho_menor_al_declarado")
 if is_finite(despeje) and despeje+.035<float(r.despeje_declarado):avisos.append("despeje_menor_al_declarado")
 return {"ok":true,"ficha":r,"ancho_sondeado":ancho if secas>0 else -1.,
  "despeje_sondeado":despeje if secas>0 else -1.,"tope_despeje":TECHO_BUSQUEDA,
  "ancho_acotado_por_sondeo":hay_tope_anchura,"paso_max_aprox":dt,"muestras":muestras,
  "muestras_firmes":secas,"huecos":sin_suelo,"pisos":piso_vertices,"advertencias":avisos}

static func _suelo(e:PhysicsDirectSpaceState3D,p:Vector3,m:int)->Vector3:
 var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*SUBIDA_SONDA,p-Vector3.UP*CAIDA_SONDA,m)
 var s:=e.intersect_ray(q)
 return Vector3(s.position) if not s.is_empty() and Vector3(s.normal).y>=PENDIENTE_MIN else Vector3.INF

static func _lateral(e:PhysicsDirectSpaceState3D,p:Vector3,dir:Vector3,limite:float,m:int)->float:
 var libre:=limite
 var o:=p+Vector3.UP*.23
 var q:=e.intersect_ray(PhysicsRayQueryParameters3D.create(o,o+dir*limite,m))
 if not q.is_empty():libre=clampf(o.distance_to(Vector3(q.position)),0.,limite)
 var n:=maxi(1,ceili(libre/PASO_LADO))
 var ultimo:=0.
 for i in range(1,n+1):
  var t:=float(i)/float(n)*libre
  var suelo:=_suelo(e,p+dir*t,m)
  if not suelo.is_finite() or absf(suelo.y-p.y)>LADO_DESNIVEL:return ultimo
  ultimo=t
 return ultimo

static func _resolver(v:Variant)->Vector3:
 if v is Vector3:return v if v.is_finite() else Vector3.INF
 if v is Marker3D and is_instance_valid(v) and v.is_inside_tree():return v.global_position
 return Vector3.INF

static func _es_punto(v:Variant)->bool:
 return (v is Vector3 and v.is_finite()) or (v is Marker3D and is_instance_valid(v))

static func _medida(v:Variant)->bool:
 return (v is int or v is float) and is_finite(float(v)) and float(v)>=.08 and float(v)<=12.

static func _id_valido(s:String)->bool:
 if s.is_empty() or s.length()>96:return false
 for i in s.length():
  var c:=s.unicode_at(i)
  if not ((c>=48 and c<=57) or (c>=65 and c<=90) or (c>=97 and c<=122) or c in [45,46,47,95]):return false
 return true

static func _etiquetas(x:Variant)->PackedStringArray:
 if not x is PackedStringArray and not x is Array:return PackedStringArray()
 if x.size()>8:return PackedStringArray()
 var final:=PackedStringArray()
 for e in x:
  if not e is String and not e is StringName:return PackedStringArray()
  var k:=str(e)
  if not _id_valido(k):return PackedStringArray()
  if k not in final:final.append(k)
 return final
