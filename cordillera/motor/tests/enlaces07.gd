extends SceneTree
const L=preload("res://addons/motor_vivo_enlaces/enlaces.gd")
var n:=0
var f:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,m:String)->void:
 n+=1
 if not ok:f+=1
 print(("OK " if ok else "FALLO ")+m)
func run()->void:
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 var menu=current_scene
 var boton:Button=menu.find_child("ProbarEnlaces07",true,false)
 ck(boton!=null,"lanzador mantiene los laboratorios y ofrece Enlaces")
 await process_frame
 await process_frame
 boton.pressed.emit()
 await scene_changed
 for i in 5:await physics_frame
 var w=current_scene
 var e:L=w.enlaces
 var p:=e.llegada_de(&"isla")
 var noray:Marker3D=e.destinos.isla.amarre
 ck(p!=null and noray!=p and not e.registrar(&"isla",p),"no sustituye IDs ni confunde llegada y amarre")
 ck(not e.registrar(&"copia",noray,null,noray),"rechaza el amarre aunque se etiquete como llegada")
 ck(not e.conectar(&"fantasma",&"isla") and not e.conectar(&"isla",&"isla"),"rechaza origen ausente y bucles al mismo punto")
 ck(e.cercano(Vector3(-5,0,0))==&"costa" and e.cercano(Vector3(-5,3.2,0))==&"" and e.cercano(Vector3.INF)==&"","interacción por proximidad 3D con datos finitos")
 var area:PhysicsDirectSpaceState3D=w.get_world_3d().direct_space_state
 var falta:=e.validar_apoyo(area,Vector3(0,0,0),[])
 ck(not falta.ok and falta.causa=="sin_suelo","impide llegada sobre agua sin apoyo")
 var seguro:=e.validar_apoyo(area,p.global_position,[])
 ck(seguro.ok,"llegada plana con apoyo y espacio para la cápsula")
 w._bloquear()
 for i in 5:await physics_frame
 var bloqueado:=e.validar_apoyo(area,p.global_position,[])
 ck(not bloqueado.ok and bloqueado.causa=="espacio_ocupado","obstáculo elevado invalida la llegada aunque haya suelo")
 w._viajar()
 ck(w.estado==&"costa","un enlace inseguro no cambia posición ni estado")
 w._bloquear()
 for i in 5:await physics_frame
 w._viajar()
 ck(w.estado==&"isla" and absf(w.usuario.position.x-5.)<.02,"viaje seguro después de liberar la llegada")
 w._viajar()
 ck(w.estado==&"costa" and absf(w.usuario.position.x+5.)<.02,"vuelta segura en el sentido inverso")
 p.free()
 ck(e.destino_desde(&"costa")==&"","una escena retirada no deja un enlace utilizable")
 print("ENLACES07 %d/%d"%[n-f,n])
 w.queue_free()
 await physics_frame
 quit(int(f>0))
