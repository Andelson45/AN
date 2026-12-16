@tool
extends EditorPlugin
var banco=preload("banco.gd").new()
var panel=HBoxContainer.new()
var resultados=ItemList.new()
var filtro=LineEdit.new()
var voz=LineEdit.new()
var regla=OptionButton.new()
var frase=LineEdit.new()
var pregunta=LineEdit.new()
var respuesta=LineEdit.new()
var aviso=Label.new()
var actual=-1
func boton(p,t,accion):
 var b=Button.new()
 b.text=t
 b.pressed.connect(accion)
 p.add_child(b)
func _enter_tree():
 var izq=VBoxContainer.new()
 var der=VBoxContainer.new()
 var barra=HBoxContainer.new()
 panel.custom_minimum_size.y=265
 izq.custom_minimum_size.x=300
 der.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 panel.add_child(izq)
 panel.add_child(der)
 filtro.placeholder_text="Buscar voz o frase"
 izq.add_child(filtro)
 izq.add_child(resultados)
 resultados.size_flags_vertical=Control.SIZE_EXPAND_FILL
 resultados.item_selected.connect(func(k): editar(resultados.get_item_metadata(k)))
 filtro.text_changed.connect(buscar)
 der.add_child(barra)
 voz.placeholder_text="ID del personaje"
 voz.custom_minimum_size.x=140
 for n in banco.REGLAS: regla.add_item(n)
 barra.add_child(voz)
 barra.add_child(regla)
 boton(barra,"Nueva",editar.bind(-1))
 boton(barra,"Guardar",guardar)
 boton(barra,"Recargar",recargar)
 frase.placeholder_text="Palabras del personaje"
 pregunta.placeholder_text="Pregunta opcional del jugador"
 respuesta.placeholder_text="Respuesta del personaje"
 for x in [frase,pregunta,respuesta,aviso]: der.add_child(x)
 add_control_to_bottom_panel(panel,"Narrativa 6.0")
 recargar()
func recargar():
 var e=banco.cargar()
 if e!="":
  aviso.text=e
  return
 buscar(filtro.text)
 editar(0)
func buscar(q):
 resultados.clear()
 for i in banco.filas.size():
  var x=banco.filas[i]
  if q=="" or JSON.stringify(x).findn(q)>=0:
   var k=resultados.add_item(x.voz+" · "+x.texto.left(24))
   resultados.set_item_metadata(k,i)
func editar(k):
 actual=k
 var x=banco.filas[k] if k>=0 else {"voz":voz.text,"condicion":"siempre","texto":"","pregunta":"","respuesta":"","id":"Nueva"}
 voz.text=x.voz
 regla.select(banco.REGLAS.find(x.condicion))
 frase.text=x.texto
 pregunta.text=x.pregunta
 respuesta.text=x.respuesta
 aviso.text=x.id+" · Guarda antes de cambiar de ficha"
func guardar():
 var filas=banco.filas.duplicate(true)
 var k=actual if actual>=0 else filas.size()
 if actual<0: filas.append({"id":"extra_"+str(Time.get_ticks_usec())})
 filas[k].merge({"voz":voz.text,"condicion":regla.text,"texto":frase.text.strip_edges(),"pregunta":pregunta.text.strip_edges(),"respuesta":respuesta.text.strip_edges()},true)
 var e=banco.guardar(filas)
 if e!="":
  aviso.text=e
  return
 buscar(filtro.text)
 editar(k)
 aviso.text="Guardada · Reinicia la partida en ejecución para leer los cambios"
func _exit_tree():
 remove_control_from_bottom_panel(panel)
 panel.queue_free()
