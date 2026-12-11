extends SceneTree
var game: Node3D
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in n:
		await physics_frame
		await process_frame
		await create_timer(0).timeout
func check(ok: bool,label: String):
	checks += 1
	print("TEXT_PRESENTATION: ",label," -> ",ok)
	if not ok: failures += 1; push_error(label)
func capture(label: String):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/text-"+label+".png")
func press(action: String):
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
	await frames(1)
func run():
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.save_store.path = "user://test_runs/text_presentation/journey.json"
	await frames(15)
	for npc in get_nodes_in_group("villagers"):
		if npc.npc_id!="esme": continue
		game.player.position = npc.position+Vector3(0,0.05,1.5)
		game.player.velocity = Vector3.ZERO
		await frames(10)
		game.open_dialogue(npc)
	check(game.dialogue_panel.visible and game.dialogue_lines.size()==2 and game.dialogue_panel.get_global_rect().end.y<=720,"short main conversation and its buttons remain inside the viewport")
	check(game.dialogue_text.text.length()<100,"opening dialogue fits a short readable line")
	await capture("dialogue")
	var lore_button: Button = game.dialogue_offers.get_child(game.dialogue_offers.get_child_count()-1)
	check(lore_button.text=="Ask about the past","optional lore has a real conversation button")
	lore_button.grab_focus()
	await press("ui_accept")
	check(game.dialogue_panel.visible and game.dialogue_lines.size()>1 and game.talking_to==null,"focused lore button opens preserved history")
	await capture("lore")
	while game.dialogue_panel.visible: await press("interact")
	check(game.quest_log.objective_index==0,"optional lore does not grant main quest talk credit")
	check(not paused and game.player.controls_enabled,"leaving optional lore restores gameplay")
	game.refresh_quests()
	check("Treasures opened: 0 / 14" in game.journal_label.text,"journal reflects all placed treasure containers")
	game.quest_log.completed.assign(game.quest_log.main_route())
	game.quest_log.active_index = game.quest_log.definitions.size()
	game.refresh_quests()
	check(not game.objective_label.get_parent().get_parent().visible,"finished story leaves no permanent oversized objective panel")
	game.free()
	await frames(3)
	print("TEXT_PRESENTATION_RESULT: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
