@tool
extends Resource

@export var nombre:String="Criatura"
@export_enum("Habitante","Animal","Compañero","Enemigo") var rol:int=0
@export_group("Percepción")
@export_range(1.,80.,.5) var vista:float=14.
@export_range(20.,360.,5.) var campo:float=180.
@export_range(0.,50.,.5) var oido:float=9.
@export_range(.2,30.,.1) var memoria:float=4.
@export_group("Movimiento")
@export_range(.25,2.,.05) var ritmo:float=1.
@export_range(.5,12.,.25) var distancia:float=3.
@export_group("Prioridades")
@export_range(0,100) var curiosidad:int=55
@export_range(0,100) var valor:int=50
@export_range(0,100) var sociabilidad:int=55
@export_range(0,100) var ayuda:int=65
@export_range(.1,4.,.1) var metabolismo:float=1.
@export var compartir_alertas:bool=true

@export_group("Decisiones visuales")
@export var conexiones:Dictionary={}
@export_range(0.,80.,1.) var incentivo:float=26.
