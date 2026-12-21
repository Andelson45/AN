extends Node3D
## Instancia ornamental original. Solo el tronco tiene cuerpo físico.
static var _caches:Dictionary={}
var id:=""
var especie:=""
var talla:=1.
var fase:=0.
var resistencia_viento:=1.
var visual:Node3D
var copa:Node3D
var frutos:MultiMeshInstance3D
var huella_cosecha:Node3D
var pedunculos:MultiMeshInstance3D
var partes_fruto:Array[MultiMeshInstance3D]=[]
var tronco:StaticBody3D
var ficha:Dictionary={}

func construir(clave:String,datos:Dictionary,semilla:int)->void:
 id=clave;especie=str(datos.id);ficha=datos
 var azar:=RandomNumberGenerator.new()
 azar.seed=semilla
 talla=azar.randf_range(.85,1.16)
 fase=azar.randf_range(0.,TAU)
 resistencia_viento=float(datos.flex)
 var perfil:=str(datos.forma)
 var alto:=float(datos.alto)*talla
 var radio:=float(datos.radio)*talla
 var copa_w:=float(datos.copa)*talla
 var madera:=Color(datos.madera)
 var verde:=Color(datos.color)
 visual=Node3D.new();visual.name="Geometría vegetal";add_child(visual)
 visual.rotate_y(azar.randf_range(0.,TAU))
 copa=Node3D.new();copa.name="Copa móvil"
 copa.position.y=alto*.69
 if perfil in ["hongo","liquen"]:copa.position.y=alto*.83
 if perfil in ["hierba","musgo","candelabro","roseta_agave","matorral_arido"] or perfil.begins_with("mata_"):copa.position.y=0.
 visual.add_child(copa)
 if bool(datos.get("solida",true)) and perfil!="candelabro":_montar_tronco(alto,radio,madera,perfil,azar)
 var hojas:Array[Transform3D]=[]
 var tonos:Array[Color]=[]
 match perfil:
  "candelabro":_cactus(alto,radio,copa_w,verde,azar)
  "roseta_agave":_agave(alto,copa_w,verde,azar)
  "matorral_arido":_matorral(alto,copa_w,madera,verde,azar)
  "flor_cerezo","copa_naranjo","copa_peral","copa_ciruelo","copa_granado","copa_durazno":
   _copa_huerto(perfil,alto,copa_w,verde,azar)
  "mata_lavanda","mata_retama","mata_hortensia","mata_helecho":
   _sotobosque(perfil,alto,copa_w,verde,azar)
  "conifera":
   for i in 5:
    var fraccion:=float(i)/4.
    var r:=copa_w*lerpf(1.,.30,fraccion)
    var y:=alto*(-.25+.175*float(i))
    hojas.append(_t(Vector3(0,y,0),Vector3(r,alto*.29,r),float(i)*.47))
    tonos.append(verde.lightened(fraccion*.14).darkened((1.-fraccion)*.15))
   _lote(copa,"Agujas escalonadas",_malla("cono"),hojas,tonos)
  "palma":
   var giro:=azar.randf_range(0.,TAU)
   for i in 10:
    var ang:=float(i)*TAU/10.+giro
    var dir:=Vector3(cos(ang),0.,sin(ang))
    var lateral:=Vector3.UP.cross(dir)
    for j in 3:
     var ancho:=copa_w*lerpf(.37,.13,float(j)/2.)
     var elev:=.24-.20*float(j)
     var centro:=dir*copa_w*(.28+.51*float(j))+Vector3.UP*(alto*elev*.38)
     var b:=Basis(dir,lateral,Vector3.UP).rotated(lateral,lerpf(.31,-.51,float(j)/2.))
     b=b.scaled_local(Vector3(copa_w*.70,ancho,.08*talla))
     hojas.append(Transform3D(b,centro))
     tonos.append(verde.lightened(.035*float(i%4)).darkened(.14*float(j)/2.))
   _lote(copa,"Frondas plegadas",_malla("esfera"),hojas,tonos)
  "hierba","musgo":
   var tallo:=perfil=="hierba"
   for i in (11 if tallo else 8):
    var ang:=float(i)*2.399963
    var dist:float=azar.randf_range(.06,.85)*copa_w
    var base:=Vector3(cos(ang)*dist,0.,sin(ang)*dist)
    var h:=azar.randf_range(.48,1.17)*alto
    var df:=Vector3(cos(ang)*.26,.95,sin(ang)*.26).normalized()
    var z:=df.cross(Vector3.RIGHT).normalized()
    var e:=Vector3(.028*talla,h*.50,.11*talla) if tallo else Vector3(copa_w*.38,h*.50,copa_w*.34)
    var giro:=Basis(df.cross(z).normalized(),df,z).scaled_local(e) if tallo else Basis(Vector3.UP,ang).scaled_local(e)
    hojas.append(Transform3D(giro,base+Vector3.UP*h*.50))
    tonos.append(verde.lightened(azar.randf_range(0.,.17)))
   _lote(copa,"Cubresuelo sin colisión",_malla("esfera"),hojas,tonos)
  "hongo","liquen":
   var nr:=3 if perfil=="liquen" else 1
   for i in nr:
    var ang:=float(i)*TAU/float(nr)
    var centro:=Vector3(cos(ang),0.,sin(ang))*(copa_w*.42 if nr>1 else 0.)
    var r:=copa_w*(.66 if nr>1 else 1.)
    hojas.append(_t(centro,Vector3(r,alto*.33,r),ang))
    tonos.append(verde.lightened(float(i)*.06))
   _lote(copa,"Sombreretes estriados",_malla("esfera"),hojas,tonos,.16 if perfil=="hongo" else .0)
   hojas.clear();tonos.clear()
   for j in (11 if perfil=="hongo" else 4):
    var ang:=float(j)*2.399963
    var r:=copa_w*sqrt(float(j+1)/12.)*.77
    var punto:=Vector3(cos(ang)*r,alto*.151*sqrt(1.-pow(r/maxf(.1,copa_w),2.))+.012,sin(ang)*r)
    hojas.append(_t(punto,Vector3.ONE*.067*talla,ang))
    tonos.append(verde.lightened(.53))
   _lote(copa,"Esporas de color",_malla("joya"),hojas,tonos,.20 if perfil=="hongo" else .03)
  _:
   var plano:=perfil in ["mangle","nube"]
   var colgante:=perfil=="sauce"
   var n:=9 if colgante else (7 if plano else 6)
   var y_centro:=alto*(.19 if plano else .28)
   hojas.append(_t(Vector3.UP*y_centro,Vector3(copa_w,alto*(.42 if plano else .63),copa_w),0.))
   tonos.append(verde)
   for i in n:
    var giro:=float(i)*TAU/float(n)+azar.randf_range(-.14,.14)
    var largo:=copa_w*azar.randf_range(.37,.77)
    var y:float=alto*azar.randf_range(-.11,.21)*(1. if not plano else .53)
    var p:=Vector3(cos(giro)*largo,y,sin(giro)*largo)
    var w:=copa_w*azar.randf_range(.56,.91)
    hojas.append(_t(p,Vector3(w,alto*(.72 if colgante else (.36 if plano else .47)),w*.85),giro))
    tonos.append(verde.lightened(azar.randf_range(.0,.16)).darkened(azar.randf_range(.0,.18)))
   _lote(copa,"Follaje agrupado",_malla("esfera"),hojas,tonos,.04 if perfil=="nube" else .0)
 _montar_frutos(alto,copa_w,perfil,azar)

