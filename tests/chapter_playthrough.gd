extends SceneTree
# Gameplay-input route: no teleporting, forced quest credit, modified stats, or disabled AI.
# Scripted efficiency is not a measurement of first-time human chapter duration.
var game: Node3D
var p: CharacterBody3D
var failures := 0
var started := 0
var native := false
var folder := "user://test_runs/m5_playthrough"
var sampled_tracks: Dictionary = {}
var audio: Node
var original_preferences: Dictionary
var original_bindings: Dictionary
var original_controls_path := ""
var starting_sword := false
var guardian_captured := false
var full_content := false
var bag_used := false
var damage_before := 0
var damage_after := 0
var active_frames := 0
var visited_people: Array[String] = []
var navigating := false

func _initialize() -> void: call_deferred("run")
func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
		if is_instance_valid(game):
			if not paused: active_frames += 1
			if paused and not game.dialogue_panel.visible and not game.forge_panel.visible and not game.inventory_panel.visible and not game.journal_panel.visible and not p.dead: game.set_paused(false)
		if audio!=null: sampled_tracks[audio.current] = true
func check(ok: bool, text: String) -> void:
	print("ROUTE: ",text," -> ",ok)
	if not ok:
		failures += 1
		push_error("ROUTE FAIL: "+text)
func steer(direction: Vector3) -> void:
	var local := Basis(Vector3.UP,-p.camera_pivot.rotation.y)*direction.normalized()
	for action in ["move_left","move_right","move_forward","move_back"]: Input.action_release(action)
	if local.x>0.05: Input.action_press("move_right",local.x)
	if local.x < -0.05: Input.action_press("move_left",-local.x)
	if local.z>0.05: Input.action_press("move_back",local.z)
	if local.z < -0.05: Input.action_press("move_forward",-local.z)
func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
func walk(x: float,z: float, tolerance: float = 0.65) -> bool:
	var target := Vector3(x,0,z)
	for i in 1800:
		# Encounter collision is expected. Fight before repeatedly steering into
		# a live actor; otherwise a route bot waits thirty seconds taking hits.
		var nearby: CharacterBody3D
		var nearest := 4.6
		for enemy in get_nodes_in_group("enemies"):
			var distance: float = enemy.position.distance_to(p.position)
			if not enemy.dead and enemy.state in ["pursuit","windup","active","recover"] and distance<nearest:
				nearby = enemy
				nearest = distance
		if nearby!=null:
			if not await fight(nearby): return false
			if navigating: return true # Replan from the actual post-combat position.
		var delta := (target-p.position)*Vector3(1,0,1)
		if delta.length()<tolerance:
			steer(Vector3.ZERO)
			await frames(8)
			return true
		if p.dead: break
		steer(delta)
		await frames(1)
	steer(Vector3.ZERO)
	for collision_index in p.get_slide_collision_count():
		var collision := p.get_slide_collision(collision_index)
		var body := collision.get_collider() as Node3D
		if body!=null: print("ROUTE BLOCKER: ",body.get_path()," at ",body.global_position," groups ",body.get_groups())
	check(false,"walk to %.1f,%.1f stopped at %s health=%d paused=%s state=%s" % [x,z,str(p.position),p.health,paused,p.actions.state])
	return false
func capture(name: String) -> void:
	if not native: return
	# A paused, unchanged Compatibility viewport can skip new draws. Explicitly
	# render this real viewport instead of waiting indefinitely for a draw signal.
	await create_timer(0,true).timeout
	RenderingServer.force_draw(false)
	var directory := OS.get_environment("WAYFARER_QA_CAPTURE_DIR")
	if directory.is_empty(): directory = "res://test-artifacts"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var result := root.get_texture().get_image().save_png(directory.path_join("m5-"+name+".png"))
	print("ROUTE_CAPTURE: ",name," result=",result)
	if result!=OK: check(false,"native viewport screenshot writes successfully")
