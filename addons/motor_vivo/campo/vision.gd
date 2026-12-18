extends RefCounted
## Clasificador de similitud con ejemplos locales. Sin red, no identifica fotografías generales.
const SHAPE_SIZE=16
const MAX_EXAMPLES=64
static func descriptor(input:Image)->Dictionary:
 if input==null or input.is_empty() or input.get_width()*input.get_height()>16000000:return {}
 var image=input.duplicate() as Image
 image.convert(Image.FORMAT_RGBA8);image.resize(96,96,Image.INTERPOLATE_BILINEAR)
 var bg=image.get_pixel(0,0);var sum=0;var lo=Vector2i(96,96);var hi=Vector2i(-1,-1)
 var mask=Image.create(96,96,false,Image.FORMAT_L8);var hue=[0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]
 for y in 96:
  for x in 96:
   var c=image.get_pixel(x,y)
   var foreground=c.a>.25 and (bg.a<.25 or absf(c.r-bg.r)+absf(c.g-bg.g)+absf(c.b-bg.b)>.34)
   if foreground:
    lo=lo.min(Vector2i(x,y));hi=hi.max(Vector2i(x,y));sum+=1
    hue[6 if c.s<.15 and c.v>.5 else (7 if c.s<.15 else mini(5,int(c.h*6)))]+=1
    mask.set_pixel(x,y,Color.WHITE)
 if sum<35 or sum>8850:return {}
 var region=Rect2i(lo,hi-lo+Vector2i.ONE);mask=mask.get_region(region);mask.resize(SHAPE_SIZE,SHAPE_SIZE,Image.INTERPOLATE_BILINEAR)
 var shape=[]
 for y in SHAPE_SIZE:
  for x in SHAPE_SIZE:shape.append(mask.get_pixel(x,y).r)
 for i in hue.size():hue[i]/=float(sum)
 return {"shape":shape,"hue":hue,"aspect":float(region.size.x)/maxf(1,region.size.y),"fill":float(sum)/(region.size.x*region.size.y)}
static func similarity(a:Dictionary,b:Dictionary)->float:
 if not a.has_all(["shape","hue","aspect","fill"]) or not b.has_all(["shape","hue","aspect","fill"]):return 0
 if a.shape.size()!=256 or b.shape.size()!=256 or a.hue.size()!=8 or b.hue.size()!=8:return 0
 var distance=0.0;var hue=0.0
 for i in 256:distance+=absf(float(a.shape[i])-float(b.shape[i]))/256.0
 for i in 8:hue+=absf(float(a.hue[i])-float(b.hue[i]))/2.0
 var aspect=absf(log(maxf(.01,float(a.aspect))/maxf(.01,float(b.aspect))))
 return clampf(1.0-(distance*.66+hue*.16+minf(1,aspect)*.12+absf(float(a.fill)-float(b.fill))*.12),0,1)
static func compare(input:Image,examples:Array,threshold:float=.82,margin:float=.05)->Dictionary:
 var d=descriptor(input)
 if d.is_empty():return {"recognized":false,"category":"","score":0.0,"reason":"No reconocido: sin figura clara","candidates":[]}
 var best_by_category={}
 for e in examples.slice(0,MAX_EXAMPLES):
  if not e is Dictionary or not e.get("descriptor") is Dictionary:continue
  var category=str(e.get("category",""))
  if category=="":continue
  var score=similarity(d,e.descriptor)
  best_by_category[category]=maxf(score,float(best_by_category.get(category,0)))
 var ranked=[]
 for k in best_by_category:ranked.append({"category":k,"score":best_by_category[k]})
 ranked.sort_custom(func(a,b):return a.score>b.score)
 if ranked.is_empty():return {"recognized":false,"category":"","score":0.0,"reason":"No reconocido: sin referencias","candidates":[]}
 var best:Dictionary=ranked[0];var difference=best.score-(float(ranked[1].score) if ranked.size()>1 else 0)
 var ok=best.score>=threshold and difference>=margin
 return {"recognized":ok,"category":best.category if ok else "","score":best.score,"reason":"Similar a referencia local" if ok else "No reconocido: similitud insuficiente o ambigua","candidates":ranked.slice(0,3)}
static func read_picture(path:String)->Image:
 if path.begins_with("res://") and ResourceLoader.exists(path,"Texture2D"):
  var tex=ResourceLoader.load(path,"Texture2D")
  if tex is Texture2D:
   var pic=tex.get_image()
   if pic!=null and pic.get_width()*pic.get_height()<=16000000:return pic
 var file=FileAccess.open(path,FileAccess.READ)
 if file==null or file.get_length()>16000000:return null
 var raw=file.get_buffer(file.get_length());file.close()
 var img=Image.new();var err=ERR_FILE_UNRECOGNIZED
 match path.get_extension().to_lower():
  "png":err=img.load_png_from_buffer(raw)
  "jpg","jpeg":err=img.load_jpg_from_buffer(raw)
  "webp":err=img.load_webp_from_buffer(raw)
 if err!=OK or img.is_empty() or img.get_width()*img.get_height()>16000000:return null
 return img
static func load_example(path:String,category:String)->Dictionary:
 var img=read_picture(path)
 if img==null:return {}
 var d=descriptor(img)
 return {} if d.is_empty() else {"category":category,"descriptor":d}
