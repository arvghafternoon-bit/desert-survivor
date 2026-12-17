extends SceneTree
## Deterministic headless simulation test (phase 2 gate).
## Steps the real game tick for 180 simulated seconds with a kiting
## player and asserts: enemies spawn, the auto-weapon kills, gems are
## collected and the player levels up choosing upgrade cards.
## Usage: godot --headless --path . --script res://tools/sim_test.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game: Node = scene.instantiate()
	game.manual_mode = true
	root.add_child(game)
	await process_frame
	seed(12345)
	game._rng.seed = 12345
	game.start_game()

	var delta := 1.0 / 30.0
	var upgrades_chosen := 0
	var min_hp := 100.0
	for step in 180 * 30:
		# Kite like a player: flee nearby enemies with a tangential drift.
		var t := float(step) * delta
		var flee := Vector2.ZERO
		for enemy in game._enemies:
			var offset: Vector2 = game._player.position - enemy.position
			var dist := offset.length()
			if dist > 1.0 and dist < 300.0:
				flee += offset / dist * (1.0 - dist / 300.0)
		var tangent := Vector2(cos(t * 0.4), sin(t * 0.4))
		game.sim_move_dir = (flee * 1.6 + tangent * 0.55).normalized()
		game.tick(delta)
		min_hp = minf(min_hp, game._player.hp)
		if game.state == game.State.LEVELUP:
			game.choose_upgrade(step % 3)
			upgrades_chosen += 1
		if game.state == game.State.GAMEOVER:
			break

	print(
		(
			(
				"SIM time=%.1f spawned=%d kills=%d level=%d xp=%d/%d hp=%.0f min_hp=%.0f "
				+ "enemies_alive=%d gems_on_ground=%d upgrades=%d state=%d"
			)
			% [
				game.time_alive,
				game.spawned_total,
				game.kills,
				game.level,
				game.xp,
				game.xp_need,
				game._player.hp,
				min_hp,
				game._enemies.size(),
				game._gems.size(),
				upgrades_chosen,
				game.state,
			]
		)
	)
	var ok: bool = (
		game.spawned_total >= 80
		and game.kills >= 40
		and game.level >= 4
		and upgrades_chosen >= 2
		and game.time_alive >= 175.0
	)
	print("SIM_TEST ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