func talk(id: String) -> void:
	if not id in visited_people: visited_people.append(id)
	var npc: Node3D
	for person in get_nodes_in_group("villagers"):
		if person.npc_id==id: npc = person
	if id=="rowan":
		# Rowan is behind Moonleaf Cottage. The eastern path goes around its
		# solid walls instead of steering directly through the building.
		await walk(6,-13)
		await walk(6,-24)
		await walk(3,-26)
		await walk(-3,-23.5)
		game.update_interaction()
		await press("interact")
		check(game.dialogue_panel.visible and game.talking_to==npc,"interact with Rowan via cottage path")
		while game.dialogue_panel.visible: await press("interact")
		return
	if npc.position.z < -70:
		await walk(npc.position.x,npc.position.z+1.5)
		game.update_interaction()
		await press("interact")
		check(game.dialogue_panel.visible,"interact with "+id)
		while game.dialogue_panel.visible: await press("interact")
		return
	if p.position.z < -18:
		await walk(5,-24)
		await walk(4,-13)
	await walk(0,maxf(-13,p.position.z))
	await walk(0,npc.position.z+1.5)
	await walk(npc.position.x,npc.position.z+1.5)
	game.update_interaction()
	await press("interact")
	check(game.dialogue_panel.visible and game.talking_to==npc,"interact with "+id)
	while game.dialogue_panel.visible:
		await frames(20 if native else 1)
		await press("interact")
	await walk(0,npc.position.z+1.5)
func object(id: String) -> void:
	var item: Node3D = game.chapter.objects[id] if game.chapter.objects.has(id) else game.expedition.objects[id]
	if id=="leaf":
		# Approach around the visible tablet rather than steering through its body.
		await walk(6.3,-48.5)
		await walk(6.3,-45.6)
	await walk(item.position.x,item.position.z+1.4)
	game.update_interaction()
	await press("interact")
	while game.dialogue_panel.visible:
		await capture("clue-"+id)
		await frames(25 if native else 1)
		await press("interact")
	print("ROUTE OBJECT: ",id," quest ",game.quest_log.dialogue_key())

func fight_id(id: String) -> bool:
	for enemy in get_nodes_in_group("enemies"):
		if enemy.persistent_id==id: return await fight(enemy)
	return id in game.defeated_ids
func fight(enemy: CharacterBody3D) -> bool:
	print("ROUTE FIGHT: ",enemy.enemy_type)
	p.targeting.target = enemy
	for i in 18000:
		if not is_instance_valid(enemy) or enemy.dead:
			steer(Vector3.ZERO)
			p.targeting.clear()
			await frames(40)
			if full_content and not bag_used and p.health<100 and game.inventory.count("tonic")>0: await use_satchel()
			return true
		if p.dead: break
		var offset := (enemy.position-p.position)*Vector3(1,0,1)
		var distance := offset.length()
		var direction := offset.normalized()
		if full_content and distance<1.9 and p.actions.state=="move" and ((damage_before==0 and game.inventory.upgrades.windward_blade==0 and p.weapon_multiplier>1.0) or (damage_after==0 and game.inventory.upgrades.windward_blade>0)):
			steer(Vector3.ZERO)
			var old_health: int = enemy.health
			await press("attack")
			await frames(55)
			var result: int = old_health-enemy.health
			var expected := roundi(p.combat_config.light_attacks[0].damage*p.weapon_multiplier)
			check(result==expected,"ordinary light hit matches real equipped upgrade damage")
			if game.inventory.upgrades.windward_blade==0: damage_before = result
			else: damage_after = result
			# A vulnerable commitment against live AI provides real lost health
			# for the subsequent satchel-use check; no health or AI state injection.
			if not bag_used and p.health==100: await frames(75)
			continue
		if native and enemy.enemy_type=="warden" and enemy.state=="windup" and not guardian_captured:
			guardian_captured = true
			await capture("guardian-pattern")
		if p.actions.state=="move":
			if p.health<=60 and game.inventory.count("tonic")>0 and distance>4.6:
				steer(Vector3.ZERO)
				await press("heal")
			elif p.health<=40 and game.inventory.count("tonic")>0:
				steer(-direction)
			elif enemy.state=="windup":
				if enemy.state_clock<0.19 and distance<float(enemy.attack_data.range)+0.3 and p.stamina>=22:
					steer(direction.cross(Vector3.UP))
					await press("dodge")
				else: steer(-direction if enemy.enemy_type=="warden" and enemy.attack_kind=="heavy" else Vector3.ZERO)
			elif enemy.state=="active": steer(-direction)
			elif distance>2.0: steer(direction)
			elif p.stamina>=32 and (enemy.state in ["recover","stagger"] or enemy.enemy_type!="warden"):
				steer(Vector3.ZERO)
				await press("heavy_attack")
			else: steer(Vector3.ZERO)
		await frames(1)
	steer(Vector3.ZERO)
	check(false,"survive encounter with "+enemy.enemy_type)
	return false
