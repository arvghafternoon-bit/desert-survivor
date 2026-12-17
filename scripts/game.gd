extends Node2D
## Game manager for Desert Survivor (phase 2 core loop).
## Owns the tick: player movement, spawning, auto-weapon, enemies,
## gems, levels/upgrades, camera, effects and sound. Entities are
## passive nodes moved from here, which also lets tools/sim_test.gd
## step the whole game deterministically without rendering.

enum State { START, PLAYING, LEVELUP, PAUSED, GAMEOVER }

const FONT: FontFile = preload("res://assets/fonts/NotoNaskhArabic.ttf")
const SOUNDS := {
	"shoot": preload("res://assets/audio/shoot.wav"),
	"hit": preload("res://assets/audio/hit.wav"),
	"die": preload("res://assets/audio/die.wav"),
	"pickup": preload("res://assets/audio/pickup.wav"),
	"hurt": preload("res://assets/audio/hurt.wav"),
	"levelup": preload("res://assets/audio/levelup.wav"),
	"click": preload("res://assets/audio/click.wav"),
}
const UPGRADES: Array[Dictionary] = [
	{"id": "damage", "icon": "💥", "title": "ضرر أقوى", "desc": "+25٪ ضرر السلاح"},
	{"id": "fire_rate", "icon": "🔥", "title": "إطلاق أسرع", "desc": "+18٪ سرعة إطلاق"},
	{"id": "speed", "icon": "👟", "title": "أقدام سريعة", "desc": "+12٪ سرعة حركة"},
	{"id": "health", "icon": "❤️", "title": "قلب أكبر", "desc": "+25 صحة قصوى وشفاء 25"},
	{"id": "projectile", "icon": "✨", "title": "طلقة إضافية", "desc": "+1 مقذوف في كل إطلاق"},
	{"id": "pierce", "icon": "🎯", "title": "اختراق", "desc": "المقذوف يخترق عدواً إضافياً"},
	{"id": "magnet", "icon": "🧲", "title": "مغناطيس الخبرة", "desc": "+60٪ مدى جذب البلورات"},
	{"id": "heal", "icon": "🌴", "title": "تمر الشفاء", "desc": "اشفِ 40 من صحتك الآن"},
]

var state: State = State.START
var manual_mode := false
var sim_move_dir := Vector2.ZERO
var time_alive := 0.0
var kills := 0
var spawned_total := 0
var level := 1
var xp := 0
var xp_need := Balance.XP_BASE_NEED

var _player: Player
var _enemies: Array[Enemy] = []
var _projectiles: Array[Projectile] = []
var _gems: Array[Gem] = []
var _floaters: Array[Dictionary] = []
var _timed_nodes: Array[Dictionary] = []
var _spawn_timer := 0.0
var _fire_timer := 0.0
var _pending_levels := 0
var _current_cards: Array = []
var _shake := 0.0
var _muted := false
var _sound_cooldowns := {}
var _audio_pool: Array[AudioStreamPlayer] = []
var _audio_index := 0
var _joy_active := false
var _joy_origin := Vector2.ZERO
var _joy_current := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

@onready var _ground: Ground = $Ground
@onready var _entities: Node2D = $Entities
@onready var _camera: Camera2D = $Camera2D
@onready var _hud: Hud = $Hud


func _ready() -> void:
	_rng.randomize()
	_player = Player.new()
	_player.z_index = 10
	_entities.add_child(_player)
	for i in 12:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_audio_pool.append(player)
	_hud.start_pressed.connect(_on_start)
	_hud.restart_pressed.connect(_on_start)
	_hud.pause_pressed.connect(_on_pause)
	_hud.resume_pressed.connect(_on_resume)
	_hud.mute_pressed.connect(_on_mute)
	_hud.upgrade_chosen.connect(choose_upgrade)
	get_viewport().size_changed.connect(_update_camera_zoom)
	_update_camera_zoom()
	_camera.position = _player.position
	_update_ground()
	_hud.show_start()
	_refresh_hud()


