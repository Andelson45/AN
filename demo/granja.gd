extends Control
## Laboratorio independiente: modelo lógico del motor + representación 3D provisional.
const Vision=preload("res://addons/motor_vivo/campo/vision.gd")
const Catalog=preload("res://addons/motor_vivo/campo/catalogo.gd")
const Motor=preload("res://addons/motor_vivo/core/motor.gd")
var motor:Node
var campo
var creatures
var profile_choice:OptionButton
var profile_level:SpinBox
var npc_list:ItemList
var description:TextEdit
var profile_feedback:Label
var profile_status:Label
var preview_button:Button
var apply_button:Button
var proposal={}
var vision_choice:OptionButton
var vision_image:TextureRect
var vision_feedback:Label
var vision_last:Image
var base_examples=[]
var sample_paths=[]
var vision_example:OptionButton
var vision_confirm:Button
var vision_teach:CheckBox
var manual_vision_category=""
var wings={}
var limb_meshes={}
var effects={}
var world:Node3D
var sun:DirectionalLight3D
var environment:Environment
var camera:Camera3D
var status:Label
var feedback:Label
var inventory:Label
var info:Label
var tabs:TabContainer
var farm_panel:VBoxContainer
var action_buttons={}
var bodies={}
var tags={}
var tree:Node3D
var tree_trunk:MeshInstance3D
var leaves=[]
var farmer_torso:Node3D
var farmer_arms=[]
var farmer_legs=[]
var farmer_tool:MeshInstance3D
var animal_heads={}
var previous_positions={}
var old_crop_species=""
var fruit_meshes=[]
var farmer:Node3D
var rain_root:Node3D
var rain_drops=[]
var selected_species="manzano"
var approach=Vector3.INF
var queued={}
var elapsed=0.0
var ui_elapsed=0.0
var t=0.0
var paused=false
var test_mode=false
var ambiance={}
var plot_pos=Vector3(-3.5,0,-1.7)
var cow_home=Vector3(3.0,0,-1.2)
var cow_pos=Vector3(3.0,0,1.8)
var plot_id="frutal"
var focus_id="vaca"
func _ready():
 setup_motor()
 build_ui()
 build_world()
 update_view(.0)
 refresh()
func setup_motor():
 motor=Motor.new();motor.name="MotorCampoDemo";add_child(motor);motor.running=false
 var p=motor.make_profile("granja");p.id="laboratorio_campo_1";p.dimension="3d";p.auto_births=false;p.simulation.minutes_per_second=8.0;p.simulation.near=50.0
 motor.configure(p);campo=motor.service("campo");creatures=motor.service("creatures");motor.set_interest([Vector3.ZERO])
 motor.service("weather").add_region("granja");motor.service("weather").override_weather("granja","clear")
 motor.register_agent("granjero",{"name":"Granjero","controlled":true,"zone":"granja","position":Vector3(-3.5,0,.4)})
 motor.register_agent("vaca",{"name":"Alba","species":"cow","role":"animal","controlled":false,"zone":"granja","position":cow_pos,"home":cow_home,"food":cow_pos,"water":cow_home,"hunger":76.0,"thirst":82.0})
 campo.plot(plot_id,plot_pos,"granja","granjero")
 campo.register_animal("vaca","vaca","granjero",true,true,14400.0)
 creatures.assign("vaca","vaca",6)
 spawn_actor("cabra","Mora","goat","cabra",Vector3(4.8,0,1.7),Vector3(4,0,0),true)
 campo.register_animal("cabra","cabra","granjero",true,true,0.0)
 spawn_actor("ciervo","Ciervo","deer","ciervo",Vector3(-5.2,0,3.6),Vector3(-6,0,4.8))
 spawn_actor("zorro","Zorro","fox","zorro",Vector3(-2.8,0,4.7),Vector3(-5.5,0,5))
 spawn_actor("dragon","Dragón","dragon","dragon",Vector3(2.5,0,4.5),Vector3(5,0,4.7))
 spawn_actor("agua","Agua","water_spirit","elemental_agua",Vector3(-1,0,-4.6),Vector3(-1,0,-5))
 spawn_actor("fuego","Fuego","fire_spirit","elemental_fuego",Vector3(6.0,0,3.8),Vector3(6.0,0,0))
 motor.register_agent("objetivo",{"name":"Objetivo de práctica","controlled":true,"species":"dummy","zone":"granja","position":Vector3(5.4,0,4.5),"health":100.0})
 creatures.creature_action.connect(func(id,act,_detail):
  if act.begins_with("habilidad_"):effects[id]=t+1.0)

 var inv=motor.service("inventory");inv.set_capacity("granjero",100)
 for item in ["semilla_manzano","semilla_peral","semilla_fresa","semilla_flor_luna"]:inv.add("granjero",item,1)
 inv.add("granjero","water",18);inv.add("granjero","food",12)
 campo.farm_action.connect(_on_farm_action)
