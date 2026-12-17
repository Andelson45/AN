extends RefCounted
## Gramática composicional. Los segmentos son frases compatibles; nunca inventa hechos.
const DEFAULT = {
 "saludo":[["Buen día, {oyente}.","Saludos, {oyente}.","Qué gusto verte, {oyente}."],["Soy {nombre}.","Me conocen como {nombre}."],["¿En qué puedo ayudarte?","Espero que tu viaje vaya bien.","¿Qué te trae por aquí?"]],
 "trabajar":[["Hoy toca trabajar.","Tengo ocupaciones pendientes.","Aún queda labor por hacer."],["Mi oficio es {oficio}.","Mi labor está en {lugar}."],["Hablaremos cuando termine.","Que el día te sea favorable."]],
 "descansar":[["Estoy algo cansado.","El día ha sido largo."],["Necesito descansar.","Buscaré un lugar tranquilo."],["Volveremos a hablar luego.","Hasta pronto."]],
 "clima":[["Mira el cielo.","El día cambia."],["El tiempo está {clima}.","Por aquí se siente un tiempo {clima}."],["Conviene estar preparado.","Veremos cómo avanza el día."]],
 "recuerdo_directo":[["Lo recuerdo bien.","Estaba allí."],["Vi un hecho: {hecho}.","Fui testigo de esto: {hecho}."],["Eso es lo que puedo contar.","No añadiré más de lo que vi."]],
 "recuerdo_indirecto":[["Lo oí de otra persona.","No estuve allí."],["{fuente} me contó: {hecho}.","Según {fuente}: {hecho}."],["No puedo confirmarlo de primera mano.","Eso fue lo que me dijeron."]]
}
static func compose(intent:String,turn:int,custom:Dictionary={},tone:String="neutral")->String:
 var groups=custom.get(intent,DEFAULT.get(intent,[]))
 if not groups is Array or groups.is_empty():return ""
 var result=[]
 var index=maxi(0,turn)
 for options in groups:
  if not options is Array or options.is_empty():continue
  result.append(str(options[posmod(index,options.size())]))
  index=int(index/maxi(1,options.size()))
 if tone=="reserved" and result.size()>2:result.pop_back()
 return " ".join(result)
