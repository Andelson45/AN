@tool
extends RefCounted
var perfil
var accion="Explorar"
var razon="Inicio"
var hambre=15.
var energia=88.
var confianza=0.
var historial=[]
var memoria=0.
var ultimo=Vector3.ZERO
var percepcion="Sin señal"
var notas={}
var espera=0.
var susto=0.
var encuentros=0
var cambio=0.
var tiempo=0.
var objetivo=Vector3.ZERO
var siguiente=0.
var noche=false
var grupo=false
var herido=false
var peligro_actual=false
var temor=0.
var alegria=0.
var afinidad=0.
var refugio=Vector3.ZERO
var memoria_comida=Vector3.ZERO
var experiencias=0

func emocion():
	if temor>35: return "Asustado"
	if energia<24: return "Agotado"
	if hambre>75: return "Inquieto"
	if alegria>25: return "Contento"
	return "Tranquilo"

func aprender_comida(pos):
	experiencias+=1
	memoria_comida=pos if experiencias==1 else memoria_comida.lerp(pos,.4)
	alegria=minf(100,alegria+35)
	temor=maxf(0.,temor-35)

func condiciones():
	return {"Hambre alta":hambre>=60,"Cansancio":energia<35,"Confianza":confianza>=40,"Alarma":susto>0,"Ve al jugador":percepcion=="Vista","Oye al jugador":percepcion=="Oído","Con aliados":grupo,"Herido":herido,"Peligro":peligro_actual,"De noche":noche}

func _init(recurso):
	perfil=recurso

func recordar(texto):
	if historial.is_empty() or historial[0]!=texto: historial.push_front(texto)
	if historial.size()>5: historial.pop_back()

func guardar():
	return {"episodios":episodios.duplicate(true),"hambre":hambre,"energia":energia,"confianza":confianza,"historial":historial.duplicate(),"encuentros":encuentros,"temor":temor,"alegria":alegria,"experiencias":experiencias,"memoria_comida":memoria_comida}

func cargar(datos):
	for k in ["episodios","hambre","energia","confianza","historial","encuentros","temor","alegria","experiencias","memoria_comida"]:
		if datos.has(k): set(k,datos[k])

func avanzar(dt):
	tiempo+=dt
	temor=move_toward(temor,90. if susto>0 else 0.,dt*(48 if susto>0 else 3))
	alegria=move_toward(alegria,0.,dt*.65)
	for k in ["espera","memoria","susto","cambio"]: set(k,maxf(0.,get(k)-dt))
	hambre=clampf(hambre+dt*(.83*perfil.metabolismo if accion!="Comer" else -23.),0.,100.)
	energia=clampf(energia+dt*(15. if accion=="Descansar" else -.54*perfil.metabolismo),0.,100.)

func detectar(origen,frente,p,ruido,despejado=true):
	var delta=p-origen
	var distancia=delta.length()
	var ve=despejado and distancia<=perfil.vista and (distancia<1.5 or frente.dot(delta.normalized())>=cos(deg_to_rad(perfil.campo*.5)))
	var oye=distancia<=perfil.oido*ruido
	percepcion="Vista" if ve else ("Oído" if oye else ("Recuerdo" if memoria>0 else "Sin señal"))
	if ve or oye:
		ultimo=p
		memoria=perfil.memoria
	return ve or oye

func elegir(opciones):
	if not perfil.conexiones.is_empty():
		var hechos=condiciones()
		for clave in perfil.conexiones:
			var a=perfil.conexiones[clave]
			if hechos.get(clave,false) and opciones.has(a) and opciones[a][0]>0:
				opciones[a][0]+=perfil.incentivo
				opciones[a][1]="Regla · "+clave
	var mejor=-INF
	var proxima=accion
	notas.clear()
	for k in opciones:
		var puntuacion=opciones[k][0]
		if k==accion and cambio>0: puntuacion+=6
		notas[k]=puntuacion
		if puntuacion>mejor:
			mejor=puntuacion
			proxima=k
	if accion!=proxima:
		accion=proxima
		cambio=.7
	razon=opciones[accion][1]
	return accion

func civil(animal,cerca,distancia,amigo):
	var opciones={"Pasear":[30.,"Recorrer el territorio"],"Comer":[hambre*.8 if hambre>54 or (accion=="Comer" and hambre>8) else 0.,"Hambre"],"Descansar":[100.-energia if energia<38 or (accion=="Descansar" and energia<90) else 0.,"Recuperar energía"]}
	if accion=="Comer" and hambre>8: opciones.Comer[0]=87.
	if accion=="Descansar" and energia<90: opciones.Descansar[0]=85.
	if noche and energia<90: opciones.Descansar=[69.,"Rutina nocturna"]
	if animal:
		if temor>45 and distancia<5: opciones.Huir=[79.,"Miedo reciente"]
		if susto>0: opciones.Huir=[145.-perfil.valor*.28,"Alarma cercana"]
		if amigo and distancia<10: opciones.Seguir=[perfil.curiosidad*.5+confianza+alegria*.16,"Confianza ganada"]
		if memoria>0 and distancia<perfil.distancia and confianza<40: opciones.Huir=[115.-perfil.valor*.48,"Intruso demasiado cerca"]
	elif cerca:
		opciones.Saludar=[110.+perfil.sociabilidad*.2,"Conversación cercana"]
	elif memoria>0 and percepcion=="Oído" and perfil.curiosidad>55:
		opciones.Observar=[perfil.curiosidad*.68,"Pasos cercanos"]
	return elegir(opciones)