func _montar_tronco(alto:float,r:float,madera:Color,perfil:String,azar:RandomNumberGenerator)->void:
 var h:=alto*(.83 if perfil!="liquen" else .72)
 var m:=MeshInstance3D.new()
 m.name="Tronco de "+id
 m.mesh=_malla("tronco")
 m.material_override=_material_madera(madera)
 m.scale=Vector3(r*2.,h,r*2.)
 m.position.y=h*.5
 visual.add_child(m)
 if perfil in ["mangle","sauce","hoja","nube","flor_cerezo","copa_naranjo","copa_peral","copa_ciruelo","copa_granado","copa_durazno"]:
  var ramas:Array[Transform3D]=[]
  var colores:Array[Color]=[]
  var n:=5 if perfil=="mangle" else (4 if perfil in ["flor_cerezo","copa_granado","copa_durazno"] else 3)
  for i in n:
   var ang:=float(i)*TAU/float(n)+azar.randf_range(-.19,.19)
   var d:=Vector3(cos(ang),0.,sin(ang))
   var a:=Vector3.UP*(alto*(.34 if perfil=="mangle" else .52))
   var b:=d*r*(4.0 if perfil in ["mangle","copa_granado"] else 2.8)+Vector3.UP*(alto*(.015 if perfil=="mangle" else (.72 if perfil=="copa_granado" else .85)))
   var longitud:=a.distance_to(b)
   var rumbo:=a.direction_to(b)
   var z:=rumbo.cross(Vector3.RIGHT)
   if z.length_squared()<.04:z=rumbo.cross(Vector3.FORWARD)
   z=z.normalized()
   var base:=Basis(rumbo.cross(z).normalized(),rumbo,z).scaled_local(Vector3(r*.78,longitud,r*.76))
   ramas.append(Transform3D(base,(a+b)*.5))
   colores.append(madera.lightened(.055*float(i%3)))
  _lote(visual,"Ramas de detalle",_malla("tronco"),ramas,colores)
 tronco=StaticBody3D.new()
 tronco.name="Tronco sólido"
 tronco.collision_layer=1;tronco.collision_mask=0
 var f:=CollisionShape3D.new()
 var s:=CylinderShape3D.new()
 s.radius=maxf(.115,r*.88)
 s.height=maxf(.18,h*.88)
 f.shape=s;f.position.y=s.height*.5
 tronco.add_child(f)
 add_child(tronco)

