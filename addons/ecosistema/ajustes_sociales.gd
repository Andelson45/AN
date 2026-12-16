@tool
extends Resource
@export_group("Promesas")
@export_range(2,96,1) var horas_plazo:int=24
@export_range(1,60,1) var pago_base:int=10
@export_range(0,20,1) var extra_amigos:int=3
@export_range(1,50,1) var gratitud:int=18
@export_range(1,50,1) var decepcion:int=24
@export_range(1,40,1) var reconciliar:int=12
@export_group("Comunicación")
@export_range(0,23,1) var hora_familiar:int=18
@export_range(0,23,1) var hora_mercado:int=11
@export_range(1,14,1) var dias_noticias:int=4
@export_range(1,16,1) var memoria_individual:int=6
@export_range(0,10,1) var influencia_local:int=3
@export_range(0,10,1) var influencia_exterior:int=1
@export var entre_regiones:bool=true
