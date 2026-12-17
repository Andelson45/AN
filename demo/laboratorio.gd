extends Control
const Town2=preload("town2.gd")
const Actor2=preload("actor2.gd")
const Actor3=preload("actor3.gd")
const Weather2=preload("../addons/motor_vivo/adapters/weather_2d.gd")
const Weather3=preload("../addons/motor_vivo/adapters/weather_3d.gd")
const Stream=preload("../addons/motor_vivo/adapters/scene_stream.gd")
var m:Node
var viewport:SubViewport
var holder:SubViewportContainer
var spatial:Node
var stream:Node
var text:Label
var console:RichTextLabel
var button_mode:Button
var mode="2d"
var focus=Vector3.ZERO
var clock=0.0
var selected="iris"

func _ready()->void:
 m=get_node("/root/MotorVivo")
 _seed()
 _ui()
 _scene()
 m.event_published.connect(_event)
 m.action_completed.connect(func(id,action,result): _log(id+" · "+action+" · "+("OK" if result.success else "rechazado")))
 _log("Laboratorio listo. Flechas para mover al explorador; «Región remota» cambia el foco.")
 if "--demo-smoke" in OS.get_cmdline_user_args():
  _smoke.call_deferred()

func _seed()->void:
 var p:Dictionary=m.make_profile("rpg")
 p.id="laboratorio"
 p.simulation.minutes_per_second=15.0
 p.simulation.near=18.0
 p.gestation_days=1
 p.tax_period_days=1
 p.lore.forbidden_terms=["smartphone"]
 p.autosave={"enabled":true,"seconds":120.0,"slot":"laboratorio_auto"}
 m.configure(p)
 m.service("weather").add_region("Valle")
 m.service("weather").add_region("Norte","cold")
 m.service("weather").override_weather("Valle","clear")
 m.register_agent("player",{"name":"Explorador","controlled":true,"position":Vector3(0,0,1),"zone":"Valle","speed":4.0})
 m.register_agent("iris",{"name":"Iris","profession":"panadera","position":Vector3(-4,0,0),"home":Vector3(-6,0,-4),"work":Vector3(5,0,3),"food":Vector3(2,0,-2),"water":Vector3(3,0,-3),"zone":"Valle"})
 m.register_agent("ana",{"name":"Ana","profession":"agricultora","position":Vector3(4,0,0),"home":Vector3(-4,0,-4),"work":Vector3(6,0,-4),"food":Vector3(2,0,-2),"water":Vector3(3,0,-3),"zone":"Valle"})
 m.register_agent("guardian",{"name":"Guardia","role":"guardian","position":Vector3(1,0,-4),"home":Vector3(5,0,-5),"work":Vector3(-5,0,5),"zone":"Valle"})
 m.register_agent("fox",{"name":"Zorro","role":"animal","species":"fox","position":Vector3(-3,0,5),"home":Vector3(-7,0,5),"work":Vector3(6,0,4),"zone":"Valle"})
 m.service("fauna").register("fox")
 for i in 160:
  var pos=Vector3(180+(i%16)*3,0,180+float(i/16)*3)
  m.register_agent("npc_%03d"%i,{"name":"NPC %03d"%i,"position":pos,"home":pos,"work":pos+Vector3(1,0,1),"food":pos,"water":pos,"zone":"Norte","speed":1.0})
 var inv=m.service("inventory")
 inv.add("player","axe",1);inv.add("iris","food",10)
 m.service("world").add_resource("tree",Vector3(0,0,3),"wood",5,"axe")
 var ec=m.service("economy")
 ec.open_account("player",100);ec.open_account("iris",120);ec.open_account("treasury",0);ec.set_taxpayer("iris","treasury",0.1)
 m.service("social").add_household("iris_home",["iris","ana"],"Valle")
 m.service("quests").register("leña","Recoge leña",[{"event":"gather","match":{"item":"wood"}}],{"food":1})
 m.service("quests").begin("leña","player")
 m.set_interest([focus])
 m.advance(0.2)

func _label(t:String,size:int=14,color:Color=Color("#dce8e0"))->Label:
 var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",color);return l
func _button(parent:Node,t:String,callback:Callable)->Button:
 var b=Button.new();b.text=t;b.pressed.connect(callback);b.custom_minimum_size.y=30;parent.add_child(b);return b