func _montar_frutos(alto:float,w:float,perfil:String,azar:RandomNumberGenerator)->void:
 var cantidad:=int(ficha.cantidad)
 if cantidad<=0:return
 if perfil.begins_with("copa_") or perfil=="flor_cerezo" or str(ficha.id)=="manzano":
  _frutos_huerto(alto,w,perfil,azar)
  return
 var xs:Array[Transform3D]=[]
 var cs:Array[Color]=[]
 for i in cantidad:
  var a:=float(i)*TAU/float(cantidad)+azar.randf_range(-.17,.17)
  var r:=w*(.52 if perfil in ["hongo","liquen"] else .83)
  var y:=alto*(.09 if perfil in ["hongo","liquen"] else -.03+float(i%3)*.093)
  var tam:=float(ficha.get("tam_fruto",.16))*talla
  xs.append(_t(Vector3(cos(a)*r,y,sin(a)*r),Vector3(tam,tam*1.11,tam),a))
  cs.append(Color(ficha.fruto_color).lightened(.05*float(i%3)))
 frutos=_lote(copa,"Frutos cosechables",_malla("joya"),xs,cs,.12 if perfil=="hongo" else .0)

func mostrar_frutos(cantidad:int)->void:
 if not is_instance_valid(frutos):return
 var n:=clampi(cantidad,0,frutos.multimesh.instance_count)
 frutos.multimesh.visible_instance_count=n
 frutos.visible=n>0
 for pieza in partes_fruto:
  pieza.multimesh.visible_instance_count=mini(n,pieza.multimesh.instance_count)
  pieza.visible=n>0
 if is_instance_valid(pedunculos):
  pedunculos.multimesh.visible_instance_count=mini(n,pedunculos.multimesh.instance_count)
  pedunculos.visible=n>0

func mecer(t:float,aire:Vector2,fuerza:float)->void:
 if not is_instance_valid(copa):return
 var flex:=resistencia_viento*fuerza
 var oscilacion:=.72+sin(t*1.87+fase)*.25+sin(t*3.51-fase*.72)*.14
 var local:=aire.rotated(visual.rotation.y)
 var tilt:=Vector3(local.y*flex*oscilacion,0.,-local.x*flex*oscilacion)
 copa.rotation=tilt

static func _t(p:Vector3,e:Vector3,ang:float)->Transform3D:
 return Transform3D(Basis(Vector3.UP,ang).scaled_local(e),p)

static func _malla(tipo:String)->Mesh:
 if _caches.has(tipo):return _caches[tipo]
 var m:Mesh
 match tipo:
  "tronco":
   var c:=CylinderMesh.new()
   c.top_radius=.23;c.bottom_radius=.5;c.height=1.;c.radial_segments=8;c.rings=1
   m=c
  "segmento_cactus":
   var c:=CylinderMesh.new()
   c.top_radius=.5;c.bottom_radius=.5;c.height=1.;c.radial_segments=12;c.rings=1
   m=c
  "cono":
   var c:=CylinderMesh.new()
   c.top_radius=.045;c.bottom_radius=1.;c.height=1.;c.radial_segments=11;c.rings=1
   m=c
  _:
   var s:=SphereMesh.new()
   s.radial_segments=7 if tipo=="joya" else (14 if tipo=="fruto" else 11)
   s.rings=4 if tipo=="joya" else (8 if tipo=="fruto" else 6)
   s.radius=1. if tipo=="esfera" else .5
   s.height=s.radius*2.
   m=s
 _caches[tipo]=m
 return m

static func _material_madera(c:Color)->StandardMaterial3D:
 var k:="madera:"+c.to_html()
 if _caches.has(k):return _caches[k]
 var m:=StandardMaterial3D.new()
 m.albedo_color=c;m.roughness=.95
 _caches[k]=m
 return m

