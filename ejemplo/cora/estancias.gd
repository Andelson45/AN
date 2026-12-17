extends RefCounted
## Una ubicación por vecino. La posición exterior se conserva junto al umbral.
const SALAS = {"Molino":3, "Panadería":4, "Posada":0, "Carpintería":5,
 "Herbolario":6, "Casa de correos":2, "Granja":7}
const TITULARES = {3:"Tadeo", 4:"Cora", 6:"Lía"}
const ACCESO = Vector2(640,576)
const PUESTOS = {
 "Hornear":Vector2(387,312), "Cerrar el horno":Vector2(387,312),
 "Amasar":Vector2(619,315), "Moler trigo":Vector2(868,326),
 "Ajustar la rueda":Vector2(397,321), "Preparar tisanas":Vector2(621,313),
 "Secar hojas":Vector2(423,330), "Ordenar cartas":Vector2(471,327),
 "Sellar sobres":Vector2(471,327), "Cuidar animales":Vector2(790,366)}
const VISITAS = {"Cora":Vector2(467,446), "Tadeo":Vector2(811,440),
 "Nilo":Vector2(802,337), "Lía":Vector2(472,349)}
var dentro = {}
var destinos = {}

func en_sala(n):
 return dentro.has(str(n))

func presentes(sala):
 var lista=[]
 for n in dentro:
  if dentro[n].sala==sala: lista.append(n)
 return lista

func puesto(n,sala,tarea):
 if tarea=="Dormir": return Vector2(871,427)
 if tarea in ["Refugiarse","Huir","Descansar"]: return Vector2(474,428)
 if PUESTOS.has(tarea): return PUESTOS[tarea]
 if TITULARES.get(sala,"")==n: return Vector2(615,320)
 return VISITAS[n]

func decidir(v,b):
 var n=str(b.name)
 if not VISITAS.has(n): return
 var meta=b.razon
 if b.accion in ["Huir","Refugiarse"]: meta=v.DATOS[n][1]
 elif b.accion=="Recuperación":
  meta=dentro[n].lugar if en_sala(n) else ""
 elif b.accion=="Visitar": meta=v.mundo.ia.costumbre(n)
 destinos[n]=meta
 var sala=SALAS.get(meta,-1)
 if en_sala(n):
  var e=dentro[n]
  e.saliendo=e.sala!=sala
  if not e.saliendo:
   e.tarea=b.accion
   e.puesto=puesto(n,sala,e.tarea)
  return
 if sala<0: return
 var puerta=v.destino(meta)
 b.objetivo=puerta
 if b.position.distance_to(puerta)>.34: return
 b.position=puerta
 b.hide()
 b.pueblo.rutas.erase(b)
 dentro[n]={"lugar":meta,"sala":sala,"pos":ACCESO,"puesto":puesto(n,sala,b.accion),
  "tarea":b.accion,"saliendo":false,"fase":0.0,"direccion":Vector2.UP}

func avanzar(v,b,dt):
 var n=str(b.name)
 if not en_sala(n): return false
 var e=dentro[n]
 var destino=ACCESO if e.saliendo else e.puesto
 var antes=e.pos
 e.pos=e.pos.move_toward(destino,dt*144.)
 e.direccion=e.pos-antes
 e.fase+=e.direccion.length()*.074
 if e.saliendo and e.pos==ACCESO:
  dentro.erase(n)
  b.position=v.destino(e.lugar)
  b.visible=not v.mundo.mapa
  b.pueblo.rutas.erase(b)
  b.reloj=0.
 return true

func ubicacion(v,n):
 if en_sala(n):
  return n+" está en "+dentro[n].lugar+"."
 var meta=destinos.get(n,"")
 if not SALAS.has(meta) and not v.SITIOS.has(meta) and meta!="Pozo":
  return n+" está fuera."
 var sitio={"Plaza":"la plaza","Molino":"el molino","Panadería":"la panadería","Posada":"la posada","Herbolario":"el herbolario","Pozo":"el pozo","Huerto":"el huerto","Granja":"la granja","Portal":"el portal","Casa de correos":"la casa de correos"}.get(meta,meta)
 return n+(" va hacia " if v.fichas[n].position.distance_to(v.destino(meta))>1.35 else " está en ")+sitio+"."

func restaurar(v,datos):
 dentro.clear()
 destinos.clear()
 for n in VISITAS:
  var b=v.fichas[n]
  var e=datos.get(n,{})
  if e is Dictionary and SALAS.has(e.get("lugar","")) and e.get("pos") is Vector2 and e.has_all(["puesto","tarea","saliendo","fase","direccion"]):
   e.sala=SALAS[e.lugar]
   dentro[n]=e
   b.position=v.destino(e.lugar)
   b.accion=e.tarea
   b.razon=e.lugar
   b.objetivo=b.position
  b.visible=not v.mundo.mapa and not en_sala(n)

