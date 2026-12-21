extends SceneTree
const REC:=preload("res://addons/nudos_recorridos/recorridos.gd")
const HOME:="res://demo/estudio_rapido.tscn"
var total:=0
var fallos:=0
func _initialize()->void:call_deferred("run")
func a(v:bool,m:String)->void:
 total+=1
 if not v:fallos+=1
 print("OK " if v else "FALLO ",m)
func f(n:int)->void:
 for _i in n:await physics_frame
func tecla(k:Key)->void:
 var p:=InputEventKey.new();p.keycode=k;p.physical_keycode=k;p.pressed=true
 var r:=p.duplicate() as InputEventKey;r.pressed=false
 Input.parse_input_event(p);Input.parse_input_event(r)
func muestra(lab:Node,i:int)->Dictionary:
 lab.selector.item_selected.emit(i)
 await f(4)
 return lab.informe.duplicate(true)

func run()->void:
 change_scene_to_file(HOME)
 await scene_changed;await f(4)
 a(OS.get_user_data_dir().ends_with("Motor_Vivo_Laboratorios_Cordillera08Nocturnos"),"nuevo perfil local separado")
 var b:=current_scene.find_child("ProbarRecorridos06",true,false) as Button
 a(b!=null and b.is_visible_in_tree(),"quinta entrada F5 visible")
 tecla(KEY_5)
 await scene_changed;await f(5)
 var lab:=current_scene
 a(lab.scene_file_path=="res://demo/LaboratorioRecorridos06.tscn","tecla 5 abre el lab del menú auténtico")
 var salud:Dictionary=lab.informe
 print("NORMAL ancho=",salud.ancho_sondeado," despeje=",salud.despeje_sondeado," firmes=",salud.muestras_firmes,"/",salud.muestras)
 a(salud.ok and salud.ficha.id=="paso_normal" and salud.ficha.obligatoria and not salud.ficha.opcional and salud.ficha.requisitos_confirmados,"paso normal está marcado obligatorio sin inventarle requisito")
 a(salud.muestras_firmes==salud.muestras and absf(float(salud.ancho_sondeado)-3.4)<.26 and is_inf(float(salud.despeje_sondeado)),"plataforma real sin huecos; ancho ~3.40 m; ningún techo hasta 6 m")
 var junco:=await muestra(lab,1)
 a(junco.ficha.opcional and junco.ficha.faltantes==PackedStringArray(["agilidad_junco"]) and junco.huecos.size()>0,"salto opcional conserva requisito y falta real de soporte")
 var vuelo:=await muestra(lab,2)
 print("PLANEO huecos=",vuelo.huecos.size()," firmes=",vuelo.muestras_firmes,"/",vuelo.muestras)
 a(vuelo.ficha.opcional and vuelo.ficha.faltantes==PackedStringArray(["planeo_tilo"]) and vuelo.huecos.size()>junco.huecos.size()+5,"planeo opcional no se valida automáticamente como caminable")
 var cueva:=await muestra(lab,3)
 print("HUECO ancho=",cueva.ancho_sondeado," despeje=",cueva.despeje_sondeado)
 a(cueva.ficha.faltantes==PackedStringArray(["hueco_tilo"]) and absf(float(cueva.despeje_sondeado)-1.13)<.045 and absf(float(cueva.ancho_sondeado)-.97)<.12,"hueco bajo: medidas físicas de dintel y jambas")
 a("ancho_menor_al_declarado" in cueva.advertencias and "despeje_menor_al_declarado" in cueva.advertencias and cueva.huecos.is_empty(),"sondeo señala discrepancia de diseño sin atribuirla a un hueco de piso")
 a(lab.lectura.ficha("planeo_tilo",["planeo_tilo"]).requisitos_confirmados and lab.lectura.ficha("planeo_tilo").faltantes.size()==1,"habilidad suministrada es consulta, nunca persistencia ni concesión")
 var r:=REC.new()
 var err:={"id":"solo_datos","ancho":2.,"despeje":1.75,"desde":Vector3.ZERO,"hasta":Vector3(4,0,0),
  "via":[Vector3(2,0,1)],"obligatoria":true,"tags":["planeo_tilo"],"requisitos":[]}
 a(r.registrar(err) and not r.registrar(err),"id estable registrado una sola vez, usa vectores declarativos")
 var solo:=r.ficha("solo_datos")
 a(solo.puntos.size()==3 and solo.longitud>4.1 and "obligatoria_habilidad_no_confirmada" in solo.advertencias and not solo.requisitos_confirmados,"ruta obligatoria advierte requisito no confirmado, incluso con requisitos vacíos")
 a(not r.registrar({"id":"espacio prohibido","ancho":-1.,"despeje":0.,"desde":Vector3.ZERO,"hasta":Vector3.ONE}),"rechaza definición inválida sin alterar catálogo")
 a(r.sondear("solo_datos",lab.get_world_3d(),0).motivo=="sin_mundo_o_mascara","no concede medidas con máscara vacía")
 var pos:Vector3=lab.get_node("Inicio paso_normal").global_position
 await muestra(lab,0)
 a(lab.get_node("Inicio paso_normal").global_position==pos,"sondeo no mueve marcadores ni crea un actor")
 tecla(KEY_ESCAPE)
 await scene_changed;await f(4)
 a(current_scene.scene_file_path==HOME and get_root().gui_get_focus_owner()==current_scene.find_child("ProbarRecorridos06",true,false),"Esc vuelve al menú y enfoca el quinto lab")
 var escenas:Array[String]=[
  "LaboratorioDesierto04","LaboratorioNaturaleza","LaboratorioHidrologia","LaboratorioMareasCosta"]
 for i in escenas.size():
  tecla(KEY_1+i)
  await scene_changed;await f(6)
  a(current_scene.scene_file_path=="res://demo/"+escenas[i]+".tscn","laboratorio anterior "+str(i+1)+" sigue arrancando")
  tecla(KEY_ESCAPE)
  await scene_changed;await f(4)
 print("MOTOR RECORRIDOS06 total=",total," fallos=",fallos)
 quit(fallos)
