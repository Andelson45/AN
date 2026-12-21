extends SceneTree
const P:=preload("res://addons/motor_vivo_nocturnos/politica.gd")
const HOME:="res://demo/estudio_rapido.tscn"
var pruebas:=0
var fallos:=0

func _initialize()->void:
 run.call_deferred()

func a(ok:bool,descripcion:String)->void:
 pruebas+=1
 if not ok:fallos+=1
 print("OK " if ok else "FALLO ",descripcion)

func frames(cantidad:int=4)->void:
 for _i in cantidad:await process_frame

func tecla(codigo:Key)->void:
 var pulsar:=InputEventKey.new()
 pulsar.keycode=codigo
 pulsar.physical_keycode=codigo
 pulsar.pressed=true
 Input.parse_input_event(pulsar)
 var soltar:=pulsar.duplicate() as InputEventKey
 soltar.pressed=false
 Input.parse_input_event(soltar)

func run()->void:
 var p:=P.new()
 a(p.registrar(&"arboleda",&"ronda",Vector3.ZERO,&"bosque"),"registra sitio persistente")
 a(not p.registrar(&"arboleda",&"ronda",Vector3.ONE,&"bosque"),"rechaza duplicado")
 a(not p.registrar(&"",&"ronda",Vector3.ZERO,&"bosque") and not p.registrar(&"x",&"",Vector3.ZERO,&"bosque"),"identificador y perfil obligatorios")
 a(not p.registrar(&"x",&"ronda",Vector3.ZERO,&"") and not p.registrar(&"x",&"ronda",Vector3(INF,0,0),&"bosque"),"bioma obligatorio y coordenadas finitas")
 a(p.registrar(&"ladera",&"ronda",Vector3(-30,0,0),&"bosque") and p.registrar(&"duna",&"vigia",Vector3.ZERO,&"dunas"),"admite más lugares y biomas")
 a(not p.reservar(&"arboleda") and p.candidato(Vector3(20,0,0),&"bosque",true,true,false)==&"","de día no propone ni reserva")
 a(not p.hora(19.99) and p.hora(20.) and p.hora(0.) and p.hora(4.99) and not p.hora(5.),"límites de media noche y amanecer")
 a(p.hora(-1.) and p.hora(INF) and not p.hora(36.),"normaliza ciclos; entrada no finita conserva estado")
 p.hora(21)
 a(p.candidato(Vector3(16.99,0,0),&"dunas",true,true,false)==&"" and p.candidato(Vector3(17,0,0),&"dunas",true,true,false)==&"duna","límite inferior exacto")
 a(p.candidato(Vector3(0,55,0),&"dunas",true,true,false)==&"duna" and p.candidato(Vector3(0,55.01,0),&"dunas",true,true,false)==&"","límite superior y distancia vertical")
 a(p.candidato(Vector3(-48,0,0),&"bosque",true,true,false)==&"ladera","elige el más cercano entre dos válidos")
 a(p.candidato(Vector3(30,0,0),&"dunas",true,true,false)==&"duna" and p.candidato(Vector3(25,0,0),&"costa",true,true,false)==&"","distingue biomas; no genera candidatos globales")
 a(p.candidato(Vector3(INF,0,0),&"bosque",true,true,false)==&"","rechaza posición inválida")
 a(p.candidato(Vector3(22,0,0),&"bosque",false,true,false)==&"" and p.candidato(Vector3(22,0,0),&"bosque",true,false,false)==&"" and p.candidato(Vector3(22,0,0),&"bosque",true,true,true)==&"","interior, progreso y zona segura")
 p.habilitado=false
 a(p.candidato(Vector3(22,0,0),&"bosque",true,true,false)==&"" and not p.reservar(&"arboleda"),"modo deshabilitado")
 p.habilitado=true
 a(not p.reservar(&"desconocido") and p.visitas.is_empty(),"consultar no consume; desconoce fichas inexistentes")
 a(p.reservar(&"arboleda") and p.candidato(Vector3(22,0,0),&"dunas",true,true,false)==&"" and not p.reservar(&"duna"),"una reserva activa como máximo")
 a(not p.liberar(&"duna") and p.liberar(&"arboleda") and not p.reservar(&"arboleda"),"libera sólo el activo; no se repite esa noche")
 p.hora(1)
 a(not p.reservar(&"arboleda"),"cruzar medianoche no renueva visitas")
 p.hora(12);p.hora(20)
 a(p.reservar(&"arboleda"),"entra en una nueva noche y permite repetir")
 change_scene_to_file(HOME)
 await scene_changed
 await frames()
 var b:=current_scene.find_child("ProbarNocturnos08",true,false) as Button
 a(b!=null and b.is_visible_in_tree(),"entrada 7 en menú real")
 tecla(KEY_7)
 await scene_changed
 await frames()
 var lab:=current_scene
 a(lab.scene_file_path=="res://demo/LaboratorioNocturnos08.tscn" and lab.sugerido==&"","el atajo abre de día")
 lab.reloj.value=22.
 a(lab.sugerido==&"ladera_norte" and not lab.elegir.disabled,"reloj habilita un sitio")
 lab.segura.button_pressed=true
 a(lab.elegir.disabled,"zona segura desactiva reserva")
 lab.segura.button_pressed=false
 lab.elegir.pressed.emit()
 a(lab.politica.activo==&"ladera_norte" and not lab.salir.disabled,"botón reserva")
 lab.salir.pressed.emit()
 a(lab.sugerido==&"" and lab.salir.disabled,"botón libera sin reabrir esa noche")
 lab.terreno.select(1);lab.terreno.item_selected.emit(1)
 a(lab.sugerido==&"duna_quebrada","selector cambia de bioma")
 lab.terreno.select(2);lab.terreno.item_selected.emit(2)
 a(lab.elegir.disabled,"costa sin sitio sigue libre")
 tecla(KEY_ESCAPE)
 await scene_changed
 await frames()
 a(current_scene.scene_file_path==HOME and get_root().gui_get_focus_owner()==current_scene.find_child("ProbarNocturnos08",true,false),"Esc vuelve al menú y restaura el foco en 7")
 print("MOTOR NOCTURNOS08 total=",pruebas," fallos=",fallos)
 quit(fallos)
