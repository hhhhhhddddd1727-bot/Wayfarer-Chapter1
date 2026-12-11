extends SceneTree
var game: Node3D
var player: CharacterBody3D
var preferences: Node
var checks := 0
var failures := 0
var folder := "user://test_runs/m3_"+str(Time.get_ticks_usec())

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: "+label)
	else:
		print("PASS: "+label)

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
	await frames(1)

func new_game() -> void:
	paused = false
	if is_instance_valid(game):
		game.free()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	player = game.player
	game.save_store.path = folder+"/journey.json"
	await frames(15)

func place(x: float, z: float) -> void:
	player.position = game.get_node("Courtyard").point(x,z,0.04)
	player.velocity = Vector3.ZERO
	player.snap_camera_to_player()
	await frames(8)

func talk(id: String) -> void:
	for npc in get_nodes_in_group("villagers"):
		if npc.npc_id==id:
			await place(npc.position.x,npc.position.z+1.6)
			game.open_dialogue(npc)
			var safety := 0
			while game.dialogue_panel.visible and safety<8:
				game.advance_dialogue()
				safety += 1
			return

func text_of(node: Node) -> String:
	var result: String = node.text if node is Label else ""
	for child in node.get_children():
		result += text_of(child)
	return result

func write_file(path: String, text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func run() -> void:
	var fixture_controls := root.get_node("ControlBindings")
	fixture_controls.bindings = fixture_controls.defaults.duplicate(true)
	fixture_controls.apply()
	preferences = root.get_node("Preferences")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var original_preferences: Dictionary = preferences.values.duplicate()
	var original_path: String = preferences.config_path
	preferences.config_path = folder+"/preferences.cfg"
	preferences.values = preferences.DEFAULTS.duplicate()
	await new_game()
	check(game.get_tree().get_nodes_in_group("checkpoints").size()==5,"five reusable visible checkpoints cover village and valley")
	check(not "WASD Move" in text_of(game.hud),"permanent bottom controls removed")
	await key(KEY_ESCAPE)
	check(paused and game.pause_panel.visible and not player.controls_enabled,"ESC opens pause menu")
	check(game.pause_menu.buttons.size()==7,"all seven pause actions available")
	var enemy: CharacterBody3D = get_nodes_in_group("enemies")[0]
	var enemy_at := enemy.position
	var player_at := player.position
	var cooldown: float = enemy.attack_cooldown
	Input.action_press("move_forward")
	await frames(50)
	Input.action_release("move_forward")
	check(player.position.is_equal_approx(player_at) and enemy.position.is_equal_approx(enemy_at),"player and enemies freeze while paused")
	check(enemy.attack_cooldown==cooldown and not player.attack(),"paused combat timers and attacks freeze")
	game.pause_menu.buttons["Settings"].pressed.emit()
	check(game.pause_menu.page=="settings","Settings button opens submenu")
	preferences.set_value("sensitivity",0.0034)
	preferences.set_value("master",0.42)
	preferences.set_value("music",0.31)
	preferences.set_value("sfx",0.23)
	preferences.set_value("fullscreen",true)
	preferences.set_value("resolution",Vector2i(1600,900))
	preferences.set_value("quality","Low")
	check(is_equal_approx(player.config.mouse_sensitivity,0.0034),"sensitivity applies to existing player")
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master")),linear_to_db(0.42)),"master volume applies")
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")),linear_to_db(0.31)),"music volume applies to music bus")
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")),linear_to_db(0.23)),"sound volume applies")
	check(not game.get_node("Courtyard").environment.ssao_enabled,"Low quality disables costly ambient occlusion")
	var reloaded: Node = load("res://scripts/preferences.gd").new()
	reloaded.config_path = preferences.config_path
	reloaded.load_preferences()
	check(reloaded.values==preferences.values,"all settings survive fresh settings instance")
	reloaded.free()
	await key(KEY_ESCAPE)
	check(paused and game.pause_menu.page=="main","ESC from Settings returns to pause")
	game.pause_menu.buttons["Controls"].pressed.emit()
	check(game.pause_menu.page=="controls" and "Left mouse" in text_of(game.pause_menu),"Controls page reads attack mapping")
	check(game.pause_menu.binding("interact")=="E" and game.pause_menu.binding("inventory")=="I","controls use current InputMap")
	await key(KEY_ESCAPE)
	game.pause_menu.buttons["Return to Main Menu"].pressed.emit()
	check(game.pause_menu.page=="confirm" and paused,"unsaved menu return requests confirmation")
	await key(KEY_ESCAPE)
	check(game.pause_menu.page=="main" and paused,"ESC cancels confirmation safely")
	game.pause_menu.buttons["Quit Game"].pressed.emit()
	check(game.pause_menu.page=="confirm","unsaved quit requests confirmation")
	game.pause_menu.buttons["Go Back"].pressed.emit()
	await key(KEY_ESCAPE)
	check(not paused and player.controls_enabled,"second ESC resumes")
	check(not game.load_game(),"missing save handled without replacing scene")
	check(not game.save_store.last_message.is_empty(),"missing-save feedback is visible data")
	# Ordered dialogue and real pickups establish a partial adventure to persist.
	await talk("esme")
	await talk("bram")
	await talk("mira")
	await talk("esme")
	for i in 2:
		var pickup: Area3D = get_nodes_in_group("pickups")[0]
		await place(pickup.position.x,pickup.position.z+0.7)
		pickup.interact(game)
		await frames(2)
	check(game.quest_log.active_index==1 and game.quest_log.quantity==2,"partial gathering progression established")
	enemy = get_nodes_in_group("enemies")[0]
	enemy.take_damage(50)
	await frames(30)
	enemy = get_nodes_in_group("enemies")[0]
	enemy.take_damage(25)
	await place(0,10)
	player.health = 73
	player.visual.rotation.y = 0.8
	player.camera_pivot.rotation = Vector3(0.15,0.5,0)
	player.health_changed.emit(73,100)
	var expected: Dictionary = game.snapshot()
	game.set_paused(true)
	game.pause_menu.buttons["Save Game"].pressed.emit()
	check(FileAccess.file_exists(game.save_store.path) and game.save_store.last_message=="Journey saved.","Save button writes verified save")
	check(not game.has_unsaved_progress(),"successful save clears unsaved status")
	game.set_paused(false)
	await new_game()
	check(game.load_game(),"save loads into a fresh game scene")
	check(player.health==73 and player.position.distance_to(AdventureSessionState.to_vector(expected.position))<0.01,"player health and position restored")
	check(is_equal_approx(player.visual.rotation.y,0.8) and is_equal_approx(player.camera_pivot.rotation.y,0.5),"orientation and camera restored")
	check(game.inventory.count("moonleaf")==2 and game.inventory.count("coin")==12,"inventory and rewards restored")
	check(game.quest_log.active_index==1 and game.quest_log.objective_index==0 and game.quest_log.quantity==2,"quest and objective state restored")
	check(game.quest_log.completed==["welcome"] and game.quest_log.reward_ledger.has("welcome"),"completion and reward ledger restored")
	check(get_nodes_in_group("pickups").size()==AdventureContent.data().pickups.size()-2 and game.collected_ids.size()==2,"unique pickups stay collected")
	check(get_nodes_in_group("enemies").size()==AdventureContent.data().enemies.size()-1 and game.defeated_ids.size()==1,"defeated enemy stays defeated")
	check(get_nodes_in_group("enemies")[0].health==25,"living enemy health restored")
	var coins: int = game.inventory.count("coin")
	game.quest_log.record_event("talk","esme")
	check(game.inventory.count("coin")==coins,"loaded completed quest cannot reward again")
	await frames(10)
	game.inventory.add_item("coin",1)
	check(game.save_game() and FileAccess.file_exists(game.save_store.path+".bak"),"second save atomically preserves valid backup")
	write_file(game.save_store.path,"{broken")
	check(game.load_game() and game.inventory.count("coin")==12,"corrupt latest save recovers prior valid state")
	var good_path: String = game.save_store.path
	game.save_store.path = folder+"/bad-state.json"
	var invalid: Dictionary = game.snapshot()
	invalid.health = -1
	game.save_store.write(invalid)
	var before := JSON.stringify(game.snapshot())
	check(not game.load_game() and before==JSON.stringify(game.snapshot()),"invalid health leaves current state unchanged")
	invalid = game.snapshot()
	invalid.position = [-11,0,-4]
	game.save_store.write(invalid)
	check(not game.load_game(),"load rejects a position inside a house")
	var old := AdventureSaveStore.new()
	old.path = folder+"/old-version.json"
	write_file(old.path,JSON.stringify({"version":0,"payload":"{}","checksum":"bad"}))
	check(old.read_latest().is_empty(),"older incompatible save rejected safely")
	game.save_store.path = good_path
	# Checkpoint activation uses the actual interaction and autosaves.
	var marker: Node3D
	for item in get_nodes_in_group("checkpoints"):
		if item.checkpoint_id=="forest":
			marker = item
	await place(marker.position.x,marker.position.z+1.8)
	game.update_interaction()
	await key(KEY_E)
	check(game.active_checkpoint=="forest" and "forest" in game.activated_checkpoints,"E activates forest checkpoint")
	check(game.save_store.last_message=="Journey saved.","checkpoint autosaves safe progress")
	var respawn: Vector3 = player.spawn_position
	player.invulnerability = 0
	player.take_damage(100)
	check(player.dead and not game.save_game(),"dead players cannot overwrite a save")
	game.retry_after_death()
	await frames(10)
	check(player.position.distance_to(respawn)<0.08 and player.health==100,"death respawns at latest checkpoint with full health")
	check(game.inventory.count("moonleaf")==2 and game.quest_log.active_index==1,"checkpoint recovery keeps progression")
	check(game.load_game() and game.active_checkpoint=="forest","checkpoint persists through load")
	await frames(10)
	player.attack_cooldown = 0
	player.attack()
	game.set_paused(true)
	var windup: float = player.attack_windup
	await frames(40)
	check(player.attack_windup==windup,"player attack windup freezes during pause")
	check(not game.save_game(),"unfinished attack cannot be saved")
	game.set_paused(false)
	await frames(40)
	# Actual collision wall must stop both directions of combat damage.
	enemy = get_nodes_in_group("enemies")[0]
	enemy.set_physics_process(false)
	enemy.health = 50
	enemy.position = game.get_node("Courtyard").point(15,-40)
	await place(15,-38.4)
	player.visual.rotation.y = 0
	var wall := VillageGeo.box(game,game.get_node("Courtyard").point(15,-39.2,1),Vector3(1.8,2,0.18),Color.GRAY,true,"test")
	await frames(3)
	player.attack_cooldown = 0
	check(player.attack(),"wall test starts melee")
	await frames(20)
	check(enemy.health==50,"sword cannot hit through solid wall")
	enemy.state = "windup"
	enemy.state_clock = 0.20
	enemy.attack_forward = (player.position-enemy.position).normalized()
	player.invulnerability = 0
	var hp: int = player.health
	enemy.set_physics_process(true)
	await frames(25)
	check(player.health==hp,"enemy cannot strike through solid wall")
	enemy.set_physics_process(false)
	wall.free()
	await frames(2)
	player.attack_cooldown = 0
	player.visual.rotation.y = 0
	player.attack()
	await frames(20)
	check(enemy.health==25,"unobstructed timed melee hits")
	player.resolve_melee_hit()
	check(enemy.health==25,"one swing cannot repeat its damage")
	player.invulnerability = 0
	player.take_damage(12)
	check(game.damage_time>0 and player.health==hp-12,"player damage triggers visible feedback")
	enemy.take_damage(25)
	await frames(30)
	# Complete, save and reload the chapter; final rewards must remain unique.
	var remaining: Area3D = get_nodes_in_group("pickups")[0]
	await place(remaining.position.x,remaining.position.z+0.7)
	remaining.interact(game)
	await frames(2)
	await talk("mira")
	await place(0,-52)
	await frames(8)
	await talk("bram")
	check(game.quest_log.completed.size()==3,"three quests still complete after save/load and combat")
	await place(0,10)
	check(game.save_game(),"completed chapter saves")
	await new_game()
	check(game.load_game() and game.quest_log.completed.size()==3,"completed quests survive fresh-scene load")
	var seal: int = game.inventory.count("windward_seal")
	game.quest_log.record_event("talk","bram")
	check(seal==1 and game.inventory.count("windward_seal")==1,"final reward is not duplicated after loading")
	preferences.values = original_preferences
	preferences.config_path = original_path
	preferences.apply()
	print("MILESTONE3_RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