func spawn_actor(id:String,name:String,species:String,profile:String,pos:Vector3,home:Vector3,domestic:bool=false):
 motor.register_agent(id,{"name":name,"species":species,"role":"animal","zone":"granja","position":pos,"home":home,"work":pos,"food":pos,"water":home,"speed":.9,"hunger":15.0,"thirst":15.0})
 if not domestic:motor.service("fauna").register(id,"carnivore" if profile in ["dragon","zorro"] else "herbivore")
 creatures.assign(id,profile,6)
func style(col:String,corner:int=10)->StyleBoxFlat:
 var s=StyleBoxFlat.new();s.bg_color=Color(col);s.set_corner_radius_all(corner)
 s.content_margin_left=12;s.content_margin_right=12;s.content_margin_top=8;s.content_margin_bottom=8
 return s
func label(text:String,size:int=15,col:String="#e6eee8")->Label:
 var l=Label.new();l.text=text;l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",Color(col));l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 return l
func button(text:String,fn:Callable,parent:Container)->Button:
 var b=Button.new();b.text=text;b.custom_minimum_size.y=34;b.add_theme_font_size_override("font_size",15)
 b.add_theme_stylebox_override("normal",style("#37544a",7));b.add_theme_stylebox_override("hover",style("#496b59",7));b.add_theme_stylebox_override("pressed",style("#b3894b",7));b.add_theme_stylebox_override("disabled",style("#263b37",7))
 b.pressed.connect(fn);parent.add_child(b);return b
func section(parent:Container,title:String):
 parent.add_child(label(title,15,"#ddbd79"))
func build_ui():
 var bg=ColorRect.new();bg.color=Color("#172923");bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(bg)
 var root=VBoxContainer.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.add_theme_constant_override("separation",8)
 root.offset_left=14;root.offset_top=10;root.offset_right=-14;root.offset_bottom=-10;add_child(root)
 var bar=HBoxContainer.new();root.add_child(bar)
 var titles=VBoxContainer.new();titles.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bar.add_child(titles)
 titles.add_child(label("GRANJA · Motor Vivo",24,"#f3e4c3"));status=label("",15,"#b7ccbf");titles.add_child(status)
 button("Laboratorio original",func():get_tree().change_scene_to_file("res://demo/laboratorio.tscn"),bar)
 var split=HBoxContainer.new();split.size_flags_vertical=Control.SIZE_EXPAND_FILL;split.add_theme_constant_override("separation",12);root.add_child(split)
 var left=VBoxContainer.new();left.size_flags_horizontal=Control.SIZE_EXPAND_FILL;split.add_child(left)
 var viewport_box=SubViewportContainer.new();viewport_box.stretch=true;viewport_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;viewport_box.size_flags_vertical=Control.SIZE_EXPAND_FILL;left.add_child(viewport_box)
 var viewport=SubViewport.new();viewport.size=Vector2i(720,520);viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;viewport_box.add_child(viewport)
 world=Node3D.new();viewport.add_child(world)
 var timebar=HBoxContainer.new();left.add_child(timebar)
 button("+1 hora",func():advance_minutes(60),timebar)
 button("+4 horas",func():advance_minutes(240),timebar)
 button("Día",func():advance_to(10),timebar)
 button("Noche",func():advance_to(22),timebar)
 button("Lluvia",func():change_weather("rain"),timebar)
 button("Sol",func():change_weather("clear"),timebar)
 feedback=label("Planta un árbol o cuida a Alba.",14,"#f2d997");left.add_child(feedback)
 var panel=PanelContainer.new();panel.custom_minimum_size.x=370;panel.add_theme_stylebox_override("panel",style("#243d32"));split.add_child(panel)
 tabs=TabContainer.new();tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL;panel.add_child(tabs)
 var scroll=ScrollContainer.new();scroll.name="Campo";tabs.add_child(scroll);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 farm_panel=VBoxContainer.new();farm_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL;farm_panel.add_theme_constant_override("separation",6);scroll.add_child(farm_panel)
 section(farm_panel,"Huerto")
 var opts=OptionButton.new()
 for id in campo.db().plant_profiles:opts.add_item(id.capitalize().replace("_"," "));opts.set_item_metadata(opts.item_count-1,id)
 opts.item_selected.connect(func(i):selected_species=str(opts.get_item_metadata(i)));farm_panel.add_child(opts)
 for pair in [["Plantar","plantar"],["Regar","regar"],["Cosechar fruto","cosechar"]]:
  var act=pair[1];action_buttons[act]=button(pair[0],func():choose_action(act,plot_id),farm_panel)
 section(farm_panel,"Ganadería")
 var animals=OptionButton.new()
 animals.add_item("Alba · Vaca");animals.set_item_metadata(0,"vaca")
 animals.add_item("Mora · Cabra");animals.set_item_metadata(1,"cabra")
 animals.item_selected.connect(func(i):focus_id=str(animals.get_item_metadata(i));refresh())
 farm_panel.add_child(animals)
 for pair in [["Dar alimento","alimentar"],["Dar agua","dar_agua"],["Ordeñar","ordenar"]]:
  var act=pair[1];action_buttons[act]=button(pair[0],func():choose_action(act,focus_id),farm_panel)
 info=label("",14);farm_panel.add_child(info)
 section(farm_panel,"Inventario y experiencia")
 inventory=label("",14);farm_panel.add_child(inventory)
 var savebar=HBoxContainer.new();farm_panel.add_child(savebar)
 button("Guardar",func():say("Guardada" if motor.save_game("granja_demo")==OK else "Error al guardar"),savebar)
 button("Cargar",load_demo,savebar)
 add_profile_tab()
 add_vision_tab()