func enemigo(distancia,alcance,vida,aliados):
	grupo=aliados
	herido=vida<.45
	var opciones={"Buscar":[10.,"Última posición conocida"]}
	if memoria>0:
		opciones.Acercarse=[40.+perfil.valor*.24,"Acortar distancia"]
		if distancia<=alcance and percepcion in ["Vista","Oído"]: opciones.Atacar=[96.,"Objetivo al alcance"]
		if aliados and distancia>alcance+2 and perfil.sociabilidad>=65: opciones.Rodear=[69.,"Separarse del grupo"]
		if vida<.45 and distancia<perfil.distancia and perfil.valor<85 and espera<=0:
			opciones.Retirarse=[110.,"Recuperar espacio"]
	return elegir(opciones)

func aliado(peligro,critico):
	peligro_actual=peligro
	herido=critico
	return elegir({"Acompañar":[30.,"Mantener distancia"],"Avisar":[75. if peligro else 0.,"Ataque anunciado"],"Curar":[float(perfil.ayuda)+20 if critico else 0.,"Salud crítica"]})

func silvestre(zorro,distancia,vecino,guiado,en_casa):
	var opciones={"Pasear":[24.,"Recorrer el claro"]}
	peligro_actual=not zorro and vecino<6
	if guiado:
		if en_casa: opciones.Volver=[185.,"Entrar a la madriguera"]
		elif distancia>11: opciones.Esperar=[165.,"Perdí de vista a mi guía"]
		elif distancia<2: opciones.Esperar=[165.,"Guía a mi lado"]
		else: opciones.Seguir=[165.,"Seguir al guía"]
	elif susto>0 or peligro_actual:
		opciones.Huir=[115.+temor*.25,"Zorro cercano" if peligro_actual else "Ruido o movimiento"]
	elif energia<25 or (accion=="Descansar" and energia<76):
		opciones.Descansar=[80.,"Recuperar energía"]
	elif zorro:
		if vecino<perfil.vista and hambre>32: opciones.Rastrear=[42.+hambre*.4,"Rastro de conejo"]
		if vecino<1.5 and hambre>32: opciones.Comer=[95.,"Encontré alimento"]
	else:
		if hambre>55 or (accion=="Comer" and hambre>15): opciones.Comer=[68.,"Pasto del claro"]
	if noche and not guiado and susto<=0 and not peligro_actual:
		opciones.Descansar=[47. if not zorro else 11.,"Ritmo nocturno"]
	return elegir(opciones)

var episodios=[]
func registrar(tipo,pos,hora,duracion,fuente="Propio"):
	olvidar(hora)
	for dato in episodios:
		if dato.tipo==tipo and dato.pos.distance_to(pos)<3:
			dato.hasta=maxf(dato.hasta,hora+duracion)
			dato.veces+=1
			dato.pos=pos
			return
	episodios.push_front({"tipo":tipo,"pos":pos,"hasta":hora+duracion,"veces":1,"fuente":fuente})
	if episodios.size()>8: episodios.pop_back()
	recordar(tipo+" · "+fuente)

func olvidar(hora):
	for i in range(episodios.size()-1,-1,-1):
		if episodios[i].hasta<=hora: episodios.remove_at(i)

func peligros(hora):
	olvidar(hora)
	return episodios.filter(func(d): return d.tipo=="Peligro")

func compartir(otro,hora):
	if not perfil.compartir_alertas: return
	for dato in peligros(hora):
		if dato.fuente=="Propio":
			otro.registrar("Peligro",dato.pos,hora,(dato.hasta-hora)*.65,"Grupo")

var puesto=0
func coordinar(indice,cantidad,ocupado):
	puesto=indice
	if cantidad<2 or accion in ["Retirarse","Buscar"]: return
	if ocupado and accion=="Atacar":
		accion="Cubrir"
		razon="Otro aliado está atacando"
	elif accion=="Rodear":
		if indice==0:
			accion="Acercarse"
			razon="Avanzar al frente"
		else: razon="Lateral izquierdo" if indice%2 else "Lateral derecho"

func formacion(paso):
	var lado=1 if puesto%2 else -1
	if accion=="Cubrir": return paso.rotated(Vector3.UP,lado*1.72)*.55
	if accion=="Rodear": return paso.rotated(Vector3.UP,lado*.57)
	return paso
