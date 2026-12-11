extends SceneTree

var game: Node3D
var player: CharacterBody3D
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: "+description)
	else:
		failures += 1
		push_error("FAIL: "+description)

func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func place(at: Vector3) -> void:
	player.position = at+Vector3.UP*0.06
	player.velocity = Vector3.ZERO
	player.snap_camera_to_player()
	await frames(5)

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
	await frames(1)

func npc(id: String) -> Node3D:
	for person in get_nodes_in_group("villagers"):
		if person.npc_id==id:
			return person
	return null

func talk(id: String) -> void:
	var person := npc(id)
	await place(person.position+Vector3(0,0,1.6))
	game.update_interaction()
	check(game.nearest_interactable==person,"nearest interaction selects "+id)
	await key(KEY_E)
	check(game.dialogue_panel.visible and paused,"E opens multi-line dialogue with "+id)
	var safety := 0
	while game.dialogue_panel.visible and safety<8:
		await key(KEY_E)
		safety += 1
	check(not game.dialogue_panel.visible and not paused,"conversation completes and releases gameplay: "+id)

func run() -> void:
	# Exercise the documented defaults without touching the player's saved map.
	var fixture_controls := root.get_node("ControlBindings")
	fixture_controls.bindings = fixture_controls.defaults.duplicate(true)
	fixture_controls.apply()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	player = game.get_node("Player")
	await frames(30)
	check(player.is_on_floor(),"production rolling terrain supports player")
	check(get_nodes_in_group("villagers").size()==10,"ten unique villagers and valley NPCs placed")
	check(get_nodes_in_group("enemies").size()==AdventureContent.data().enemies.size(),"enemy placement matches content catalog")
	check(get_nodes_in_group("pickups").size()==AdventureContent.data().pickups.size(),"collectible placement matches catalog")
	check(game.quest_log.definitions.size()==9,"nine connected main quest definitions loaded")
	check(game.inventory.definitions.size()==15 and game.inventory.definitions.has("traveller_sword"),"expanded item catalog includes the actual starting sword")
	check(game.get_node("Courtyard").grass_count>30000,"grass is batched into dense MultiMesh vegetation")
	check(player.visual.animation_state=="idle","visible character has idle pose animation")
	Input.action_press("move_forward")
	await frames(30)
	check(player.visual.animation_state=="walk","movement selects walk animation")
	check(player.camera_follow_position.distance_to(player.position+Vector3(0,1.55,0))>0.02,"camera following is smoothed")
	Input.action_press("sprint")
	await frames(25)
	check(player.visual.animation_state=="run","sprint selects run animation")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await frames(20)
	Input.action_press("jump")
	await frames(5)
	check(player.visual.animation_state=="jump","airborne player selects jump animation")
	Input.action_release("jump")
	await frames(80)
	check(player.is_on_floor(),"animated jumping still lands in production village")
	check(not game.inventory.add_item("missing",1) and not game.inventory.add_item("coin",-1),"inventory rejects unknown/negative additions")
	check(not game.inventory.remove_item("coin",1),"inventory cannot spend absent items")
	game.open_dialogue(npc("esme"))
	check(not game.dialogue_panel.visible,"conversation rejected outside interaction range")
	# Early pickup must remain usable when the gathering quest unlocks later.
	var early: Node3D = get_nodes_in_group("pickups")[0]
	await place(early.position+Vector3(0,0,1.1))
	game.update_interaction()
	await key(KEY_E)
	check(game.inventory.count("moonleaf")==1,"physical E pickup adds an item")
	check(get_nodes_in_group("pickups").size()==AdventureContent.data().pickups.size()-1,"pickup removes itself exactly once")
	check(game.quest_log.objective_index==0,"early gathering does not skip welcome dialogue")
	await place(npc("esme").position+Vector3(0,0,1.6))
	game.open_dialogue(npc("esme"))
	check(game.dialogue_lines.size()>1,"NPC quest dialogue has multiple lines")
	check(not player.attack(),"attacks blocked during conversations")
	await key(KEY_ESCAPE)
	check(not paused and game.quest_log.objective_index==0,"leaving dialogue does not falsely complete a talk objective")
	game.quest_log.record_event("talk","bram")
	check(game.quest_log.objective_index==0,"wrong NPC does not advance ordered quest")
	await talk("esme")
	check(game.quest_log.objective_index==1,"first Esme conversation advances welcome")
	await talk("bram")
	await talk("mira")
	await talk("esme")
	check(game.quest_log.completed==["welcome"],"welcome quest completes after all four conversations")
	check(game.inventory.count("coin")==10,"welcome reward granted")
	check(game.quest_log.current_quest().id=="remedy" and game.quest_log.quantity==1,"early moonleaf credited when gathering quest unlocks")
	await key(KEY_J)
	check(game.journal_panel.visible and paused,"J opens quest journal and pauses world")
	check(game.journal_label.text.contains("COMPLETED") and game.journal_label.text.contains("TRACKED"),"journal distinguishes completed and tracked quests")
	await key(KEY_ESCAPE)
	check(not game.journal_panel.visible and not paused,"Escape closes journal")
	for i in 2:
		var pickup: Node3D = get_nodes_in_group("pickups")[0]
		await place(pickup.position+Vector3(0,0,1.1))
		pickup.interact(game)
		await frames(2)
	check(game.inventory.count("moonleaf")==3 and game.quest_log.objective().kind=="talk","three actual pickups unlock delivery objective")
	await talk("mira")
	check(game.quest_log.completed==["welcome","remedy"],"Mira delivery completes second quest")
	check(game.inventory.count("moonleaf")==0,"delivered moonleaf is consumed")
	check(game.inventory.count("tonic")==2 and game.inventory.count("coin")==25,"second quest rewards reach inventory")
	await key(KEY_I)
	check(game.inventory_panel.visible and game.inventory_label.text.contains("Healing tonic"),"I opens inventory with item names and descriptions")
	await key(KEY_I)
	check(not paused and not game.inventory_panel.visible,"I closes inventory")
	check(not game.drink_tonic() and game.inventory.count("tonic")==2,"full health does not waste healing items")
	player.invulnerability = 0
	player.take_damage(30)
	check(player.health==70,"damage reduces health")
	check(not player.take_damage(30) and player.health==70,"brief invulnerability prevents duplicate damage")
	await key(KEY_H)
	await frames(60)
	check(player.health==100 and game.inventory.count("tonic")==1,"H consumes tonic and heals to cap")
	var enemies := get_nodes_in_group("enemies")
	var enemy: CharacterBody3D = enemies[0]
	# Isolate awareness behavior from the preceding long pickup/dialogue route.
	enemy.position = enemy.home
	enemy.state = "patrol"
	enemy.velocity = Vector3.ZERO
	await place(game.get_node("Courtyard").point(-8,-26))
	await frames(30)
	check(enemy.state=="patrol","enemy patrols when player outside awareness radius")
	await place(enemy.position+Vector3(0,0,5))
	await frames(10)
	check(enemy.state=="pursuit","enemy pursues nearby forest player")
	await place(enemy.position+Vector3(0,0,1.2))
	player.invulnerability = 0
	await frames(45)
	check(player.health<100,"enemy windup resolves melee damage")
	await place(Vector3(0,0,10))
	await frames(10)
	check(enemy.state=="return" or enemy.state=="patrol","enemy stops pursuing into village")
	player.respawn()
	for isolated in enemies:
		isolated.set_physics_process(false)
		isolated.position = isolated.home
	for i in 2:
		enemy = enemies[i]
		enemy.set_physics_process(false)
		enemy.position = game.get_node("Courtyard").point(3,-35-i*5,0.2)
		await place(enemy.position+Vector3(0,0,1.3))
		player.visual.rotation.y = 0
		player.attack_cooldown = 0
		check(player.attack(),"player begins melee attack")
		await frames(2)
		check(player.visual.animation_state=="attack","melee selects attack animation")
		check(not player.attack(),"attack cooldown rejects repeated swings")
		await frames(15)
		check(enemy.health==25,"timed melee hit damages enemy")
		await frames(24)
		player.attack()
		await frames(15)
		check(enemy.dead and enemy.health==0,"second melee hit kills enemy")
		var kills: int = int(game.quest_log.event_totals.get("defeat:brambleling",0))
		enemy.take_damage(100)
		check(int(game.quest_log.event_totals.get("defeat:brambleling",0))==kills,"dead enemy cannot grant duplicate kill credit")
		await frames(30)
	check(game.quest_log.objective().kind=="visit","two actual kills unlock shrine visit")
	await place(game.get_node("Courtyard").point(0,-51))
	await frames(5)
	check(game.quest_log.objective().kind=="talk" and game.quest_log.objective().target=="bram","real Area3D entry records shrine visit")
	await talk("bram")
	check(game.quest_log.completed.size()==3 and game.quest_log.current_quest().id=="echoes","all three quests complete sequentially")
	check(game.inventory.count("windward_seal")==1 and game.inventory.count("coin")==59,"final reward plus kill coins accounted for")
	game.quest_log.record_event("talk","bram")
	check(game.inventory.count("windward_seal")==1,"completed quest cannot reward twice")
	player.invulnerability = 0
	player.take_damage(100)
	check(player.dead and game.death_panel.visible and paused,"player death opens recovery screen")
	game.retry_after_death()
	check(not player.dead and player.health==100 and not paused,"recovery restores playable character")
	check(game.quest_log.completed.size()==3 and game.inventory.count("windward_seal")==1,"death recovery preserves current-session quests and bag")
	await frames(40)
	check(player.is_on_floor(),"respawn settles safely on village ground")
	print("ADVENTURE_RESULT: %d checks, %d failures" % [checks,failures])
	quit(0 if failures==0 else 1)
