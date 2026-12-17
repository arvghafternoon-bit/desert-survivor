class_name Player
extends Node2D
## The hero. Movement and combat are driven by the game manager tick;
## this node owns its stats and draws itself with plain shapes.

var max_hp := Balance.PLAYER_MAX_HP
var hp := Balance.PLAYER_MAX_HP
var speed := Balance.PLAYER_SPEED
var damage := Balance.WEAPON_DAMAGE
var fire_interval := Balance.WEAPON_FIRE_INTERVAL
var projectile_count := Balance.PROJECTILE_COUNT
var pierce := Balance.PROJECTILE_PIERCE
var magnet_radius := Balance.MAGNET_RADIUS
var facing := 1.0
var moving := false
var invuln_timer := 0.0
var flash_timer := 0.0
var walk_phase := 0.0


func reset_stats() -> void:
	max_hp = Balance.PLAYER_MAX_HP
	hp = Balance.PLAYER_MAX_HP
	speed = Balance.PLAYER_SPEED
	damage = Balance.WEAPON_DAMAGE
	fire_interval = Balance.WEAPON_FIRE_INTERVAL
	projectile_count = Balance.PROJECTILE_COUNT
	pierce = Balance.PROJECTILE_PIERCE
	magnet_radius = Balance.MAGNET_RADIUS
	facing = 1.0
	moving = false
	invuln_timer = 0.0
	flash_timer = 0.0
	position = Vector2.ZERO
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var blink := invuln_timer > 0.0 and int(invuln_timer * 14.0) % 2 == 0
	var alpha := 0.45 if blink else 1.0
	var bob := sin(walk_phase) * 3.0 if moving else 0.0
	var leg_swing := sin(walk_phase) * 8.0 if moving else 0.0
	draw_set_transform(Vector2(0.0, bob), 0.0, Vector2(facing * 1.45, 1.45))

	# Shadow
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-30, 36),
				Vector2(-20, 29),
				Vector2(20, 29),
				Vector2(30, 36),
				Vector2(20, 43),
				Vector2(-20, 43),
			]
		),
		Color(0, 0, 0, 0.18 * alpha)
	)
	# Legs
	var leg_color := Color(0.25, 0.2, 0.35, alpha)
	draw_line(Vector2(-7, 10), Vector2(-9 + leg_swing, 33), leg_color, 9.0)
	draw_line(Vector2(7, 10), Vector2(9 - leg_swing, 33), leg_color, 9.0)
	# Body, belt, scarf, head, cap
	var body_color := Color(0.05, 0.55, 0.6, alpha)
	if flash_timer > 0.0:
		body_color = Color(1.0, 0.35, 0.3, alpha)
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(-18, -26), Vector2(18, -26), Vector2(14, 14), Vector2(-14, 14)]
		),
		body_color
	)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-15, 2), Vector2(15, 2), Vector2(14, 10), Vector2(-14, 10)]),
		Color(0.55, 0.32, 0.15, alpha)
	)
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-16, -30),
				Vector2(16, -30),
				Vector2(20, -18),
				Vector2(-2, -22),
				Vector2(-26, -8),
				Vector2(-30, -18),
			]
		),
		Color(0.85, 0.18, 0.2, alpha)
	)
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(0, -58),
				Vector2(12, -52),
				Vector2(15, -40),
				Vector2(9, -30),
				Vector2(-9, -30),
				Vector2(-15, -40),
				Vector2(-12, -52),
			]
		),
		Color(0.96, 0.76, 0.58, alpha)
	)
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-16, -50),
				Vector2(16, -50),
				Vector2(24, -44),
				Vector2(8, -42),
				Vector2(-14, -42),
				Vector2(-22, -46),
			]
		),
		Color(0.04, 0.45, 0.5, alpha)
	)
	# Blaster in the facing direction
	draw_line(Vector2(14, -12), Vector2(34, -8), Color(0.2, 0.2, 0.25, alpha), 7.0)
	draw_circle(Vector2(35, -8), 5.0, Color(1.0, 0.75, 0.25, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