func mesh(parent:Node3D,shape:Mesh,pos:Vector3,col:String)->MeshInstance3D:
 var n=MeshInstance3D.new();n.mesh=shape;n.position=pos
 var m=StandardMaterial3D.new();m.albedo_color=Color(col);m.roughness=.92;n.material_override=m;parent.add_child(n);return n
func box(parent:Node3D,pos:Vector3,size:Vector3,col:String)->MeshInstance3D:
 var b=BoxMesh.new();b.size=size;return mesh(parent,b,pos,col)
func sphere(parent:Node3D,pos:Vector3,size:Vector3,col:String)->MeshInstance3D:
 var s=SphereMesh.new();s.radial_segments=10;s.rings=5;s.radius=.5;s.height=1
 var n=mesh(parent,s,pos,col);n.scale=size;return n
func cylinder(parent:Node3D,pos:Vector3,top:float,bottom:float,height:float,col:String)->MeshInstance3D:
 var c=CylinderMesh.new();c.top_radius=top;c.bottom_radius=bottom;c.height=height;c.radial_segments=9;return mesh(parent,c,pos,col)
func tag(parent:Node3D,text:String,y:float)->Label3D:
 var l=Label3D.new();l.text=text;l.position.y=y;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.font_size=40;l.pixel_size=.012;l.outline_size=6;l.modulate=Color("#fff3cf");parent.add_child(l);return l
