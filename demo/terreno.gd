extends Node
const Stream=preload("../addons/motor_vivo/adapters/terrain_stream.gd")
var m:Node
var world:Node
var stream:Node
var camera:Node
var center=Vector3.ZERO
var dimension="3d"
var info:Label
func _ready()->void:
 m=get_node("/root/MotorVivo")
 var profile=m.make_profile("aventura");profile.modules=["world","terrain"];m.configure(profile)
 var ui=CanvasLayer.new();add_child(ui)
 var panel=PanelContainer.new();panel.position=Vector2(20,16);ui.add_child(panel)
 var col=VBoxContainer.new();panel.add_child(col)
 info=Label.new();info.text="TERRENO PROCEDURAL · Flechas para explorar";col.add_child(info)
 var row=HBoxContainer.new();col.add_child(row)
 var toggle=Button.new();toggle.text="Cambiar 2D / 3D";toggle.pressed.connect(_switch);row.add_child(toggle)
 var back=Button.new();back.text="Laboratorio principal";back.pressed.connect(func():get_tree().change_scene_to_file("res://demo/laboratorio.tscn"));row.add_child(back)
 _rebuild()
 if "--terrain-smoke" in OS.get_cmdline_user_args():_smoke.call_deferred()
func _rebuild()->void:
 if is_instance_valid(world):world.free()
 if dimension=="3d":
  world=Node3D.new();add_child(world)
  var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#27484f");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#c1d8dd");env.environment.ambient_light_energy=.8;world.add_child(env)
  var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-25,0);sun.light_energy=1.4;world.add_child(sun)
  camera=Camera3D.new();world.add_child(camera);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=66;camera.current=true
 else:
  world=Node2D.new();add_child(world);camera=Camera2D.new();world.add_child(camera);camera.make_current()
 stream=Stream.new();stream.dimension=dimension;stream.radius=1;stream.pixels_per_unit=12.0;stream.attach(m);world.add_child(stream)
 _focus();stream.refresh()
func _switch()->void:dimension="2d" if dimension=="3d" else "3d";_rebuild()
func _focus()->void:
 stream.focus(center)
 if dimension=="3d":
  camera.position=center+Vector3(30,47,43);camera.look_at(center,Vector3.UP)
 else:camera.position=Vector2(center.x,center.z)*12
func _process(dt:float)->void:
 var v=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 center+=Vector3(v.x,0,v.y)*dt*20
 _focus()
 var coord=m.service("world").chunk_coordinate(center)
 info.text="TERRENO "+dimension.to_upper()+" · Flechas para explorar · Sector "+str(coord)+" · Cargados "+str(stream.loaded.size())
func _smoke()->void:
 await get_tree().create_timer(.5).timeout
 _switch()
 await get_tree().create_timer(.5).timeout
 center=Vector3(500,0,500);_focus()
 await get_tree().create_timer(.5).timeout
 print("TERRAIN SMOKE ",stream.loaded.size())
 get_tree().quit()