static func _lote(p:Node3D,nombre:String,malla:Mesh,poses:Array[Transform3D],colores:Array[Color],luz:=0.,rugosidad:=.83)->MultiMeshInstance3D:
 var l:=MultiMeshInstance3D.new();l.name=nombre
 var lote:=MultiMesh.new()
 lote.transform_format=MultiMesh.TRANSFORM_3D;lote.use_colors=true
 lote.mesh=malla;lote.instance_count=poses.size()
 for i in poses.size():
  lote.set_instance_transform(i,poses[i]);lote.set_instance_color(i,colores[i])
 l.multimesh=lote
 # Dummy/headless no recupera transforms del servidor de dibujo. Guardar
 # la entrada exacta sólo en depuración permite auditar visibilidad nativa.
 if OS.is_debug_build():l.set_meta("poses_validacion",poses.duplicate())
 var llave:="lote:"+str(luz)+":"+str(rugosidad)
 var m:StandardMaterial3D=_caches.get(llave)
 if not is_instance_valid(m):
  m=StandardMaterial3D.new()
  m.vertex_color_use_as_albedo=true;m.roughness=rugosidad
  if luz>0.:
   m.emission_enabled=true;m.emission=Color("685151");m.emission_energy_multiplier=luz
  _caches[llave]=m
 l.material_override=m
 p.add_child(l)
 return l

func _copa_huerto(tipo:String,h:float,w:float,c:Color,r:RandomNumberGenerator)->void:
 var formas:Array[Transform3D]=[]
 var colores:Array[Color]=[]
 var detalle:Array[Transform3D]=[]
 var tintas:Array[Color]=[]
 # La copa principal no desciende hasta las ramas frutales del perímetro.
 match tipo:
  "flor_cerezo":
   for i in 7:
    var a:=float(i)*TAU/7.
    var centro:=Vector3(cos(a)*w*.61,h*(.15+.025*float(i%3)),sin(a)*w*.61)
    formas.append(_t(centro,Vector3(w*.58,h*.228,w*.55),a))
    colores.append(c.lerp(Color("f2abbc"),float(i%4)*.18))
    for j in 4:
     var d:=float(j)*TAU/4.+a
     var punto:=centro+Vector3(cos(d)*w*.43,h*.096,sin(d)*w*.43)
     detalle.append(_t(punto,Vector3.ONE*(w*.18+r.randf_range(0.,w*.085)),d))
     tintas.append(Color("f4d4d7").lerp(Color("e08aaf"),float(j%3)*.25))
   formas.append(_t(Vector3.UP*h*.37,Vector3(w*.64,h*.25,w*.61),.63))
   colores.append(c.lightened(.23))
  "copa_naranjo":
   formas.append(_t(Vector3.UP*h*.19,Vector3(w*.99,h*.30,w*.93),.39));colores.append(c)
   for i in 8:
    var a:=float(i)*TAU/8.
    var centro:=Vector3(cos(a)*w*.61,h*(.13+.032*float(i%3)),sin(a)*w*.61)
    formas.append(_t(centro,Vector3(w*.47,h*.195,w*.50),a))
    colores.append(c.lightened(.035*float(i%4)).darkened(.06))
  "copa_peral":
   for i in 5:
    var altura:=float(i)/4.
    var ancho:=w*lerpf(.97,.31,altura)
    formas.append(_t(Vector3.UP*h*(.06+altura*.48),Vector3(ancho,h*.169,ancho*.90),float(i)*.68))
    colores.append(c.lightened(altura*.18))
    for j in (5 if i<2 else 3):
     var a:=float(j)*TAU/float(5 if i<2 else 3)+altura
     var p:=Vector3(cos(a)*ancho*.69,h*(.085+altura*.46),sin(a)*ancho*.62)
     formas.append(_t(p,Vector3(ancho*.38,h*.12,ancho*.35),a))
     colores.append(c.darkened(float(j%3)*.045).lightened(altura*.09))
  "copa_ciruelo":
   for i in 8:
    var a:=float(i)*TAU/8.
    var p:=Vector3(cos(a)*w*(.48+.16*float(i%2)),h*(.15+.06*float(i%3)),sin(a)*w*.61)
    formas.append(_t(p,Vector3(w*.56,h*(.31 if i%3==0 else .22),w*.50),a))
    colores.append(c.lerp(Color("ac5965"),float(i%4)*.17).darkened(.045))
   formas.append(_t(Vector3.UP*h*.35,Vector3(w*.58,h*.24,w*.55),2.))
   colores.append(Color("734454"))
  "copa_granado":
   for i in 5:
    var a:=float(i)*TAU/5.
    var p:=Vector3(cos(a)*w*.72,h*(.11+.04*float(i%3)),sin(a)*w*.72)
    var escala:=Vector3(w*.42,h*.19,w*.44)
    formas.append(_t(p,escala,a));colores.append(c.lightened(.05*float(i%3)))
    for j in 3:
     var d:=float(j)*TAU/3.+a
     var x:=p+Vector3(cos(d)*w*.18,h*.11,sin(d)*w*.18)
     detalle.append(_t(x,Vector3(w*.19,h*.135,w*.24),d))
     tintas.append(Color("9a9b56").lerp(Color("e77b58"),.16*float(j)))
  "copa_durazno":
   for i in 7:
    var a:=float(i)*TAU/7.
    var p:=Vector3(cos(a)*w*.58,h*(.12+.07*float(i%3)),sin(a)*w*.57)
    formas.append(_t(p,Vector3(w*.60,h*.192,w*.56),a))
    colores.append(c.lerp(Color("d4a460"),float(i%4)*.15))
    var borde:=p+Vector3(cos(a+.22)*w*.26,h*.12,sin(a)*w*.20)
    detalle.append(_t(borde,Vector3(w*.31,h*.13,w*.27),a))
    tintas.append(Color("d7b96d").lerp(Color("b8775f"),float(i%3)*.16))
   formas.append(_t(Vector3.UP*h*.35,Vector3(w*.59,h*.195,w*.56),.23));colores.append(c.lightened(.12))
 _lote(copa,"Huerto: "+tipo,_malla("esfera"),formas,colores,0.,.54 if tipo=="copa_naranjo" else .89)
 if not detalle.is_empty():_lote(copa,"Flores y brotes de copa",_malla("esfera"),detalle,tintas)

