@tool
extends RefCounted
## Terreno local en metros. Las celdas diagonales requieren dos laterales libres.
var red=AStarGrid2D.new()
var centro=Vector3.ZERO
var radio=23
var terreno={}
var cambios={}
var revision=0
var consultas=0

func iniciar(origen,limite=23):
	centro=origen
	radio=limite
	red.region=Rect2i(-radio,-radio,radio*2+1,radio*2+1)
	red.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	red.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	red.update()
	terreno.clear()
	cambios.clear()
	revision+=1

func celda(p):
	return Vector2i(clampi(roundi(p.x-centro.x),-radio,radio),clampi(roundi(p.z-centro.z),-radio,radio))

func mundo(v):
	return centro+Vector3(v.x,0,v.y)

func fijo(v):
	if red.is_in_boundsv(v):
		terreno[v]=true
		red.set_point_solid(v)
		revision+=1

func cerrar(v,valor):
	if not red.is_in_boundsv(v): return
	if valor: cambios[v]=true
	else: cambios.erase(v)
	red.set_point_solid(v,valor or terreno.has(v))
	revision+=1

func libre(v):
	return red.is_in_boundsv(v) and not red.is_point_solid(v)

func proxima(v):
	if libre(v): return v
	for r in range(1,6):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var w=v+Vector2i(x,y)
				if libre(w): return w
	return v

func camino(p,q,recuerdos=[]):
	consultas+=1
	var desde=proxima(celda(p))
	var hasta=proxima(celda(q))
	if not libre(desde) or not libre(hasta): return []
	var pesos={}
	for dato in recuerdos:
		var v=celda(dato.pos)
		for x in range(-2,3):
			for y in range(-2,3):
				var w=v+Vector2i(x,y)
				if libre(w) and not pesos.has(w):
					pesos[w]=true
					red.set_point_weight_scale(w,4.)
	var ruta=red.get_id_path(desde,hasta)
	for w in pesos: red.set_point_weight_scale(w,1.)
	if ruta.size()>1 and desde==celda(p): ruta.pop_front()
	return ruta
