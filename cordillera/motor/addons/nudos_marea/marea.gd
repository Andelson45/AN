extends RefCounted
## Perfil de mar local. No escribe partidas ni mueve personajes, barcos o terreno.
## Vector2 usa coordenadas mundiales X/Z en metros; el tiempo usa segundos únicos
## compartidos con el shader. El viento incluye dirección y magnitud 0…1.
const BORDE_TIERRA:=2000.
const BORDE_MAPA:=2500.
const NIVEL_MEDIO:=-.40
const PERIODO:=112.
const TRANSICION_COSTA:=24.
const PELICULA:=.018
const DIR_CALMA:=Vector2(.91381155,.40613847)

static func dentro(p:Vector2)->bool:
 return p.is_finite() and absf(p.x)<=BORDE_MAPA and absf(p.y)<=BORDE_MAPA and absf(p.y)>BORDE_TIERRA

static func reloj(segundos:float)->float:
 return fposmod(segundos,PERIODO) if is_finite(segundos) else 0.

static func _ribera(p:Vector2)->float:
 if not dentro(p):return 0.
 return smoothstep(0.,TRANSICION_COSTA,absf(p.y)-BORDE_TIERRA)

static func nivel_marea(p:Vector2,segundos:float)->float:
 var peso:=_ribera(p)
 if peso<=0.:return NIVEL_MEDIO
 var fase:=TAU*reloj(segundos)/PERIODO+(.0 if p.y<0. else .83)
 return NIVEL_MEDIO+peso*(.32*cos(fase)+.044*cos(2.*fase-.37))

static func ola(p:Vector2,segundos:float,viento:Vector2)->float:
 var peso:=_ribera(p)
 if peso<=0.:return 0.
 var t:=reloj(segundos)
 var f:=clampf(viento.length(),0.,1.) if viento.is_finite() else 0.
 var estado_calmo:=.025*(1.-.35*f)*sin(TAU*(p.dot(DIR_CALMA)/10.7-t/4.))
 if f<.000001:return peso*estado_calmo
 var dir:=viento.normalized()
 var lado:=Vector2(-dir.y,dir.x)
 var eje_a:=p.dot(dir)
 var eje_b:=p.dot(dir*.82+lado*.57)
 var eje_c:=p.dot(dir*.63-lado*.77)
 var empuje:=.60*sin(TAU*(eje_a/9.7-t/4.))
 empuje+=.29*sin(TAU*(eje_b/5.8-t/2.8)+1.24)
 empuje+=.11*sin(TAU*(eje_c/2.9-t/1.75)-.79)
 return peso*(estado_calmo+.162*f*empuje)

static func superficie(p:Vector2,segundos:float,viento:Vector2)->float:
 return nivel_marea(p,segundos)+ola(p,segundos,viento)

static func muestra(p:Vector2,segundos:float,viento:Vector2,fondo_m:float,cubierta_m:float=-INF)->Dictionary:
 var admitida:=dentro(p)
 var dentro_del_mapa:=p.is_finite() and absf(p.x)<=BORDE_MAPA and absf(p.y)<=BORDE_MAPA
 var resultado:Dictionary={
  "tipo":"tierra" if dentro_del_mapa else "fuera","zona":"interior" if dentro_del_mapa else "fuera",
  "mar":"","nivel":-INF,"marea":NIVEL_MEDIO,"oleaje":0.,"agua":false,"profundidad":0.,
  "profundidad_pies":0.,"fondo_conocido":is_finite(fondo_m),"cubierta_seca":false
 }
 if not admitida:return resultado
 var m:=nivel_marea(p,segundos)
 var o:=ola(p,segundos,viento)
 var nivel:=m+o
 resultado.mar="norte" if p.y<0. else "sur"
 resultado.nivel=nivel;resultado.marea=m;resultado.oleaje=o
 var hay_cubierta:=is_finite(cubierta_m)
 if hay_cubierta and cubierta_m>=nivel:
  resultado.tipo="cubierta";resultado.zona="seca";resultado.cubierta_seca=true
  if is_finite(fondo_m):resultado.profundidad=maxf(0.,nivel-fondo_m)
  return resultado
 if not is_finite(fondo_m):
  resultado.tipo="mar";resultado.zona="fondo_desconocido"
  return resultado
 var profundidad:=maxf(0.,nivel-fondo_m)
 var apoyo:=maxf(fondo_m,cubierta_m) if hay_cubierta else fondo_m
 var pies:=maxf(0.,nivel-apoyo)
 resultado.profundidad=profundidad;resultado.profundidad_pies=pies
 resultado.agua=pies>PELICULA
 resultado.tipo="mar" if bool(resultado.agua) else "costa"
 if not bool(resultado.agua):resultado.zona="seca"
 elif pies<=.18:resultado.zona="orilla"
 elif pies<=.65:resultado.zona="vadeable"
 elif pies<=2.0:resultado.zona="somera"
 else:resultado.zona="profunda"
 return resultado