func run() -> void:
	started = Time.get_ticks_msec()
	if DisplayServer.get_name()!="headless":
		auto_accept_quit = false
		root.close_requested.connect(func():
			print("ROUTE_ABORT: native window close request; process_frames=",Engine.get_process_frames())
			quit(3))
	full_content = "--all-content" in OS.get_cmdline_user_args()
	starting_sword = "--starting-sword" in OS.get_cmdline_user_args()
	if starting_sword: folder = "user://test_runs/m5_starting_sword"
	if full_content: folder = "user://test_runs/m5_all_content"
	native = DisplayServer.get_name()!="headless"
	audio = root.get_node("AudioDirector")
	var preferences := root.get_node("Preferences")
	original_preferences = preferences.values.duplicate(true)
	preferences.values = preferences.DEFAULTS.duplicate(true)
	preferences.apply()
	var controls := root.get_node("ControlBindings")
	original_bindings = controls.bindings.duplicate(true)
	original_controls_path = controls.config_path
	controls.config_path = folder+"/controls.json"
	controls.reset_defaults()
	var menu: Node3D = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await frames(120)
	await capture("menu")
	await click(menu.start_button)
	check(current_scene.name=="Opening","focused main-menu New Game button starts the real cinematic")
	# New Game now plays the opening. Exercise its real held-skip input rather
	# than assuming the first scene transition is already gameplay.
	for i in 35:
		await physics_frame
		await process_frame
	Input.action_press("interact")
	while current_scene.name=="Opening":
		await physics_frame
		await process_frame
	Input.action_release("interact")
	game = current_scene
	p = game.player
	game.save_store.path = folder+"/journey.json"
	await frames(40)
	await capture("village-signs")
	for id in ["esme","bram","mira","esme"]: await talk(id)
	if full_content:
		await accept_optional("herbalist_remedy")
		await accept_optional("missing_hunter")
		await talk("kira")
		await talk("renn")
		await rest_at("village")
	await walk(0,-14)
	await walk(3,-25)
	for i in 3:
		var enemy: CharacterBody3D = get_nodes_in_group("enemies")[0]
		if not await fight(enemy):
			await finish()
			return
	for item in get_nodes_in_group("pickups"):
		if not is_instance_valid(item) or item.item_id!="moonleaf": continue
		await walk(item.position.x,item.position.z+0.8)
		game.update_interaction()
		await press("interact")
		await frames(3)
	await walk(3,-25)
	await talk("mira")
	await walk(3,-27)
	await walk(0,-50)
	await walk(3,-27)
	await talk("bram")
	await talk("bram")
	if full_content: await accept_optional("broken_forge")
	await walk(3,-24)
	if full_content: await rest_at("forest")
	await walk(-7,-29)
	await object("camp")
	await object("supply_cache")
	await object("memorial")
	if not starting_sword: await object("smith_cache")
	await walk(-7,-29)
	await walk(3,-24)
	await talk("mira")
	# New valley investigations use movement, actual interactions and unchanged
	# combat stats/AI. No teleports, event credit or puzzle-state assignments.
	await talk("rowan")
	await walk(3,-48)
	await walk(-4,-55)
	await walk(0,-68)
	await walk(-3,-77)
	if not await fight_id("valley_0"):
		await finish()
		return
	if full_content: await explore_river()
	await walk(1,-91)
	if not await fight_id("valley_1"):
		await finish()
		return
	await walk(4,-90)
	await walk(-8,-90)
	await walk(-8,-94)
	await object("tower_log")
	await walk(-13,-106)
	for turn in 2: await object("beacon_0")
	await walk(-13,-116)
	await travel(5,-116)
	if not await fight_id("tower_0"):
		await finish()
		return
	for turn in 2: await object("beacon_1")
	for turn in 2: await object("beacon_2")
	await walk(4,-97)
	await walk(-4,-93)
	await walk(-4,-106)
	await object("tower_signal")
	check(game.quest_log.current_quest().id=="forgotten_seal","walked ramp and restored signal complete Watchtower")
	await capture("watchtower-signal")
	await walk(-4,-92)
	await walk(8,-92)
	await walk(8,-105.5)
	await walk(4,-105.5)
	await talk("nell")
	if full_content: await accept_optional("lost_relic")
	await walk(-17,-111)
	await walk(-23,-115)
	for id in ["hunter_0","hunter_1"]:
		if not await fight_id(id):
			await finish()
			return
	if full_content: await explore_hunter_glade()
	await walk(-23,-123)
	await walk(-30,-132)
	if not await fight_id("cave_0"):
		await finish()
		return
	await walk(-30,-138)
	await object("seal_clue")
	if not await fight_id("cave_1"):
		await finish()
		return
	for i in 3:
		for turn in i+1: await object("season_%d" % i)
	await object("oath")
	await capture("seal-cave")
	if full_content: await gather_forge_supplies()
	for at in [Vector2(-30,-137),Vector2(-23,-123),Vector2(-17,-111),Vector2(-13,-116),Vector2(-13,-96),Vector2(-3,-84),Vector2(0,-68),Vector2(-4,-55),Vector2(3,-48),Vector2(3,-25)]:
		await walk(at.x,at.y)
	await talk("mira")
	if full_content:
		await talk("tamsin")
		await talk("bram")
		await temper_weapon()
	await walk(3,-27)
	await walk(7,-50)
	await object("inscription")
	for id in ["leaf","star","sun"]: await object(id)
	await walk(10.6,-55)
	await walk(10.6,-52.5)
	await walk(8,-52.5)
	game.update_interaction()
	await press("interact")
	check(game.active_checkpoint=="shrine","activate pre-guardian checkpoint")
	await capture("shrine-gate")
	await walk(10,-52)
	await walk(16,-52)
	await capture("guardian")
	if starting_sword: check(p.weapon_multiplier==1.0 and p.weapon_poise_bonus==0.0,"guardian uses starting sword and original player stats")
	if not await fight(game.chapter.guardian):
		await finish()
		return
	await object("heart")
	await capture("windheart")
	await object("shortcut")
	await walk(29,-40)
	await walk(7,-37)
	await walk(3,-25)
	await talk("bram")
	await talk("esme")
	check(game.quest_log.completed.size()==9,"complete all nine main quests using gameplay route")
	await capture("chapter-complete")
	await walk(0,8)
	check(game.save_game(),"save end-to-end journey")
	check(game.load_game() and game.chapter.progress.boss_dead,"reload completed route")
	if full_content:
		check(game.quest_log.side_states.size()==4 and game.quest_log.side_states.values().all(func(state): return state.completed),"all four optional quests completed through ordinary acceptance collection combat and conversations")
		check(game.chapter.progress.treasures.size()+game.expedition.progress.opened.size()==14,"all fourteen real reward chests reached and opened")
		check(visited_people.size()==10,"all ten village and wilderness NPCs reached and interacted with")
		check(game.activated_checkpoints.size()==5,"all five placed waystones reached and used")
		check(bag_used,"actual picked-up tonic consumed through the inventory UI")
		check(damage_after>damage_before and game.inventory.upgrades.windward_blade==3,"real resource upgrades improve actual light hits and survive end-of-chapter reload")
	check(sampled_tracks.has_all(["menu","village","wilderness","combat","boss"]),"route selected all five background tracks")
	await finish()

