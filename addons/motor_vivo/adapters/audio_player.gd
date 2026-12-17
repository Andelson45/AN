extends Node
## Conectar cues a recursos AudioStream reales; pool limitado, asignación por prioridad.
@export var streams:Dictionary={}
@export_range(1,16) var voices=8
var pool:Array[AudioStreamPlayer]=[]
var priorities:Dictionary={}
var runtime:Node
func _ready()->void:
 runtime=get_node_or_null("/root/MotorVivo")
 for i in range(voices):
  var p=AudioStreamPlayer.new();add_child(p);pool.append(p)
 if runtime!=null and runtime.service("audio")!=null:runtime.service("audio").cue.connect(play_cue)
func play_cue(id:String,_position:Vector3,priority:int)->void:
 if not streams.get(id) is AudioStream:return
 var chosen:AudioStreamPlayer
 for p in pool:
  if not p.playing:chosen=p;break
 if chosen==null:
  for p in pool:
   if int(priorities.get(p,0))<priority:chosen=p;break
 if chosen==null:return
 priorities[chosen]=priority;chosen.stream=streams[id];chosen.play()
