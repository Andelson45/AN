extends SceneTree
const T=preload("./Taller.gd")
var n:=0
var f:=0
func probar(v:bool,s:String)->void:
	n+=1
	if not v:f+=1;push_error(s)
func _initialize()->void:
	var t:=T.new()
	probar(t.registrar("propio","4488bb"),"registrar")
	probar(not t.registrar("propio","bb8844"),"no duplica")
	probar(not t.registrar("malo","no existe"),"color inicial inválido")
	probar(t.registrar("otro","c07115"),"segundo vehículo independiente")
	probar(not t.aplicar("propio",{"color":"vino"},false,0).ok,"no hay cambios fuera del taller")
	probar(not t.aplicar("propio",{"color":"vino","llantas":"inventadas"},true,0).ok,"operación inválida atómica")
	probar(t.ficha("propio").color=="4488bb","error no cambia pintura")
	probar(not t.aplicar("propio",{"color":"00fXX0"},true,0).ok,"rechaza RGB inválido")
	probar(t.aplicar("propio",{"color":"#Ab20Cc","acabado":"mate","llantas":"deportiva","kit":"ruta"},true,0).aplicado,"pintar, acabado, llantas y kit")
	probar(t.ficha("propio").color=="ab20cc" and t.ficha("propio").acabado=="mate","valores persistidos")
	probar(not t.aplicar("propio",{"color":"amarillo"},true,0).ok,"rechaza orden vieja")
	probar(not t.aplicar("propio",{"color":"ab20cc"},true,1).aplicado,"reintento no duplica cambios")
	probar(not t.impacto("propio",1.3),"toque lento no daña")
	probar(t.impacto("propio",10.0),"choque daña")
	probar(t.ficha("propio").salud==64 and t.ficha("otro").salud==100,"daño separado")
	probar(not t.aplicar("propio",{"reparar":1},true,2).ok,"reparar requiere booleano")
	probar(t.aplicar("propio",{"reparar":true},true,2).aplicado,"reparación")
	probar(t.ficha("propio").salud==100 and t.ficha("propio").llantas=="deportiva","no pierde personalización")
	var d:=t.snapshot()
	var malo:=d.duplicate(true)
	malo.coches.propio.salud=101
	probar(not t.restaurar(malo) and t.snapshot()==d,"carga inválida no modifica la sesión")
	probar(t.impacto("propio",5.0) and t.restaurar(d),"restauración válida")
	probar(t.ficha("propio").salud==100 and t.ficha("otro").color=="c07115","recarga datos de ambos")
	probar(t.aplicar("propio",{"color":"bosque"},true,3).ok and t.ficha("propio").color=="477358","paleta")
	print("TALLER_REGLAS ",n-f,"/",n)
	quit(0 if f==0 else 1)
