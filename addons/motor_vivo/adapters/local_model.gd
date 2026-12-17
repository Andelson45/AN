extends Node
## Opcional, apagado por defecto. Pide a un servidor local elegir un candidato autorizado.
## Protocolo OpenAI-compatible (LM Studio). Nunca acepta texto distinto de los candidatos.
signal completed(result:Dictionary)
@export var enabled=false
@export var url="http://127.0.0.1:1234/v1/chat/completions"
@export var model="local-model"
var req:HTTPRequest
var candidates:Array=[]
var busy=false
func _ready()->void:
 req=HTTPRequest.new();req.timeout=8.0;add_child(req);req.request_completed.connect(_done)
func choose(lines:Array,context:String="")->bool:
 if busy or lines.is_empty():return false
 candidates=lines.duplicate(true)
 if not enabled or not (url.begins_with("http://127.0.0.1:") or url.begins_with("http://localhost:")):
  completed.emit(candidates[0]);return true
 var options=[]
 for i in range(candidates.size()):options.append({"index":i,"text":candidates[i].text})
 var body={"model":model,"temperature":0.0,"max_tokens":20,"messages":[{"role":"system","content":"Devuelve exclusivamente JSON {\"index\": 0} eligiendo un índice válido. No generes texto."},{"role":"user","content":JSON.stringify({"context":context.substr(0,500),"choices":options})}]}
 busy=true
 var err=req.request(url,["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(body))
 if err!=OK:busy=false;completed.emit(candidates[0])
 return true
func _done(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray)->void:
 busy=false
 var index=0
 if result==HTTPRequest.RESULT_SUCCESS and code==200:
  var decoded=JSON.parse_string(body.get_string_from_utf8())
  if decoded is Dictionary:
   var choices=decoded.get("choices",[])
   if choices is Array and not choices.is_empty():
    var output=JSON.parse_string(str(choices[0].get("message",{}).get("content","")))
    if output is Dictionary and output.has("index"):
     var n=int(output.index)
     if n>=0 and n<candidates.size():index=n
 if not candidates.is_empty():completed.emit(candidates[index].duplicate(true))
 candidates.clear()
