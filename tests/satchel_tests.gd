extends SceneTree
var game: Node3D
var checks := 0
var failures := 0
var prefs: Node
var locale: Node
var bindings: Node
func _initialize(): call_deferred("run")
func frames(count := 3):
	for index in count:
		await physics_frame
		await process_frame
		await create_timer(0).timeout
func check(ok: bool, label: String):
	checks += 1
	print("SATCHEL: ",label," -> ",ok)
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
func key(code: int):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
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
	root.get_texture().get_image().save_png("res://test-artifacts/satchel-"+label+".png")
func bounded() -> bool:
	var box: Rect2 = game.inventory_panel.get_global_rect()
	return box.position.x>=0 and box.position.y>=0 and box.end.x<=1280.5 and box.end.y<=720.5
func write_envelope(path: String, version: int, state: Dictionary):
	var payload := JSON.stringify(state)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":version,"payload":payload,"checksum":payload.sha256_text()}))
	file.close()
func run():
	prefs = root.get_node("Preferences")
	locale = root.get_node("Localisation")
	bindings = root.get_node("ControlBindings")
	var prior_preferences: Dictionary = prefs.values.duplicate(true)
	var prior_path: String = prefs.config_path
	var prior_bindings: Dictionary = bindings.bindings.duplicate(true)
	prefs.config_path = "user://test_runs/satchel/preferences.cfg"
	prefs.values = prefs.DEFAULTS.duplicate(true)
	prefs.apply()
	locale.apply_preferences()
	bindings.bindings = bindings.defaults.duplicate(true)
	bindings.apply()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.save_store.path = "user://test_runs/satchel/journey.json"
	if DisplayServer.get_name()!="headless": root.grab_focus()
	await frames(20)
	game.set_paused(false)
	game.player.snap_camera_to_player()
	var bag: AdventureInventory = game.inventory
	var view: AdventureSatchel = game.inventory_view
	check(bag.count("traveller_sword")==1 and bag.equipment.weapon=="traveller_sword","starting sword is a real owned equipped item")
	# Prepared item fixture supplies every icon/category; gameplay pickups have
	# separate ordinary input and riverbank tests.
	for id in bag.definitions:
		if id!="traveller_sword": bag.add_item(id,3 if id=="tonic" else 50 if id=="coin" else 1)
	await key(KEY_I)
	check(game.inventory_panel.visible and paused and not game.player.controls_enabled,"actual inventory key opens the satchel and pauses gameplay")
	await frames()
	check(view.item_buttons.size()==15 and bounded(),"all fifteen defined items have visible icon cards inside the viewport")
	await click(view.item_buttons.windward_blade)
	check(view.selected=="windward_blade" and "20%" in view.description.text and "30" in view.stats.text,"focused item card opens real description and damage details")
	await capture("all-en")
	await click(view.category_buttons.equipment)
	check(view.item_buttons.size()==3 and view.item_buttons.has("traveller_sword"),"equipment filter contains the two weapons and badge")
	await click(view.item_buttons.windward_blade)
	await click(view.equip_button)
	check(bag.equipment.weapon=="traveller_sword" and is_equal_approx(game.player.weapon_multiplier,1.0),"real Unequip button restores starting-sword combat stats")
	bag.add_item("iron_ore",1)
	check(bag.equipment.weapon=="traveller_sword","unrelated pickups preserve deliberate equipment choice")
	await click(view.equip_button)
	check(bag.equipment.weapon=="windward_blade" and is_equal_approx(game.player.weapon_multiplier,1.2) and game.player.weapon_poise_bonus==10,"real Equip button restores Windward damage and stagger bonuses")
	await click(view.item_buttons.wayfarer_badge)
	game.player.stamina = 118
	await click(view.equip_button)
	check(bag.equipment.badge=="" and game.player.combat_config.max_stamina==100 and game.player.stamina<=100,"unequipping badge removes its bonus and safely clamps stamina")
	await capture("equipment-en")
	await click(view.equip_button)
	check(bag.equipment.badge=="wayfarer_badge" and game.player.combat_config.max_stamina==120,"badge equip button restores its actual stamina capacity")
	await click(view.category_buttons.consumable)
	await click(view.item_buttons.tonic)
	check(view.use_button.disabled and "full" in view.feedback.text,"full-health tonic is disabled with a clear reason")
	game.player.health = 55
	view.refresh()
	await frames()
	check(not view.use_button.disabled,"tonic Use button becomes functional with missing health")
	await capture("consumable-en")
	await click(view.use_button)
	check(not paused and not game.inventory_panel.visible and game.player.actions.state=="heal","Use closes the bag and starts real interruptible drinking")
	await frames(60)
	check(game.player.health==95 and bag.count("tonic")==2,"completed drinking heals forty and consumes exactly one tonic")
	await key(KEY_I)
	await click(view.category_buttons.material)
	check(view.item_buttons.size()==1 and view.selected=="iron_ore" and "Quantity: 2" in view.quantity_label.text,"material category and quantity refresh after pickups")
	await click(view.category_buttons.quest)
	check(view.item_buttons.has("windward_seal") and view.item_buttons.has("oath_fragment") and view.use_button.disabled,"quest/key items are readable and cannot be consumed accidentally")
	await click(view.category_buttons.all)
	locale.set_language("zh_CN")
	await frames()
	await click(view.item_buttons.windward_blade)
	check(view.selected_name.text=="迎风之刃" and "轻击伤害" in view.stats.text and bounded(),"Chinese inventory name stats and layout render correctly")
	await capture("all-zh")
	await click(view.category_buttons.consumable)
	await frames()
	await capture("consumable-zh")
	await key(KEY_ESCAPE)
	check(not paused and game.player.controls_enabled and not game.inventory_panel.visible,"Escape safely closes the translated satchel")
	await frames(5)
	check(game.save_game(),"equipment and remaining consumables can be saved at a safe position")
	bag.unequip("windward_blade")
	bag.unequip("wayfarer_badge")
	bag.remove_item("tonic",1)
	check(game.load_game() and bag.equipment.weapon=="windward_blade" and bag.equipment.badge=="wayfarer_badge" and bag.count("tonic")==2,"version-five disk load restores actual selected equipment and item counts")
	var state: Dictionary = game.snapshot()
	check(AdventureSessionState.valid(state,game),"new equipment schema validates the restored journey")
	var invalid := state.duplicate(true)
	invalid.equipment.weapon = "missing_weapon"
	check(not AdventureSessionState.valid(invalid,game),"unknown equipped weapon is rejected")
	invalid = state.duplicate(true)
	invalid.upgrades.windward_blade = 4
	check(not AdventureSessionState.valid(invalid,game),"unsupported upgrade level is rejected")
	var old := state.duplicate(true)
	old.erase("equipment")
	old.erase("upgrades")
	old.inventory.erase("traveller_sword")
	write_envelope("user://test_runs/satchel/v4.json",4,old)
	var migrated: Dictionary = game.save_store.decode("user://test_runs/satchel/v4.json")
	check(AdventureSessionState.valid(migrated,game) and migrated.equipment.weapon=="windward_blade" and migrated.inventory.traveller_sword==1,"old version-four bag migrates without losing its active weapon or story")
	check(not bag.remove_item("traveller_sword",1),"reliable fallback sword cannot disappear")
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F
	bindings.bindings.inventory = [bindings.encode(event)]
	bindings.apply()
	await key(KEY_F)
	check(game.inventory_panel.visible,"remapped inventory key opens the same real interface")
	await key(KEY_ESCAPE)
	game.free()
	prefs.config_path = prior_path
	prefs.values = prior_preferences
	prefs.apply()
	locale.apply_preferences()
	bindings.bindings = prior_bindings
	bindings.apply()
	await frames()
	print("SATCHEL_RESULT: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
