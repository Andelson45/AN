@tool
extends SceneTree
## Microprueba repetible sin modelos, física de escena ni renderizado.
const C=preload("res://addons/ecosistema/cerebro.gd")
const PERFILES=[preload("res://addons/ecosistema/perfiles/conejo.tres"),preload("res://addons/ecosistema/perfiles/zorro.tres"),preload("res://addons/ecosistema/perfiles/patio.tres"),preload("res://addons/ecosistema/perfiles/alba.tres")]

func _initialize():
	for cantidad in [100,500,1000]: medir(cantidad)
	quit()

func medir(cantidad):
	var lote=[]
	var conteos={}
	var tiempos=[]
	for i in cantidad:
		var mente=C.new(PERFILES[i%4])
		mente.hambre=i%100
		mente.energia=100-i%100
		lote.append(mente)
	for t in 105:
		var inicio=Time.get_ticks_usec()
		for i in cantidad:
			var c=lote[i]
			var d=1+(i*7+t)%23
			c.avanzar(.15)
			c.detectar(Vector3.ZERO,Vector3.FORWARD,Vector3.FORWARD*d,.45)
			match i%4:
				0,1: c.silvestre(i%4==1,d,(i+t)%18,false,false)
				2: c.enemigo(d,5.,.3 if i%3==0 else .8,i%5!=0)
				3: c.civil(false,d<3,d,false)
			if t>=5: conteos[c.accion]=conteos.get(c.accion,0)+1
		if t>=5: tiempos.append((Time.get_ticks_usec()-inicio)/1000.)
	tiempos.sort()
	assert(conteos.values().reduce(func(a,b): return a+b,0)==cantidad*100)
	print("%d cerebros | mediana %.2f ms | p95 %.2f ms | %d decisiones"%[cantidad,tiempos[49],tiempos[94],cantidad*100])
