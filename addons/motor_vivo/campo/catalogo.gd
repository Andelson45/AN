extends RefCounted
## Reconocimiento textual limitado a vocabulario configurable, no modelo neuronal.
const PROFILES={
 "persona":{"label":"Persona","kind":"human","words":["persona","humano","aldeano","campesino","guardia","mercader"],"pattern":"human","cycle":"day","element":"","ability":""},
 "vehiculo":{"label":"Vehículo","kind":"vehicle","words":["vehiculo","carro","coche","automovil","camion","carreta"],"pattern":"vehicle","cycle":"day","element":"","ability":""},
 "vaca":{"label":"Vaca doméstica","kind":"animal","words":["vaca","bovino","ganado vacuno"],"pattern":"livestock","cycle":"day","element":"","ability":""},
 "cabra":{"label":"Cabra","kind":"animal","words":["cabra","chivo","caprino"],"pattern":"livestock","cycle":"day","element":"","ability":""},
 "oveja":{"label":"Oveja","kind":"animal","words":["oveja","carnero","ovino"],"pattern":"livestock","cycle":"day","element":"","ability":""},
 "caballo":{"label":"Caballo","kind":"animal","words":["caballo","yegua","equino"],"pattern":"livestock","cycle":"day","element":"","ability":""},
 "perro":{"label":"Perro","kind":"animal","words":["perro","canino","mastin"],"pattern":"companion","cycle":"day","element":"","ability":""},
 "gato":{"label":"Gato","kind":"animal","words":["gato","felino domestico"],"pattern":"stalker","cycle":"night","element":"","ability":""},
 "gallina":{"label":"Gallina","kind":"animal","words":["gallina","gallo","pollo"],"pattern":"livestock","cycle":"day","element":"","ability":""},
 "cerdo":{"label":"Cerdo","kind":"animal","words":["cerdo","puerco","cochino"],"pattern":"livestock","cycle":"day","element":"","ability":""},
 "ciervo":{"label":"Ciervo salvaje","kind":"animal","words":["ciervo","venado","corzo"],"pattern":"prey","cycle":"day","element":"","ability":""},
 "conejo":{"label":"Conejo","kind":"animal","words":["conejo","liebre"],"pattern":"prey","cycle":"night","element":"","ability":""},
 "zorro":{"label":"Zorro salvaje","kind":"animal","words":["zorro","raposa"],"pattern":"stalker","cycle":"night","element":"","ability":""},
 "lobo":{"label":"Lobo","kind":"animal","words":["lobo","lobos"],"pattern":"pack","cycle":"night","element":"","ability":""},
 "oso":{"label":"Oso","kind":"animal","words":["oso","osos"],"pattern":"territorial","cycle":"day","element":"","ability":""},
 "aguila":{"label":"Águila","kind":"animal","words":["aguila","halcon"],"pattern":"aerial","cycle":"day","element":"","ability":""},
 "tortuga":{"label":"Tortuga","kind":"animal","words":["tortuga","galapago"],"pattern":"aquatic","cycle":"day","element":"","ability":""},
 "pez":{"label":"Pez","kind":"animal","words":["pez","peces","salmon","trucha"],"pattern":"aquatic","cycle":"any","element":"","ability":""},
 "tiburon":{"label":"Tiburón","kind":"animal","words":["tiburon","tiburones"],"pattern":"aquatic","cycle":"any","element":"","ability":""},
 "cocodrilo":{"label":"Cocodrilo","kind":"animal","words":["cocodrilo","caiman"],"pattern":"territorial","cycle":"day","element":"","ability":""},
 "mono":{"label":"Mono","kind":"animal","words":["mono","simio","macaco"],"pattern":"prey","cycle":"day","element":"","ability":""},
 "murcielago":{"label":"Murciélago","kind":"animal","words":["murcielago","murcielagos"],"pattern":"aerial","cycle":"night","element":"","ability":""},
 "dragon":{"label":"Dragón","kind":"myth","words":["dragon","dragones","draco"],"pattern":"territorial","cycle":"day","element":"fire","ability":"aliento"},
 "grifo":{"label":"Grifo","kind":"myth","words":["grifo","grifos"],"pattern":"aerial","cycle":"day","element":"air","ability":"rafaga"},
 "unicornio":{"label":"Unicornio","kind":"myth","words":["unicornio","unicornia"],"pattern":"guardian","cycle":"day","element":"light","ability":"sanacion"},
 "fenix":{"label":"Fénix","kind":"myth","words":["fenix","ave de fuego"],"pattern":"aerial","cycle":"day","element":"fire","ability":"aliento"},
 "trol":{"label":"Trol","kind":"myth","words":["trol","troll","ogro"],"pattern":"territorial","cycle":"night","element":"earth","ability":"escudo"},
 "golem":{"label":"Gólem","kind":"myth","words":["golem","gigante de piedra"],"pattern":"guardian","cycle":"any","element":"earth","ability":"escudo"},
 "sirena":{"label":"Sirena","kind":"myth","words":["sirena","triton"],"pattern":"aquatic","cycle":"night","element":"water","ability":"ola"},
 "espiritu":{"label":"Espíritu","kind":"myth","words":["espiritu","fantasma","espectro"],"pattern":"stalker","cycle":"night","element":"shadow","ability":"escudo"},
 "centauro":{"label":"Centauro","kind":"myth","words":["centauro","centaura"],"pattern":"guardian","cycle":"day","element":"earth","ability":"escudo"},
 "minotauro":{"label":"Minotauro","kind":"myth","words":["minotauro"],"pattern":"territorial","cycle":"night","element":"earth","ability":"escudo"},
 "kraken":{"label":"Kraken","kind":"myth","words":["kraken","monstruo marino"],"pattern":"aquatic","cycle":"any","element":"water","ability":"ola"},
 "pegaso":{"label":"Pegaso","kind":"myth","words":["pegaso","caballo alado"],"pattern":"aerial","cycle":"day","element":"air","ability":"rafaga"},
 "hada":{"label":"Hada","kind":"myth","words":["hada","hadas"],"pattern":"guardian","cycle":"day","element":"light","ability":"sanacion"},
 "hidra":{"label":"Hidra","kind":"myth","words":["hidra"],"pattern":"territorial","cycle":"any","element":"water","ability":"ola"},
 "quimera":{"label":"Quimera","kind":"myth","words":["quimera"],"pattern":"territorial","cycle":"day","element":"fire","ability":"aliento"},
 "elemental_fuego":{"label":"Elemental de fuego","kind":"elemental","words":["elemental de fuego","elemental fuego","espiritu de fuego"],"pattern":"elemental","cycle":"any","element":"fire","ability":"aliento"},
 "elemental_agua":{"label":"Elemental de agua","kind":"elemental","words":["elemental de agua","elemental agua","espiritu de agua"],"pattern":"elemental","cycle":"any","element":"water","ability":"ola"},
 "elemental_tierra":{"label":"Elemental de tierra","kind":"elemental","words":["elemental de tierra","elemental tierra","espiritu de tierra"],"pattern":"elemental","cycle":"any","element":"earth","ability":"escudo"},
 "elemental_aire":{"label":"Elemental de aire","kind":"elemental","words":["elemental de aire","elemental aire","elemental de viento"],"pattern":"elemental","cycle":"any","element":"air","ability":"rafaga"},
 "elemental_hielo":{"label":"Elemental de hielo","kind":"elemental","words":["elemental de hielo","elemental hielo"],"pattern":"elemental","cycle":"any","element":"ice","ability":"escudo"},
 "elemental_rayo":{"label":"Elemental de rayo","kind":"elemental","words":["elemental de rayo","elemental rayo","elemental electrico"],"pattern":"elemental","cycle":"any","element":"lightning","ability":"descarga"},
 "elemental_luz":{"label":"Elemental de luz","kind":"elemental","words":["elemental de luz","elemental luz"],"pattern":"elemental","cycle":"day","element":"light","ability":"sanacion"},
 "elemental_sombra":{"label":"Elemental de sombra","kind":"elemental","words":["elemental de sombra","elemental sombra","elemental oscuro"],"pattern":"elemental","cycle":"night","element":"shadow","ability":"escudo"}
}
static func normalize(text:String)->String:
 var s=text.to_lower()
 for pair in [["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"],["ñ","n"]]:s=s.replace(pair[0],pair[1])
 var punctuation=RegEx.new();punctuation.compile("[^a-z0-9]+")
 return " "+punctuation.sub(s," ",true).strip_edges()+" "
