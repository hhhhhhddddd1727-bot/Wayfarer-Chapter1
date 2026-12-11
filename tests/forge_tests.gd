extends SceneTree
var game: Node3D
var checks := 0
var failures := 0
var prefs: Node
var locale: Node
var enemy: CharacterBody3D
var bram: Node3D
func _initialize(): call_deferred("run")
func frames(count := 3):
	for index in count:
		await physics_frame
		await process_frame
		await create_timer(0).timeout
func check(ok: bool,label: String):
	checks += 1
	print("FORGE: ",label," -> ",ok)
	if not ok: failures += 1; push_error(label)
func press(action: String):
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
	await frames(1)
func click(button: Button):
	button.grab_focus()
	await press("ui_accept")
func capture(label: String):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/forge-"+label+".png")
func bounded() -> bool:
	var box: Rect2 = game.forge_panel.get_global_rect()
	return box.position.x>=0 and box.position.y>=0 and box.end.x<=1280.5 and box.end.y<=720.5
func talk_forge():
	game.player.position = bram.position+Vector3(0,0.05,1.8)
	game.player.velocity = Vector3.ZERO
	game.player.snap_camera_to_player()
	await frames(15)
	game.open_dialogue(bram)
	var button: Button = game.dialogue_offers.get_node("OpenForgeButton")
	await click(button)
func strike_damage() -> int:
	# Controlled combat placement, unchanged starting weapon/base action stats.
	game.player.position = game.get_node("Courtyard").point(-5,-34,0.08)
	game.player.velocity = Vector3.ZERO
	game.player.actions.reset()
	game.player.stamina = game.player.combat_config.max_stamina
	game.player.visual.rotation.y = 0
	game.player.camera_pivot.rotation.y = 0
	game.player.snap_camera_to_player()
	enemy.position = game.get_node("Courtyard").point(-5,-35.8,0.08)
	enemy.health = 50
	enemy.state = "patrol"
	enemy.dead = false
	enemy.poise_damage = 0
	enemy.hit_pause = 0
	await frames(8)
	await press("attack")
	await frames(38)
	return 50-enemy.health
