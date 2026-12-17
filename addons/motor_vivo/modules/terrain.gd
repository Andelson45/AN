extends "../core/servicio.gd"
## Ruido global continuo: bordes exactos, descriptores de caminos/ruinas, manifiesto del atlas.
var cache:Dictionary={}
var order:Array[String]=[]
var noise=FastNoiseLite.new()
func setup(runtime:Node)->void:
 super.setup(runtime);key="terrain";db().merge({"visited":{},"protected":{},"version":int(engine.profile.generation_version)})
 noise.seed=int(engine.profile.seed);noise.frequency=0.018;noise.fractal_octaves=3
func after_restore()->void:cache.clear();order.clear()
func protect(coord:Vector2i,id:String)->void:
 db().protected["%d:%d"%[coord.x,coord.y]]=id
func height(x:float,z:float)->float:
 return noise.get_noise_2d(x,z)*18.0
func _edge(a:Vector2i,b:Vector2i)->int:
 var lo=a;var hi=b
 if a.x>b.x or (a.x==b.x and a.y>b.y):lo=b;hi=a
 return posmod(hash([engine.profile.seed,lo.x,lo.y,hi.x,hi.y]),5)
func describe(coord:Vector2i)->Dictionary:
 var id="%d:%d"%[coord.x,coord.y]
 if db().protected.has(id):return {"id":id,"protected":true,"original":db().protected[id]}
 if not cache.has(id):
  var n=clampi(int(engine.profile.terrain_samples),4,32);var size=float(engine.profile.chunk_size);var grid=PackedFloat32Array();var vegetation=[]
  for y in range(n+1):
   for x in range(n+1):grid.append(height(coord.x*size+float(x)*size/n,coord.y*size+float(y)*size/n))
  var midpoint=grid[int(grid.size()/2)];var biome="water" if midpoint<-4.0 else ("mountain" if midpoint>8.0 else ("forest" if midpoint>2.0 else "grassland"))
  var roads={}
  for pair in [["north",Vector2i(0,-1)],["south",Vector2i(0,1)],["west",Vector2i(-1,0)],["east",Vector2i(1,0)]]:
   var r=_edge(coord,coord+pair[1]);roads[pair[0]]=-1.0 if r==0 else float(r)*0.2
  var descriptors:Dictionary=engine.service("world").chunk(coord)
  var rng=RandomNumberGenerator.new();rng.seed=hash([engine.profile.seed,coord.x,coord.y,db().version])
  cache[id]={"id":id,"protected":false,"coord":coord,"samples":n,"size":size,"heights":grid,"biome":biome,"roads":roads,"objects":descriptors.objects,"landmark":"settlement" if rng.randf()<0.08 else ("ruin" if rng.randf()<0.13 else ""),"water_level":-4.0,"generation":db().version}
 order.erase(id);order.append(id)
 while order.size()>clampi(int(engine.profile.terrain_cache),1,32):cache.erase(order.pop_front())
 var result:Dictionary=cache[id].duplicate(true)
 for i in range(result.objects.size()-1,-1,-1):
  if engine.service("world").db().deltas.get(result.objects[i].id,{}).get("removed",false):result.objects.remove_at(i)
 return result
func discover(coord:Vector2i)->Dictionary:
 var c=describe(coord);db().visited[c.id]={"biome":c.get("biome","authored"),"minute":engine.state.minute,"landmark":c.get("landmark","")};return c
