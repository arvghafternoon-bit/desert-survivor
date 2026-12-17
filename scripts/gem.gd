class_name Gem
extends Node2D
## Experience crystal dropped by enemies. Magnet and pickup are
## resolved by the game manager.

var value := Balance.GEM_VALUE
var flying := false
var phase := 0.0


func _ready() -> void:
	phase = randf() * TAU


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var pulse := 1.0 + sin(phase) * 0.12
	var r := Balance.GEM_RADIUS * pulse
	draw_circle(Vector2.ZERO, r + 6.0, Color(0.3, 0.95, 0.85, 0.22))
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(0, -r), Vector2(r * 0.7, 0), Vector2(0, r), Vector2(-r * 0.7, 0)]
		),
		Color(0.15, 0.85, 0.75)
	)
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(0, -r), Vector2(r * 0.7, 0), Vector2(0, 0), Vector2(-r * 0.7, 0)]
		),
		Color(0.55, 1.0, 0.92)
	)
