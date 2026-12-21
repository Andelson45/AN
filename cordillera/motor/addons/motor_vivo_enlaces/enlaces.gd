extends RefCounted
## Motor Vivo: puertos, portales o entradas. No toca escenas ni partidas.
## Marcadores con rol 'llegada' y 'amarre' son explícitamente distintos.
var destinos:Dictionary={}
var rutas:Dictionary={}

func registrar(id:StringName,llegada:Marker3D,accion:Marker3D=null,amarre:Marker3D=null,radio:=2.45)->bool:
 if id==&"" or destinos.has(id) or not is_instance_valid(llegada):return false
 if llegada==amarre or (accion!=null and accion==amarre):return false
 if not is_finite(radio) or radio<.35 or radio>8.:return false
 destinos[id]={"llegada":llegada,"accion":llegada if accion==null else accion,"amarre":amarre,"radio":radio}
 return true

func conectar(a:StringName,b:StringName,dos_sentidos:=true)->bool:
 if a==b or not destinos.has(a) or not destinos.has(b):return false
 if rutas.has(a) or (dos_sentidos and rutas.has(b)):return false
 rutas[a]=b
 if dos_sentidos:rutas[b]=a
 return true

func cercano(p:Vector3)->StringName:
 if not p.is_finite():return &""
 var elegido:=&""
 var minima:=INF
 for id:StringName in destinos:
  if not rutas.has(id):continue
  var d:Dictionary=destinos[id]
  var a:Variant=d.accion
  if not is_instance_valid(a) or not a.is_inside_tree():continue
  var distancia:float=a.global_position.distance_to(p)
  if distancia<=float(d.radio) and distancia<minima:
   elegido=id;minima=distancia
 return elegido

func llegada_de(id:StringName)->Marker3D:
 var p:Variant=destinos.get(id,{}).get("llegada")
 return (p as Marker3D) if is_instance_valid(p) and p.is_inside_tree() else null

func destino_desde(id:StringName)->StringName:
 var p:StringName=rutas.get(id,&"")
 return p if llegada_de(id)!=null and llegada_de(p)!=null else &""

func validar_apoyo(espacio:PhysicsDirectSpaceState3D,p:Vector3,excluir:Array[RID],mascara:=1)->Dictionary:
 if espacio==null or not p.is_finite():return {"ok":false,"causa":"sin_escena"}
 var y:=INF
 for lateral:Vector3 in [Vector3.ZERO,Vector3(.24,0,0),Vector3(-.24,0,0),Vector3(0,0,.24),Vector3(0,0,-.24)]:
  var base:=p+lateral
  var r:=PhysicsRayQueryParameters3D.create(base+Vector3.UP*.41,base-Vector3.UP*.29,mascara,excluir)
  var h:=espacio.intersect_ray(r)
  if h.is_empty():return {"ok":false,"causa":"sin_suelo"}
  if h.normal.y<.76 or absf(float(h.position.y)-p.y)>.27:return {"ok":false,"causa":"pendiente_o_desnivel"}
  if y==INF:y=h.position.y
  elif absf(float(h.position.y)-y)>.17:return {"ok":false,"causa":"borde"}
 var forma:=CapsuleShape3D.new()
 forma.radius=.305;forma.height=1.27
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=forma
 q.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,y+.658,p.z))
 q.collision_mask=mascara;q.exclude=excluir
 if not espacio.intersect_shape(q,1).is_empty():return {"ok":false,"causa":"espacio_ocupado"}
 return {"ok":true,"p":Vector3(p.x,y+.045,p.z)}
