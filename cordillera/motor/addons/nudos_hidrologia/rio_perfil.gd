extends RefCounted
## Perfil procedural de agua para visualizar y consultar; no simula dinámica de fluidos.
const Z_FIN:=2000.
const NIVEL_MAR:=-.40
static func centro(z:float)->float:
 return 160.+sin(z*.00137)*39.+sin(z*.0042)*13.
static func ancho(z:float)->float:
 return 12.6+sin(z*.0047+1.1)*2.2
static func agua(z:float,altura_base:Callable)->float:
 var salida:=smoothstep(0.,100.,Z_FIN-absf(z))
 var h:=float(altura_base.call(centro(z),z))-2.15
 return lerpf(NIVEL_MAR,h,salida)
static func cauce(x:float,z:float,altura_base:Callable)->float:
 var suelo:=float(altura_base.call(x,z))
 if absf(z)>Z_FIN:return suelo
 var d:=absf(x-centro(z))
 var r:=ancho(z)
 if d>r+24.:return suelo
 var nivel:=agua(z,altura_base)
 var bajo:=nivel-lerpf(3.5,.06,smoothstep(0.,r,d))
 if d<r:return bajo
 return lerpf(bajo,suelo,smoothstep(r,r+24.,d))
static func muestra(x:float,z:float,altura_base:Callable)->Dictionary:
 if absf(z)>Z_FIN:return {"tipo":"mar","nivel":NIVEL_MAR,"profundidad":maxf(0.,NIVEL_MAR-float(altura_base.call(x,z))),"corriente":Vector2.ZERO}
 if absf(x-centro(z))>ancho(z):return {"tipo":"tierra","nivel":-INF,"profundidad":0.,"corriente":Vector2.ZERO}
 var nivel:=agua(z,altura_base)
 var delta:=agua(z+1.,altura_base)-agua(z-1.,altura_base)
 var orientacion:=Vector2(centro(z+1.)-centro(z-1.),2.).normalized()
 var corriente:=orientacion*(-signf(delta))*clampf(absf(delta)*.85,.10,.85)
 return {"tipo":"rio","nivel":nivel,"profundidad":maxf(0.,nivel-cauce(x,z,altura_base)),"corriente":corriente}