func _process(delta: float) -> void:
	if manual_mode:
		return
	if state == State.PLAYING:
		tick(delta)
	else:
		_update_ground()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.keycode == KEY_P):
			if state == State.PLAYING:
				_on_pause()
			elif state == State.PAUSED:
				_on_resume()
		return
	if state != State.PLAYING:
		_joy_active = false
		_hud.joystick.set_state(false, Vector2.ZERO, Vector2.ZERO)
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_joy_active = true
			_joy_origin = touch.position
			_joy_current = touch.position
		else:
			_joy_active = false
	elif event is InputEventScreenDrag:
		_joy_current = (event as InputEventScreenDrag).position
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_joy_active = true
				_joy_origin = button.position
				_joy_current = button.position
			else:
				_joy_active = false
	elif event is InputEventMouseMotion and _joy_active:
		_joy_current = (event as InputEventMouseMotion).position
	_hud.joystick.set_state(_joy_active, _joy_origin, _joy_current)


# --- game flow ------------------------------------------------------------


func start_game() -> void:
	for enemy in _enemies:
		enemy.queue_free()
	for projectile in _projectiles:
		projectile.queue_free()
	for gem in _gems:
		gem.queue_free()
	for floater in _floaters:
		(floater["node"] as Node).queue_free()
	for timed in _timed_nodes:
		(timed["node"] as Node).queue_free()
	_enemies.clear()
	_projectiles.clear()
	_gems.clear()
	_floaters.clear()
	_timed_nodes.clear()
	_player.reset_stats()
	time_alive = 0.0
	kills = 0
	spawned_total = 0
	level = 1
	xp = 0
	xp_need = Balance.XP_BASE_NEED
	_spawn_timer = 0.35
	_fire_timer = 0.2
	_pending_levels = 0
	_shake = 0.0
	_joy_active = false
	_hud.joystick.set_state(false, Vector2.ZERO, Vector2.ZERO)
	_camera.position = _player.position
	state = State.PLAYING
	_hud.show_game()
	_refresh_hud()


func choose_upgrade(index: int) -> void:
	if state != State.LEVELUP or index < 0 or index >= _current_cards.size():
		return
	_apply_upgrade(String((_current_cards[index] as Dictionary)["id"]))
	_play("click", -6.0)
	_pending_levels -= 1
	if _pending_levels > 0:
		_open_levelup()
	else:
		_hud.hide_levelup()
		state = State.PLAYING
	_refresh_hud()


func debug_setup(mode: String) -> void:
	# Used by tools/screenshot.gd to stage representative frames.
	start_game()
	time_alive = 72.0
	for i in 14:
		var angle := TAU * float(i) / 14.0
		var dist := 300.0 + float(i % 4) * 90.0
		_spawn_enemy(_player.position + Vector2(cos(angle), sin(angle)) * dist)
	for i in 8:
		_spawn_gem(_player.position + Vector2(-220.0 + float(i) * 55.0, 170.0))
	kills = 23
	level = 3
	xp = 6
	xp_need = 13
	_player.hp = 72.0
	for i in 20:
		tick(1.0 / 30.0)
	if mode == "levelup":
		_pending_levels = 1
		_open_levelup()
	_refresh_hud()


# --- main tick --------------------------------------------------------------


func tick(delta: float) -> void:
	if state != State.PLAYING:
		return
	time_alive += delta
	_update_spawning(delta)
	_update_player(delta)
	_update_weapon(delta)
	_update_projectiles(delta)
	_update_enemies(delta)
	_update_gems(delta)
	_update_effects(delta)
	_update_camera(delta)
	_update_ground()
	_refresh_hud()


func _update_player(delta: float) -> void:
	var direction := _input_direction()
	_player.moving = direction != Vector2.ZERO
	if _player.moving:
		_player.position += direction * _player.speed * delta
		_player.walk_phase += delta * 11.0
		if direction.x != 0.0:
			_player.facing = signf(direction.x)
	_player.invuln_timer = maxf(0.0, _player.invuln_timer - delta)
	_player.flash_timer = maxf(0.0, _player.flash_timer - delta)


func _input_direction() -> Vector2:
	if manual_mode:
		return sim_move_dir.normalized()
	var direction := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		direction.y += 1.0
	if direction != Vector2.ZERO:
		return direction.normalized()
	if _joy_active:
		var offset := _joy_current - _joy_origin
		if offset.length() > 14.0:
			return offset.normalized()
	return Vector2.ZERO