func build_world():
 environment=Environment.new();environment.background_mode=Environment.BG_COLOR;environment.background_color=Color("#789e96");environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_color=Color("#c7e8d0");environment.ambient_light_energy=.65
 var we=WorldEnvironment.new();we.environment=environment;world.add_child(we)
 sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-55,-32,0);sun.light_color=Color("#ffe4ae");sun.light_energy=1.25;sun.shadow_enabled=true;world.add_child(sun)
 camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=18.0;camera.position=Vector3(12,16,19);world.add_child(camera);camera.look_at(Vector3(0,0,0));camera.current=true
 box(world,Vector3(0,-.5,0),Vector3(17,1,13),"#6b9556")
 box(world,Vector3(0,.015,0),Vector3(2.1,.045,12),"#cbb27b")
 box(world,plot_pos+Vector3(0,.06,0),Vector3(4.4,.12,3.7),"#785638")
 for i in 6:
  box(world,plot_pos+Vector3(-1.75+i*.7,.13,0),Vector3(.18,.12,3.45),"#896444")
 for x in range(-7,8,2):
  for z in [-6,6]:
   box(world,Vector3(x,.45,z),Vector3(.17,.9,.17),"#855f39")
   if x<7:box(world,Vector3(x+1,.58,z),Vector3(2,.16,.11),"#ac8050")
 for z in range(-4,5,2):
  for x in [-7,7]:
   box(world,Vector3(x,.45,z),Vector3(.17,.9,.17),"#855f39")
   box(world,Vector3(x,.58,z+1),Vector3(.11,.16,2),"#ac8050")
 box(world,Vector3(3.6,1,-3.9),Vector3(4,2,3),"#bd7848")
 var roof1=box(world,Vector3(3.6,2.16,-4.72),Vector3(4.5,.2,1.9),"#73452d");roof1.rotation_degrees.x=28
 var roof2=box(world,Vector3(3.6,2.16,-3.08),Vector3(4.5,.2,1.9),"#73452d");roof2.rotation_degrees.x=-28
 box(world,Vector3(3.6,.68,-2.37),Vector3(1.3,1.36,.05),"#523c2c")
 box(world,Vector3(4.5,.2,2.8),Vector3(1.5,.4,.75),"#8f7955")
 box(world,Vector3(4.5,.42,2.8),Vector3(1.25,.04,.53),"#6ba6bd")
 tree=Node3D.new();tree.position=plot_pos;world.add_child(tree);tree_trunk=cylinder(tree,Vector3(0,.9,0),.14,.25,1.8,"#73502f")
 for p in [Vector3(0,1.9,0),Vector3(-.7,1.65,.15),Vector3(.75,1.65,-.2),Vector3(0,2.4,-.3)]:
  leaves.append(sphere(tree,p,Vector3(1.55,1.3,1.4),"#477a3b"))
 for p in [Vector3(-.65,1.55,.66),Vector3(.55,1.84,.62),Vector3(.2,2.3,.3),Vector3(.8,1.75,-.7)]:fruit_meshes.append(sphere(tree,p,Vector3(.27,.29,.27),"#cb4a32"))
 tags[plot_id]=tag(world,"Parcela",.24);tags[plot_id].position=plot_pos+Vector3(0,.25,0)
 farmer=Node3D.new();world.add_child(farmer)
 farmer_torso=Node3D.new();farmer_torso.position.y=.45;farmer.add_child(farmer_torso)
 cylinder(farmer_torso,Vector3(0,.3,0),.28,.32,.65,"#466e8d")
 sphere(farmer_torso,Vector3(0,.81,0),Vector3(.48,.53,.48),"#d9ad83");cylinder(farmer_torso,Vector3(0,1.07,0),.3,.3,.12,"#d5b06b")
 for x in [-.16,.16]:farmer_legs.append(box(farmer,Vector3(x,.25,0),Vector3(.22,.5,.24),"#3c493e"))
 for x in [-.34,.34]:
  var arm=Node3D.new();arm.position=Vector3(x,.47,0);farmer_torso.add_child(arm)
  box(arm,Vector3(0,-.17,0),Vector3(.15,.38,.17),"#658ba1");sphere(arm,Vector3(0,-.38,0),Vector3(.16,.17,.16),"#d9ad83");farmer_arms.append(arm)
 farmer_tool=box(farmer_arms[1],Vector3(0,-.42,.14),Vector3(.2,.24,.36),"#c49a59");farmer_tool.visible=false
 tag(farmer,"Granjero",1.95)
 add_cow("vaca")
 add_cow("cabra");bodies.cabra.scale=Vector3.ONE*.68
 add_wild("ciervo","#b78b5b",true);add_wild("zorro","#c46b37",false)
 add_dragon("dragon")
 add_elemental("agua","#5bbaca","#94dce0")
 add_elemental("fuego","#e4743e","#f8c663")
 cylinder(world,Vector3(5.4,.6,4.5),.3,.35,1.2,"#9b7149")
 var target=tag(world,"Práctica",0.0);target.position=Vector3(5.4,1.85,4.5)

 rain_root=Node3D.new();world.add_child(rain_root)
 for i in 45:
  var drop=box(rain_root,Vector3.ZERO,Vector3(.018,.36,.018),"#a1d3dc");rain_drops.append(drop)
func add_cow(id:String):
 var n=Node3D.new();world.add_child(n);bodies[id]=n
 sphere(n,Vector3(0,.9,0),Vector3(1.8,1.05,.85),"#eee6cf")
 sphere(n,Vector3(-.2,.93,.38),Vector3(.85,.66,.18),"#5c473b")
 var head=Node3D.new();head.position=Vector3(.65,.9,0);n.add_child(head);animal_heads[id]=head
 sphere(head,Vector3(.3,.05,0),Vector3(.68,.68,.65),"#eee6cf")
 sphere(head,Vector3(.56,-.13,0),Vector3(.45,.35,.48),"#d6a694")
 var legs=[]
 for x in [-.55,.55]:
  for z in [-.28,.28]:legs.append(box(n,Vector3(x,.3,z),Vector3(.22,.6,.22),"#725642"))
 limb_meshes[id]=legs
 for z in [-.35,.35]:sphere(head,Vector3(.25,.28,z),Vector3(.25,.14,.32),"#a07b58")
 if id=="cabra":
  for z in [-.18,.18]:cylinder(head,Vector3(.23,.46,z),.015,.065,.28,"#8a7055")
 tags[id]=tag(n,"Alba",1.65)
