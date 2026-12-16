@tool
extends RefCounted
## Reglas sociales locales. Se usan identificadores estables, no referencias a nodos.
var reglas=preload("res://addons/ecosistema/comunidad.tres")
var recuerdos={}
var pendientes={}
var historial=[]
var difundidos={}
var secuencia=0
var cumplidas=0
var vencidas=0
var reconciliaciones=0
var gestos={}
var experiencia={}
const CLAVES=["recuerdos","pendientes","historial","difundidos","secuencia","cumplidas","vencidas","reconciliaciones","gestos","experiencia"]

func guardar():
	var d={}
	for clave in CLAVES: d[clave]=get(clave)
	return d.duplicate(true)

func cargar(d):
	for clave in CLAVES:
		if d.has(clave): set(clave,d[clave])

func hora(s):
	return s.dia*24+s.hora

func rango(puntos):
	if puntos<0: return "Desconfianza"
	if puntos<20: return "Conocidos"
	if puntos<45: return "Amistad"
	if puntos<75: return "Confianza"
	return "Lealtad"

func rasgo(f):
	return ["previsor","sociable","curioso","reservado"][f.id%4]

func anotar(id,evento):
	var lista=recuerdos.get(str(id),[])
	for dato in lista:
		if dato.numero==evento.numero: return false
	lista.push_front(evento.duplicate())
	while lista.size()>reglas.memoria_individual: lista.pop_back()
	recuerdos[str(id)]=lista
	return true

func suceso(s,i,f,clase,detalle,efecto):
	secuencia+=1
	var e={"numero":secuencia,"origen":i,"persona":f.id,"nombre":f.nombre,"clase":clase,"texto":detalle,"efecto":efecto,"hora":hora(s)}
	historial.push_front(e)
	if historial.size()>20: historial.pop_back()
	anotar(f.id,e)
	s.trato(-1,f.id,efecto)
	f.animo=clampi(f.animo+efecto,5,100)
	s.anotar(f.nombre+" · "+detalle)

func compartir(s,i,e,exterior):
	for f in s.familias[i]:
		if f.id==e.persona: continue
		if anotar(f.id,e):
			var delta=signi(e.efecto)*(reglas.influencia_exterior if exterior else reglas.influencia_local)
			s.trato(-1,f.id,delta)
			f.animo=clampi(f.animo+delta,5,100)

func avanzar(s):
	var ahora=hora(s)
	for key in pendientes.keys():
		var p=pendientes[key]
		if ahora>=p.limite:
			var f=s.familias[p.region][p.indice]
			f.deuda=true
			aprender(f,p.bien,-2)
			vencidas+=1
			pendientes.erase(key)
			suceso(s,p.region,f,"falta","No llegó la "+s.BIENES[p.bien] if p.bien!=1 else "No llegó el grano",-reglas.decepcion)
	if s.hora==reglas.hora_familiar or s.hora==reglas.hora_mercado:
		for e in historial:
			var clave=str(e.numero)
			if ahora-e.hora>reglas.dias_noticias*24: continue
			var fase=difundidos.get(clave,0)
			if s.hora==reglas.hora_familiar and fase==0:
				compartir(s,e.origen,e,false)
				difundidos[clave]=1
			elif s.hora==reglas.hora_mercado and fase==1 and reglas.entre_regiones:
				var socio=-1
				var mejor=0
				for k in 4:
					if k==e.origen: continue
					var afinidad=s.relacion(s.familias[k][1].id,s.familias[e.origen][1].id)
					if afinidad>mejor:
						mejor=afinidad
						socio=k
				if socio>=0:
					compartir(s,socio,e,true)
					difundidos[clave]=2
	for key in difundidos.keys():
		if int(key)<=secuencia-20: difundidos.erase(key)

func aprender(f,b,resultado):
	var clave=str(f.id)
	var memoria=experiencia.get(clave,[0,0,0,0])
	memoria[b]=clampi(memoria[b]+resultado,-3,3)
	experiencia[clave]=memoria

func bien_preferido(s,i,f):
	var stock=s.aldeas[i].stock
	if f.edad<9: return 0
	if s.refugios[i]!=12 and stock[2]<3: return 2
	var elegido=(f.id+s.dia)%4
	var aprendido=experiencia.get(str(f.id),[0,0,0,0])
	for b in 4:
		if stock[b]-aprendido[b]<stock[elegido]-aprendido[elegido]: elegido=b
	return elegido

