extends SceneTree

var failures: int = 0
var checks: int = 0
var game: Node3D
var player: CharacterBody3D

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func frames(count: int) -> void:
	for index in count:
		await physics_frame
		await process_frame

func release_inputs() -> void:
	for action in ["move_left","move_right","move_forward","move_back","jump","sprint"]:
		Input.action_release(action)

func place(at: Vector3) -> void:
	release_inputs()
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.camera_pivot.rotation = Vector3(-0.28,0,0)
	player.snap_camera_to_player()
	await frames(3)

func run() -> void:
	# Baseline key-event fixtures must not depend on the player's custom bindings.
	var fixture_controls := root.get_node("ControlBindings")
	fixture_controls.bindings = fixture_controls.defaults.duplicate(true)
	fixture_controls.apply()
	game = load("res://scenes/game.tscn").instantiate()
	game.populate_adventure = false
	var production_world := game.get_node("Courtyard")
	game.remove_child(production_world)
	production_world.free()
	game.add_child(load("res://tests/fixtures/courtyard.tscn").instantiate())
	root.add_child(game)
	current_scene = game
	player = game.get_node("Player")
	await frames(45)
	check(player.is_on_floor() and absf(player.position.y-0.03)<0.06,"gravity settles capsule on floor")
	print("CAMERA_LIMIT: length=%.9f maximum=%.9f"%[player.spring_arm.get_length(),player.config.follow_distance])
	# SpringArm stores a 32-bit engine real: 5.4 reads back as 5.400000095.
	check(player.spring_arm.shape is SphereShape3D and player.spring_arm.get_length()<=player.config.follow_distance+0.000001 and player.spring_arm.get_length()>0.1,"third-person sphere sweep respects configured maximum distance")
	check(InputMap.action_get_events("sprint")[0].physical_keycode == KEY_SHIFT,"Shift physical key binding")
	check(InputMap.action_get_events("pause")[0].physical_keycode == KEY_ESCAPE,"Escape physical key binding")
	for item in [{"action":"move_forward","axis":Vector3.FORWARD},{"action":"move_back","axis":Vector3.BACK},{"action":"move_left","axis":Vector3.LEFT},{"action":"move_right","axis":Vector3.RIGHT}]:
		await place(Vector3(0,0.1,8))
		var origin := player.position
		Input.action_press(item.action)
		await frames(30)
		check((player.position-origin).dot(item.axis) > 1.5,"WASD direction: "+item.action)
	await place(Vector3(0,0.1,8))
	Input.action_press("move_forward")
	await frames(30)
	var walk_speed := Vector2(player.velocity.x,player.velocity.z).length()
	check(absf(walk_speed-5.0)<0.05,"walk reaches configured speed")
	Input.action_press("sprint")
	await frames(30)
	check(absf(Vector2(player.velocity.x,player.velocity.z).length()-8.5)<0.05,"sprint reaches configured faster speed")
	await place(Vector3(0,0.1,8))
	Input.action_press("move_forward")
	Input.action_press("move_right")
	await frames(30)
	check(absf(Vector2(player.velocity.x,player.velocity.z).length()-5.0)<0.05,"diagonal movement does not exceed speed cap")
	release_inputs()
	await frames(20)
	check(Vector2(player.velocity.x,player.velocity.z).length()<0.01,"release input brakes to rest")
	await place(Vector3(0,0.1,8))
	await frames(20)
	Input.action_press("jump")
	await frames(5)
	check(player.position.y>0.4 and player.velocity.y>0,"grounded jump rises")
	Input.action_release("jump")
	await frames(2)
	Input.action_press("jump")
	await frames(2)
	check(player.velocity.y<7.0,"airborne jump cannot reset vertical speed")
	await frames(90)
	check(player.is_on_floor() and player.position.y<0.1,"jump lands and held jump does not auto-repeat")
	await place(Vector3(0,0.1,8))
	player.rotate_camera(Vector2(200,-100000))
	check(absf(player.camera_pivot.rotation.y+200*float(root.get_node("Preferences").values.sensitivity))<0.001,"mouse horizontal rotation follows saved sensitivity")
	check(absf(player.camera_pivot.rotation.x-deg_to_rad(25))<0.001,"camera upper pitch clamp")
	player.rotate_camera(Vector2(0,100000))
	check(absf(player.camera_pivot.rotation.x-deg_to_rad(-65))<0.001,"camera lower pitch clamp")
	player.camera_pivot.rotation = Vector3(-0.28,PI/2,0)
	Input.action_press("move_forward")
	var before := player.position
	await frames(30)
	check(player.position.x<before.x-1.5,"movement follows camera yaw")
	await place(Vector3(0,0.1,-14))
	Input.action_press("move_forward")
	await frames(60)
	check(player.position.z > -16.7 and player.position.z < -16.3,"solid terrace stops player without tunneling")
	await place(Vector3(-6,0.1,12))
	Input.action_press("move_forward")
	await frames(140)
	check(player.position.y>1.8 and player.position.z<4.5,"walk climbs ramp onto terrace")
	await place(Vector3(-6,0.1,0.2))
	Input.action_press("move_forward")
	await frames(60)
	check(player.position.y>1.0 and player.position.z < -3.0,"controller climbs multiple shallow stairs")
	await place(Vector3(19,0.1,0))
	Input.action_press("move_right")
	var observed_fall := false
	var reset_observed := false
	for index in 180:
		await frames(1)
		observed_fall = observed_fall or player.position.y < -5.0
		if observed_fall and player.position.distance_to(player.spawn_position)<0.5:
			reset_observed = true
			break
	check(reset_observed,"falling off courtyard resets to spawn")
	release_inputs()
	await frames(30)
	await place(Vector3(0,0.1,-15.5))
	player.camera_pivot.rotation = Vector3(-0.28,PI,0)
	await frames(10)
	check(player.spring_arm.get_hit_length()<2.0,"spring arm shortens against solid wall")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await frames(2)
	check(paused,"physical Escape event opens pause menu")
	escape.pressed = false
	Input.parse_input_event(escape)
	await frames(1)
	escape.pressed = true
	Input.parse_input_event(escape)
	await frames(2)
	check(not paused,"physical Escape event resumes gameplay")
	escape.pressed = false
	Input.parse_input_event(escape)
	game.set_paused(true)
	check(paused and game.pause_panel.visible and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"pause releases cursor and shows menu")
	var paused_position := player.position
	Input.action_press("move_forward")
	await frames(10)
	check(player.position.is_equal_approx(paused_position),"paused gameplay cannot move")
	release_inputs()
	game.resume_button.pressed.emit()
	check(not paused and not game.pause_panel.visible and player.controls_enabled,"Resume button restores gameplay")
	game.return_to_menu()
	await frames(3)
	check(current_scene.name=="MainMenu" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"return to main menu restores visible cursor")
	current_scene.start_button.pressed.emit()
	await frames(3)
	check(current_scene.name=="Opening","Start button opens story cinematic")
	Input.action_press("interact")
	await frames(160)
	Input.action_release("interact")
	check(current_scene.name=="Game" and current_scene.has_node("Player"),"held skip transitions to playable scene")
	release_inputs()
	print("RESULT: %d checks, %d failures" % [checks,failures])
	quit(0 if failures==0 else 1)