func add_wild(id:String,col:String,antlers:bool):
 var n=Node3D.new();world.add_child(n);bodies[id]=n
 sphere(n,Vector3(0,.7,0),Vector3(1.25,.72,.58),col)
 sphere(n,Vector3(.65,.92,0),Vector3(.6,.48,.5),col)
 sphere(n,Vector3(.91,.79,0),Vector3(.37,.28,.35),"#dbc6a8")
 var tail=sphere(n,Vector3(-.83,.75,0),Vector3(.85,.34,.38),col);tail.rotation_degrees.z=20
 var legs=[]
 for x in [-.38,.38]:
  for z in [-.19,.19]:legs.append(box(n,Vector3(x,.25,z),Vector3(.14,.5,.14),"#72523c"))
 limb_meshes[id]=legs
 for z in [-.21,.21]:
  if antlers:
   var horn=cylinder(n,Vector3(.65,1.48,z),.03,.065,.55,"#dcc5a2");horn.rotation_degrees.x=30 if z>0 else -30
  else:
   var ear=cylinder(n,Vector3(.64,1.2,z),.01,.13,.3,col);ear.rotation_degrees.x=12 if z>0 else -12
 tags[id]=tag(n,id.capitalize(),1.8)
func add_dragon(id:String):
 var n=Node3D.new();world.add_child(n);bodies[id]=n
 sphere(n,Vector3(0,.9,0),Vector3(1.65,.82,.8),"#536b49")
 sphere(n,Vector3(.9,1.05,0),Vector3(.74,.66,.55),"#64845a")
 sphere(n,Vector3(1.25,.94,0),Vector3(.49,.3,.4),"#748b58")
 var tail=sphere(n,Vector3(-1.15,.7,0),Vector3(1.15,.35,.36),"#506b40");tail.rotation_degrees.z=-20
 var wing_nodes=[]
 for side in [-1,1]:
  var wing=Node3D.new();wing.position=Vector3(0,1.13,side*.32);n.add_child(wing)
  var m=PrismMesh.new();m.size=Vector3(.87,.12,1.42)
  var w=mesh(wing,m,Vector3(0,.0,side*.66),"#9a684a");wing_nodes.append(wing)
  var horn=cylinder(n,Vector3(.78,1.52,side*.18),.01,.08,.27,"#e1c7a3")
 wings[id]=wing_nodes
 tags[id]=tag(n,"Dragón",2.1)
func add_elemental(id:String,col:String,highlight:String):
 var n=Node3D.new();world.add_child(n);bodies[id]=n
 sphere(n,Vector3(0,.8,0),Vector3(.75,1.3,.75),col)
 sphere(n,Vector3(0,1.35,0),Vector3(.48,.55,.48),highlight)
 for x in [-.49,.49]:sphere(n,Vector3(x,.9,0),Vector3(.34,.62,.34),col)
 tags[id]=tag(n,id.capitalize(),1.95)
func choose_action(action:String,target:String):
 if campo.db().pending.has("granjero") or not queued.is_empty():say("Termina la acción en curso.");return
 var a:Dictionary=motor.agent("granjero")
 var target_pos:Vector3
 if action in ["plantar","regar","cosechar"]:target_pos=plot_pos
 else:target_pos=motor.agent(target).position
 if a.position.distance_to(target_pos)>3.2:
  approach=target_pos+Vector3(0,0,1.6);queued={"action":action,"target":target,"options":{"species":selected_species}};say("Acercándose…")
 else:start_action(action,target,{"species":selected_species})
func start_action(action:String,target:String,options:Dictionary={}):
 var result:Dictionary=campo.request("granjero",action,target,options)
 say(result.reason)
func _on_farm_action(_actor:String,action:String,_target:String,result:Dictionary):
 say(action.capitalize()+": "+str(result.reason)+(" · "+str(result.quantity)+" "+str(result.item) if result.has("quantity") else ""))
 refresh()
func say(message:String):feedback.text=message
func advance_minutes(minutes:float):
 if not campo.db().pending.is_empty() or not queued.is_empty():say("Espera a completar la acción.");return
 var remaining=minutes
 while remaining>.0001:
  var part=minf(remaining,16);motor.advance(part/float(motor.profile.simulation.minutes_per_second));remaining-=part
 refresh()
func advance_to(hour:int):
 var now=fposmod(float(motor.state.minute),1440.0);var advance=fposmod(hour*60-now,1440)
 advance_minutes(advance)
func change_weather(kind:String):
 motor.service("weather").override_weather("granja",kind);refresh()
func _process(dt:float):
 if motor==null:return
 t+=dt
 if approach!=Vector3.INF:
  if not queued.action in ["plantar","regar","cosechar"]:approach=motor.agent(queued.target).position+Vector3(0,0,1.6)
  var a:Dictionary=motor.agent("granjero");var p:Vector3=a.position
  motor.move_agent("granjero",p.move_toward(approach,dt*6))
  if motor.agent("granjero").position.distance_to(approach)<.1:
   approach=Vector3.INF;var q=queued;queued={};start_action(q.action,q.target,q.options)
 if not paused:
  elapsed+=minf(dt,.1)
  if elapsed>=.12:motor.advance(elapsed);elapsed=0.0
 update_view(dt)
 ui_elapsed+=dt
 if ui_elapsed>.2:ui_elapsed=0;refresh()