func _frutos_huerto(h:float,w:float,perfil:String,r:RandomNumberGenerator)->void:
 huella_cosecha=Node3D.new();huella_cosecha.name="Grupo de frutos visibles"
 copa.add_child(huella_cosecha)
 var poses:Array[Transform3D]=[]
 var tintas:Array[Color]=[]
 var detalles:Array[Transform3D]=[]
 var tonos:Array[Color]=[]
 var tallos:Array[Transform3D]=[]
 var lianas:Array[Color]=[]
 var base:Color=ficha.fruto_color
 var n:=int(ficha.cantidad)
 var giro:=r.randf_range(0.,TAU)
 for i in n:
  var a:=float(i)*TAU/float(n)+giro+r.randf_range(-.075,.075)
  var dir:=Vector3(cos(a),0.,sin(a))
  var radio_fruto:=w*(1.0+.055*float(i%3))
  var y:=h*(-.178-.034*float(i%3))
  if perfil=="copa_granado":y=h*(-.210-.030*float(i%2))
  if perfil=="copa_peral":y=h*(-.166-.028*float(i%2))
  if str(ficha.id)=="manzano":y=h*(-.172-.030*float(i%2));radio_fruto=w*(1.12+.045*float(i%3))
  var p:=dir*radio_fruto+Vector3.UP*y
  var f:=float(ficha.tam_fruto)*talla
  var escala:=Vector3(f,f,f)
  if perfil in ["copa_peral","copa_ciruelo"]:escala.y*=1.33
  if perfil=="copa_granado":escala.x*=1.04
  var color:=base.lightened(.038*float(i%3)).darkened(.071*float(i%2))
  if perfil=="copa_durazno":color=base.lerp(Color("de6b55"),.11*float(i%4))
  poses.append(_t(p,escala,a))
  tintas.append(color)
  tallos.append(_barra(p+Vector3.UP*f*.36,p-dir*w*.31+Vector3.UP*h*.18,.036*talla))
  lianas.append(Color(ficha.madera).lerp(Color("778a43"),.48))
  match perfil:
   "copa_peral":
    detalles.append(_t(p+Vector3.UP*f*.36,Vector3(f*.65,f*.86,f*.65),a))
    tonos.append(color.lightened(.063))
   "copa_granado":
    detalles.append(_t(p-Vector3.UP*f*.48,Vector3(f*.31,f*.37,f*.31),a))
    tonos.append(Color("88453e"))
   "copa_durazno":
    detalles.append(_t(p+dir*f*.22,Vector3(f*.62,f*.69,f*.64),a))
    tonos.append(Color("d9735f").lightened(.048*float(i%2)))
   _:
    detalles.append(_t(p+Vector3.UP*f*.43-dir*f*.15,Vector3(f*.39,f*.15,f*.21),a))
    tonos.append(Color("679454").lerp(Color("aab063"),float(i%3)*.17))
 frutos=_lote(huella_cosecha,"Fruta exterior",_malla("fruto"),poses,tintas,0.,.38 if perfil=="copa_naranjo" else .63)
 pedunculos=_lote(huella_cosecha,"Pedúnculos exteriores",_malla("tronco"),tallos,lianas)
 partes_fruto.append(_lote(huella_cosecha,"Detalle de fruto y cáliz",_malla("fruto"),detalles,tonos))

