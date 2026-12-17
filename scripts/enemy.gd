class_name Enemy
extends Node2D
## Desert scorpion. The game manager moves it and resolves combat;
## this node owns its stats and draws itself with plain shapes.

var hp := Balance.ENEMY_BASE_HP
var max_hp := Balance.ENEMY_BASE_HP
var speed := Balance.ENEMY_BASE_SPEED
var contact_damage := Balance.ENEMY_CONTACT_DAMAGE
var radius := Balance.ENEMY_RADIUS
var flash_timer := 0.0
var wobble_phase := 0.0
var dead := false


func setup(p_hp: float, p_speed: float, scale_factor: float) -> void:
	hp = p_hp
	max_hp = p_hp
	speed = p_speed
	scale = Vector2.ONE * scale_factor
	radius = Balance.ENEMY_RADIUS * scale_factor
	wobble_phase = randf() * TAU
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var body := Color(0.45, 0.22, 0.55)
	var dark := Color(0.3, 0.13, 0.38)
	var accent := Color(0.95, 0.55, 0.2)
	if flash_timer > 0.0:
		body = Color(1.0, 0.95, 0.9)
		dark = Color(1.0, 0.8, 0.6)
	var sway := sin(wobble_phase) * 3.0

	# Shadow
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-30, 24),
				Vector2(-18, 17),
				Vector2(18, 17),
				Vector2(30, 24),
				Vector2(18, 31),
				Vector2(-18, 31),
			]
		),
		Color(0, 0, 0, 0.2)
	)
	# Legs
	for side in [-1.0, 1.0]:
		for i in 3:
			var hip := Vector2(side * 16.0, -4.0 + float(i) * 9.0)
			var foot := Vector2(side * 36.0, 6.0 + float(i) * 9.0 + sway * side)
			draw_line(hip, foot, dark, 5.0)
	# Body segments
	draw_circle(Vector2(0, 2), 24.0, body)
	draw_circle(Vector2(0, -8), 18.0, body.lightened(0.12))
	draw_arc(Vector2(0, 2), 24.0, 0.3, PI - 0.3, 20, dark, 4.0)
	# Claws
	for side in [-1.0, 1.0]:
		draw_circle(Vector2(side * 26.0, -20.0), 10.0, dark)
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(side * 26.0, -28.0),
					Vector2(side * 40.0, -38.0),
					Vector2(side * 34.0, -20.0),
				]
			),
			accent
		)
	# Eyes
	draw_circle(Vector2(-7, -16), 4.0, Color(1.0, 0.25, 0.2))
	draw_circle(Vector2(7, -16), 4.0, Color(1.0, 0.25, 0.2))

	# Tail curling over the back with a stinger
	var tail_points := PackedVector2Array()
	for i in 9:
		var t := float(i) / 8.0
		var angle := lerpf(2.6, -0.5, t)
		tail_points.append(Vector2(cos(angle) * 30.0, -6.0 + sin(angle) * 30.0))
	draw_polyline(tail_points, dark, 8.0)
	var sting := tail_points[tail_points.size() - 1]
	draw_colored_polygon(
		PackedVector2Array([sting + Vector2(-6, 2), sting + Vector2(8, -8), sting + Vector2(4, 6)]),
		accent
	)
	# Mini health bar when damaged
	if hp < max_hp and not dead:
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(-24, -52, 48, 6), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(-23, -51, 46.0 * ratio, 4), Color(0.55, 0.95, 0.4))
