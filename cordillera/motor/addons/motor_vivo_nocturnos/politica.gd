extends RefCounted
## Solo decide cuándo y dónde. No crea nodos, no lee Input y no mueve ni daña.
const INICIO := 20.0
const FINAL := 5.0
const MINIMA := 17.0
const ALCANCE := 55.0
var fichas:Dictionary={}
var visitas:Dictionary={}
var activo:=&""
var noche:=false
var habilitado:=true

func registrar(id:StringName,perfil:StringName,sitio:Vector3,bioma:StringName)->bool:
 if id==&"" or perfil==&"" or bioma==&"" or not sitio.is_finite() or fichas.has(id):return false
 fichas[id]={"perfil":perfil,"p":sitio,"bioma":bioma}
 return true

func hora(h:float)->bool:
 if not is_finite(h):return noche
 h=fposmod(h,24.)
 var ahora:=h>=INICIO or h<FINAL
 if ahora and not noche:visitas.clear()
 noche=ahora
 return noche

func candidato(p:Vector3,bioma:StringName,exterior:bool,progreso:bool,zona_segura:bool)->StringName:
 if not habilitado or not noche or not exterior or not progreso or zona_segura or activo!=&"" or not p.is_finite():return &""
 var candidato_id:=&""
 var mejor:=ALCANCE*ALCANCE
 for id:StringName in fichas:
  var f:Dictionary=fichas[id]
  if visitas.has(id) or StringName(f.bioma)!=bioma:continue
  var d:=p.distance_squared_to(f.p)
  if d>=MINIMA*MINIMA and d<=mejor:
   candidato_id=id
   mejor=d
 return candidato_id

func reservar(id:StringName)->bool:
 if not habilitado or not noche or activo!=&"" or not fichas.has(id) or visitas.has(id):return false
 activo=id
 visitas[id]=true
 return true

func liberar(id:StringName)->bool:
 if id==&"" or activo!=id:return false
 activo=&""
 return true
