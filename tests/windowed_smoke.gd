extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run this smoke test without --headless")
		quit(1)
		return
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(0.4).timeout
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		push_error("Windowed mouse capture failed")
		quit(1)
		return
	var player: CharacterBody3D = game.get_node("Player")
	var yaw: float = player.camera_pivot.rotation.y
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(80,0)
	Input.parse_input_event(mouse)
	await process_frame
	if absf(player.camera_pivot.rotation.y-yaw+80*player.config.mouse_sensitivity)>0.01:
		push_error("Captured mouse motion did not orbit camera")
		quit(1)
		return
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	if not paused or Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		push_error("Windowed pause did not release cursor")
		quit(1)
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/pause.png")
	game.resume_button.pressed.emit()
	await process_frame
	if paused or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		push_error("Windowed resume did not recapture cursor")
		quit(1)
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/courtyard.png")
	print("WINDOWED_SMOKE: capture, mouse orbit, Escape pause, resume and recapture passed")
	quit(0)