func click(button: Button) -> void:
	button.grab_focus()
	await press("ui_accept")
	await frames(2)

func person(id: String) -> Node3D:
	for npc in get_nodes_in_group("villagers"):
		if npc.npc_id==id: return npc
	return null

func accept_optional(id: String) -> void:
	var entry: Dictionary = game.quest_log.side_definition(id)
	await talk(entry.giver)
	var npc := person(entry.giver)
	await walk(npc.position.x,npc.position.z+1.5)
	game.update_interaction()
	await press("interact")
	var offer: Button
	for button in game.dialogue_offers.get_children():
		if button.get_meta("side_id","")==id: offer = button
	check(offer!=null,"reachable conversation offers "+id)
	if offer!=null: await click(offer)
	check(game.quest_log.side_states.has(id),"focused acceptance starts "+id)

func travel(x: float,z: float) -> bool:
	# Navigation knowledge chooses waypoints; every segment still uses movement
	# input, real collisions and live enemy encounters. No relocation or credit.
	var nav: ForestNavigation = get_first_node_in_group("forest_navigation")
	var target: Vector3 = game.get_node("Courtyard").point(x,z,0.7)
	navigating = true
	for step in 1200:
		if Vector2(x-p.position.x,z-p.position.z).length()<0.65:
			navigating = false
			return true
		var route := nav.route(p.position+Vector3.UP*0.7,target)
		var waypoint := target
		for at in route:
			if Vector2(at.x-p.position.x,at.z-p.position.z).length()>0.4:
				waypoint = at
				break
		if not await walk(waypoint.x,waypoint.z,0.25):
			navigating = false
			return false
	navigating = false
	check(false,"navigation reached its bounded step limit")
	return false

