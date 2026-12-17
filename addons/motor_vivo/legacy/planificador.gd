@tool
extends RefCounted
## Busca el plan de menor coste. Cada bit representa un hecho del mundo.
func resolver(inicio,meta,acciones,limite=128):
	var abiertos=[inicio]
	var costo={inicio:0.}
	var planes={inicio:[]}
	for vuelta in limite:
		if abiertos.is_empty(): break
		var estado=abiertos[0]
		for n in abiertos:
			if costo[n]<costo[estado]: estado=n
		abiertos.erase(estado)
		if (estado & meta)==meta: return planes[estado]
		for a in acciones:
			if (estado & a.requiere)!=a.requiere or a.coste<0: continue
			var nuevo=(estado & ~a.get("quita",0)) | a.agrega
			var precio=costo[estado]+a.coste
			if precio>=costo.get(nuevo,INF): continue
			costo[nuevo]=precio
			planes[nuevo]=planes[estado]+[a.nombre]
			if nuevo not in abiertos: abiertos.append(nuevo)
	return []
