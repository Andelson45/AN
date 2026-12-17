extends Node
## Añadir como hijo de personaje 2D o Sprite3D. Las escenas conservan sus cuerpos y colisiones.
signal marker(action:String,event:String,frame:int,context:Dictionary)
signal action_finished(action:String)
signal anchor_changed(right:Vector2,left:Vector2,head:Vector2)
const Atlas=preload("atlas.gd")
const Clock=preload("action_clock.gd")
@export var sprite:Sprite2D
@export var sprite_3d:Sprite3D
@export var catalog_path:String
@export var sheet_directory:String
@export var extension="webp"
@export var anchors_path:String
@export var master_cell=512
var bank=Atlas.new()
var clock=Clock.new()
var row=2
var action=""
var cache={}
var recent=[]
@export var texture_budget=48*1024*1024
var bytes=0
func _ready()->void:
 clock.marker.connect(func(a,e,f,c):marker.emit(a,e,f,c))
 clock.completed.connect(func(a):action_finished.emit(a))
 if catalog_path!="":
  var data=JSON.parse_string(FileAccess.get_file_as_string(catalog_path))
  if data is Dictionary:
   bank.load_catalog(data)
   if anchors_path!="":bank.read_anchors(anchors_path,master_cell)
func set_direction(v:Vector2)->void:
 row=bank.direction(v,row)
func play(id:String,context:Dictionary={},one_shot:bool=false)->bool:
 if not bank.clips.has(id):return false
 if action==id and not clock.finished:return true
 var path=sheet_directory.path_join(id+"."+extension)
 if not cache.has(path):
  if not ResourceLoader.exists(path):return false
  var t=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE)
  if not t is Texture2D or t.get_width()!=bank.columns*bank.cell or t.get_height()!=bank.rows.size()*bank.cell:return false
  var cost=t.get_width()*t.get_height()*4
  while bytes+cost>texture_budget and not recent.is_empty():
   var key=recent.pop_front();bytes-=cache[key].get_width()*cache[key].get_height()*4;cache.erase(key)
  cache[path]=t;bytes+=cost
 recent.erase(path);recent.append(path)
 if sprite!=null:
  sprite.texture=cache[path];sprite.region_enabled=true;sprite.centered=false;sprite.offset=-bank.pivot
 if sprite_3d!=null:
  sprite_3d.texture=cache[path];sprite_3d.region_enabled=true;sprite_3d.centered=false;sprite_3d.offset=-bank.pivot
 action=id
 return clock.start(id,bank.clips[id],context,one_shot)
func _process(dt:float)->void:
 if action=="":return
 clock.advance(dt)
 var rect=bank.rect(row,clock.frame)
 if sprite!=null:sprite.region_rect=rect
 if sprite_3d!=null:sprite_3d.region_rect=rect
 anchor_changed.emit(bank.anchor(action,row,clock.frame,"right"),bank.anchor(action,row,clock.frame,"left"),bank.anchor(action,row,clock.frame,"head"))
