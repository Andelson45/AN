extends RefCounted
## Física 2.5D para mapas que no tienen nodos físicos por cada árbol.
var height=0.0
var vertical=0.0
var gravity=22.0
var jump_speed=5.5
var stamina=100.0
var crouched=false
var dash_left=0.0
var dash_direction=Vector2.ZERO
var dash_speed=17.0
var velocity=Vector2.ZERO
var acceleration=60.0
func reset()->void:
 height=0;vertical=0;dash_left=0;velocity=Vector2.ZERO
func jump()->bool:
 if height>0 or vertical!=0 or stamina<5:return false
 vertical=jump_speed;stamina-=5;return true
func dash(direction:Vector2)->bool:
 if dash_left>0 or stamina<8 or direction.is_zero_approx():return false
 dash_direction=direction.normalized();dash_left=.32;stamina-=8;return true
func tick(dt:float)->bool:
 var was_air=height>0 or vertical>0
 if was_air:
  height+=vertical*dt-gravity*dt*dt*.5
  vertical-=gravity*dt
  if height<=0:height=0;vertical=0
 dash_left=maxf(0,dash_left-dt)
 stamina=minf(100,stamina+dt*4)
 return was_air and height==0
func desired(input:Vector2,speed:float,dt:float)->Vector2:
 var target=input.limit_length()*speed*(.45 if crouched else 1.0)
 if dash_left>0:target=dash_direction*dash_speed
 velocity=velocity.move_toward(target,acceleration*dt)
 return velocity*dt
func sweep(p:Vector2,delta:Vector2,free:Callable,step:float=.25)->Vector2:
 var count=clampi(ceili(delta.length()/maxf(.05,step)),1,2048)
 var start=p
 for i in count:
  # Calcular desde origen cuando no hay choque evita error acumulado en grandes mapas.
  var v=delta*float(i+1)/count-delta*float(i)/count
  var x=p+Vector2(v.x,0)
  if free.call(x):p=x
  var y=p+Vector2(0,v.y)
  if free.call(y):p=y
 if p.distance_to(start+delta)<.005 and free.call(start+delta):return start+delta
 return p
