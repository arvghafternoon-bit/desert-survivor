class_name Ground
extends Node2D
## Endless desert floor. Draws only the camera-visible rect plus a margin,
## with deterministic per-cell decoration, so the world never visibly ends
## at any window aspect ratio.

const CELL := 240.0

var view_rect := Rect2(-800, -500, 1600, 1000)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var rect := view_rect.grow(CELL)
	# Base sand with a soft vertical gradient feel.
	draw_rect(rect, Color(0.96, 0.71, 0.41))
	draw_rect(
		Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.4)), Color(0.94, 0.66, 0.38)
	)

	var start_cell := Vector2i(floori(rect.position.x / CELL), floori(rect.position.y / CELL))
	var end_cell := Vector2i(ceili(rect.end.x / CELL), ceili(rect.end.y / CELL))
	for cx in range(start_cell.x, end_cell.x + 1):
		for cy in range(start_cell.y, end_cell.y + 1):
			_draw_cell(cx, cy)


func _cell_hash(cx: int, cy: int) -> int:
	var h := (cx * 374761393 + cy * 668265263) & 0x7fffffff
	h = (h ^ (h >> 13)) & 0x7fffffff
	h = (h * 1274126177) & 0x7fffffff
	return h


func _draw_cell(cx: int, cy: int) -> void:
	var origin := Vector2(float(cx) * CELL, float(cy) * CELL)
	var h := _cell_hash(cx, cy)
	# Alternating dune tint patches keep motion readable.
	if (cx + cy) % 2 == 0:
		draw_rect(Rect2(origin, Vector2(CELL, CELL)), Color(0.97, 0.74, 0.45, 0.55))
	# A curved dune ridge line.
	var ridge_y := origin.y + 60.0 + float(h % 90)
	draw_arc(
		Vector2(origin.x + CELL * 0.5, ridge_y + 130.0),
		170.0,
		PI * 1.15,
		PI * 1.85,
		24,
		Color(0.9, 0.6, 0.33, 0.7),
		5.0
	)
	# Pebbles.
	for i in 3:
		var px := origin.x + float((h >> (i * 5)) % 200) + 20.0
		var py := origin.y + float((h >> (i * 7 + 3)) % 200) + 20.0
		draw_circle(Vector2(px, py), 3.5, Color(0.82, 0.55, 0.32))
	# Occasional cactus or rock, kept sparse.
	var kind := h % 7
	var pos := origin + Vector2(50.0 + float(h % 140), 70.0 + float((h >> 4) % 130))
	if kind == 0:
		_draw_cactus(pos, 0.62)
	elif kind == 3:
		_draw_rock(pos)


func _draw_cactus(base: Vector2, scale_factor: float) -> void:
	var green := Color(0.16, 0.55, 0.35, 0.9)
	var w := 22.0 * scale_factor
	var h := 110.0 * scale_factor
	draw_rect(Rect2(base.x - w * 0.5, base.y - h, w, h), green)
	draw_circle(Vector2(base.x, base.y - h), w * 0.5, green)
	draw_rect(Rect2(base.x - w * 1.6, base.y - h * 0.72, w * 0.7, h * 0.34), green)
	draw_rect(Rect2(base.x - w * 1.6, base.y - h * 0.72, w * 1.4, w * 0.7), green)
	draw_rect(Rect2(base.x + w * 0.9, base.y - h * 0.58, w * 0.7, h * 0.3), green)
	draw_rect(Rect2(base.x + w * 0.2, base.y - h * 0.58, w * 1.4, w * 0.7), green)


func _draw_rock(base: Vector2) -> void:
	draw_colored_polygon(
		PackedVector2Array(
			[
				base + Vector2(-30, 0),
				base + Vector2(-16, -20),
				base + Vector2(12, -24),
				base + Vector2(32, 0),
			]
		),
		Color(0.58, 0.45, 0.38, 0.9)
	)