func explore_object(id: String) -> void:
	var item: Node3D = game.chapter.objects[id] if game.chapter.objects.has(id) else game.expedition.objects[id]
	if await travel(item.position.x,item.position.z+1.4): await object(id)

func pickup(id: String) -> void:
	var found: Node3D
	for item in get_nodes_in_group("pickups"):
		if item.persistent_id==id: found = item
	check(found!=null,"placed collectible exists: "+id)
	if found==null: return
	if not await travel(found.position.x,found.position.z+1.0): return
	var item_id: String = found.item_id
	var old: int = game.inventory.count(item_id)
	game.update_interaction()
	await press("interact")
	await frames(3)
	check(game.inventory.count(item_id)==old+1,"ordinary pickup grants "+id)

func rest_at(id: String) -> void:
	for marker in get_nodes_in_group("checkpoints"):
		if marker.checkpoint_id!=id: continue
		if p.position.z<-23 and marker.position.z<-23: await travel(marker.position.x,marker.position.z+1.5)
		else: await walk(marker.position.x,marker.position.z+1.5)
		game.update_interaction()
		await press("interact")
		check(game.active_checkpoint==id,"ordinary input activates "+id+" waystone")
		return

func explore_river() -> void:
	for id in ["valley_supply","arch_cache","hunter_tracks","watch_cache"]: await explore_object(id)
	for index in 4: await pickup("river_bloom_"+str(index))
	# Walk the actual ramps and bridge rather than cross the water as a shortcut.
	await travel(16,-92)
	await walk(31,-92)
	await talk("oren")
	await explore_object("bridge_cache")
	await travel(31,-92)
	await walk(16,-92)
	await rest_at("valley")

func explore_hunter_glade() -> void:
	await explore_object("hunter_camp")
	await talk("lark")
	for id in ["hunter_cache","relic_rubbing","relic_pool","relic_cache","grove_cache"]: await explore_object(id)
	for index in 3: await pickup("ambercap_"+str(index))
	await talk("nell")
	check(game.quest_log.side_states.lost_relic.completed,"moon clues reliquary and Nell complete the actual Lost Relic")
	await travel(-23,-123)

