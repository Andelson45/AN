extends RefCounted
## Las órdenes se ejecutan en el cruce de fotograma; no cada vez que se dibuja.
signal marker(action:String, event:String, frame:int, context:Dictionary)
signal completed(action:String)
const DEFAULTS = {"agacharse":{"postura":[4]},"levantarse":{"postura":[4]},"lanzar":{"soltar":[4]},"desenvainar":{"equipar":[4]},"guardar_arma":{"equipar":[4]},"farol":{"luz":[4]},"recargar":{"recargar":[5]},"palanca":{"activar":[4]},"bloqueo":{"defensa":[2]},"cargar":{"tomar":[4]},"cruzar":{"cruzar":[4]},"empujar":{"impulso":[4]},"trepar":{"ascender":[4]},"recibir":{"tomar":[4]},"entregar":{"soltar":[4]},"rodar":{"impulso":[1]}}
var action=""
var frame=0
var elapsed=0.0
var finished=true
var fps=8.0
var frames=8
var repeat=false
var markers={}
var context={}
var absolute_frame=0
func start(id:String,clip:Dictionary,payload:Dictionary={},force_once:bool=false)->bool:
 if clip.is_empty():return false
 action=id;frame=0;absolute_frame=0;elapsed=0;finished=false
 fps=clampf(float(clip.get("fps",8)),1,120);frames=clampi(int(clip.get("frames",8)),1,128)
 repeat=bool(clip.get("loop",false)) and not force_once
 context=payload.duplicate(true)
 markers=DEFAULTS.get(id,{}).duplicate(true)
 markers.merge(clip.get("eventos_sugeridos",{}),true)
 _emit(0)
 return true
func _emit(index:int)->void:
 for event in markers:
  if markers[event] is Array:
   for f in markers[event]:
    if (f is int or f is float) and index==int(f):
     marker.emit(action,event,index,context);break
func advance(dt:float)->void:
 if finished or dt<=0:return
 elapsed+=minf(dt,2.0)
 var target=floori(elapsed*fps+.000001)
 if not repeat:target=mini(target,frames)
 while absolute_frame<target and not finished:
  absolute_frame+=1
  if not repeat and absolute_frame>=frames:
   finished=true;completed.emit(action);break
  frame=absolute_frame%frames
  _emit(frame)
func cancel()->void:
 finished=true
