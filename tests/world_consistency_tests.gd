extends SceneTree
# Focused world fixture. Ordinary full-content route proves travel separately.
var game: Node3D
var failures := 0
var checks := 0
func _initialize(): call_deferred("run")
func frames(count: int):
	for index in count:
		await physics_frame
		await process_frame
		await create_timer(0).timeout
func check(ok: bool, text: String):
	checks += 1
	print("WORLD: ",text," -> ",ok)
	if not ok: failures += 1; push_error(text)
func press():
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
func capture(name: String):
	if DisplayServer.get_name()=="headless": return
	var inspection: Camera3D
	if "cache" in name:
		var id := "supply_cache" if name.begins_with("supply") else "smith_cache"
		var at: Vector3 = game.chapter.objects[id].global_position
		inspection = Camera3D.new()
		game.add_child(inspection)
		inspection.position = at+Vector3(1.7,1.6,2.0)
		inspection.look_at(at+Vector3(0,0.45,0))
		inspection.make_current()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/world-"+name+".png")
	if inspection!=null:
		inspection.free()
		game.player.spring_arm.get_node("Camera3D").make_current()
func run():
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var first: Array = []
	for index in 12:
		await frames(1)
		first.append(snappedf(game.player.camera_distance,0.01))
	print("CAMERA_START: ",first)
	check(first.all(func(distance): return distance>4.5),"fresh arrival does not collapse from an uninitialized camera probe")
	await capture("arrival")
	await frames(35)
	check(game.player.camera_distance>4.5,"arrival camera has a natural third-person distance")
	var legacy: Dictionary = game.chapter.chests
	check(legacy.size()==2 and game.expedition.chests.size()==12,"all fourteen reward containers share visible hinged chests")
	for id in ["supply_cache","smith_cache"]:
		var item: Node3D = game.chapter.objects[id]
		game.player.position = item.position+Vector3(0,0.05,1.4)
		game.player.velocity = Vector3.ZERO
		game.player.snap_camera_to_player()
		await frames(35)
		game.update_interaction()
		check(game.nearest_interactable==item,"actual interaction selects "+id)
		await capture(id+"-closed")
		var previous: int = game.inventory.count("tonic")
		await press()
		await frames(30)
		var amount := 3 if id=="supply_cache" else 2
		check(game.inventory.count("tonic")==previous+amount and legacy[id].lid.rotation.x<-1.4,"opening "+id+" visibly reveals its real reward")
		await capture(id+"-open")
		await press()
		check(game.inventory.count("tonic")==previous+amount,"empty "+id+" cannot pay twice")
	var state: Dictionary = game.chapter.progress.duplicate(true)
	for id in legacy: legacy[id].set_open(false,true)
	game.chapter.restore(state)
	await frames(35)
	check(legacy.values().all(func(chest): return chest.opened and chest.lid.rotation.x<-1.4),"restored opened chests cancel stale animation and retain visible state")
	check(game.inventory.equipment.weapon=="windward_blade","hidden legacy cache still grants and equips its actual sword")
	game.free()
	await frames(2)
	print("WORLD_RESULT: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
