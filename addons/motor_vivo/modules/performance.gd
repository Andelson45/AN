extends "../core/servicio.gd"
## Perfilador de CPU de simulación, RAM estática de Godot y p95; ajuste optativo.
var samples:Array[float]=[]
var elapsed=0.0
var base=32
func setup(runtime:Node)->void:
 super.setup(runtime);key="performance";db().merge({"quality":str(engine.profile.quality),"adaptive":false,"target_ms":3.0})
 base=int(engine.profile.simulation.updates_per_step)
func set_quality(name:String)->bool:
 if not name in ["low","balanced","high"]:return false
 db().quality=name
 return true
func settings()->Dictionary:
 return {"quality":db().quality,"bodies":{"low":24,"balanced":64,"high":100}[db().quality],"particles":{"low":24,"balanced":70,"high":125}[db().quality],"budget":engine.profile.simulation.updates_per_step}
func report()->Dictionary:
 var values=samples.duplicate();values.sort();var total=0.0
 for v in values:total+=v
 var s:Dictionary=engine.metrics()
 s.mean_ms=total/maxi(1,values.size());s.p95_ms=0.0 if values.is_empty() else values[clampi(ceili(values.size()*0.95)-1,0,values.size()-1)]
 s.nodes=engine.get_tree().get_node_count();s.quality=db().quality
 s.video_memory=Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
 return s
func tick(dt:float)->void:
 samples.append(float(engine.metrics().step_ms))
 if samples.size()>120:samples.pop_front()
 elapsed+=dt
 if elapsed<4.0:return
 elapsed=0.0
 if not db().adaptive:return
 var v=report().p95_ms;var budget=int(engine.profile.simulation.updates_per_step)
 if v>float(db().target_ms):engine.profile.simulation.updates_per_step=maxi(8,budget-4)
 elif v<float(db().target_ms)*0.45:engine.profile.simulation.updates_per_step=mini(base,budget+2)
