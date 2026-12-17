extends Node
## Cola asíncrona y caché LRU por estimación de recursos. No mide memoria GPU real.
signal available(path:String,resource:Resource)
signal failed(path:String)
@export var budget_bytes=64*1024*1024
@export var max_pending=4
var pending:Dictionary={}
var cache:Dictionary={}
var order:Array[String]=[]
var bytes=0
func request(path:String)->bool:
 if cache.has(path):
  order.erase(path);order.append(path);available.emit(path,cache[path].resource);return true
 if pending.has(path):return true
 if pending.size()>=max_pending or not ResourceLoader.exists(path):return false
 var err=ResourceLoader.load_threaded_request(path,"",false,ResourceLoader.CACHE_MODE_IGNORE)
 if err!=OK:return false
 pending[path]=true;return true
func get_cached(path:String)->Resource:
 if not cache.has(path):return null
 order.erase(path);order.append(path);return cache[path].resource
func _process(_dt:float)->void:
 for path in pending.keys():
  var status=ResourceLoader.load_threaded_get_status(path)
  if status==ResourceLoader.THREAD_LOAD_LOADED:
   pending.erase(path);var r=ResourceLoader.load_threaded_get(path)
   if r==null:failed.emit(path);continue
   var size=1024
   if r is Texture2D:size=r.get_width()*r.get_height()*4
   if size<=budget_bytes:
    cache[path]={"resource":r,"bytes":size};order.append(path);bytes+=size
    while bytes>budget_bytes and not order.is_empty():
     var oldest=order.pop_front();bytes-=int(cache[oldest].bytes);cache.erase(oldest)
   available.emit(path,r)
  elif status==ResourceLoader.THREAD_LOAD_FAILED or status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
   pending.erase(path);failed.emit(path)
func clear_cache()->void:cache.clear();order.clear();bytes=0
