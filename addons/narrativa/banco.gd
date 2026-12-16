@tool
extends RefCounted
const ARCHIVO="res://addons/narrativa/biblioteca.json"
const REGLAS=["siempre","mañana","noche","lluvia","confianza","auxilio","miedo","herido","guerra","disputa","tregua"]
var filas=[]
var indice={}
var original=""
var voces=[]
func validar(datos):
 if not datos is Array or datos.is_empty(): return "Biblioteca vacía o ilegible"
 var ids={}
 for x in datos:
  if not x is Dictionary: return "Ficha ilegible"
  for k in ["id","voz","condicion","texto","pregunta","respuesta"]:
   if not x.get(k) is String: return "Falta "+k
  if x.id.strip_edges()=="" or ids.has(x.id): return "Identificador inválido "+x.id
  ids[x.id]=true
  if x.voz.strip_edges().is_empty() or x.condicion not in REGLAS: return "Revisa voz y condición"
  if x.texto.strip_edges()=="" or x.texto.length()>110 or x.respuesta.length()>110 or x.pregunta.length()>30: return "Máximo 110 caracteres de texto y 30 de pregunta"
  if x.pregunta.strip_edges().is_empty()!=x.respuesta.strip_edges().is_empty(): return "Completa la pregunta y su respuesta"
 return ""
func cargar(ruta=ARCHIVO):
 var s=FileAccess.get_file_as_string(ruta)
 var datos=JSON.parse_string(s)
 var error=validar(datos)
 if error!="": return error
 original=s
 filas=datos
 indice.clear()
 voces.clear()
 for x in filas:
  if not indice.has(x.voz):
   indice[x.voz]=[]
   voces.append(x.voz)
  indice[x.voz].append(x)
 return ""
func guardar(datos,ruta=ARCHIVO):
 var error=validar(datos)
 if error!="": return error
 if original=="" or FileAccess.get_file_as_string(ruta)!=original: return "El archivo cambió. Recarga antes de editar."
 var copia=FileAccess.open("user://biblioteca_anterior.json" if ruta==ARCHIVO else ruta+".bak",FileAccess.WRITE)
 if not copia or not copia.store_string(original): return "Error de respaldo"
 copia.close()
 var tmp=ruta+".tmp"
 var f=FileAccess.open(tmp,FileAccess.WRITE)
 if not f or not f.store_string(JSON.stringify(datos,"  ")): return "Error de escritura"
 f.close()
 if validar(JSON.parse_string(FileAccess.get_file_as_string(tmp)))!="": return "Error de copia"
 if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(ruta))!=OK: return "Archivo ocupado"
 return cargar(ruta)
func tomar(voz,e,h,clima,extra=[]):
 var reglas=["siempre"]+extra
 if h<5 or h>=19: reglas.append("noche")
 elif h<12: reglas.append("mañana")
 if clima in ["lluvia","tormenta","ventisca"]: reglas.append("lluvia")
 if not e.has("lecturas"): e.lecturas={}
 var vistos=e.lecturas
 var mejor={}
 var minimo=INF
 for x in indice.get(voz,[]):
  if x.condicion not in reglas: continue
  var peso=vistos.get(x.id,0)*2+int(x.condicion=="siempre")
  if x.condicion in ["auxilio","herido","miedo","guerra","disputa","tregua"] and not vistos.has(x.id): peso=-1
  if peso<minimo:
   mejor=x
   minimo=peso
 if not mejor.is_empty(): vistos[mejor.id]=vistos.get(mejor.id,0)+1
 return mejor
