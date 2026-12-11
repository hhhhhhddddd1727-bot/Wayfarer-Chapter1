extends SceneTree
# Prepared story fixture; all puzzle operations use gameplay interaction input.
var game: Node3D
var p: CharacterBody3D
var chapter: Node3D
var camera: Camera3D
var checks := 0
var failures := 0
var native := false
var bindings: Node
var original_bindings: Dictionary
var locale: Node
var original_language: String
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	checks += 1
	print("PUZZLE: ",label," -> ",ok)
	if not ok:
		failures += 1
		push_error(label)
func frames(n: int):
	for i in n:
		await physics_frame
		await process_frame
		await create_timer(0).timeout
func press(action: String):
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
	await frames(1)
func place(at: Vector3):
	p.actions.reset()
	p.position = at+Vector3.UP*0.04
	p.velocity = Vector3.ZERO
	p.snap_camera_to_player()
	await frames(10)
func interact(id: String):
	var object: Node3D = chapter.objects[id]
	await place(object.position+Vector3(0,0,1.4))
	game.update_interaction()
	check(game.nearest_interactable==object and game.can_interact(object),"reachable input target "+id)
	await press("interact")
func capture(label: String):
	if not native: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/puzzle-"+label+".png")
func run():
	native = DisplayServer.get_name()!="headless"
	bindings = root.get_node("ControlBindings")
	original_bindings = bindings.bindings.duplicate(true)
	bindings.bindings = bindings.defaults.duplicate(true)
	bindings.apply()
	locale = root.get_node("Localisation")
	original_language = locale.language
	root.get_node("Preferences").values.language = "en"
	locale.apply_preferences()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	p = game.player
	chapter = game.chapter
	game.save_store.path = "user://test_runs/puzzle/journey.json"
	await frames(20)
	for enemy in get_nodes_in_group("enemies"): enemy.set_physics_process(false)
	for index in 6:
		var entry: Dictionary = game.quest_log.definitions[index]
		game.quest_log.completed.append(entry.id)
		game.quest_log.reward_ledger[entry.id] = entry.rewards.duplicate(true)
	game.quest_log.active_index = 6
	game.quest_log.objective_index = 0
	game.quest_log.changed.emit()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.current = native
	camera.position = game.get_node("Courtyard").point(-2,-46,7)
	camera.look_at(game.get_node("Courtyard").point(7,-53,1))
	check(chapter.puzzle.lamps.size()==6,"three distinct tablets and three progress sockets")
	check(chapter.puzzle.progress_label.text=="VOWS · 0 / 3","clear initial progress")
	check(not chapter.puzzle.hint_available,"initial clue does not reveal extra hint")
	await capture("forecourt-en")
	await interact("inscription")
	check(game.dialogue_panel.visible and game.dialogue_text.text==locale.text("puzzle.clue"),"concise actual clue opens through input")
	await capture("clue-en")
	await press("interact")
	check(not game.dialogue_panel.visible and game.quest_log.objective_index==1,"clue acknowledgement advances objective")
	await interact("star")
	check(chapter.progress.runes.is_empty() and not chapter.progress.gate,"wrong initial note safely resets")
	await interact("sun")
	check(chapter.puzzle.hint_available and "Hint available" in chapter.objects.inscription.prompt(),"second mistake exposes an optional contextual hint")
	await interact("inscription")
	await press("interact")
	check(game.dialogue_panel.visible and game.dialogue_text.text==locale.text("puzzle.hint"),"alternative hint connects symbols to gate scenes")
	await press("pause")
	check(not paused and not game.dialogue_panel.visible,"hint conversation can be left safely")
	await interact("leaf")
	check(chapter.progress.runes==["leaf"] and "1 / 3" in chapter.puzzle.progress_label.text,"correct note lights persistent partial progress")
	await interact("leaf")
	check(chapter.progress.runes==["leaf"],"accidental repeat preserves the held note")
	await place(game.get_node("Courtyard").point(3,8))
	check(game.save_game(),"partial song saves to isolated disk")
	chapter.progress.runes.clear()
	check(game.load_game() and chapter.progress.runes==["leaf"],"partial song survives reload")
	await frames(3)
	check("1 / 3" in chapter.puzzle.progress_label.text,"restored partial song restores visual sockets")
	root.get_node("Preferences").values.language = "zh_CN"
	locale.apply_preferences()
	check(chapter.puzzle.progress_label.text=="誓言 · 1 / 3" and "叶之誓" in chapter.objects.leaf.prompt(),"live Chinese puzzle labels and progress")
	await capture("forecourt-zh")
	await interact("star")
	check(chapter.progress.runes==["leaf","star"],"second vow advances to two notes")
	await interact("sun")
	check(chapter.progress.gate and chapter.gate.collision_layer==0 and is_instance_valid(chapter.opening_gate),"success opens collision and animates the visible gate")
	check(chapter.puzzle.progress_label.text=="誓言已重续" and game.quest_log.current_quest().id=="guardian","success presentation and story progression agree")
	await capture("success-zh")
	await frames(75)
	check(not is_instance_valid(chapter.opening_gate),"gate animation cleans up")
	var guardian: CharacterBody3D = chapter.guardian
	guardian.set_physics_process(false)
	await interact("sun")
	check(chapter.guardian==guardian and chapter.progress.runes.size()==3,"repeated completion cannot duplicate the guardian")
	await place(game.get_node("Courtyard").point(3,8))
	check(game.save_game() and game.load_game(),"completed puzzle persists across disk reload")
	check(chapter.progress.gate and chapter.progress.runes.size()==3 and not chapter.gate.visible,"reload retains solved gate and notes")
	root.get_node("Preferences").values.language = original_language
	locale.apply_preferences()
	bindings.bindings = original_bindings
	bindings.apply()
	game.free()
	await frames(3)
	print("PUZZLE_RESULT: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
