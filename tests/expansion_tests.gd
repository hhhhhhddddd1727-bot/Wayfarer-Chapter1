extends SceneTree
# Focused feature QA uses a four-quest story fixture and controlled positioning.
# It does not measure human playtime or replace the complete gameplay-input route.
var game: Node3D
var p: CharacterBody3D
var world: Node3D
var checks := 0
var failures := 0
var native := false
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	checks += 1
	print("EXPANSION: ",label," -> ",ok)
	if not ok:
		failures += 1
		push_error(label)
func frames(n: int):
	for i in n:
		await physics_frame
		await process_frame
func press(action: String):
	var input := InputEventAction.new()
	input.action = action
	input.pressed = true
	Input.parse_input_event(input)
	await frames(2)
	input.pressed = false
	Input.parse_input_event(input)
	await frames(2)
func place(at: Vector3):
	p.position = at+Vector3.UP*0.05
	p.velocity = Vector3.ZERO
	p.actions.reset()
	p.snap_camera_to_player()
	await frames(10)
func npc(id: String) -> Node3D:
	for actor in get_nodes_in_group("villagers"):
		if actor.npc_id==id: return actor
	return null
func talk(id: String):
	var actor := npc(id)
	await place(actor.position+Vector3(0,0,1.5))
	game.open_dialogue(actor)
	check(game.dialogue_panel.visible,"accessible conversation "+id)
	while game.dialogue_panel.visible: await press("interact")
func accept(id: String):
	var entry: Dictionary = game.quest_log.side_definition(id)
	var actor := npc(entry.giver)
	await place(actor.position+Vector3(0,0,1.5))
	game.open_dialogue(actor)
	check(game.dialogue_offers.get_child_count()>0,"optional quest acceptance presented: "+id)
	var button: Button = game.dialogue_offers.get_child(0)
	button.grab_focus()
	await press("ui_accept")
	check(game.quest_log.side_states.has(id) and not paused,"actual focused acceptance button starts independent quest: "+id)
func interact(id: String):
	var object: Node3D = game.expedition.objects[id]
	await place(object.position+Vector3(0,0,1.5))
	check(game.can_interact(object),"reachable objective "+id)
	object.interact(game)
	while game.dialogue_panel.visible: await press("interact")
func gather(item: String,n: int):
	for pickup in get_nodes_in_group("pickups"):
		if pickup.item_id!=item or n<=0: continue
		await place(pickup.position+Vector3(0,0,1.1))
		var before: int = game.inventory.count(item)
		if not game.can_interact(pickup): print("UNREACHABLE_PICKUP: ",pickup.persistent_id," at=",pickup.position," player=",p.position," floor=",p.is_on_floor())
		pickup.interact(game)
		await frames(2)
		check(game.inventory.count(item)==before+1,"physical pickup adds "+item)
		n -= 1
func finish_side(id: String):
	check(game.quest_log.side_states[id].completed,"optional quest completed: "+id)
	check(game.quest_log.reward_ledger[id]==game.quest_log.side_definition(id).rewards,"exact reward ledger: "+id)
func capture(label: String,at: Vector3,target: Vector3):
	if not native: return
	var camera := Camera3D.new()
	game.toast_time = 0
	game.interaction_label.hide()
	game.add_child(camera)
	camera.position = at
	camera.look_at(target)
	camera.current = true
	await frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/expansion-"+label+".png")
	camera.queue_free()
