extends "../core/servicio.gd"
## Bus de cues; solo el adaptador local reproduce AudioStreams asignados por el juego.
signal cue(id:String,position:Vector3,priority:int)
var bindings:Dictionary={}
var last:Dictionary={}
func setup(runtime:Node)->void:
 super.setup(runtime);key="audio"
func bind(event:String,cue_id:String,priority:int=0,cooldown:float=0.15)->void:
 bindings[event]={"cue":cue_id,"priority":priority,"cooldown":maxf(0.0,cooldown)}
func play(cue_id:String,position:Vector3=Vector3.ZERO,priority:int=0,cooldown:float=0.0)->bool:
 if float(engine.state.seconds)-float(last.get(cue_id,-999999.0))<cooldown:return false
 last[cue_id]=engine.state.seconds;cue.emit(cue_id,position,priority);return true
func on_event(e:Dictionary)->void:
 if not bindings.has(e.kind):return
 var b:Dictionary=bindings[e.kind];var pos:Vector3=engine.agent(e.actor).get("position",Vector3.ZERO)
 if engine.lod(pos)>0:return
 play(b.cue,pos,b.priority,b.cooldown)
