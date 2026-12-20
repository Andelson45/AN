extends RefCounted
## Solo decide cuánto detalle necesita cada NPC; nunca es dueño del expediente o agenda.
const CERCA := 13.0
const SALIDA_CERCA := 17.0
const MEDIA := 25.0
const SALIDA_MEDIA := 30.0
const PRESUPUESTO_MODELOS := 1
const PRESUPUESTO_RUTINAS := 8
const PRESUPUESTO_LEJANOS := 10
static func nivel(anterior: int, metros2: float, retenido: bool) -> int:
	if retenido: return 3
	var cerca: float = SALIDA_CERCA if anterior == 0 else CERCA
	var media: float = SALIDA_MEDIA if anterior in [0,1] else MEDIA
	if metros2 <= cerca*cerca: return 0
	if metros2 <= media*media: return 1
	return 2
