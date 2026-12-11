extends SceneTree

var game: Node3D
var p: CharacterBody3D
var chapter: AdventureChapter
var audio: Node
var checks := 0
var failures := 0
var folder := "user://test_runs/m5_%d" % Time.get_ticks_usec()

func _initialize() -> void: call_deferred("run")
func check(ok: bool, text: String) -> void:
	checks += 1
	if ok: print("PASS: "+text)
	else:
		failures += 1
		push_error("FAIL: "+text)
func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
func place(at: Vector3) -> void:
	p.position = at+Vector3.UP*0.06
	p.velocity = Vector3.ZERO
	p.actions.reset()
	p.snap_camera_to_player()
	await frames(10)
func talk(id: String) -> void:
	for person in get_nodes_in_group("villagers"):
		if person.npc_id!=id: continue
		await place(person.position+Vector3(0,0,1.6))
		game.open_dialogue(person)
		check(game.dialogue_panel.visible,"reachable NPC conversation: "+id)
		while game.dialogue_panel.visible: game.advance_dialogue()
func interact(id: String) -> void:
	var object: Node3D = chapter.objects[id] if chapter.objects.has(id) else game.expedition.objects[id]
	await place(object.position+Vector3(0,0,1.6))
	check(game.can_interact(object),"reachable chapter interaction: "+id)
	object.interact(game)
	while game.dialogue_panel.visible: game.advance_dialogue()