func _update_spawning(delta: float) -> void:
	_spawn_timer -= delta
	if _spawn_timer > 0.0 or _enemies.size() >= Balance.ENEMY_MAX_ALIVE:
		return
	var ramp := clampf(time_alive / Balance.SPAWN_INTERVAL_RAMP_SECONDS, 0.0, 1.0)
	_spawn_timer = lerpf(Balance.SPAWN_START_INTERVAL, Balance.SPAWN_MIN_INTERVAL, ramp)
	var batch_ramp := clampf(time_alive / Balance.SPAWN_BATCH_RAMP_SECONDS, 0.0, 1.0)
	var batch := int(
		round(lerpf(float(Balance.SPAWN_BATCH_START), float(Balance.SPAWN_BATCH_MAX), batch_ramp))
	)
	var view := _visible_world_size()
	var radius := view.length() * 0.5 + Balance.SPAWN_MARGIN
	for i in batch:
		var angle := _rng.randf() * TAU
		_spawn_enemy(_player.position + Vector2(cos(angle), sin(angle)) * radius)


func _spawn_enemy(at: Vector2) -> void:
	var minutes := time_alive / 60.0
	var enemy := Enemy.new()
	enemy.position = at
	enemy.z_index = 5
	var hp := Balance.ENEMY_BASE_HP + Balance.ENEMY_HP_PER_MINUTE * minutes
	hp *= _rng.randf_range(0.9, 1.15)
	var speed := minf(
		Balance.ENEMY_BASE_SPEED + Balance.ENEMY_SPEED_PER_MINUTE * minutes, Balance.ENEMY_MAX_SPEED
	)
	speed *= _rng.randf_range(0.88, 1.12)
	enemy.setup(hp, speed, _rng.randf_range(0.92, 1.12))
	_entities.add_child(enemy)
	_enemies.append(enemy)
	spawned_total += 1


func _update_weapon(delta: float) -> void:
	_fire_timer -= delta
	if _fire_timer > 0.0:
		return
	var target: Enemy = null
	var best := Balance.WEAPON_RANGE
	for enemy in _enemies:
		var dist := _player.position.distance_to(enemy.position)
		if dist < best:
			best = dist
			target = enemy
	if target == null:
		_fire_timer = 0.06
		return
	_fire_timer = _player.fire_interval
	var base_angle := (_player.position.direction_to(target.position)).angle()
	var count := _player.projectile_count
	for i in count:
		var spread_offset := (float(i) - float(count - 1) * 0.5) * Balance.PROJECTILE_SPREAD
		var dir := Vector2(cos(base_angle + spread_offset), sin(base_angle + spread_offset))
		var projectile := Projectile.new()
		projectile.position = _player.position + dir * 34.0 + Vector2(0, -14)
		projectile.z_index = 8
		projectile.setup(dir * Balance.PROJECTILE_SPEED, _player.damage, _player.pierce)
		_entities.add_child(projectile)
		_projectiles.append(projectile)
	_play("shoot", -14.0)


func _update_projectiles(delta: float) -> void:
	for i in range(_projectiles.size() - 1, -1, -1):
		var projectile := _projectiles[i]
		projectile.life -= delta
		projectile.position += projectile.velocity * delta
		var remove := projectile.life <= 0.0
		if not remove:
			for enemy in _enemies:
				if enemy.dead or projectile.hit_enemies.has(enemy):
					continue
				var reach := enemy.radius + Balance.PROJECTILE_RADIUS
				if projectile.position.distance_squared_to(enemy.position) <= reach * reach:
					projectile.hit_enemies.append(enemy)
					_damage_enemy(enemy, projectile.damage, projectile.velocity.normalized())
					if projectile.pierce_left > 0:
						projectile.pierce_left -= 1
					else:
						remove = true
					break
		if remove:
			projectile.queue_free()
			_projectiles.remove_at(i)
	# Sweep enemies killed this tick.
	for i in range(_enemies.size() - 1, -1, -1):
		if _enemies[i].dead:
			_enemies.remove_at(i)


func _damage_enemy(enemy: Enemy, amount: float, knock_dir: Vector2) -> void:
	enemy.hp -= amount
	enemy.flash_timer = 0.09
	enemy.position += knock_dir * 7.0
	_spawn_floater(enemy.position + Vector2(0, -44), str(int(round(amount))), Color(1, 0.95, 0.7))
	if enemy.hp <= 0.0 and not enemy.dead:
		enemy.dead = true
		kills += 1
		_spawn_gem(enemy.position)
		_spawn_burst(enemy.position, Color(0.65, 0.35, 0.85))
		_play("die", -10.0)
		enemy.queue_free()
	else:
		_play("hit", -16.0)


