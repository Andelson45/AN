extends "../addons/motor_vivo/adapters/body_2d.gd"
var phase = 0.0
func _ready() -> void:
 motion_changed.connect(_motion)
func _motion(_direction: String, moving: bool) -> void:
 phase += 0.25 if moving else 0.0
 queue_redraw()
func _draw() -> void:
 if not is_instance_valid(runtime): return
 var a: Dictionary = runtime.agent(agent_id)
 if a.is_empty(): return
 var color = Color("#e1b066") if a.get("controlled",false) else (Color("#d07f75") if a.role=="guardian" else (Color("#91bbbe") if a.species!="human" else Color("#7db8a1")))
 var d=Vector2(sin(phase)*3,0)
 _draw_shadow(Vector2(0,7), Vector2(11,4), Color("#12282995"))
 draw_line(Vector2(-3,4),Vector2(-4,10)+d,color,3,true)
 draw_line(Vector2(3,4),Vector2(4,10)-d,color,3,true)
 draw_circle(Vector2(0,0),8,color,true,-1,true)
 draw_circle(Vector2(0,-7),5,Color("#f2ddbd"),true,-1,true)
 draw_string(ThemeDB.fallback_font,Vector2(12,-7),str(a.name),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#e8ede3"))
func _draw_shadow(center: Vector2,radii: Vector2,color: Color)->void:
 var points=PackedVector2Array()
 for i in range(20): points.append(center + Vector2.from_angle(i*TAU/20.0)*radii)
 draw_colored_polygon(points,color)