func _sotobosque(tipo:String,h:float,w:float,c:Color,r:RandomNumberGenerator)->void:
 var tallos:Array[Transform3D]=[]
 var verdes:Array[Color]=[]
 var hojas:Array[Transform3D]=[]
 var tintes:Array[Color]=[]
 var flores:Array[Transform3D]=[]
 var tonos:Array[Color]=[]
 var n:=9 if tipo=="mata_lavanda" else (8 if tipo=="mata_retama" else (6 if tipo=="mata_hortensia" else 7))
 for i in n:
  var a:=float(i)*TAU/float(n)+r.randf_range(-.14,.14)
  var dir:=Vector3(cos(a),0.,sin(a))
  var lado:=Vector3.UP.cross(dir)
  var j0:=dir*w*.06
  if tipo=="mata_helecho":
   var anterior:=j0
   for j in range(1,7):
    var u:=float(j)/6.
    var p:=dir*(w*.99*u)+Vector3.UP*(sin(PI*u*.83)*h*.66)
    tallos.append(_barra(anterior,p,.023))
    verdes.append(Color("6d8e4b"))
    anterior=p
    if j>=6:continue
    for signo in [-1.,1.]:
     var amplitud:=w*.23*(1.-u*.66)
     var d:=p+lado*float(signo)*amplitud+dir*w*.07
     var escala:=Vector3(amplitud*.88,h*.037,amplitud*.34)
     hojas.append(_t(d,escala,-a+float(signo)*.22))
     tintes.append(c.lightened(.063*float(j%3)).darkened(.15*u))
   continue
  var dispersa:=r.randf_range(.38,.77)*w
  var tope:=dir*dispersa+Vector3.UP*(h*r.randf_range(.64,1.01))
  tallos.append(_barra(j0,tope,.026 if tipo=="mata_lavanda" else .048))
  verdes.append(Color(ficha.madera).lightened(.035*float(i%3)))
  if tipo=="mata_lavanda":
   for j in 4:
    var u:=float(j)/4.
    var verde:=j0.lerp(tope,.24+u*.43)+lado*(.09 if j%2==0 else -.09)
    hojas.append(_t(verde,Vector3(.125,.018,.043),a+.3))
    tintes.append(Color("879176"))
    var y:=tope+Vector3.UP*(u-.77)*h*.33
    var escala:=Vector3(.073-u*.026,.087,.070-u*.023)
    flores.append(_t(y,escala,a))
    tonos.append(c.lightened(.08*float(j%3)))
  elif tipo=="mata_retama":
   for j in 5:
    var u:=.33+float(j)*.13
    var signo:=-1. if j%2==0 else 1.
    var p:=j0.lerp(tope,u)+lado*signo*w*.11
    var fin:=p+dir*w*.12+lado*signo*w*.11+Vector3.UP*h*.14
    tallos.append(_barra(p,fin,.018));verdes.append(Color("74854e"))
    for d in 3:
     var sitio:=fin-dir*float(d)*w*.058+Vector3.UP*.049*float(d)
     flores.append(_t(sitio,Vector3(.043,.029,.042),a))
     tonos.append(c.lightened(float(d)*.07))
  else:
   var verde:=j0.lerp(tope,.59)
   for j in 3:
    var eje:=a+TAU*float(j)/3.
    var p:=verde+Vector3(cos(eje)*w*.24,-h*.07,sin(eje)*w*.24)
    hojas.append(_t(p,Vector3(w*.36,h*.078,w*.18),eje))
    tintes.append(Color("4b755b").lightened(float(j)*.066))
   for j in 7:
    var a2:=float(j)*2.399963
    var dis:=w*.166*sqrt(float(j)/7.)
    var p:=tope+Vector3(cos(a2)*dis,h*.038*float(j%3),sin(a2)*dis)
    flores.append(_t(p,Vector3(.096,.066,.089),a2))
    tonos.append(c.lerp(Color("c8a3d3"),float((i+j)%5)*.13))
 if not tallos.is_empty():_lote(copa,"Tallos y frondes",_malla("tronco"),tallos,verdes)
 if not hojas.is_empty():_lote(copa,"Hojas de sotobosque",_malla("esfera"),hojas,tintes)
 if not flores.is_empty():_lote(copa,"Ramilletes",_malla("esfera"),flores,tonos)

