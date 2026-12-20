@tool
class_name DifficultyStars
extends Control
## Draws a difficulty rating as stars (filled = rating, outlined = remaining up to max_stars).
## Drawn as polygons, so it does not depend on the font containing ★ / ☆.

@export_range(0, 5, 1) var stars: int = 1:
	set(value):
		stars = value
		queue_redraw()
@export_range(1, 5, 1) var max_stars: int = 3:
	set(value):
		max_stars = value
		update_minimum_size()
		queue_redraw()
@export var star_size: float = 26.0:
	set(value):
		star_size = value
		update_minimum_size()
		queue_redraw()
@export var spacing: float = 6.0
@export var filled_color: Color = Color(1.0, 0.8, 0.25)
@export var empty_color: Color = Color(0.45, 0.65, 0.75, 0.8)


func _get_minimum_size() -> Vector2:
	return Vector2(max_stars * star_size + (max_stars - 1) * spacing, star_size)


func _draw() -> void:
	var outer := star_size * 0.5
	var inner := outer * 0.45
	for s: int in range(max_stars):
		var center := Vector2(outer + s * (star_size + spacing), size.y * 0.5)
		var points := PackedVector2Array()
		for p: int in range(10):
			var angle := -PI / 2.0 + p * PI / 5.0
			var radius := outer if p % 2 == 0 else inner
			points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		if s < stars:
			draw_colored_polygon(points, filled_color)
		else:
			points.append(points[0])
			draw_polyline(points, empty_color, 2.0, true)