func run() -> void:
	audio = root.get_node("AudioDirector")
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	p = game.player
	chapter = game.chapter
	game.save_store.path = folder+"/journey.json"
	await frames(35)
	check(audio.current=="village","village selects exploration music")
	for track in audio.TRACKS:
		var stream: AudioStreamWAV = audio.streams[track]
		check(stream.data.size()>10000 and stream.get_length()>4,"real PCM music: "+track)
		if track!="victory": check(stream.loop_end>0 and stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"loop bounds: "+track)
	check(audio.music.size()==2 and audio.cue!=null,"bounded crossfade and victory voices")
	var effects: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio_effects.json"))
	check(audio.streams.size()==audio.TRACKS.size()+effects.size() and audio.streams.has("bell") and audio.streams.has("forge"),"all manifest-defined original music and effects including opening bell and forge loaded")
	var labels := get_nodes_in_group("fixed_world_text")
	check(labels.size()==11,"existing signs and new valley landmark labels classified")
	for label: Label3D in labels:
		var local := label.transform
		p.rotate_camera(Vector2(800,20))
		await frames(2)
		check(label.billboard==BaseMaterial3D.BILLBOARD_DISABLED and not label.double_sided and label.transform==local,"fixed parent-relative sign: "+label.text)
	check(get_nodes_in_group("villagers")[0].get_child(2).billboard==BaseMaterial3D.BILLBOARD_ENABLED,"intentional NPC name billboarding preserved")
	var navigation: ForestNavigation = get_first_node_in_group("forest_navigation")
	check(navigation.ready_to_route and navigation.graph.get_point_count()>300,"Godot AStar3D forest graph constructed")
	# Preserve old content; its actual pickups/combats are exercised by adventure_tests.
	for id in ["esme","bram","mira","esme"]: await talk(id)
	game.inventory.add_item("moonleaf",3)
	await talk("mira")
	game.quest_log.record_event("defeat","brambleling",2)
	game.quest_log.record_event("visit","shrine")
	await talk("bram")
	check(game.quest_log.dialogue_key()=="echoes:0","legacy three-quest conclusion opens new chapter")
	await talk("bram")
	await interact("camp")
	await interact("memorial")
	await talk("mira")
	check(game.quest_log.dialogue_key()=="watchtower:0","expedition clues unlock northern watchtower")
	await talk("rowan")
	await interact("tower_log")
	for i in 3:
		for turn in 2: await interact("beacon_%d" % i)
	await interact("tower_signal")
	check(game.quest_log.dialogue_key()=="forgotten_seal:0","physical lenses and tower signal unlock cave investigation")
	await talk("nell")
	await interact("seal_clue")
	for i in 3:
		for turn in i+1: await interact("season_%d" % i)
	await interact("oath")
	await talk("mira")
	check(game.quest_log.dialogue_key()=="bells:0","recovered oath unlocks shrine puzzle quest")
	await interact("inscription")
	await interact("star")
	check(chapter.progress.runes.is_empty() and chapter.gate.collision_layer==1,"wrong rune resets safely and gate blocks passage")
	await interact("leaf")
	await place(game.get_node("Courtyard").point(3,8))
	check(game.save_game(),"partial puzzle saves away from active enemy pursuit: "+game.save_store.last_message)
	chapter.progress.runes.clear()
	check(game.load_game() and chapter.progress.runes==["leaf"],"partial puzzle restored")
	await frames(5)
	await interact("star")
	await interact("sun")
	check(chapter.progress.gate and chapter.gate.collision_layer==0 and not chapter.gate.visible,"correct sequence opens physical gate")
	check(game.quest_log.dialogue_key()=="guardian:0" and is_instance_valid(chapter.guardian),"guardian spawns once with tracked quest")
	var boss := chapter.guardian
	boss.set_physics_process(false)
	await interact("smith_cache")
	check(p.weapon_multiplier==1.2 and p.weapon_poise_bonus==10,"optional weapon upgrade changes damage and stagger")
	var tonics: int = game.inventory.count("tonic")
	await interact("smith_cache")
	check(game.inventory.count("tonic")==tonics,"opened treasure does not duplicate loot")
	p.health = 40
	p.invulnerability = 0
	check(game.drink_tonic() and not game.drink_tonic() and p.health==40,"healing starts commitment and rejects spam")
	p.take_damage(1)
	await frames(60)
	check(p.health==39 and game.inventory.count("tonic")==tonics,"damage interrupts healing without consuming item")
	check(game.drink_tonic(),"healing can restart after interruption")
	await frames(60)
	check(p.health==79 and game.inventory.count("tonic")==tonics-1,"completed healing consumes exactly one tonic")
	await place(boss.position+Vector3(0,0,2))
	for i in 3:
		boss.attack_index = i
		boss.begin_attack()
		check(boss.attack_data==boss.PATTERNS[i] and boss.state=="windup","distinct readable boss pattern %d" % i)
		boss.attack_forward = Vector3.BACK
		p.position = boss.position+Vector3(0,0,-2)
		check(boss.clear_strike()==(i==1),"pattern %d directional versus radial hit detection" % i)
	boss.take_damage(1,110)
	check(boss.state=="stagger" and boss.health==319,"boss has a recoverable stagger opening")
	p.health = 100
	p.position = boss.position+Vector3(0,0,1.5)
	p.visual.rotation.y = 0
	p.controls_enabled = true
	var swings := 0
	while not chapter.progress.boss_dead and swings<20:
		p.stamina = 100
		p.actions.reset()
		p.position = boss.position+Vector3(0,0,1.5)
		p.visual.rotation.y = 0
		p.actions.request("heavy")
		await frames(75)
		swings += 1
	check(chapter.progress.boss_dead and game.quest_log.dialogue_key()=="guardian:1","player melee defeats guardian and advances story")
	check(audio.victory_remaining>0,"boss defeat plays victory cue")
	await interact("heart")
	check(game.inventory.count("windheart")==1 and game.quest_log.dialogue_key()=="homecoming:0","story item advances return quest")
	await interact("heart")
	check(game.inventory.count("windheart")==1,"story item cannot duplicate")
	await interact("shortcut")
	check(chapter.shortcut.collision_layer==0,"courtyard shortcut physically opens")
	await talk("bram")
	await talk("esme")
	check(game.quest_log.completed.size()==9 and game.quest_log.current_quest().is_empty(),"nine main quests reach chapter ending")
	check(game.inventory.count("wayfarer_badge")==1 and p.combat_config.max_stamina==120,"chapter reward adds twenty maximum stamina")
	await place(game.get_node("Courtyard").point(3,8))
	check(game.save_game(),"completed chapter saves")
	var completed: Dictionary = game.snapshot()
	check(AdventureSessionState.valid(completed,game),"chapter snapshot passes current save-schema validation")
	check(game.load_game(),"completed chapter reloads")
	await frames(5)
	check(chapter.progress.boss_dead and not is_instance_valid(chapter.guardian) and chapter.progress.heart and chapter.progress.shortcut,"boss remains defeated, heart and shortcut persist")
	check(game.inventory.count("wayfarer_badge")==1 and chapter.progress.treasures==["smith_cache"],"reward and treasure state survive without duplication")
	var corrupt: Dictionary = completed.duplicate(true)
	corrupt.chapter.runes = ["sun"]
	check(not AdventureSessionState.valid(corrupt,game),"invalid puzzle save rejected")
	var migrated := AdventureSessionState.migrate_chapter(completed)
	check(migrated.chapter==AdventureSessionState.default_chapter(),"legacy chapter migration provides safe default state")
	game.queue_free()
	await frames(3)
	print("MILESTONE5_RESULT: %d checks, %d failures" % [checks,failures])
	quit(0 if failures==0 else 1)
