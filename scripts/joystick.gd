class_name JoystickView
extends Control
## Floating virtual joystick visual. Input itself is read by the game
## manager; this control only draws where the finger is.

const BASE_RADIUS := 62.0
const KNOB_RADIUS := 27.0
const MAX_OFFSET := 52.0

var active := false
var origin := Vector2.ZERO
var current := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func set_state(p_active: bool, p_origin: Vector2, p_current: Vector2) -> void:
	active = p_active
	origin = p_origin
	current = p_current
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var offset := current - origin
	if offset.length() > MAX_OFFSET:
		offset = offset.normalized() * MAX_OFFSET
	draw_circle(origin, BASE_RADIUS, Color(0.15, 0.08, 0.05, 0.32))
	draw_arc(origin, BASE_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 3.0)
	draw_circle(origin + offset, KNOB_RADIUS, Color(1.0, 0.72, 0.3, 0.85))
	draw_arc(origin + offset, KNOB_RADIUS, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 3.0)