func update_view(dt:float):
 var w:Dictionary=motor.service("weather").current("granja");var daylight=float(w.daylight)
 sun.light_energy=lerpf(sun.light_energy,.15+daylight*1.1,minf(1,dt*3+.1));environment.background_color=Color("#263d59").lerp(Color("#8fbbae"),daylight);environment.ambient_light_energy=.3+daylight*.42
 var p:Dictionary=campo.crop(plot_id)
 tree.visible=p.species!=""
 if str(p.species)!=old_crop_species:
  old_crop_species=str(p.species)
  var short=p.species in ["fresa","flor_luna"]
  tree_trunk.visible=not short
  for i in leaves.size():
   leaves[i].position.y=([.35,.22,.22,.6][i] if short else [1.9,1.65,1.65,2.4][i])
   leaves[i].scale=Vector3(1.55,.6 if short else 1.3,1.4)
   leaves[i].material_override.albedo_color=Color("#8f77af" if p.species=="flor_luna" else "#477a3b")
  for i in fruit_meshes.size():
   fruit_meshes[i].position.y=[.35,.52,.63,.48][i] if short else [1.55,1.84,2.3,1.75][i]
   fruit_meshes[i].material_override.albedo_color=Color("#b1c74f" if p.species=="peral" else ("#a5d5db" if p.species=="flor_luna" else "#cb4a32"))
 tree.scale=Vector3.ONE*(.16+.84*float(p.growth));tree.rotation.z=sin(t*1.7)*float(w.wind)*.025
 for f in fruit_meshes:f.visible=p.fruit>=.98
 tags[plot_id].text="Parcela vacía" if p.species=="" else ("%s · %d%%"%[str(p.species).capitalize(),p.growth*100])
 tags[plot_id].position.y=.3 if p.species=="" else (1.15 if p.species in ["fresa","flor_luna"] else 2.8)*tree.scale.y
 var farmer_prev=farmer.position
 farmer.position=motor.agent("granjero").position
 var busy=campo.db().pending.get("granjero",{})
 var farm_act=str(busy.get("action",""))
 var walk=farmer_prev.distance_to(farmer.position)>.01
 if walk:
  var direction=farmer.position-farmer_prev;farmer.rotation.y=atan2(direction.x,direction.z)
 elif not busy.is_empty():
  var destination=plot_pos if farm_act in ["plantar","regar","cosechar"] else motor.agent(busy.target).position
  var direction=destination-farmer.position;farmer.rotation.y=atan2(direction.x,direction.z)
 farmer_torso.rotation.x=(.62 if farm_act in ["plantar","ordenar"] else .22 if farm_act in ["regar","alimentar","dar_agua"] else -.1 if farm_act=="cosechar" else 0.0)+sin(t*10)*.06*(0 if busy.is_empty() else 1)
 farmer_arms[0].rotation.x=sin(t*9)*.65 if walk else (-.7 if farm_act=="ordenar" else -1.15 if farm_act=="cosechar" else 0.0)
 farmer_arms[1].rotation.x=-sin(t*9)*.65 if walk else (-1.4+sin(t*12)*.35 if not busy.is_empty() else 0.0)
 for i in farmer_legs.size():farmer_legs[i].rotation.x=sin(t*9+i*PI)*.4 if walk else 0.0
 farmer_tool.visible=farm_act in ["regar","dar_agua","alimentar","cosechar","ordenar"]
 if farmer_tool.visible:farmer_tool.material_override.albedo_color=Color("#6b9ca9" if farm_act in ["regar","dar_agua","ordenar"] else "#c49a59")
 for id in bodies:
  var a:Dictionary=motor.agent(id);var n:Node3D=bodies[id]
  var prev:Vector3=previous_positions.get(id,a.position);var step:Vector3=a.position-prev;previous_positions[id]=a.position;n.position=a.position
  n.rotation.z=sin(t*2.2)*.025
  var moving=step.length()>.001
  if moving and id not in ["agua","fuego"]:n.rotation.y=lerp_angle(n.rotation.y,atan2(-step.z,step.x),minf(1.0,dt*8+.1))
  if animal_heads.has(id):
   var head:Node3D=animal_heads[id]
   head.rotation.z=lerpf(head.rotation.z,-.62 if a.action in ["pastar","comer","beber"] and not moving else 0.0,minf(1.0,dt*4+.1))
  if id in ["agua","fuego"]:n.position.y+=.25+.16*sin(t*2.1)
  if effects.get(id,0)>t:n.scale=Vector3.ONE*(1+.12*sin(t*18))
  elif id!="cabra":n.scale=Vector3.ONE
  if wings.has(id):
   for j in 2:wings[id][j].rotation.x=sin(t*4)*(.3 if moving else .13)*(1 if j==0 else -1)
  if limb_meshes.has(id):
   for j in limb_meshes[id].size():limb_meshes[id][j].rotation.z=sin(t*5+j*PI*.5)*(.27 if moving else 0)
  tags[id].text=str(a.name)+" · "+str(a.action).replace("_"," ")
 rain_root.visible=w.kind in ["rain","storm"]
 if rain_root.visible:
  for i in rain_drops.size():rain_drops[i].position=Vector3(fposmod(i*2.37+t*.6,16)-8, fposmod(i*.73-t*6,7),fposmod(i*1.93,12)-6)
