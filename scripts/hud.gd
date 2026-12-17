class_name Hud
extends CanvasLayer
## Arabic HUD and screens, built in code with anchors so it stays inside
## the screen at any aspect ratio (wide phone, 16:9, portrait).

signal start_pressed
signal restart_pressed
signal pause_pressed
signal resume_pressed
signal mute_pressed
signal upgrade_chosen(index: int)

const FONT: FontFile = preload("res://assets/fonts/NotoNaskhArabic.ttf")

var joystick: JoystickView
var _xp_bar: ProgressBar
var _hp_bar: ProgressBar
var _hp_label: Label
var _timer_label: Label
var _kills_label: Label
var _level_label: Label
var _mute_button: Button
var _pause_button: Button
var _top_ui: Control
var _start_panel: Control
var _levelup_panel: Control
var _cards_box: BoxContainer
var _pause_panel: Control
var _gameover_panel: Control
var _gameover_label: Label


func _ready() -> void:
	_build_top_ui()
	joystick = JoystickView.new()
	add_child(joystick)
	_start_panel = _build_start_panel()
	_levelup_panel = _build_levelup_panel()
	_pause_panel = _build_pause_panel()
	_gameover_panel = _build_gameover_panel()
	show_start()


# --- public API -----------------------------------------------------------


func show_start() -> void:
	_top_ui.visible = false
	_start_panel.visible = true
	_levelup_panel.visible = false
	_pause_panel.visible = false
	_gameover_panel.visible = false


func show_game() -> void:
	_top_ui.visible = true
	_start_panel.visible = false
	_levelup_panel.visible = false
	_pause_panel.visible = false
	_gameover_panel.visible = false


func show_levelup(cards: Array) -> void:
	_build_cards(cards)
	_levelup_panel.visible = true


func hide_levelup() -> void:
	_levelup_panel.visible = false


func show_pause(paused: bool) -> void:
	_pause_panel.visible = paused


func show_gameover(time_text: String, kills: int, level: int) -> void:
	_gameover_label.text = "صمدت %s\nالقتلى: %d\nوصلت للمستوى %d" % [time_text, kills, level]
	_gameover_panel.visible = true
	_levelup_panel.visible = false
	_pause_panel.visible = false


func set_muted(muted: bool) -> void:
	_mute_button.text = "🔇" if muted else "🔊"


func set_stats(
	time_text: String, kills: int, level: int, hp: float, max_hp: float, xp: int, xp_need: int
) -> void:
	_timer_label.text = time_text
	_kills_label.text = "☠ %d" % kills
	_level_label.text = "المستوى %d" % level
	_hp_bar.max_value = max_hp
	_hp_bar.value = clampf(hp, 0.0, max_hp)
	_hp_label.text = "%d / %d" % [int(ceil(hp)), int(max_hp)]
	_xp_bar.max_value = xp_need
	_xp_bar.value = xp


# --- construction helpers -------------------------------------------------


func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.3, 0.12, 0.04, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color(1, 0.9, 0.7))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.72, 0.32, 0.12, 0.95)
	normal.set_corner_radius_all(16)
	normal.set_border_width_all(3)
	normal.border_color = Color(1.0, 0.8, 0.45)
	normal.content_margin_left = 26
	normal.content_margin_right = 26
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.85, 0.42, 0.16, 0.98)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.55, 0.24, 0.09, 0.98)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return button


func _bar(fill: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.06, 0.04, 0.72)
	bg.set_corner_radius_all(8)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return bar


func _dim_panel() -> Array:
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.04, 0.02, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)
	return [dim, vbox]


