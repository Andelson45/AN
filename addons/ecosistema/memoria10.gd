extends RefCounted
signal acontecimiento(datos)
signal cambio_accion(id,accion,motivo)
var civiles=[] # Vacío permite compartir a todos los agentes registrados.
var jugador="Jugador"
var region_local="Local"
const AJUSTES=preload("res://addons/ecosistema/personalidades.tres")
var reglas=AJUSTES.duplicate(true)
var agentes={}
var bienes={}
var regiones={}
var avisos=[]
var indice=0
var hora=-1
var manada={}
var guardia={}
var bitacora=[]
func registrar(id,oficio,hogar,rol):
	if agentes.has(id): return false
	agentes[id]={"oficio":oficio,"hogar":hogar,"rol":rol,"confianza":30 if rol==2 else 0,"miedo":0.,"hambre":12.,"sed":10.,"fatiga":9.,"humor":"Sereno","recuerdos":[],"visitas":{},"vistos":{},"ultima":"","siguiente":0.,"plan":"","motivo":"","lugar":"","prioridad":0,"conocidos":{},"salud":100,"estado":"Sano"}
	return true
func vinculo(a,b,tipo,afinidad):
	if not agentes.has(a) or not agentes.has(b): return
	agentes[a].conocidos[b]={"tipo":tipo,"afinidad":afinidad}
func opinion(id,cambio):
	var a=agentes[id]
	a.confianza=clampi(a.confianza+cambio,-100,100)
func memoria(id,e,fuente):
	var a=agentes[id]
	if a.vistos.has(e.id): return false
	a.vistos[e.id]=hora
	a.recuerdos.push_front({"id":e.id,"tipo":e.tipo,"lugar":e.lugar,"fuente":fuente,"hora":hora,"actor":e.actor})
	while a.recuerdos.size()>reglas.recuerdos: a.recuerdos.pop_back()
	if e.actor==jugador: opinion(id,e.valor if fuente=="Directo" else int(e.valor*.4))
	return true
func publicar(tipo,lugar,testigos,valor=0,actor="",publico=true):
	if actor=="": actor=jugador
	indice+=1
	var e={"id":indice,"tipo":tipo,"lugar":lugar,"actor":actor,"valor":valor,"hora":hora,"voces":[]}
	for n in testigos:
		if agentes.has(n) and memoria(n,e,"Directo") and (civiles.is_empty() or n in civiles): e.voces.append(n)
	if publico and e.voces.size()>0:
		avisos.append(e)
		if avisos.size()>32: avisos.pop_front()
		if regiones.has(region_local) and actor==jugador:
			var r=regiones[region_local]
			r.fama=clampi(r.fama+valor,-100,100)
	bitacora.push_front(e.duplicate(true))
	if bitacora.size()>16: bitacora.pop_back()
	acontecimiento.emit(e.duplicate(true))
	return e.id
func compartir(a,b):
	if not agentes.has(a) or not agentes.has(b): return false
	if not reglas.compartir_noticias or a==b: return false
	for e in avisos:
		if hora-e.hora>=reglas.horas_rumor or a not in e.voces: continue
		if memoria(b,e,a):
			e.voces.append(b)
			return true
	return false
func visita(id,lugar):
	var a=agentes[id]
	var k=str(int((hora%24)/6.))+" "+lugar
	if not a.visitas.has(k): a.visitas[k]={"dias":0,"ultimo":-1}
	var registro=a.visitas[k]
	if registro.ultimo==int(hora/24.): return
	registro.ultimo=int(hora/24.)
	registro.dias=mini(12,registro.dias+1)
func costumbre(id):
	var mayor=2
	var sitio=""
	var prefijo=str(int((hora%24)/6.))+" "
	for k in agentes[id].visitas:
		var v=agentes[id].visitas[k]
		if k.begins_with(prefijo) and v.dias>mayor and int(hora/24.)-v.ultimo<=5:
			sitio=k.trim_prefix(prefijo)
			mayor=v.dias
	return sitio
func contexto(id):
	if not agentes.has(id): return {}
	var d=agentes[id].duplicate(true)
	d.id=id
	d.hora=hora
	d.costumbre=costumbre(id)
	d.fama=regiones.get(region_local,{}).get("fama",0)
	d.auxilio=d.recuerdos.any(func(r): return r.tipo=="Ayuda" and r.actor==jugador and r.fuente=="Directo")
	return d
func autorizar(id,quien):
	var b=bienes.get(id,{})
	return b.size()>0 and (b.dueno==quien or quien in b.permisos)
func montar(id,quien):
	if not manada.has(id) or not autorizar(id,quien): return false
	var f=manada[id]
	if f.jinete!="" or f.energia<15 or f.temor>60: return false
	for otro in manada.values():
		if otro.jinete==quien: return false
	f.jinete=quien
	return true
func desmontar(id):
	if manada.has(id): manada[id].jinete=""
func turno(h,climas):
	if h<=hora: return
	hora=h
	for n in agentes:
		var a=agentes[n]
		a.hambre=minf(100,a.hambre+6)
		a.sed=minf(100,a.sed+8)
		a.fatiga=minf(100,a.fatiga+5)
		a.miedo=maxf(0,a.miedo-12)
		for k in a.vistos.keys():
			if hora-a.vistos[k]>48: a.vistos.erase(k)
		for k in a.visitas.keys():
			if int(hora/24.)-a.visitas[k].ultimo>6: a.visitas.erase(k)
	avisos=avisos.filter(func(e):return hora-e.hora<reglas.horas_rumor)
	for n in regiones:
		var r=regiones[n]
		var t=climas[r.zona]
		r.tiempo=t
		var grave=t in ["tormenta","ventisca","tempestad arcana"]
		r.tarea="Refugio" if grave else ("Descanso" if h%24<6 or h%24>=20 else "Mercado")
		if h%24==7 and not grave: r.reserva=mini(40,r.reserva+5)
		if h%24==19: r.reserva=maxi(0,r.reserva-3)
		if regiones.has(region_local) and n!=region_local and h%24==13 and not grave and regiones[region_local].tarea!="Refugio":
			r.fama=move_toward(r.fama,regiones[region_local].fama,1.)
	for id in manada:
		var f=manada[id]
		var tormenta=climas[f.zona] in ["tormenta","ventisca"]
		f.temor=clampi(f.temor+(20 if tormenta else -10),0,100)
		f.energia=clampi(f.energia+(6 if f.jinete=="" else -8),0,100)
		if f.energia<10: desmontar(id)
		f.accion="Llevar jinete" if f.jinete!="" else ("Refugio" if tormenta or h%24<6 or h%24>=19 else ("Abrevadero" if h%6==0 else "Pastorear"))
func estado():
	return [agentes,bienes,regiones,avisos,indice,hora,manada,guardia,bitacora].duplicate(true)
func restaurar(datos):
	var d=datos.duplicate(true)
	agentes=d[0]
	bienes=d[1]
	regiones=d[2]
	avisos=d[3]
	indice=d[4]
	hora=d[5]
	manada=d[6]
	guardia=d[7]
	bitacora=d[8]