func run():
	native = DisplayServer.get_name()!="headless"
	var controls := root.get_node("ControlBindings")
	controls.bindings = controls.defaults.duplicate(true)
	controls.apply()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	p = game.player
	world = game.get_node("Courtyard")
	game.save_store.path = "user://test_runs/expansion_%d/journey.json" % Time.get_ticks_usec()
	await frames(30)
	check(game.quest_log.definitions.size()==9 and game.quest_log.side_definitions.size()==4,"nine main and four optional definitions")
	check(get_nodes_in_group("villagers").size()==10,"ten NPCs actually placed")
	check(world.get_node_or_null("Silverrun")!=null and world.get_node_or_null("WindwardWatchtower")!=null,"actual stream and walkable watchtower geometry")
	check(AdventureSessionState.valid(game.snapshot(),game),"fresh expanded session validates")
	# Isolate side content from main quest chronology and surrounding combat.
	for enemy in get_nodes_in_group("enemies"): enemy.set_physics_process(false)
	for i in 4:
		var entry: Dictionary = game.quest_log.definitions[i]
		game.quest_log.completed.append(entry.id)
		game.quest_log.reward_ledger[entry.id] = entry.rewards.duplicate(true)
	game.quest_log.active_index = 4
	game.quest_log.changed.emit()
	await accept("herbalist_remedy")
	await gather("river_bloom",3)
	await gather("ambercap",2)
	await talk("mira")
	finish_side("herbalist_remedy")
	check(game.inventory.count("river_bloom")==0 and game.inventory.count("ambercap")==0 and game.inventory.count("tonic")==3,"herbal delivery consumes ingredients and grants three usable tonics")
	await accept("missing_hunter")
	await interact("hunter_tracks")
	await interact("hunter_camp")
	await place(npc("lark").position+Vector3(0,0,1.5))
	game.open_dialogue(npc("lark"))
	check(not game.dialogue_panel.visible,"hunter cannot be rescued through active guards")
	for id in ["hunter_0","hunter_1"]:
		var enemy: CharacterBody3D
		for candidate in get_nodes_in_group("enemies"):
			if candidate.persistent_id==id: enemy = candidate
		await place(enemy.position+Vector3(0,0,1.7))
		p.visual.rotation.y = 0
		p.targeting.target = enemy
		for attempt in 8:
			if not is_instance_valid(enemy) or enemy.dead: break
			await press("attack")
			await frames(60)
		check(id in game.defeated_ids,"player melee defeats real hunter guard "+id)
	await talk("lark")
	await talk("tamsin")
	finish_side("missing_hunter")
	await accept("broken_forge")
	await gather("iron_ore",3)
	await interact("forge_cache")
	await talk("bram")
	finish_side("broken_forge")
	check(game.inventory.count("forge_permit")==1 and game.inventory.count("forge_core")==0,"forge repair grants unique permit and consumes core")
	await accept("lost_relic")
	await interact("relic_rubbing")
	await interact("relic_pool")
	await interact("relic_cache")
	await talk("nell")
	finish_side("lost_relic")
	var rewards: Dictionary = game.inventory.items.duplicate(true)
	await interact("relic_cache")
	check(game.inventory.items==rewards and not game.quest_log.accept_side("lost_relic"),"completed quest/cache cannot repeat rewards")
	await place(world.point(3,8))
	check(game.save_game(),"all four side quests save through real disk path: "+game.save_store.last_message)
	var snapshot: Dictionary = game.snapshot()
	check(AdventureSessionState.valid(snapshot,game),"completed sides and reward ledgers validate")
	game.quest_log.side_states.clear()
	check(game.load_game(),"reload expanded progress")
	check(game.quest_log.side_states.size()==4 and game.inventory.items==snapshot.inventory,"all four optional rewards and item counts survive reload")
	check(game.expedition.progress.opened==snapshot.expedition.opened,"treasures remain open after reload")
	# Old version-three journey at the old ending keeps its rewards and chapter.
	var legacy := snapshot.duplicate(true)
	legacy.erase("expedition")
	legacy.quests = {"active":7,"objective":0,"quantity":0,"completed":["welcome","remedy","road","echoes","bells","guardian","homecoming"],"events":{},"rewards":{}}
	for entry in game.quest_log.definitions:
		if entry.id in legacy.quests.completed: legacy.quests.rewards[entry.id] = entry.rewards.duplicate(true)
	for id in legacy.enemies.keys():
		if not id.begins_with("brambleling_"): legacy.enemies.erase(id)
	legacy.defeated = []
	legacy.collected = []
	var migrated := AdventureSessionState.migrate_v4(legacy)
	check(migrated.quests.legacy and migrated.quests.active==4,"finished legacy chapter offers new investigations without replay")
	check(migrated.inventory==legacy.inventory and migrated.chapter==legacy.chapter and migrated.quests.rewards==legacy.quests.rewards,"legacy migration preserves earned rewards and all original progression")
	check(AdventureSessionState.valid(migrated,game),"migrated old ending validates with new enemy identities")
	await capture("river",world.point(8,-84,7),world.point(26,-94,1))
	await capture("tower",world.point(-4,-87,7),world.point(-4,-109,5))
	await capture("cave",world.point(-30,-135,1.8),world.point(-30,-149,1.8))
	await capture("valley",world.point(5,-65,13),world.point(-8,-104,2))
	game.queue_free()
	await frames(3)
	print("EXPANSION_RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
