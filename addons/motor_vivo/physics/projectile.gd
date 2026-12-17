extends RefCounted
## Proyectil 3D lógico; hit_test(a,b) debe devolver el id del impacto o "".
signal hit(target:String,position:Vector3)
var position=Vector3.ZERO
var velocity=Vector3.ZERO
var gravity=9.8
var lifetime=0.0
var active=false
func launch(origin:Vector3,dir:Vector3,speed:float,seconds:float=4.0)->bool:
 if dir.is_zero_approx() or speed<=0 or seconds<=0:return false
 position=origin;velocity=dir.normalized()*speed;lifetime=seconds;active=true;return true
func advance(dt:float,hit_test:Callable)->void:
 if not active:return
 dt=minf(dt,lifetime)
 var next=position+velocity*dt+Vector3.DOWN*gravity*dt*dt*.5
 var target=str(hit_test.call(position,next))
 position=next;velocity.y-=gravity*dt;lifetime-=dt
 if target!="" or lifetime<=0:
  active=false
  if target!="":hit.emit(target,position)
