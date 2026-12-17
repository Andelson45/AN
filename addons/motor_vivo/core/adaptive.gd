extends RefCounted
## Estado serializable por testigo. Tiempo absoluto en horas de juego.
## El historial sólo contiene hechos públicos clasificados, nunca texto de guion.
const LIMIT := 24
const RISK_HOURS := 8.0
const TRUST_HOURS := 48.0

static func record(rows: Array, event_id: String, code: String, zone: String, hour: float, actor: String = "") -> bool:
 if event_id.is_empty() or zone.is_empty() or not code in ["risk","help"]:
  return false
 for row in rows:
  if row.id == event_id:
   return false
 rows.append({"id":event_id,"code":code,"hour":hour,"zone":zone,"actor":actor})
 while rows.size() > LIMIT:
  rows.pop_front()
 return true

static func read(rows: Array, zone: String, hour: float) -> Dictionary:
 var risk := 0.0
 var trust := 0.0
 var friend := ""
 var hostile := {}
 var newest := -INF
 for i in range(rows.size()-1,-1,-1):
  var row: Dictionary = rows[i]
  var age := hour - float(row.hour)
  if age < 0.0 or row.zone != zone: continue
  if row.code == "risk":
   if age < TRUST_HOURS and not row.actor.is_empty(): hostile[row.actor]=true
   risk += maxf(0.0,1.0-age/RISK_HOURS)
  elif age < TRUST_HOURS and not hostile.has(row.actor):
   trust += 1.0-age/TRUST_HOURS
   if not row.actor.is_empty() and float(row.hour)>newest:
    friend=row.actor
    newest=float(row.hour)
 return {"risk":clampf(risk,0,3),"trust":clampf(trust,0,3),"friend":friend}


