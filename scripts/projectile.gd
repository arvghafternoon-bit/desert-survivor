class_name Projectile
extends Node2D
## Auto-weapon bolt. Moved and collision-checked by the game manager.

var velocity := Vector2.ZERO
var damage := Balance.WEAPON_DAMAGE
var pierce_left := 0
var life := Balance.PROJECTILE_LIFE
var hit_enemies: Array = []


func setup(p_velocity: Vector2, p_damage: float, p_pierce: int) -> void:
	velocity = p_velocity
	damage = p_damage
	pierce_left = p_pierce
	life = Balance.PROJECTILE_LIFE
	rotation = velocity.angle()
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(-26, 0), Vector2(8, 0), Color(1.0, 0.62, 0.15, 0.55), 7.0)
	draw_line(Vector2(-16, 0), Vector2(10, 0), Color(1.0, 0.85, 0.35), 5.0)
	draw_circle(Vector2(10, 0), 6.0, Color(1.0, 0.97, 0.8))