static func describe(description:String,default_level:int=5,profiles:Dictionary=PROFILES)->Dictionary:
 var normalized=normalize(description.substr(0,1200));var scores=[]
 for id in profiles:
  var best=0
  for word in profiles[id].get("words",[]):
   var phrase=normalize(str(word))
   if normalized.contains(phrase):best=maxi(best,phrase.strip_edges().split(" ").size()*10+phrase.length())
  if best>0:scores.append({"id":id,"score":best})
 scores.sort_custom(func(a,b):return a.score>b.score)
 var candidates:Array=[]
 if not scores.is_empty():
  for score in scores:
   if score.score>=int(scores[0].score)*.68:candidates.append(score.id)
 var level=clampi(default_level,1,10)
 var r=RegEx.new();r.compile("(?:nivel|inteligencia) *:?[ ]*([0-9]{1,2})(?: |$)")
 var match_level=r.search(normalized)
 if match_level!=null:level=clampi(int(match_level.get_string(1)),1,10)
 var id=str(candidates[0]) if candidates.size()==1 else ""
 return {"profile":id,"intelligence":level,"matches":candidates,"recognized":id!="","reason":"Coincidencia de vocabulario" if id!="" else ("Ambiguo: selecciona perfil" if candidates.size()>1 else "No reconocido: selecciona perfil")}