func _update_enemies(delta: float) -> void:
	for enemy in _enemies:
		enemy.flash_timer = maxf(0.0, enemy.flash_timer - delta)
		enemy.wobble_phase += delta * 9.0
		var to_player := _player.position - enemy.position
		var dist := to_player.length()
		var velocity := Vector2.ZERO
		if dist > 1.0:
			velocity = to_player / dist * enemy.speed
		# Light separation so the swarm does not collapse into one point.
		var separation := Vector2.ZERO
		for other in _enemies:
			if other == enemy:
				continue
			var offset := enemy.position - other.position
			var other_dist := offset.length()
			if other_dist > 0.1 and other_dist < Balance.ENEMY_SEPARATION_RADIUS:
				separation += (
					offset / other_dist * (1.0 - other_dist / Balance.ENEMY_SEPARATION_RADIUS)
				)
		velocity += separation * Balance.ENEMY_SEPARATION_FORCE
		enemy.position += velocity * delta
		# Contact damage with player invulnerability window.
		var reach := Balance.PLAYER_RADIUS + enemy.radius - 8.0
		if dist <= reach and _player.invuln_timer <= 0.0 and state == State.PLAYING:
			_hurt_player(enemy.contact_damage, enemy)


func _hurt_player(amount: float, source: Enemy) -> void:
	_player.hp -= amount
	_player.invuln_timer = Balance.PLAYER_INVULN_TIME
	_player.flash_timer = 0.18
	_shake = 0.45
	var away := (_player.position - source.position).normalized()
	_player.position += away * 26.0
	source.position -= away * 30.0
	_spawn_floater(_player.position + Vector2(0, -70), "-%d" % int(amount), Color(1, 0.45, 0.4))
	_play("hurt", -6.0)
	if _player.hp <= 0.0:
		_player.hp = 0.0
		state = State.GAMEOVER
		_joy_active = false
		_hud.joystick.set_state(false, Vector2.ZERO, Vector2.ZERO)
		_spawn_burst(_player.position, Color(1.0, 0.6, 0.3))
		_hud.show_gameover(_time_text(), kills, level)


func _spawn_gem(at: Vector2) -> void:
	var gem := Gem.new()
	gem.position = at
	gem.z_index = 3
	_entities.add_child(gem)
	_gems.append(gem)


func _update_gems(delta: float) -> void:
	for i in range(_gems.size() - 1, -1, -1):
		var gem := _gems[i]
		gem.phase += delta * 5.0
		var dist := gem.position.distance_to(_player.position)
		if dist < _player.magnet_radius:
			gem.flying = true
		if gem.flying:
			var dir := gem.position.direction_to(_player.position)
			gem.position += dir * Balance.GEM_FLY_SPEED * delta
			dist = gem.position.distance_to(_player.position)
		if dist <= Balance.PICKUP_RADIUS:
			xp += gem.value
			_play("pickup", -12.0)
			gem.queue_free()
			_gems.remove_at(i)
			_check_levelup()


func _check_levelup() -> void:
	while xp >= xp_need:
		xp -= xp_need
		level += 1
		xp_need = Balance.XP_BASE_NEED + (level - 1) * Balance.XP_NEED_PER_LEVEL
		_pending_levels += 1
	if _pending_levels > 0 and state == State.PLAYING:
		_open_levelup()


func _open_levelup() -> void:
	state = State.LEVELUP
	_joy_active = false
	_hud.joystick.set_state(false, Vector2.ZERO, Vector2.ZERO)
	var pool: Array = UPGRADES.duplicate()
	pool.shuffle()
	_current_cards = pool.slice(0, 3)
	_hud.show_levelup(_current_cards)
	_play("levelup", -8.0)


func _apply_upgrade(id: String) -> void:
	match id:
		"damage":
			_player.damage *= 1.25
		"fire_rate":
			_player.fire_interval *= 0.85
		"speed":
			_player.speed *= 1.12
		"health":
			_player.max_hp += 25.0
			_player.hp = minf(_player.max_hp, _player.hp + 25.0)
		"projectile":
			_player.projectile_count += 1
		"pierce":
			_player.pierce += 1
		"magnet":
			_player.magnet_radius *= 1.6
		"heal":
			_player.hp = minf(_player.max_hp, _player.hp + 40.0)


