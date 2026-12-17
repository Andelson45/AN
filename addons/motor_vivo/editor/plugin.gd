@tool
extends EditorPlugin
const Profiles = preload("../core/perfiles.gd")
const Creator=preload("creator.gd")
var dock: VBoxContainer
var presets: OptionButton
var dimension: OptionButton
var list: VBoxContainer
var status: Label
var switches = {}
var _creator:Control
func _enter_tree() -> void:
 if not ProjectSettings.has_setting("autoload/MotorVivo"):
  add_autoload_singleton("MotorVivo", "res://addons/motor_vivo/core/motor.gd")
 dock = VBoxContainer.new()
 dock.name = "Motor Vivo"
 var title = Label.new(); title.text = "MOTOR VIVO UNIVERSAL"; title.add_theme_font_size_override("font_size", 18); dock.add_child(title)
 var info = Label.new(); info.text = "Configura el género y los módulos.\nEl perfil se guarda como JSON editable."; info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dock.add_child(info)
 presets = OptionButton.new()
 for s in Profiles.PRESETS: presets.add_item(s)
 dock.add_child(presets)
 dimension = OptionButton.new(); dimension.add_item("2D"); dimension.add_item("3D"); dock.add_child(dimension)
 var scroll = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; dock.add_child(scroll)
 list = VBoxContainer.new(); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; scroll.add_child(list)
 for s in Profiles.MODULOS:
  var b = CheckBox.new(); b.text = s; list.add_child(b); switches[s] = b
 var save = Button.new(); save.text = "Guardar perfil del juego"; save.pressed.connect(_save); dock.add_child(save)
 var path = Label.new(); path.text = "res://motor_vivo_profile.json"; path.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dock.add_child(path)
 status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dock.add_child(status)
 presets.item_selected.connect(_preset)
 _preset(0)
 var creator=Creator.new();creator.name="Creador MVU";add_control_to_dock(DOCK_SLOT_LEFT_UL,creator);_creator=creator
 add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)
func _preset(idx: int) -> void:
 var p = Profiles.create(presets.get_item_text(idx))
 for key in switches: switches[key].button_pressed = key in p.modules
func _save() -> void:
 var p = Profiles.create(presets.get_item_text(presets.selected))
 p.dimension = "2d" if dimension.selected == 0 else "3d"
 p.modules = []
 for key in switches:
  if switches[key].button_pressed: p.modules.append(key)
 var f = FileAccess.open("res://motor_vivo_profile.json", FileAccess.WRITE)
 if f == null: status.text = "No se pudo escribir el perfil."; return
 f.store_string(JSON.stringify(p, "\t")); f.close()
 status.text = "Perfil guardado. Cárgalo desde tu escena con configure()."
 get_editor_interface().get_resource_filesystem().scan()
func _exit_tree() -> void:
 if is_instance_valid(_creator):remove_control_from_docks(_creator);_creator.queue_free()
 if is_instance_valid(dock):
  remove_control_from_docks(dock); dock.queue_free()
 # No quitar el AutoLoad al cerrar Godot: _disable_plugin gestiona la desinstalación.
func _disable_plugin() -> void:
 if str(ProjectSettings.get_setting("autoload/MotorVivo","")).trim_prefix("*") == "res://addons/motor_vivo/core/motor.gd": remove_autoload_singleton("MotorVivo")