func _ui()->void:
 var bg=ColorRect.new();bg.color=Color("#132a30");bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(bg)
 var margin=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for k in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+k,17)
 add_child(margin)
 var main=VBoxContainer.new();main.add_theme_constant_override("separation",12);margin.add_child(main)
 var head=HBoxContainer.new();main.add_child(head)
 var title=VBoxContainer.new();title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;head.add_child(title)
 title.add_child(_label("MOTOR VIVO  /  UNIVERSAL",24,Color("#e5c28b")))
 title.add_child(_label("Laboratorio interactivo · 30 módulos · estado compartido 2D / 3D",13,Color("#8cb3ab")))
 _button(head,"Memoria",_memoria)
 button_mode=_button(head,"Cambiar a 3D",_toggle)
 _button(head,"Región remota",_shift)
 _button(head,"Terreno",func():get_tree().change_scene_to_file("res://demo/terreno.tscn"))
 var content=HBoxContainer.new();content.size_flags_vertical=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",12);main.add_child(content)
 var left=VBoxContainer.new();left.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_child(left)
 holder=SubViewportContainer.new();holder.stretch=true;holder.size_flags_vertical=Control.SIZE_EXPAND_FILL;holder.size_flags_horizontal=Control.SIZE_EXPAND_FILL;holder.custom_minimum_size=Vector2(600,365);left.add_child(holder)
 viewport=SubViewport.new();viewport.size=Vector2i(760,420);viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;viewport.own_world_3d=true;holder.add_child(viewport)
 var hint=_label("Flechas: mover  ·  Actores y mapa esquemáticos de prueba, no arte de juego.",12,Color("#9cc0b6"));hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;left.add_child(hint)
 var panel=PanelContainer.new();panel.custom_minimum_size.x=320;content.add_child(panel)
 var style=StyleBoxFlat.new();style.bg_color=Color("#203d42");style.set_corner_radius_all(10);style.content_margin_left=14;style.content_margin_right=14;style.content_margin_top=12;style.content_margin_bottom=12;panel.add_theme_stylebox_override("panel",style)
 var side=VBoxContainer.new();side.add_theme_constant_override("separation",6);panel.add_child(side)
 side.add_child(_label("ESTADO DE SIMULACIÓN",19,Color("#e5c28b")))
 text=_label("",14);text.custom_minimum_size.y=178;side.add_child(text)
 side.add_child(HSeparator.new())
 side.add_child(_label("Acciones de prueba",16))
 _button(side,"Hablar con Iris",func():_log("Iris: "+m.service("dialogue").speak("iris","player","rutina").text))
 _button(side,"Publicar ayuda / recordar",_remember)
 _button(side,"Talar árbol cercano",func():_log("Tala "+("iniciada" if m.service("actions").start("player","chop",{"resource":"tree"}) else "no disponible (acércate)")))
 _button(side,"Recompensa de misión",func():_log("Misión "+("cobrada" if m.service("quests").claim("leña") else "pendiente / ya cobrada")))
 _button(side,"Alternar tormenta",_storm)
 _button(side,"Avanzar un día / recaudar",_day)
 var save=HBoxContainer.new();side.add_child(save);_button(save,"Guardar",func():_log("Guardar: "+str(m.save_game("laboratorio"))));_button(save,"Cargar",func():_log("Cargar: "+str(m.load_game("laboratorio"))));_button(save,"Familia",func():_log("Gestación: "+str(m.service("social").plan_birth("iris_home"))))
 console=RichTextLabel.new();console.custom_minimum_size.y=110;console.scroll_following=true;console.bbcode_enabled=false;main.add_child(console)

func _pack(script:Script)->PackedScene:
 var node=CharacterBody2D.new() if mode=="2d" else CharacterBody3D.new()
 node.set_script(script)
 if mode=="2d":node.pixels_per_unit=20.0
 var pack=PackedScene.new();pack.pack(node);node.free();return pack

