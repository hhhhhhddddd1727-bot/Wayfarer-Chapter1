extends SceneTree
var game: Node3D
var player: CharacterBody3D
var world: Node3D
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: "+label)
	else:
		print("PASS: "+label)

func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func bounds(body: Node3D) -> AABB:
	var source := body.get_parent() as MeshInstance3D
	return source.global_transform*source.mesh.get_aabb()

func blocking(body: Node3D, mode: String, category: String) -> void:
	# Isolate this production collider from nearby doors/rails/overlapping cliffs,
	# retaining the actual terrain. Otherwise a neighbour can stop the test early.
	for other in get_nodes_in_group("environment_solids"):
		other.collision_layer = 1 if other==body else 0
	for other in get_nodes_in_group("villagers")+get_nodes_in_group("enemies"):
		other.collision_layer = 0
	await frames(2)
	var box := bounds(body)
	var toward := Vector3(0,0,-1)
	if category=="cliff":
		toward = Vector3(signf(box.get_center().x),0,0)
	if mode=="diagonal":
		toward = (toward+Vector3(0.4,0,0.25)).normalized()
	var extent := absf(toward.x)*box.size.x*0.5+absf(toward.z)*box.size.z*0.5
	var start := box.get_center()-toward*(extent+0.9)
	player.position = world.point(start.x,start.z,0.05)
	player.velocity = Vector3.ZERO
	player.camera_pivot.rotation = Vector3(-0.28,atan2(-toward.x,-toward.z),0)
	player.snap_camera_to_player()
	await frames(6)
	Input.action_press("move_forward")
	if mode=="sprint":
		Input.action_press("sprint")
	if mode=="jump":
		Input.action_press("jump")
	var hit := false
	for i in 140:
		await frames(1)
		for contact in player.get_slide_collision_count():
			if player.get_slide_collision(contact).get_collider()==body:
				hit = true
	Input.action_release("move_forward")
	Input.action_release("sprint")
	Input.action_release("jump")
	check(hit,category+" actual blocking / "+mode)
	if not hit:
		print("DETAIL ",category," bounds ",box," start ",start," end ",player.position)
	await frames(4)
	for other in get_nodes_in_group("environment_solids"):
		other.collision_layer = 1
	for person in get_nodes_in_group("villagers"):
		person.collision_layer = 1
	for foe in get_nodes_in_group("enemies"):
		foe.collision_layer = 4

func run() -> void:
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	player = game.player
	world = game.get_node("Courtyard")
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	await frames(15)
	check(player.collision_mask==5,"player sees world and enemy layers")
	check(player.spring_arm.collision_mask==1,"camera sees solid environment")
	for category in ["house","door","fence","barrel","crate","tree","rock","cliff","prop","roof"]:
		var candidates: Array[Node] = []
		for candidate in get_nodes_in_group("solid_"+category):
			var aabb := bounds(candidate)
			# Keep the original high-rock controller fixture. Some small new
			# valley stones are intentionally climbable on sloping terrain.
			if category=="rock" and aabb.get_center().z < -65: continue
			if category in ["rock","cliff"] and aabb.position.y>world.height_at(aabb.get_center().x,aabb.get_center().z)+0.5:
				continue
			candidates.append(candidate)
		check(candidates.size()>=2,category+" has multiple collision examples")
		for index in mini(2,candidates.size()):
			var body: StaticBody3D = candidates[index]
			check(body.collision_layer==1 and body.collision_mask==6,category+" physics layer/mask")
			if category=="roof":
				continue
			await blocking(body,"walk",category)
			await blocking(body,"sprint",category)
			if category in ["house","cliff"]:
				await blocking(body,"diagonal",category)
				await blocking(body,"jump",category)
	for body in get_nodes_in_group("environment_solids"):
		body.collision_layer = 1
	for person in get_nodes_in_group("villagers"):
		person.collision_layer = 1
	for enemy in get_nodes_in_group("enemies"):
		enemy.collision_layer = 4
	await frames(2)
	var house: StaticBody3D = get_nodes_in_group("solid_house")[0]
	var aabb := bounds(house)
	player.position = world.point(aabb.get_center().x,aabb.end.z+0.8,0.02)
	player.camera_pivot.rotation = Vector3(0,PI,0)
	player.snap_camera_to_player()
	await frames(6)
	check(player.spring_arm.get_hit_length()<2.0,"camera shortens at actual village house")
	# Validate placement on both positive and negative cells and rolling slopes.
	for at in [Vector2(20.7,-40.3),Vector2(-27.2,-35.8),Vector2(35.1,13.7),Vector2(-22.5,22.1)]:
		var point: Vector3 = world.point(at.x,at.y)
		var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*10,point-Vector3.UP*5,1)
		var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
		check(not hit.is_empty() and absf(hit.position.y-point.y)<0.01,"triangle-exact terrain height "+str(at))
	var root_asset := Node3D.new()
	world.add_child(root_asset)
	root_asset.position = world.point(25,28)
	root_asset.rotation.y = 0.7
	root_asset.scale = Vector3(1.8,1.3,0.7)
	var source := VillageGeo.box(root_asset,Vector3(0,1,0),Vector3(2,2,2),Color.GRAY,true,"test")
	var body: StaticBody3D = source.get_child(0)
	var shape := body.get_child(0).shape as BoxShape3D
	check(body.global_position.is_equal_approx(source.global_position),"scaled/rotated collision position matches visual")
	check(shape.size.is_equal_approx(Vector3(3.6,2.6,1.4)),"nonuniform asset scale baked into shape")
	await frames(3)
	await blocking(body,"diagonal","test")
	for obstacle in get_nodes_in_group("environment_solids"):
		obstacle.collision_layer = 1
	for person in get_nodes_in_group("villagers"):
		person.collision_layer = 1
	for foe in get_nodes_in_group("enemies"):
		foe.collision_layer = 4
	var npc: StaticBody3D = get_nodes_in_group("villagers")[0]
	player.position = npc.position+Vector3(0,0.03,1.0)
	player.camera_pivot.rotation.y = 0
	player.velocity = Vector3.ZERO
	await frames(4)
	Input.action_press("move_forward")
	await frames(20)
	Input.action_release("move_forward")
	check(player.position.z>npc.position.z+0.55,"NPC blocks player")
	var enemy: CharacterBody3D = get_nodes_in_group("enemies")[0]
	player.position = enemy.position+Vector3(0,0.03,1.2)
	player.velocity = Vector3.ZERO
	await frames(4)
	Input.action_press("move_forward")
	await frames(20)
	Input.action_release("move_forward")
	check(player.position.z>enemy.position.z+0.65,"enemy blocks player")
	print("COLLISION_RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
