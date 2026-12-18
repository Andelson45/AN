extends Node
## Puente opcional a animaciones 2D/3D ya existentes. No crea rigs ni modifica mallas.
@export var animation_player:AnimationPlayer
@export var sprite:AnimatedSprite2D
@export var actor_id:String=""
@export var animation_map:Dictionary={
 "pastar":"eat","comer":"eat","beber":"drink","descansar":"sleep","refugiar":"walk","huir":"run","acechar":"walk","patrullar_manada":"walk","cazar":"run","sobrevolar":"fly","nadar":"swim","habilidad_aliento":"cast","habilidad_ola":"cast","habilidad_rafaga":"cast","habilidad_escudo":"cast","habilidad_sanacion":"cast","habilidad_descarga":"cast","plantar":"plant","regar":"water","cosechar":"harvest","alimentar":"feed","dar_agua":"water","ordenar":"milk"}
var runtime:Node
func attach(m:Node,id:String)->bool:
 if m.agent(id).is_empty():return false
 runtime=m;actor_id=id
 m.decision_changed.connect(_decision)
 if m.service("creatures")!=null:m.service("creatures").creature_action.connect(_special)
 if m.service("campo")!=null:m.service("campo").farm_started.connect(_farm_started)
 return true
func _farm_started(id:String,a:String,_target:String):
 if id==actor_id:play_action(a)
func _decision(id:String,a:String,_reason:String):
 if id==actor_id:play_action(a)
func _special(id:String,a:String,_detail:Dictionary):
 if id==actor_id and a.begins_with("habilidad_"):play_action(a)
func play_action(action:String)->bool:
 var clip=str(animation_map.get(action,action))
 if animation_player!=null and animation_player.has_animation(clip):
  if animation_player.current_animation!=clip:animation_player.play(clip)
  return true
 if sprite!=null and sprite.sprite_frames!=null and sprite.sprite_frames.has_animation(clip):
  if sprite.animation!=clip:sprite.play(clip)
  return true
 return false