func pedir(s,i,k):
	var f=s.familias[i][k]
	var clave=str(i)
	if pendientes.has(clave):
		var enc=pendientes[clave]
		if enc.indice!=k: return "Primero habla con "+s.familias[i][enc.indice].nombre+". Ya le prometiste ayuda."
		if s.bolsa[enc.bien]<1: return "Todavía necesito "+s.BIENES[enc.bien]+". Compra una unidad con Tab y vuelve a verme."
		s.bolsa[enc.bien]-=1
		s.aldeas[i].stock[enc.bien]+=1
		s.monedas+=enc.pago
		s.reputacion[i]=mini(60,s.reputacion[i]+3)
		pendientes.erase(clave)
		cumplidas+=1
		aprender(f,enc.bien,1)
		suceso(s,i,f,"favor","Recibí "+s.BIENES[enc.bien]+" a tiempo",reglas.gratitud)
		return "¡Llegaste a tiempo! Te doy %d monedas y contaré lo que hiciste."%enc.pago
	if f.get("deuda",false): return "Hablemos primero de lo que pasó. Usa la opción 4."
	if f.get("ultimo_favor",0)==s.dia: return "Por hoy tengo lo necesario. Gracias por preguntar."
	var b=bien_preferido(s,i,f)
	f.ultimo_favor=s.dia
	pendientes[clave]={"region":i,"indice":k,"bien":b,"limite":hora(s)+reglas.horas_plazo,"pago":reglas.pago_base+int(s.relacion(-1,f.id)>=45)*reglas.extra_amigos}
	var inicio="Ya me ayudaste con esto. " if experiencia.get(str(f.id),[0,0,0,0])[b]>0 else ""
	return inicio+"Tráeme una unidad de "+s.BIENES[b]+" antes del día %d a las %02d h. Vuelve y elige 2 para entregarla."%[int(pendientes[clave].limite/24),pendientes[clave].limite%24]

func gesto(s,i,k):
	var f=s.familias[i][k]
	if f.get("deuda",false):
		f.deuda=false
		reconciliaciones+=1
		suceso(s,i,f,"disculpa","Hicimos las paces",reglas.reconciliar)
		return "Gracias por volver. Acepto tu disculpa. Cumplir la próxima vez me ayudará a confiar."
	if gestos.get(str(f.id),0)==s.dia: return "Hoy ya compartimos un rato. Vuelve mañana."
	gestos[str(f.id)]=s.dia
	var afinidad=s.relacion(-1,f.id)
	suceso(s,i,f,"charla","Compartimos una historia",4)
	if afinidad>=45 and s.aldeas[i].stock[i]>4 and f.get("regalo",0)!=s.dia:
		f.regalo=s.dia
		s.aldeas[i].stock[i]-=1
		s.bolsa[i]+=1
		return "Me alegra que vengas. Llévate algo de "+s.BIENES[i]+" para el camino."
	return ["Mi familia siempre guarda algo para los temporales.","A las seis de la tarde nos reunimos para conversar.","Quiero explorar la reserva que queda al oeste.","Me gusta que te quedes un rato conmigo."][f.id%4]

func noticias(s,i,f):
	for e in recuerdos.get(str(f.id),[]):
		if e.persona!=f.id and hora(s)-e.hora<=reglas.dias_noticias*24:
			return "En %s se comenta lo que contó %s el día %d. «%s»."%[s.REGIONES[e.origen],e.nombre,int(e.hora/24),e.texto]
	if s.destino()==i: return "Tenemos un encargo en el puesto. Pulsa Tab y luego Enter junto al mostrador."
	return "Lo último que supe fue esto. "+s.noticias[0] if s.noticias.size() else "Hoy la feria está tranquila."

func personal(s,i,f):
	var relacion=s.relacion(-1,f.id)
	if f.get("deuda",false): return "Te esperé y no viniste. Quiero saber qué ocurrió."
	var texto="Soy "+rasgo(f)+". Hoy me siento "+("animado" if f.animo>=70 else ("preocupado" if f.animo<40 else "tranquilo"))+". "
	if f.edad<9: texto+="Mis padres son "+s.familias[i][0].nombre+" y "+s.familias[i][1].nombre+"."
	elif relacion>=45: texto+="Confío en ti. Me gusta que vengas a vernos."
	else: texto+="El plan de hoy es "+s.aldeas[i].plan.to_lower()+"."
	return texto

func resumen(s,i):
	if not pendientes.has(str(i)): return "No hay promesas en "+s.REGIONES[i]+"."
	var p=pendientes[str(i)]
	return "%s  ·  %s  ·  %d h restantes  ·  %d monedas"%[s.familias[i][p.indice].nombre,s.BIENES[p.bien],p.limite-hora(s),p.pago]
