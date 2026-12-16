@tool
extends Resource
@export_range(1,40,1) var radio_testigo=13
@export_range(1,15,.5) var radio_charla=5.
@export_range(1,10,1) var horas_rumor=4
@export_range(4,64,1) var recuerdos=24
@export_range(0,100,1) var umbral_necesidad=78
@export_range(0,100,1) var miedo_base=42
@export var compartir_noticias=true
@export var guardar_al_salir=true
@export var personalidades:Dictionary={}