func _build_top_ui() -> void:
	_top_ui = Control.new()
	_top_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_ui)

	_xp_bar = _bar(Color(0.2, 0.9, 0.8), 16.0)
	_xp_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_xp_bar.offset_left = 10
	_xp_bar.offset_right = -10
	_xp_bar.offset_top = 8
	_xp_bar.offset_bottom = 24
	_top_ui.add_child(_xp_bar)

	_timer_label = _label("0:00", 40)
	_timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_label.offset_left = -110
	_timer_label.offset_right = 110
	_timer_label.offset_top = 26
	_timer_label.offset_bottom = 78
	_top_ui.add_child(_timer_label)

	_kills_label = _label("☠ 0", 30, Color(1, 0.92, 0.8))
	_kills_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_kills_label.offset_left = -110
	_kills_label.offset_right = 110
	_kills_label.offset_top = 76
	_kills_label.offset_bottom = 118
	_top_ui.add_child(_kills_label)

	_level_label = _label("المستوى 1", 26, Color(0.75, 1.0, 0.95))
	_level_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_level_label.offset_left = 16
	_level_label.offset_top = 30
	_level_label.offset_right = 240
	_level_label.offset_bottom = 68
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_top_ui.add_child(_level_label)

	_hp_bar = _bar(Color(0.9, 0.25, 0.22), 22.0)
	_hp_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hp_bar.offset_left = 16
	_hp_bar.offset_top = 70
	_hp_bar.offset_right = 286
	_hp_bar.offset_bottom = 92
	_top_ui.add_child(_hp_bar)

	_hp_label = _label("100 / 100", 20)
	_hp_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hp_label.offset_left = 16
	_hp_label.offset_top = 68
	_hp_label.offset_right = 286
	_hp_label.offset_bottom = 94
	_top_ui.add_child(_hp_label)

	_pause_button = _button("⏸", 26)
	_pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause_button.offset_left = -84
	_pause_button.offset_right = -16
	_pause_button.offset_top = 30
	_pause_button.offset_bottom = 92
	_pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	_top_ui.add_child(_pause_button)

	_mute_button = _button("🔊", 26)
	_mute_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mute_button.offset_left = -160
	_mute_button.offset_right = -92
	_mute_button.offset_top = 30
	_mute_button.offset_bottom = 92
	_mute_button.pressed.connect(func() -> void: mute_pressed.emit())
	_top_ui.add_child(_mute_button)


func _build_start_panel() -> Control:
	var parts := _dim_panel()
	var vbox := parts[1] as VBoxContainer
	vbox.add_child(_label("ناجي الصحراء", 72, Color(1.0, 0.88, 0.6)))
	vbox.add_child(_label("اصمد أمام موجات العقارب واجمع بلورات الخبرة", 30))
	vbox.add_child(
		_label("التحكم: اسحب بإصبعك للحركة، أو WASD والأسهم\nسلاحك يطلق تلقائياً على أقرب عدو", 26)
	)
	var start := _button("▶  ابدأ النجاة", 38)
	start.pressed.connect(func() -> void: start_pressed.emit())
	vbox.add_child(start)
	return parts[0] as Control


func _build_levelup_panel() -> Control:
	var parts := _dim_panel()
	var vbox := parts[1] as VBoxContainer
	vbox.add_child(_label("⬆  مستوى جديد! اختر ترقية", 44, Color(0.75, 1.0, 0.95)))
	_cards_box = BoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 18)
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_cards_box)
	return parts[0] as Control


func _build_cards(cards: Array) -> void:
	for child in _cards_box.get_children():
		child.queue_free()
	var view_width := get_viewport().get_visible_rect().size.x
	var vertical := view_width < 760.0
	_cards_box.vertical = vertical
	var card_width := 290.0
	if not vertical:
		card_width = minf(290.0, (view_width - 90.0) / 3.0)
	for i in cards.size():
		var card: Dictionary = cards[i]
		var text := "%s\n%s\n%s" % [card["icon"], card["title"], card["desc"]]
		var button := _button(text, 27)
		button.custom_minimum_size = Vector2(card_width, 120.0 if vertical else 210.0)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var index := i
		button.pressed.connect(func() -> void: upgrade_chosen.emit(index))
		_cards_box.add_child(button)


func _build_pause_panel() -> Control:
	var parts := _dim_panel()
	var vbox := parts[1] as VBoxContainer
	vbox.add_child(_label("⏸  إيقاف مؤقت", 48))
	var resume := _button("▶  أكمل", 34)
	resume.pressed.connect(func() -> void: resume_pressed.emit())
	vbox.add_child(resume)
	var restart := _button("↻  من جديد", 30)
	restart.pressed.connect(func() -> void: restart_pressed.emit())
	vbox.add_child(restart)
	return parts[0] as Control


func _build_gameover_panel() -> Control:
	var parts := _dim_panel()
	var vbox := parts[1] as VBoxContainer
	vbox.add_child(_label("💀  انتهت النجاة", 58, Color(1.0, 0.6, 0.5)))
	_gameover_label = _label("", 34)
	vbox.add_child(_gameover_label)
	var restart := _button("↻  حاول مرة أخرى", 36)
	restart.pressed.connect(func() -> void: restart_pressed.emit())
	vbox.add_child(restart)
	return parts[0] as Control
