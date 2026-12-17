extends RefCounted
## Conectar marker de AnimatedActor. Ejecuta solo si la acción fue solicitada con un objetivo.
## No confundir el evento de una animación con una autorización para cambiar el mundo.
signal action_result(action:String,event:String,result:bool)
signal request_projectile(actor:String,context:Dictionary)
signal request_push(actor:String,context:Dictionary)
signal request_motion(actor:String,kind:String,context:Dictionary)
var motor:Node
var actor=""
var bridge=preload("interaction.gd").new()
func attach(m:Node,id:String)->void:
 motor=m;actor=id;bridge.attach(m)
func commit(a:String,e:String,_frame:int,c:Dictionary)->void:
 if not is_instance_valid(motor):return
 var success=false
 var kind=str(c.get("kind",""))
 var target=str(c.get("target",""))
 var inter=motor.service("interactions")
 match kind:
  "harvest":
   if e in ["impacto","tomar"] and c.get("position") is Vector3:
    success=bridge.harvest(actor,target,c.position,str(c.get("item","wood")),int(c.get("amount",1)),str(c.get("tool","")))
   else:return
  "attack":
   if e!="impacto":return
   success=bridge.attack(actor,target,float(c.get("damage",12)))
  "defend":
   if e!="defensa":return
   if motor.service("combat")!=null:success=motor.service("combat").defend(actor,.6,1)
  "enter":
   if e!="manija" and e!="cruzar":return
   if inter!=null:success=inter.enter(actor,target)
  "leave":
   if e!="manija" and e!="cruzar":return
   if inter!=null:success=inter.leave(actor)
  "take":
   if e!="tomar":return
   if inter!=null:success=inter.take(actor,target,str(c.get("item","")),int(c.get("amount",1)),bool(c.get("allow_theft",false)),c.get("witnesses",[]))
  "give":
   if e!="soltar":return
   success=bridge.transfer(actor,target,str(c.get("item","")),int(c.get("amount",1)))
  "use":
   if not e in ["activar","manija","contacto"]:return
   if inter!=null:success=inter.use(actor,target)
  "projectile":
   if e!="soltar":return
   request_projectile.emit(actor,c);return
  "push":
   if e!="impulso":return
   request_push.emit(actor,c);return
  "motion":
   if not e in ["despegue","ascender","impulso","postura"]:return
   request_motion.emit(actor,e,c);return
  _:
   return
 action_result.emit(a,e,success)