static func _barra(a:Vector3,b:Vector3,ancho:float)->Transform3D:
 var u:=a.direction_to(b)
 var z:=u.cross(Vector3.RIGHT)
 if z.length_squared()<.02:z=u.cross(Vector3.FORWARD)
 z=z.normalized()
 var v:=u.cross(z).normalized()
 return Transform3D(Basis(v,u,z).scaled_local(Vector3(ancho,a.distance_to(b),ancho)),(a+b)*.5)

func _cactus(h:float,r:float,ancho:float,c:Color,azar:RandomNumberGenerator)->void:
 # Los brazos están en la propia anatomía (polos verdes + codos redondeados),
 # no clavados como hojas. Sus colisiones sólo ocupan el volumen construido.
 var formas:Array[Transform3D]=[]
 var colores:Array[Color]=[]
 var puntas:Array[Transform3D]=[]
 var puntas_tonos:Array[Color]=[]
 var costillas:Array[Transform3D]=[]
 var relieves:Array[Color]=[]
 var alc:=h*.917
 tronco=StaticBody3D.new();tronco.name="Cactus sólido"
 tronco.collision_layer=1;tronco.collision_mask=0
 tronco.rotation.y=visual.rotation.y
 add_child(tronco)
 var tronco_f:=CollisionShape3D.new();tronco_f.name="Columna física"
 var tronco_s:=CylinderShape3D.new()
 tronco_s.radius=r*.94;tronco_s.height=alc+r*.34
 tronco_f.shape=tronco_s;tronco_f.position.y=tronco_s.height*.5
 tronco.add_child(tronco_f)
 formas.append(_barra(Vector3.ZERO,Vector3.UP*alc,r*2.))
 colores.append(c.darkened(.085))
 puntas.append(_t(Vector3.UP*alc,Vector3(r,r*1.07,r),0.))
 puntas_tonos.append(c.lightened(.12))
 _estrias(Vector3.ZERO,alc,r,c,costillas,relieves)
 var fase_rota:=azar.randf_range(-.19,.21)
 for i in 3:
  var a:=float(i)*TAU/3.+fase_rota
  var dir:=Vector3(cos(a),0.,sin(a))
  var y:float=h*[.37,.48,.56][i]
  var alcance:float=ancho*[.73,.62,.79][i]
  var tramo_r:float=r*[.57,.64,.51][i]
  var raiz:=Vector3.UP*y+dir*r*.66
  var codo:=dir*alcance+Vector3.UP*(y+h*.072)
  var u:float=h*[.286,.259,.223][i]
  var punta:=codo+Vector3.UP*u
  formas.append(_barra(raiz,codo,tramo_r*2.))
  colores.append(c.darkened(.10))
  formas.append(_barra(codo,punta,tramo_r*2.))
  colores.append(c.lightened(float(i)*.050))
  puntas.append(_t(codo,Vector3.ONE*tramo_r,a));puntas_tonos.append(c)
  puntas.append(_t(punta,Vector3(tramo_r,tramo_r*1.18,tramo_r),a));puntas_tonos.append(c.lightened(.13))
  _estrias(codo,u,tramo_r,c,costillas,relieves)
  _brazo_solido(raiz,codo,tramo_r,"Codo físico %d"%i)
  _brazo_solido(codo,punta,tramo_r,"Brazo físico %d"%i)
 _lote(copa,"Columnas y brazos de cactus",_malla("segmento_cactus"),formas,colores,0.,.76)
 _lote(copa,"Coronas y articulaciones redondeadas",_malla("esfera"),puntas,puntas_tonos)
 _lote(copa,"Costillas verticales",_malla("segmento_cactus"),costillas,relieves)

func _brazo_solido(a:Vector3,b:Vector3,r:float,nombre:String)->void:
 var f:=CollisionShape3D.new();f.name=nombre
 var s:=CapsuleShape3D.new()
 s.radius=maxf(.105,r*.92)
 s.height=a.distance_to(b)+s.radius*1.74
 f.shape=s
 var t:=_barra(a,b,r*2.)
 f.transform=Transform3D(t.basis.orthonormalized(),t.origin)
 tronco.add_child(f)

static func _estrias(p:Vector3,h:float,r:float,c:Color,poses:Array[Transform3D],color:Array[Color])->void:
 for i in 9:
  var a:=float(i)*TAU/9.
  var dir:=Vector3(cos(a),0.,sin(a))
  var base:=p+dir*r*.934+Vector3.UP*h*.068
  var fin:=p+dir*r*.934+Vector3.UP*h*.977
  poses.append(_barra(base,fin,r*.33))
  color.append(c.lightened(.095 if i%2==0 else .025))