func refresh():
 var w:Dictionary=motor.service("weather").current("granja")
 status.text="Día %d   %02d:%02d   ·   %s"%[w.day+1,int(w.hour),int(fposmod(w.hour*60,60)),{"rain":"Lluvia","clear":"Despejado","storm":"Tormenta"}.get(w.kind,str(w.kind))]
 var p:Dictionary=campo.crop(plot_id);var a:Dictionary=motor.agent(focus_id);var care:Dictionary=campo.animal(focus_id);var now=float(motor.state.minute)
 info.text="Suelo %d%% · Crecimiento %d%% · Fruto %d%%\n%s · Hambre %d · Sed %d\n%s · Descanso %d min"%[p.moisture,p.growth*100,p.fruit*100,a.name,a.hunger,a.thirst,"Lactancia activa" if care.lactation_until>now else "Sin lactancia",maxi(0,ceili(care.next_milk-now))]
 var inv=motor.service("inventory");var contents=[]
 for id in inv.bag("granjero"):contents.append("%s ×%d"%[str(id).replace("_"," "),inv.count("granjero",id)])
 if profile_status!=null:
  var lines=[]
  for id in bodies:lines.append("%s · %s · N%d"%[motor.agent(id).name,str(motor.agent(id).action).replace("_"," "),creatures.record(id).get("intelligence",0)])
  profile_status.text="\n".join(lines)+"\nObjetivo de práctica: %d HP"%motor.agent("objetivo").health
 inventory.text=", ".join(contents)+"\nCultivo XP %d · Cuidado XP %d"%[motor.service("skills").experience("granjero","farming"),motor.service("skills").experience("granjero","husbandry")]

func load_demo():
 if motor.load_game("granja_demo"):
  approach=Vector3.INF;queued={};proposal={};apply_button.disabled=true
  previous_positions.clear();say("Cargada");refresh()
 else:say("No hay guardado")
func tab_panel(name:String)->VBoxContainer:
 var sc=ScrollContainer.new();sc.name=name;sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;tabs.add_child(sc)
 var v=VBoxContainer.new();v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;v.add_theme_constant_override("separation",7);sc.add_child(v);return v
func fill_profiles(option:OptionButton,include_unknown:bool=false):
 if include_unknown:option.add_item("No reconocido");option.set_item_metadata(0,"")
 for id in creatures.db().profiles:
  option.add_item(creatures.db().profiles[id].label);option.set_item_metadata(option.item_count-1,id)
func select_profile(option:OptionButton,id:String):
 for i in option.item_count:
  if option.get_item_metadata(i)==id:option.select(i);return
 option.select(0)
func add_profile_tab():
 var p=tab_panel("Perfiles")
 section(p,"Asignar inteligencia a NPC")
 npc_list=ItemList.new();npc_list.select_mode=ItemList.SELECT_MULTI;npc_list.custom_minimum_size.y=130
 for id in ["vaca","cabra","ciervo","zorro","dragon","agua","fuego"]:
  npc_list.add_item(motor.agent(id).name);npc_list.set_item_metadata(npc_list.item_count-1,id)
 npc_list.multi_selected.connect(func(_i,_selected):proposal={};apply_button.disabled=true)
 p.add_child(npc_list)
 description=TextEdit.new();description.custom_minimum_size.y=70;description.placeholder_text="Ej.: elemental de agua, nivel 8";description.text="Zorro salvaje nocturno, nivel 7";p.add_child(description)
 description.text_changed.connect(func():proposal={};apply_button.disabled=true)
 preview_button=button("Vista previa",make_preview,p)
 profile_feedback=label("Selecciona uno o varios NPC. La descripción no modifica nada todavía.",13);p.add_child(profile_feedback)
 profile_choice=OptionButton.new();fill_profiles(profile_choice,true);p.add_child(profile_choice)
 var row=HBoxContainer.new();p.add_child(row);row.add_child(label("Nivel de inteligencia",14))
 profile_level=SpinBox.new();profile_level.min_value=1;profile_level.max_value=10;profile_level.value=5;row.add_child(profile_level)
 apply_button=button("Confirmar cambios",apply_profile,p);apply_button.disabled=true
 section(p,"Instintos actuales")
 profile_status=label("",13);p.add_child(profile_status)
 button("Probar habilidad del dragón",func():var r=creatures.cast("dragon","objetivo");say(str(r.get("ability",r.get("reason","")))),p)
 button("Alertar al ciervo del zorro",func():say("Amenaza registrada" if creatures.alert("ciervo","zorro",45) else "Fuera de percepción"),p)