func run():
	prefs = root.get_node("Preferences")
	locale = root.get_node("Localisation")
	var prior: Dictionary = prefs.values.duplicate(true)
	var prior_path: String = prefs.config_path
	prefs.config_path = "user://test_runs/forge/preferences.cfg"
	prefs.values = prefs.DEFAULTS.duplicate(true)
	prefs.apply()
	locale.apply_preferences()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.save_store.path = "user://test_runs/forge/journey.json"
	await frames(20)
	for npc in get_nodes_in_group("villagers"):
		if npc.npc_id=="bram": bram = npc
	for foe in get_nodes_in_group("enemies"):
		foe.set_physics_process(false)
		if foe.persistent_id=="brambleling_0": enemy = foe
	var bag: AdventureInventory = game.inventory
	var ui: AdventureForgeUI = game.forge_view
	var original_damage := await strike_damage()
	check(original_damage==25,"ordinary starting-sword light attack deals its actual configured damage")
	await talk_forge()
	check(game.forge_panel.visible and paused and not game.dialogue_panel.visible,"real blacksmith conversation button opens the working forge modal")
	check(ui.upgrade_button.disabled and "Broken Forge" in ui.feedback.text and bounded(),"unrepaired forge explains its actual unlock quest")
	await capture("locked-en")
	var unchanged := JSON.stringify(bag.items)
	ui.upgrade()
	check(JSON.stringify(bag.items)==unchanged and bag.upgrades.traveller_sword==0,"locked upgrade attempt spends nothing")
	# Prepared unlock/resources fixture; ordinary four-side quest route separately
	# verifies obtaining the permit/materials through gameplay.
	bag.add_item("forge_permit",1)
	bag.add_item("coin",135)
	bag.add_item("iron_ore",12)
	ui.feedback_source = ""
	ui.refresh()
	check(not ui.upgrade_button.disabled and "28" in ui.next_damage.text and "2 required" in ui.costs.text,"forge previews next real damage and exact ore cost")
	await capture("ready-en")
	await click(ui.upgrade_button)
	check(bag.upgrades.traveller_sword==1 and bag.count("coin")==105 and bag.count("iron_ore")==10,"first focused upgrade charges exact resources and increases level once")
	check(ui.busy>0 and ui.illustration.remaining>0 and ui.upgrade_button.disabled,"forging animation is active and repeated clicks are blocked")
	var first_level: int = bag.upgrades.traveller_sword
	ui.upgrade()
	check(bag.upgrades.traveller_sword==first_level,"animation prevents accidental duplicate upgrade charge")
	await capture("strike-en")
	var audio := root.get_node("AudioDirector")
	check(audio.event_count.get("forge",0)>0 and audio.streams.forge.get_length()>.7,"original anvil effect is loaded and requested")
	if DisplayServer.get_name()!="headless":
		var start := Time.get_ticks_msec()
		while Time.get_ticks_msec()-start<420: await frames(1)
		var voices: Array = get_nodes_in_group("combat_sounds").filter(func(voice): return voice.stream==audio.streams.forge)
		var peak := db_to_linear(AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("SFX"),0))
		check(not voices.is_empty() and voices[0].playing and voices[0].process_mode==Node.PROCESS_MODE_ALWAYS and peak>0.0001,"native forge sound plays through the actual mixer while the world is paused")
	await frames(60)
	check(ui.busy==0 and ui.illustration.remaining==0,"short forging feedback cleans up and releases the next upgrade")
	game.close_forge()
	var improved_damage := await strike_damage()
	check(improved_damage==28 and improved_damage>original_damage,"upgraded sword increases damage in an actual gameplay-input hit")
	await talk_forge()
	await click(ui.upgrade_button)
	await frames(60)
	check(bag.upgrades.traveller_sword==2 and bag.count("coin")==60 and bag.count("iron_ore")==6,"second upgrade deducts its distinct exact costs")
	await click(ui.upgrade_button)
	await frames(60)
	check(bag.upgrades.traveller_sword==3 and bag.count("coin")==0 and bag.count("iron_ore")==0,"third upgrade reaches +3 with exact final deductions")
	check(ui.upgrade_button.disabled and "Maximum level +3" in ui.next_damage.text,"maximum progression is visible and cannot charge again")
	ui.upgrade()
	check(bag.upgrades.traveller_sword==3 and bag.count("coin")==0,"maximum-level failure leaves level and resources unchanged")
	await capture("maximum-en")
	locale.set_language("zh_CN")
	await frames()
	check("最高等级" in ui.next_damage.text and "旅行长剑" in ui.weapon_name.text and bounded(),"Chinese forge labels costs and current weapon fit their panel")
	await capture("maximum-zh")
	await press("pause")
	check(not paused and not game.forge_panel.visible and game.player.controls_enabled,"Escape safely closes forge and restores gameplay")
	await frames(10)
	check(game.save_game(),"tempered weapon and spent resources save normally")
	bag.upgrades.traveller_sword = 0
	bag.changed.emit()
	check(game.load_game() and bag.upgrades.traveller_sword==3 and is_equal_approx(game.player.weapon_multiplier,1.36),"disk reload restores upgrade level and real combat multiplier")
	bag.add_item("windward_blade",1)
	await talk_forge()
	var before: Dictionary = bag.items.duplicate(true)
	ui.upgrade()
	check(before==bag.items and bag.upgrades.windward_blade==0 and "不足" in ui.feedback.text,"insufficient-resource failure spends nothing and reports in Chinese")
	await capture("insufficient-zh")
	game.close_forge()
	game.free()
	prefs.config_path = prior_path
	prefs.values = prior
	prefs.apply()
	locale.apply_preferences()
	await frames()
	print("FORGE_RESULT: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