func gather_forge_supplies() -> void:
	for index in 3: await pickup("iron_ore_"+str(index))
	# Open every remaining placed reward cache; choose a nearby destination first.
	var pending: Array = []
	for entry in AdventureContent.data().objects:
		if entry.kind=="treasure" and not entry.id in game.expedition.progress.opened: pending.append(entry)
	while not pending.is_empty():
		pending.sort_custom(func(a,b): return Vector2(a.at[0]-p.position.x,a.at[1]-p.position.z).length()<Vector2(b.at[0]-p.position.x,b.at[1]-p.position.z).length())
		await explore_object(pending.pop_front().id)
	await rest_at("cave")
	await travel(-30,-137)

func use_satchel() -> void:
	steer(Vector3.ZERO)
	await frames(30)
	await press("inventory")
	check(game.inventory_panel.visible,"real inventory binding opens during the chapter route")
	var ui: AdventureSatchel = game.inventory_view
	await click(ui.item_buttons.tonic)
	var old_health: int = p.health
	var old_count: int = game.inventory.count("tonic")
	await capture("ordinary-satchel")
	await click(ui.use_button)
	await frames(65)
	check(p.health>old_health and game.inventory.count("tonic")==old_count-1,"inventory consumes a collected tonic and heals real combat damage")
	bag_used = p.health>old_health

func temper_weapon() -> void:
	check(game.inventory.count("forge_permit")==1,"ordinary Broken Forge delivery unlocks tempering")
	var npc := person("bram")
	await walk(npc.position.x,npc.position.z+1.5)
	game.update_interaction()
	await press("interact")
	await click(game.dialogue_offers.get_node("OpenForgeButton"))
	var old_coins: int = game.inventory.count("coin")
	var old_ore: int = game.inventory.count("iron_ore")
	for level in 3:
		await click(game.forge_view.upgrade_button)
		await frames(60)
	check(game.inventory.upgrades.windward_blade==3 and game.inventory.count("coin")==old_coins-135 and game.inventory.count("iron_ore")==old_ore-12,"real collected resources pay for all three upgrades exactly")
	await capture("ordinary-forge")
	await press("pause")
	await press("inventory")
	var ui: AdventureSatchel = game.inventory_view
	await click(ui.item_buttons.windward_blade)
	await click(ui.equip_button)
	check(game.inventory.equipment.weapon=="traveller_sword","ordinary satchel Unequip changes the real weapon")
	await click(ui.equip_button)
	check(game.inventory.equipment.weapon=="windward_blade" and p.weapon_multiplier>1.6,"ordinary Equip restores the upgraded weapon's real stats")
	await press("pause")
	await walk(0,8)
	check(game.save_game() and game.load_game() and game.inventory.upgrades.windward_blade==3,"mid-chapter disk save restores earned upgrades and completed optional quests")
func finish() -> void:
	root.get_node("Preferences").values = original_preferences
	root.get_node("Preferences").apply()
	var controls := root.get_node("ControlBindings")
	controls.bindings = original_bindings
	controls.config_path = original_controls_path
	controls.apply()
	print("PLAYTHROUGH_RESULT: failures=%d wall_seconds=%.1f health=%d starting_sword=%s" % [failures,(Time.get_ticks_msec()-started)/1000.0,p.health,str(starting_sword)])
	print("ROUTE_TIMING: simulated_active_seconds=%.1f full_content=%s (scripted known route; not first-time human duration)"%[active_frames/60.0,str(full_content)])
	if full_content: print("ROUTE_DAMAGE: before=%d after=%d"%[damage_before,damage_after])
	print("ROUTE_FRAMES: process=%d physics=%d"%[Engine.get_process_frames(),Engine.get_physics_frames()])
	quit(0 if failures==0 else 1)
