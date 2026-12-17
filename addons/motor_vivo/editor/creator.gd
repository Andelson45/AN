@tool
extends VBoxContainer
## Creador de fichas y auditor visual para el editor.
const Loader=preload("../core/content_loader.gd")
var type_select:OptionButton
var code:CodeEdit
var status:Label
const EXAMPLES={
 "npc":{"name":"Ana","profession":"agricultora","position":[0,0,0],"home":[0,0,0],"work":[5,0,2]},
 "behavior":{"type":"selector","children":[{"type":"sequence","children":[{"type":"condition","field":"fear","op":"gt","value":60},{"type":"action","action":"huir","target":"home"}]},{"type":"action","action":"trabajar","target":"work"}]},
 "quest":{"title":"Recoger leña","steps":[{"event":"gather","match":{"item":"wood"}}],"reward":{"food":1}},
 "item":{"name":"Herramienta","weight":1.5,"price":10},
 "recipe":{"inputs":{"wood":2},"output":{"plank":1}},
 "puzzle":{"sequence":["a","b","c"],"key":"","consume":false},
 "localization":{"menu.start":"Comenzar","items":{"one":"{count} objeto","other":"{count} objetos"}},
 "ability":{"requires":[],"skill":"combat","level":2,"cost":1,"passive":{"damage":3}},
 "animation":{"actions":{"walk_E":"walk_E","walk_W":"walk_W","idle_S":"idle_S"}}
}
func _ready()->void:
 var h=Label.new();h.text="CREADOR DE CONTENIDO";add_child(h)
 type_select=OptionButton.new()
 for k in EXAMPLES:type_select.add_item(k)
 add_child(type_select)
 var row=HBoxContainer.new();add_child(row)
 var make=Button.new();make.text="Plantilla";make.pressed.connect(_template);row.add_child(make)
 var validate=Button.new();validate.text="Validar";validate.pressed.connect(_validate);row.add_child(validate)
 var save=Button.new();save.text="Guardar";save.pressed.connect(_save);row.add_child(save)
 code=CodeEdit.new();code.custom_minimum_size.y=195;code.size_flags_vertical=Control.SIZE_EXPAND_FILL;code.gutters_draw_line_numbers=true;code.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;code.add_theme_font_size_override("font_size",12);add_child(code)
 status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(status)
 var audit=Button.new();audit.text="Auditar recursos del proyecto";audit.pressed.connect(_audit);add_child(audit)
 _template()
func _template()->void:
 var t=type_select.get_item_text(type_select.selected)
 code.text=JSON.stringify({"type":t,"id":"mi_"+t,"data":EXAMPLES[t]},"  ");status.text="Edita la ficha y el ID."
func _record()->Dictionary:
 var parsed=JSON.parse_string(code.text)
 return parsed if parsed is Dictionary else {}
func _validate()->void:
 var error=Loader.validate(_record());status.text="Ficha válida. Aplica mediante ContentLoader." if error=="" else error
func _save()->void:
 var record=_record();var error=Loader.validate(record)
 if error!="":status.text=error;return
 DirAccess.make_dir_recursive_absolute("res://motor_vivo_content")
 var path="res://motor_vivo_content/"+record.type+"_"+record.id+".json"
 var f=FileAccess.open(path,FileAccess.WRITE)
 if f==null:status.text="No se pudo escribir.";return
 f.store_string(JSON.stringify(record,"  "));f.close();status.text="Guardado "+path
func _audit()->void:
 var stats={"files":0,"textures":0,"models":0,"audio":0,"bytes":0}
 _scan("res://",stats,0)
 status.text="Archivos: %d | Imágenes: %d | Modelos: %d | Audio: %d | %.1f MiB en disco (no RAM)"%[stats.files,stats.textures,stats.models,stats.audio,float(stats.bytes)/1048576.0]
func _scan(path:String,stats:Dictionary,depth:int)->void:
 if depth>12 or stats.files>=100000:return
 var dir=DirAccess.open(path)
 if dir==null:return
 dir.list_dir_begin()
 var file=dir.get_next()
 while file!="":
  if not file.begins_with("."):
   var full=path.path_join(file)
   if dir.current_is_dir():_scan(full,stats,depth+1)
   else:
    stats.files+=1;var ext=file.get_extension().to_lower()
    if ext in ["png","webp","jpg","jpeg","svg"]:stats.textures+=1
    if ext in ["glb","gltf","obj","fbx","blend"]:stats.models+=1
    if ext in ["ogg","wav","mp3"]:stats.audio+=1
    var f=FileAccess.open(full,FileAccess.READ)
    if f!=null:stats.bytes+=f.get_length();f.close()
  file=dir.get_next()
 dir.list_dir_end()
