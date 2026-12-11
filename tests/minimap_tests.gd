extends SceneTree
var game: Node3D
var checks := 0
var failures := 0
var prefs: Node
var locale: Node
func _initialize(): call_deferred("run")
func frames(count := 4):
	for index in count:
		await physics_frame
		await process_frame
		await create_timer(0).timeout
func check(ok: bool, message: String):
	checks += 1
	print("MINIMAP: ",message," -> ",ok)
	if not ok: failures += 1; push_error(message)
func capture(name: String):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/map-"+name+".png")
func press(action: String):
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
	await frames(1)
func ids(kind := "") -> Array:
	return game.minimap.markers.filter(func(entry): return kind.is_empty() or entry.kind==kind).map(func(entry): return entry.id)
func run():
	prefs = root.get_node("Preferences")
	locale = root.get_node("Localisation")
	var prior: Dictionary = prefs.values.duplicate(true)
	var prior_path: String = prefs.config_path
	prefs.config_path = "user://test_runs/minimap/preferences.cfg"
	prefs.values = prefs.DEFAULTS.duplicate(true)
	prefs.apply()
	locale.apply_preferences()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.save_store.path = "user://test_runs/minimap/journey.json"
	await frames(15)
	game.player.snap_camera_to_player()
	await frames(30)
	var map: AdventureMinimap = game.minimap
	check(map.visible and map.canvas.size.x>0,"minimap appears in gameplay with a real drawing surface")
	check(map.world_to_map(map.player_at()).distance_to(map.canvas.size*0.5)<0.01,"actual player position maps precisely to center")
	var north := map.world_to_map(map.player_at()+Vector2(0,-10))
	check(north.y<map.canvas.size.y*0.5 and is_equal_approx(north.x,map.canvas.size.x*0.5),"world negative Z points north in north-up mode")
	check("village" in ids("landmark") and not "glade" in ids("landmark") and not "hunter" in ids("landmark"),"undiscovered landmarks and hidden camp stay hidden")
	check("main:esme" in ids("objective") and "bram" in ids("forge"),"current quest giver and village forge have actual-coordinate markers")
	var esme_marker: Dictionary = map.markers.filter(func(entry): return entry.id=="main:esme")[0]
	var esme: Node3D = get_nodes_in_group("villagers").filter(func(npc): return npc.npc_id=="esme")[0]
	check(esme_marker.at==Vector2(esme.global_position.x,esme.global_position.z),"NPC marker uses placed actor coordinates")
	check(game.get_node("Courtyard").routes().size()==14 and map.terrain.size()<600,"all real paths are shared and terrain sampling stays bounded")
	await capture("village-en")
	prefs.set_value("minimap_rotate",true)
	game.player.camera_pivot.rotation.y = PI/2
	map.refresh()
	var camera_forward := map.world_to_map(map.player_at()+Vector2(-10,0))
	check(camera_forward.y<map.canvas.size.y*0.5 and absf(camera_forward.x-map.canvas.size.x*0.5)<0.01,"camera-up rotates actual forward direction to screen north")
	check(is_equal_approx(map.map_angle(),PI/2),"map orientation follows actual camera yaw")
	await capture("camera-up-en")
	prefs.set_value("minimap_size",280.0)
	await frames()
	check(map.canvas.size.x>=259 and map.get_global_rect().end.x<=1280.5 and map.get_global_rect().end.y<=720.5,"larger map remains inside gameplay viewport")
	prefs.set_value("minimap_visible",false)
	check(not map.visible,"hide setting removes the map")
	prefs.load_preferences()
	check(prefs.values.minimap_rotate and not prefs.values.minimap_visible and is_equal_approx(prefs.values.minimap_size,280),"map hide size and rotation persist through isolated reload")
	prefs.set_value("minimap_visible",true)
	prefs.set_value("minimap_size",220.0)
	prefs.set_value("minimap_rotate",false)
	game.quest_log.completed.append("welcome")
	game.quest_log.active_index = 1
	game.refresh_quests()
	map.refresh()
	check("main:moonleaf_0" in ids("objective") and not "main:esme" in ids("objective"),"objective markers advance to actual collectible positions")
	game.player.position = game.get_node("Courtyard").point(13,-92,0.1)
	game.player.camera_pivot.rotation.y = 0
	game.player.snap_camera_to_player()
	await frames(30)
	map.refresh()
	check("river" in ids("landmark") and map.title.text=="Silverrun","discovering the real river reveals its map identity")
	check(game.get_node("Courtyard").has_node("Silverrun"),"mapped river is backed by actual water geometry")
	game.quest_log.accept_side("herbalist_remedy")
	game.refresh_quests()
	map.refresh()
	check("side:river_bloom_2" in ids("objective"),"accepted herbalist quest marks actual bank ingredients")
	await press("interact")
	check(game.inventory.count("river_bloom")==1 and game.quest_log.side_states.herbalist_remedy.quantity==1,"real riverbank interaction picks up healing ingredient and updates its quest")
	await capture("river-en")
	locale.set_language("zh_CN")
	await frames()
	check(map.title.text=="银流溪" and locale.text("map.north")=="北" and locale.text("W")=="W","localized map labels preserve physical keyboard letter identities")
	await capture("river-zh")
	game.quest_log.completed.append("echoes")
	game.quest_log.accept_side("lost_relic")
	map.add_object_marker("relic_cache","side","Hidden relic")
	check(not "side:relic_cache" in ids("objective"),"unread secret-pool clue does not reveal the reliquary")
	game.expedition.progress.notes.append("relic_pool")
	map.add_object_marker("relic_cache","side","Hidden relic")
	check("side:relic_cache" in ids("objective"),"acknowledged environmental clue permits relic guidance")
	game.player.position = game.get_node("Courtyard").point(-4,-109,0.1)
	game.player.snap_camera_to_player()
	await frames(30)
	map.refresh()
	check("tower" in ids("landmark") and "nell" in ids("npc"),"tower discovery reveals scholar and reachable landmark")
	await capture("tower-zh")
	game.set_paused(true)
	check(not map.is_visible_in_tree(),"pause and modal overlays hide the gameplay map")
	game.free()
	prefs.config_path = prior_path
	prefs.values = prior
	prefs.apply()
	locale.apply_preferences()
	await frames()
	print("MINIMAP_RESULT: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
