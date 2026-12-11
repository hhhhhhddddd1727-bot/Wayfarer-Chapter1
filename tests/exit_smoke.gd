extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var menu: Node3D = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	print("EXIT_SMOKE: pressing the actual main-menu Exit button")
	menu.exit_button.pressed.emit()
	# Failure fallback: if the button did not request quit, exit nonzero.
	await create_timer(1.0).timeout
	push_error("Exit button did not quit")
	quit(1)
