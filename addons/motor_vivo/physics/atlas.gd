extends RefCounted
## Catálogo de hojas en filas direccionales, tiempo y puntos de unión.
const DIRECTIONS = ["E","SE","S","SO","O","NO","N","NE"]
var clips: Dictionary = {}
var cell = 0
var pivot = Vector2.ZERO
var columns = 8
var rows: Array = []
var anchors: Dictionary = {}
func load_catalog(data: Dictionary) -> bool:
 if not data.get("acciones") is Array:return false
 cell=int(data.get("celda",0));columns=int(data.get("columnas",8));rows=data.get("filas",DIRECTIONS)
 if cell<=0 or columns<1 or columns>128 or rows.is_empty():return false
 var p=data.get("pivote",[cell/2.0,cell]);pivot=Vector2(p[0],p[1])
 clips.clear()
 for a in data.acciones:
  if not a is Dictionary or not a.has("id"):continue
  var clip=a.duplicate(true)
  clip.fps=clampf(float(a.get("fps",8)),1,120)
  clip.loop=bool(a.get("loop",a.get("bucle",false)))
  clip.frames=columns
  clips[str(a.id)]=clip
 return not clips.is_empty()
func direction(v: Vector2, previous: int=2) -> int:
 if v.length_squared()<.00001:return previous
 var label=DIRECTIONS[posmod(roundi(v.angle()*4/PI),8)]
 var index=rows.find(label)
 return previous if index<0 else index
func rect(row:int,frame:int)->Rect2:
 return Rect2(posmod(frame,columns)*cell,clampi(row,0,rows.size()-1)*cell,cell,cell)
func read_anchors(path:String, master_cell:int)->bool:
 var f=FileAccess.open(path,FileAccess.READ)
 if f==null or master_cell<=0:return false
 var factor=float(cell)/master_cell
 f.get_csv_line()
 while not f.eof_reached():
  var a=f.get_csv_line()
  if a.size()!=9 or not clips.has(a[0]):continue
  var k="%s:%s:%s"%[a[0],a[1],a[2]]
  anchors[k]={"right":Vector2(float(a[3]),float(a[4]))*factor-pivot,"left":Vector2(float(a[5]),float(a[6]))*factor-pivot,"head":Vector2(float(a[7]),float(a[8]))*factor-pivot}
 return not anchors.is_empty()
func anchor(action:String,row:int,frame:int,part:String)->Vector2:
 return anchors.get("%s:%d:%d"%[action,row,frame],{}).get(part,Vector2.ZERO)
