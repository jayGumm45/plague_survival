extends Control
## A tiny half-circle "sky" in the HUD: the sun arcs across it from 06:00
## to 18:00, the moon from 18:00 to 06:00. Pure drawing, no textures.

func _ready() -> void:
	custom_minimum_size = Vector2(150, 46)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y - 4.0)
	var radius := minf(size.x * 0.5 - 8.0, size.y - 10.0)
	var night := GameManager.is_night()
	var sky_col := Color(0.35, 0.42, 0.6, 0.35) if night else Color(0.9, 0.75, 0.45, 0.3)
	draw_arc(center, radius, PI, TAU, 40, sky_col, 2.0, true)
	draw_line(center - Vector2(radius + 6.0, 0.0), center + Vector2(radius + 6.0, 0.0), Color(1, 1, 1, 0.3), 1.0)

	var t := fposmod(GameManager.get_hour_of_day() - 6.0, 24.0) / 12.0 # 0..2
	var is_sun := t < 1.0
	var progress := t if is_sun else t - 1.0
	var angle := PI + progress * PI
	var pos := center + Vector2(cos(angle), sin(angle)) * radius
	if is_sun:
		draw_circle(pos, 9.0, Color(1.0, 0.7, 0.3, 0.25))
		draw_circle(pos, 6.0, Color(1.0, 0.84, 0.45))
	else:
		draw_circle(pos, 6.0, Color(0.88, 0.9, 1.0))
		draw_circle(pos + Vector2(2.8, -2.0), 5.0, Color(0.07, 0.07, 0.09))
