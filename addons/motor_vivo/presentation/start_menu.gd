extends Control
## Menú real reutilizable; el creador asigna nombre, logo y escena. No usa arte de otro juego.
signal new_game
signal continue_game
signal settings_changed(quality:String,volume:float)
@export var title="Mi videojuego"
@export var logo:Texture2D
@export var game_scene:PackedScene
@export var game_profile="rpg"
@export var profile_path=""
@export var save_base="auto"
var panel:VBoxContainer
var runtime:Node
func _ready()->void:
 runtime=get_node_or_null("/root/MotorVivo")
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var bg=ColorRect.new();bg.color=Color("#152f37");bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(bg)
 var centered=CenterContainer.new();centered.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(centered)
 panel=VBoxContainer.new();panel.custom_minimum_size.x=360;panel.add_theme_constant_override("separation",12);centered.add_child(panel)
 if logo!=null:
  var image=TextureRect.new();image.texture=logo;image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.custom_minimum_size.y=110;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;panel.add_child(image)
 var label=Label.new();label.text=title;label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.add_theme_font_size_override("font_size",34);panel.add_child(label)
 _button("Nueva partida",_new)
 _button("Continuar",_continue)
 var quality=OptionButton.new()
 for q in ["low","balanced","high"]:quality.add_item(q)
 quality.select(1);panel.add_child(quality)
 var volume=HSlider.new();volume.min_value=0;volume.max_value=1;volume.step=.05;volume.value=1;panel.add_child(volume)
 quality.item_selected.connect(func(i):_settings(quality.get_item_text(i),volume.value))
 volume.value_changed.connect(func(v):_settings(quality.get_item_text(quality.selected),v))
 _button("Salir",func():get_tree().quit())
func _button(text:String,what:Callable)->void:
 var b=Button.new();b.text=text;b.custom_minimum_size.y=40;b.pressed.connect(what);panel.add_child(b)
func _new()->void:
 if runtime!=null:
  if profile_path=="":runtime.configure(runtime.make_profile(game_profile))
  else:runtime.load_profile(profile_path)
 new_game.emit()
 if game_scene!=null:get_tree().change_scene_to_packed(game_scene)
func _continue()->void:
 if runtime!=null:
  if profile_path!="":runtime.load_profile(profile_path)
  elif runtime.profile.preset!=game_profile:runtime.configure(runtime.make_profile(game_profile))
 if runtime!=null and runtime.load_latest_auto(save_base):
  continue_game.emit()
  if game_scene!=null:get_tree().change_scene_to_packed(game_scene)
 else:
  var l=Label.new();l.text="No hay una partida compatible.";panel.add_child(l)
func _settings(q:String,volume:float)->void:
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,volume)))
 if runtime!=null and runtime.service("performance")!=null:runtime.service("performance").set_quality(q)
 settings_changed.emit(q,volume)