func selected_npcs()->Array:
 var ids=[]
 for i in npc_list.get_selected_items():ids.append(npc_list.get_item_metadata(i))
 return ids
func make_preview():
 proposal=creatures.preview(selected_npcs(),description.text,int(profile_level.value))
 select_profile(profile_choice,str(proposal.profile))
 profile_level.value=proposal.intelligence
 profile_feedback.text="%s · %d NPC · nivel %d\n%s"%[proposal.reason,proposal.ids.size(),proposal.intelligence,"Candidatos: "+", ".join(proposal.matches) if not proposal.matches.is_empty() else "Elige perfil manualmente."]
 apply_button.disabled=proposal.ids.is_empty() or not proposal.invalid.is_empty()
func apply_profile():
 if proposal.is_empty():return
 var chosen=str(profile_choice.get_item_metadata(profile_choice.selected))
 if chosen=="":profile_feedback.text="Selecciona un perfil reconocido o corrígelo manualmente.";return
 var r=creatures.apply_preview(proposal,chosen,int(profile_level.value))
 profile_feedback.text="%s (%d)"%[r.reason,r.count]
 if r.ok:proposal={};apply_button.disabled=true
 refresh()
func add_vision_tab():
 var p=tab_panel("Imágenes")
 section(p,"Comparación con ejemplos locales")
 p.add_child(label("No es visión universal. Revisa y corrige la categoría sugerida.",13,"#b7ccbf"))
 vision_image=TextureRect.new();vision_image.custom_minimum_size.y=145;vision_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;vision_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;p.add_child(vision_image)
 var options=OptionButton.new()
 for cat in ["persona","vehiculo","vaca","zorro","dragon","elemental_fuego"]:
  var path="res://demo/referencias/"+cat+".png"
  var example=Vision.load_example(path,cat)
  if not example.is_empty():base_examples.append(example)
  sample_paths.append(path);options.add_item(creatures.db().profiles[cat].label)
 options.item_selected.connect(func(i):open_picture(sample_paths[i]));p.add_child(options)
 button("Probar ejemplo seleccionado",func():open_picture(sample_paths[options.selected]),p)
 var dialog=FileDialog.new();dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE;dialog.access=FileDialog.ACCESS_FILESYSTEM
 dialog.add_filter("*.png, *.jpg, *.jpeg, *.webp","Imágenes");dialog.file_selected.connect(open_picture);add_child(dialog)
 button("Abrir imagen local",func():dialog.popup_centered_ratio(.8),p)
 vision_feedback=label("Selecciona una referencia o abre tu propia imagen.",13);p.add_child(vision_feedback)
 vision_choice=OptionButton.new();fill_profiles(vision_choice,true);p.add_child(vision_choice)
 vision_teach=CheckBox.new();vision_teach.text="Guardar como ejemplo local corregido";p.add_child(vision_teach)
 vision_confirm=button("Confirmar categoría",confirm_picture,p);vision_confirm.disabled=true
func open_picture(path:String):
 var img=Vision.read_picture(path)
 if img==null:
  vision_feedback.text="No se pudo abrir la imagen (límite 16 MB / 16 megapíxeles).";return
 vision_last=img;vision_image.texture=ImageTexture.create_from_image(img)
 var result=Vision.compare(img,base_examples+creatures.db().vision_examples)
 select_profile(vision_choice,result.category)
 vision_feedback.text="%s · similitud %d%%\n%s"%[result.reason,result.score*100,"Corrige antes de confirmar."]
 vision_confirm.disabled=false
func confirm_picture():
 if vision_last==null:return
 var cat=str(vision_choice.get_item_metadata(vision_choice.selected));manual_vision_category=cat
 if cat=="":vision_feedback.text="Marcada como no reconocida. No se aplica a NPC.";return
 if vision_teach.button_pressed:
  var d=Vision.descriptor(vision_last)
  if not d.is_empty():
   var examples=creatures.db().vision_examples
   if examples.size()>=48:examples.pop_front()
   examples.append({"category":cat,"descriptor":d})
 vision_feedback.text="Confirmada: "+str(creatures.db().profiles[cat].label)+". No se modificaron NPC."
