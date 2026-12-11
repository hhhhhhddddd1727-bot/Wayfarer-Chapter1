extends SceneTree
var deltas: Array[float] = []
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	var p: CharacterBody3D = game.get_node("Player")
	print("TERRAIN_PLAYER: ",p.position," grounded ",p.is_on_floor())
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-village.png")
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.position = Vector3(29,19,26)
	camera.look_at(Vector3(0,1,-10))
	camera.current = true
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-overview.png")
	for i in 180:
		var before := Time.get_ticks_usec()
		await process_frame
		deltas.append(float(Time.get_ticks_usec()-before)/1000.0)
	deltas.sort()
	print("RENDER: ",RenderingServer.get_current_rendering_method()," frame median ms ",deltas[90]," p95 ms ",deltas[171]," draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	game.get_node("Player/CameraPivot/SpringArm3D/Camera3D").current = true
	var esme: Node3D
	for npc in get_nodes_in_group("villagers"):
		if npc.npc_id=="esme":
			esme = npc
	p.position = esme.position+Vector3(0,0.05,1.6)
	p.velocity = Vector3.ZERO
	p.snap_camera_to_player()
	await create_timer(0.2).timeout
	game.open_dialogue(esme)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-dialogue.png")
	game.close_dialogue()
	game.open_journal()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-journal.png")
	game.close_journal()
	game.inventory.add_item("moonleaf",2)
	game.inventory.add_item("tonic",2)
	game.open_inventory()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-inventory.png")
	game.close_inventory()
	p.position = game.get_node("Courtyard").point(2,-35,0.1)
	p.snap_camera_to_player()
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-wilderness.png")
	game.set_paused(true)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-pause.png")
	game.pause_menu.show_settings()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-settings.png")
	game.pause_menu.show_controls()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-controls.png")
	game.set_paused(false)
	game.queue_free()
	await process_frame
	var menu: Node3D = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/m3-menu.png")
	quit()