func _agave(h:float,w:float,c:Color,r:RandomNumberGenerator)->void:
 # Roseta de hojas gruesas plegadas; construcción única de triángulos.
 var m:=SurfaceTool.new();m.begin(Mesh.PRIMITIVE_TRIANGLES)
 var giro:=r.randf_range(0.,TAU)
 for i in 15:
  var a:=float(i)*2.399963+giro
  var d:=Vector3(cos(a),0.,sin(a))
  var lado:=Vector3.UP.cross(d)
  var anillo:=floorf(float(i)/5.)
  var largo:=w*(1.11-anillo*.215)*r.randf_range(.91,1.08)
  var ancho:=w*(.160-anillo*.019)
  var altura:=h*(.58+anillo*.27)*r.randf_range(.94,1.06)
  var p0:=d*w*.055+Vector3.UP*.038
  var p1:=d*largo*.48+Vector3.UP*(altura*.54)
  var p2:=d*largo*.80+Vector3.UP*(altura*.81)
  var punta:=d*largo+Vector3.UP*altura
  var l:=p1-lado*ancho
  var d1:=p1+lado*ancho
  var l2:=p2-lado*ancho*.51
  var r2:=p2+lado*ancho*.51
  var v1:=p1+Vector3.UP*ancho*.41
  var v2:=p2+Vector3.UP*ancho*.32
  var iluminada:=c.lightened(.075*anillo+.025*float(i%3))
  var sombra:=c.darkened(.16+.035*float(i%2))
  _tri_arido(m,p0,l,v1,sombra)
  _tri_arido(m,p0,v1,d1,iluminada)
  _tri_arido(m,l,l2,v2,sombra)
  _tri_arido(m,l,v2,v1,sombra)
  _tri_arido(m,v1,v2,r2,iluminada)
  _tri_arido(m,v1,r2,d1,iluminada)
  _tri_arido(m,l2,punta,v2,sombra)
  _tri_arido(m,v2,punta,r2,iluminada)
  _tri_arido(m,l,r2,l2,sombra.darkened(.09))
  _tri_arido(m,l,d1,r2,sombra.darkened(.09))
  _tri_arido(m,l2,r2,punta,sombra.darkened(.09))
  _tri_arido(m,p0,d1,l,sombra.darkened(.09))
 m.generate_normals()
 var n:=MeshInstance3D.new();n.name="Agave · roseta de hojas"
 n.mesh=m.commit()
 var llave:="agave_roseta"
 var mate:StandardMaterial3D=_caches.get(llave)
 if not is_instance_valid(mate):
  mate=StandardMaterial3D.new()
  mate.vertex_color_use_as_albedo=true;mate.roughness=.86
  mate.cull_mode=BaseMaterial3D.CULL_DISABLED;_caches[llave]=mate
 n.material_override=mate
 copa.add_child(n)

func _matorral(h:float,w:float,madera:Color,c:Color,r:RandomNumberGenerator)->void:
 var tallos:Array[Transform3D]=[]
 var verdes:Array[Color]=[]
 var hojas:Array[Transform3D]=[]
 var tintes:Array[Color]=[]
 var giro:=r.randf_range(0.,TAU)
 for i in 11:
  var a:=float(i)*TAU/11.+giro
  var dir:=Vector3(cos(a),0.,sin(a))
  var lado:=Vector3.UP.cross(dir)
  var base:=dir*w*.056
  var codo:=dir*w*r.randf_range(.32,.56)+Vector3.UP*h*.43
  var alto:=dir*w*r.randf_range(.62,.93)+Vector3.UP*h*r.randf_range(.51,1.09)
  tallos.append(_barra(base,codo,.047*talla));verdes.append(madera)
  tallos.append(_barra(codo,alto,.031*talla));verdes.append(madera.lightened(.09))
  for j in 3:
   var p:=codo.lerp(alto,.31+float(j)*.26)
   var side:=-1. if j%2==0 else 1.
   var ll:=p+lado*side*w*.155+dir*w*.12+Vector3.UP*h*.17
   tallos.append(_barra(p,ll,.020*talla));verdes.append(madera.lightened(.13))
   if j==2 and i%3==0:continue
   hojas.append(_t(ll,Vector3(w*.203,h*.102,w*.139),a))
   tintes.append(c.lerp(Color("c2ad75"),r.randf_range(.03,.42)).darkened(.035*float(i%2)))
 _lote(copa,"Leña fina bifurcada",_malla("tronco"),tallos,verdes)
 _lote(copa,"Hojas secas de margen",_malla("esfera"),hojas,tintes)

static func _tri_arido(m:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tinta:Color)->void:
 m.set_color(tinta);m.add_vertex(a);m.set_color(tinta);m.add_vertex(b);m.set_color(tinta);m.add_vertex(c)
