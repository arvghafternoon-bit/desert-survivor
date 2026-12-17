extends SceneTree
## Dev helper: renders the main scene and saves a PNG, then quits.
## Usage: godot --resolution 1600x720 --path . \
##   --script res://tools/screenshot.gd -- <output.png> [start|play|levelup]

var _mode := "play"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		_mode = args[1]
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game: Node = scene.instantiate()
	root.add_child(game)
	_capture.call_deferred(game)


func _capture(game: Node) -> void:
	for i in 8:
		await process_frame
	if _mode != "start":
		game.debug_setup(_mode)
	for i in 12:
		await process_frame
	var args := OS.get_cmdline_user_args()
	var out_path := args[0] if args.size() > 0 else "screenshot.png"
	var image := root.get_texture().get_image()
	var err := image.save_png(out_path)
	print("screenshot saved: ", out_path, " size=", image.get_size(), " err=", err)
	quit(0 if err == OK else 1)
