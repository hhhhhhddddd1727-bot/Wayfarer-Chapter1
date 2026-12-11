extends SceneTree

var game: Node3D
var p: CharacterBody3D
var enemy: CharacterBody3D
var checks := 0
var failures := 0
var deltas: Array[float] = []
var bindings: Node
var original_preferences: Dictionary
var original_map: Dictionary
var original_path: String
var folder := "user://test_runs/m4_native_%d" % Time.get_ticks_usec()
var suffix := ""

func _initialize() -> void:
	call_deferred("run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("FAIL: "+message)
	else:
		print("PASS: "+message)
func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
func mouse(button: int) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
func capture(label: String) -> void:
	await create_timer(0,true).timeout
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://test-artifacts/m4-"+label+suffix+".png")
func reset_forest() -> void:
	p.actions.reset()
	p.targeting.clear()
	p.stamina = 100
	p.position = game.get_node("Courtyard").point(0,-34,0.04)
	p.velocity = Vector3.ZERO
	p.visual.rotation.y = 0
	p.camera_pivot.rotation = Vector3(-0.22,0,0)
	p.snap_camera_to_player()
	enemy.position = p.position+Vector3(0,0,-2.0)
	enemy.health = 50
	enemy.dead = false
	enemy.state = "patrol"
	enemy.hit_pause = 0
	await frames(10)

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	suffix = "-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
	var preferences := root.get_node("Preferences")
	original_preferences = preferences.values.duplicate(true)
	preferences.values = preferences.DEFAULTS.duplicate(true)
	preferences.apply()
	bindings = root.get_node("ControlBindings")
	original_map = bindings.bindings.duplicate(true)
	original_path = bindings.config_path
	bindings.config_path = folder+"/controls.json"
	bindings.reset_defaults()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	p = game.player
	game.save_store.path = folder+"/journey.json"
	root.grab_focus()
	await frames(35)
	game.set_paused(false)
	check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"native exploration captures mouse")
	await capture("village")
	for foe in get_nodes_in_group("enemies"):
		foe.set_physics_process(false)
		if foe.enemy_type=="brambleling": enemy = foe
	await reset_forest()
	await key(KEY_Q)
	await frames(15)
	check(p.targeting.target==enemy and game.target_bar.visible,"native Q locks enemy and shows target health")
	await capture("lock")
	Input.action_press("move_right")
	await frames(12)
	bindings.release_actions()
	check(p.targeting.target==enemy and p.visual.locked,"native locked strafe retains target")
	await reset_forest()
	await key(KEY_Q)
	await mouse(MOUSE_BUTTON_RIGHT)
	check(p.actions.kind=="heavy","native right mouse starts heavy attack")
	while p.actions.phase()=="startup":
		await frames(1)
	await frames(5)
	check(game.vfx.arc.visible and game.vfx.trail.visible,"native active heavy swing renders trail and arc")
	check(enemy.health==5 and enemy.state=="stagger","native heavy attack damages and staggers target")
	check(get_nodes_in_group("combat_sounds").size()>0,"native impact audio voices play on SFX bus")
	await frames(4)
	await capture("heavy")
	await frames(70)
	check(get_nodes_in_group("combat_sounds").is_empty(),"native audio voices clean up after playback")
	await reset_forest()
	await key(KEY_Q)
	await key(KEY_ALT)
	await frames(9)
	check(p.actions.state=="dodge" and p.visual.action_pose=="dodge","native Alt drives visible articulated roll")
	await capture("dodge")
	await frames(40)
	# Continuous real action recording. Enemy health is raised only for this QA fixture.
	await reset_forest()
	enemy.health = 250
	enemy.max_health = 250
	await key(KEY_Q)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-artifacts/m4-frames"+suffix))
	for i in 360:
		if i in [5,28,62,145]:
			await mouse(MOUSE_BUTTON_LEFT)
		if i==106:
			await key(KEY_ALT)
		if i==204:
			await mouse(MOUSE_BUTTON_RIGHT)
		if i==288:
			enemy.begin_attack(true)
			enemy.set_physics_process(true)
		var before := Time.get_ticks_usec()
		await physics_frame
		await process_frame
		if i%6==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://test-artifacts/m4-frames"+suffix+"/%04d.png" % i)
		else:
			deltas.append(float(Time.get_ticks_usec()-before)/1000)
	check(game.vfx.get_child_count()==15 and game.vfx.live_count()<=12,"native combat stays within bounded effects pool")
	deltas.sort()
	print("NATIVE_RENDER: ",RenderingServer.get_current_rendering_method()," physics/render wait median ms ",deltas[deltas.size()/2]," p95 ",deltas[int(deltas.size()*0.95)]," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	enemy.set_physics_process(false)
	await frames(100)
	p.actions.reset()
	await key(KEY_ESCAPE)
	check(paused and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"native Escape pauses and releases cursor")
	await capture("pause")
	game.pause_menu.show_settings()
	await capture("settings")
	game.pause_menu.buttons.Controls.pressed.emit()
	game.pause_menu.buttons.Keybindings.pressed.emit()
	await capture("keybindings")
	check(game.pause_menu.panel.get_global_rect().end.y<=720 and game.pause_menu.panel.get_global_rect().position.y>=0,"native keybindings fit 1280 by 720 viewport")
	game.pause_menu.begin_rebind("dodge")
	await key(KEY_F)
	check(bindings.binding_text("dodge")=="F" and paused and p.actions.state=="move","native paused capture remaps without executing action")
	await capture("remapped")
	game.pause_menu.begin_rebind("interact")
	await key(KEY_F)
	check(game.pause_menu.page=="binding_conflict","native duplicate input displays conflict warning")
	await capture("conflict")
	game.pause_menu.buttons.Cancel.pressed.emit()
	bindings.load_bindings()
	check(bindings.binding_text("dodge")=="F","native custom keyboard mapping reloads from disk")
	game.pause_menu.show_main()
	await key(KEY_ESCAPE)
	check(not paused and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"native resume restores mouse capture after rebinding")
	await key(KEY_ALT)
	check(p.actions.state=="move","native original dodge binding stops triggering")
	await key(KEY_F)
	check(p.actions.state=="dodge","native new key triggers actual roll")
	await frames(70)
	check(game.vfx.live_count()==0,"native effects expire after action")
	preferences.values = original_preferences
	preferences.apply()
	bindings.config_path = original_path
	bindings.bindings = original_map
	bindings.apply()
	bindings.capture_action = ""
	bindings.held_capture = {}
	game.free()
	await frames(5)
	print("NATIVE_COMBAT_RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
