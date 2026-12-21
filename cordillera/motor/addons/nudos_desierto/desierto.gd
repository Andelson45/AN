extends RefCounted
## Perfil de desierto portable: valores para escena, materiales y controlador.
## Sin dependencias, daño, necesidades fisiológicas ni navegación.
static func muestra(humedad:float,fuerza:float,direccion:Vector2,refugio:float,dentro_desierto:bool)->Dictionary:
 var h:=clampf(humedad,0.,1.) if is_finite(humedad) else .50
 var v:=clampf(fuerza,0.,1.) if is_finite(fuerza) else 0.
 var sombra:=clampf(refugio,0.,1.) if is_finite(refugio) else 0.
 var eje:=direccion.normalized() if direccion.is_finite() and not direccion.is_zero_approx() else Vector2.ZERO
 var seco:float=smoothstep(.44,.87,1.-h) if dentro_desierto else 0.
 var expuesto:float=1.-sombra
 var arena:float=seco*smoothstep(.26,.93,v)*expuesto if not eje.is_zero_approx() else 0.
 var vision:=lerpf(360.,32.,arena)
 var marcha:=lerpf(1.,.70,seco*.35+arena*.65)
 return {"arena":arena,"vision_m":vision,"viento":eje*v*(1.-sombra*.86),"refugio":sombra,"marcha":marcha,"tormenta":arena>.55}