# --- camera, effects, sound -------------------------------------------------


func _visible_world_size() -> Vector2:
	return get_viewport().get_visible_rect().size / _camera.zoom


func _update_camera_zoom() -> void:
	var view := get_viewport().get_visible_rect().size
	var zoom := clampf(
		view.y / Balance.TARGET_VISIBLE_HEIGHT, Balance.CAMERA_MIN_ZOOM, Balance.CAMERA_MAX_ZOOM
	)
	_camera.zoom = Vector2.ONE * zoom
	_update_ground()


func _update_camera(delta: float) -> void:
	var weight := 1.0 - exp(-Balance.CAMERA_FOLLOW_SPEED * delta)
	_camera.position = _camera.position.lerp(_player.position, weight)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.6)
		var strength := _shake * 22.0
		_camera.offset = Vector2(
			_rng.randf_range(-strength, strength), _rng.randf_range(-strength, strength)
		)
	else:
		_camera.offset = Vector2.ZERO


func _update_ground() -> void:
	if not is_node_ready():
		return
	var view := _visible_world_size()
	_ground.view_rect = Rect2(_camera.position - view * 0.5, view)


func _spawn_floater(at: Vector2, text: String, color: Color) -> void:
	if _floaters.size() > 40:
		return
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 27)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.25, 0.1, 0.03, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.position = at + Vector2(-20, -16)
	label.z_index = 30
	_entities.add_child(label)
	_floaters.append({"node": label, "timer": 0.75})


func _spawn_burst(at: Vector2, color: Color) -> void:
	var particles := CPUParticles2D.new()
	particles.position = at
	particles.z_index = 20
	particles.amount = 16
	particles.lifetime = 0.45
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, 260)
	particles.initial_velocity_min = 90.0
	particles.initial_velocity_max = 240.0
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 6.0
	particles.color = color
	_entities.add_child(particles)
	particles.emitting = true
	_timed_nodes.append({"node": particles, "timer": 0.7})


func _update_effects(delta: float) -> void:
	for i in range(_floaters.size() - 1, -1, -1):
		var floater := _floaters[i]
		floater["timer"] = float(floater["timer"]) - delta
		var label := floater["node"] as Label
		label.position.y -= 52.0 * delta
		label.modulate.a = clampf(float(floater["timer"]) / 0.75, 0.0, 1.0)
		if float(floater["timer"]) <= 0.0:
			label.queue_free()
			_floaters.remove_at(i)
	for i in range(_timed_nodes.size() - 1, -1, -1):
		var timed := _timed_nodes[i]
		timed["timer"] = float(timed["timer"]) - delta
		if float(timed["timer"]) <= 0.0:
			(timed["node"] as Node).queue_free()
			_timed_nodes.remove_at(i)


func _play(sound_name: String, volume_db: float) -> void:
	if _muted:
		return
	var now := Time.get_ticks_msec()
	var last := int(_sound_cooldowns.get(sound_name, 0))
	if now - last < 55:
		return
	_sound_cooldowns[sound_name] = now
	var player := _audio_pool[_audio_index]
	_audio_index = (_audio_index + 1) % _audio_pool.size()
	player.stream = SOUNDS[sound_name] as AudioStream
	player.volume_db = volume_db
	player.pitch_scale = _rng.randf_range(0.94, 1.07)
	player.play()


# --- hud wiring ---------------------------------------------------------------


func _time_text() -> String:
	var total := int(time_alive)
	return "%d:%02d" % [total / 60, total % 60]


func _refresh_hud() -> void:
	_hud.set_stats(_time_text(), kills, level, _player.hp, _player.max_hp, xp, xp_need)


func _on_start() -> void:
	_play("click", -6.0)
	start_game()


func _on_pause() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	_joy_active = false
	_hud.joystick.set_state(false, Vector2.ZERO, Vector2.ZERO)
	_hud.show_pause(true)


func _on_resume() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAYING
	_hud.show_pause(false)


func _on_mute() -> void:
	_muted = not _muted
	AudioServer.set_bus_mute(0, _muted)
	_hud.set_muted(_muted)