func _scene()->void:
 if is_instance_valid(spatial):
  if is_instance_valid(stream):stream.clear()
  viewport.remove_child(spatial);spatial.free()
 if mode=="2d":
  spatial=Town2.new();spatial.runtime=m;spatial.focus=focus;viewport.add_child(spatial)
  var camera2=Camera2D.new();spatial.add_child(camera2);camera2.position=Vector2(focus.x,focus.z)*20.0;camera2.make_current()
  var effects=Weather2.new();effects.attach(m,"Valle" if focus==Vector3.ZERO else "Norte");spatial.add_child(effects)
 else:
  spatial=Node3D.new();viewport.add_child(spatial)
  var floor_node=MeshInstance3D.new();var mesh=PlaneMesh.new();mesh.size=Vector2(55,55);floor_node.mesh=mesh
  var mat=StandardMaterial3D.new();mat.albedo_color=Color("#517a66");floor_node.material_override=mat;spatial.add_child(floor_node);floor_node.position=focus+Vector3(0,-.05,0)
  var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-50,-25,0);light.light_energy=1.3;spatial.add_child(light)
  var effects=Weather3.new();effects.sun=light;effects.attach(m,"Valle" if focus==Vector3.ZERO else "Norte");spatial.add_child(effects)
  var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#203b3d");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#abc9cc");env.environment.ambient_light_energy=0.7;spatial.add_child(env)
  var camera=Camera3D.new();spatial.add_child(camera);camera.position=focus+Vector3(16,22,22);camera.look_at(focus,Vector3.UP);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=36;camera.current=true
 stream=Stream.new();stream.prefab=_pack(Actor2 if mode=="2d" else Actor3);stream.attach(m);spatial.add_child(stream);stream.refresh()
func _toggle()->void:
 mode="3d" if mode=="2d" else "2d";button_mode.text="Cambiar a 2D" if mode=="3d" else "Cambiar a 3D";_scene();_log("Representación "+mode.to_upper()+"; mismo estado lógico.")
func _shift()->void:
 focus=Vector3(200,0,200) if focus==Vector3.ZERO else Vector3.ZERO
 m.set_interest([focus]);_scene();_log("Foco: "+("Norte" if focus!=Vector3.ZERO else "Valle"))
func _log(s:String)->void:
 if is_instance_valid(console):console.append_text(s+"\n")
func _event(e:Dictionary)->void:
 if e.kind in ["gather","birth","tax","adoption","skill_level","attack"]: _log("Evento "+e.kind+" · "+e.actor+" · "+str(e.details))
func _memoria():
 if not has_node("Memoria"):
  var trial=preload("memoria.gd").new()
  trial.name="Memoria"
  add_child(trial)
func _remember()->void:
 var e:Dictionary=m.publish("aid","player","Valle",["iris"],{"description":"Ayudaste a reparar el molino"})
 _log("Iris: "+m.service("dialogue").speak("iris","player","recuerdo",e.id).text)
 _log("Guardia: "+m.service("dialogue").speak("guardian","player","recuerdo",e.id).text)
func _storm()->void:
 var w=m.service("weather");w.override_weather("Valle","clear" if w.current("Valle").kind=="storm" else "storm")
 _log("Clima: "+w.current("Valle").kind)
func _day()->void:
 m.state.minute+=1440.0;m.advance(.2);_log("Día simulado · tesorería: "+str(m.service("economy").balance("treasury")))
func _process(dt:float)->void:
 clock+=dt
 if clock<.25 or not is_instance_valid(text):return
 clock=0.0
 var stats:Dictionary=m.metrics();var a:Dictionary=m.consult(selected);var c=m.service("economy");var inv=m.service("inventory")
 text.text="Hora %02d:%02d · %s\nNPC registrados: %d\nL0 / L1 / L2 / L3: %s\nCuerpos cargados: %d\nÚltimo paso CPU: %.3f ms\nIris: %s  |  %.0f%% hambre\nBolsa: %s\nTesorería: %d monedas"%[int(stats.minute/60.0)%24,int(stats.minute)%60,m.service("weather").current("Valle").kind,stats.agents,str(stats.lod),stream.instances.size(),stats.step_ms,a.get("action",""),a.get("hunger",0.0),str(inv.bag("player")),c.balance("treasury")]
func _smoke()->void:
 await get_tree().create_timer(.6).timeout
 _remember(); _storm(); _toggle()
 await get_tree().create_timer(.6).timeout
 _shift()
 await get_tree().create_timer(.6).timeout
 _toggle();_shift();_day()
 await get_tree().create_timer(.6).timeout
 print("DEMO SMOKE OK ",m.metrics())
 get_tree().quit()

