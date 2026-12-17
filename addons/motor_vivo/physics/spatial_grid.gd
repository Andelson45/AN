extends RefCounted
## Índice espacial: los obstáculos solo se consultan en celdas intersectadas.
var cell_size=12.0
var cells={}
func key(p:Vector2)->Vector2i:
 return Vector2i(floori(p.x/cell_size),floori(p.y/cell_size))
func clear()->void:cells.clear()
func add(id:String,center:Vector2,radius:float,payload:Variant=null,ellipse:float=1.0)->void:
 var a=key(center-Vector2.ONE*radius);var b=key(center+Vector2.ONE*radius)
 var entry={"id":id,"center":center,"radius":radius,"payload":payload,"ellipse":maxf(1,ellipse)}
 for x in range(a.x,b.x+1):
  for y in range(a.y,b.y+1):
   var k=Vector2i(x,y)
   if not cells.has(k):cells[k]=[]
   cells[k].append(entry)
func blocked(p:Vector2)->bool:
 for item in cells.get(key(p),[]):
  var d:Vector2=p-item.center;d.y*=item.ellipse
  if d.length_squared()<float(item.radius)*float(item.radius):return true
 return false
func nearby(p:Vector2,r:float)->Array:
 var a=key(p-Vector2.ONE*r);var b=key(p+Vector2.ONE*r);var seen={};var result=[]
 for x in range(a.x,b.x+1):
  for y in range(a.y,b.y+1):
   for item in cells.get(Vector2i(x,y),[]):
    if not seen.has(item.id) and p.distance_to(item.center)<=r+float(item.radius):
     seen[item.id]=true;result.append(item)
 return result
