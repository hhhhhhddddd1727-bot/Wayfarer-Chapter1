extends SceneTree

var failures := 0
var checks := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: "+label)
	else:
		print("PASS: "+label)
func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	var preferences: Node = root.get_node("Preferences")
	var original: Dictionary = preferences.values.duplicate(true)
	var original_path: String = preferences.config_path
	preferences.config_path = "user://test_runs/windowed_%d/preferences.cfg" % Time.get_ticks_usec()
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(0.3).timeout
	game.set_paused(true)
	preferences.set_value("fullscreen",true)
	await create_timer(0.2).timeout
	check(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN,"native fullscreen applies")
	preferences.set_value("fullscreen",false)
	preferences.set_value("resolution",Vector2i(1600,900))
	await create_timer(0.2).timeout
	check(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_WINDOWED,"native windowed mode applies")
	var available := DisplayServer.screen_get_usable_rect().size-Vector2i(48,80)
	check(DisplayServer.window_get_size()==Vector2i(mini(1600,available.x),mini(900,available.y)),"native requested resolution respects desktop")
	preferences.set_value("quality","Low")
	check(not game.get_node("Courtyard").environment.ssao_enabled,"Low quality disables ambient occlusion")
	preferences.set_value("quality","High")
	check(root.msaa_3d==Viewport.MSAA_2X,"High quality enables 2x antialiasing")
	preferences.set_value("master",0.5)
	check(absf(AudioServer.get_bus_volume_db(0)-linear_to_db(0.5))<0.01,"native master volume applies")
	preferences.set_value("sfx",0.25)
	check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))-linear_to_db(0.25))<0.01,"native effects volume applies")
	var saved: Dictionary = preferences.values.duplicate(true)
	preferences.values = preferences.DEFAULTS.duplicate(true)
	preferences.load_preferences()
	check(preferences.values==saved,"native display and audio settings persist together")
	preferences.values = original
	preferences.config_path = original_path
	preferences.apply()
	game.apply_preferences()
	print("NATIVE_SETTINGS_RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
