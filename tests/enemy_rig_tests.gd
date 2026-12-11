extends SceneTree
# Controlled arena QA: imported poses plus real unchanged movement/damage/death.
# This fixture does not substitute for the ordinary chapter gameplay route.
var game: Node3D
var checks := 0
var failures := 0
var native := false
var camera: Camera3D
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in n:
		await physics_frame
		await process_frame
func check(ok: bool,label: String):
	checks += 1
	print("ENEMY_RIG: ",label," -> ",ok)
	if not ok:
		failures += 1
		push_error(label)
func capture(enemy: CharacterBody3D,role: String):
	if not native: return
	camera.global_position = enemy.global_position+Vector3(-3.7,2.5,-5.3)
	camera.look_at(enemy.global_position+Vector3.UP*(1.5 if enemy.enemy_type=="warden" else 1.0))
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/enemy-"+enemy.enemy_type+"-"+role+".png")
func run():
	native = DisplayServer.get_name()!="headless"
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.save_store.path = "user://test_runs/enemy_rig/journey.json"
	await frames(25)
	var p: CharacterBody3D = game.player
	var world: Node3D = game.get_node("Courtyard")
	camera = Camera3D.new()
	game.add_child(camera)
	camera.current = native
	camera.fov = 50
	game.chapter.progress.gate = true
	game.chapter.spawn_guardian()
	await frames(2)
	var selected: Dictionary = {}
	for actor in get_nodes_in_group("enemies"):
		actor.set_physics_process(false)
		if not selected.has(actor.enemy_type): selected[actor.enemy_type] = actor
	check(selected.size()==4,"three distinct regular types and guardian actually spawned")
	for type in ["brambleling","corrupted","sentinel","warden"]:
		var enemy: CharacterBody3D = selected[type]
		enemy.position = world.point(-5,-52,0.02)
		enemy.home = enemy.position
		enemy.visual.rotation = Vector3.ZERO
		p.position = world.point(-1,-51,0.02)
		p.health = 100
		p.dead = false
		p.actions.reset()
		p.velocity = Vector3.ZERO
		await frames(15)
		var rig: MonsterRig = enemy.rig
		check(rig.skeleton.get_bone_count()>=4 and rig.materials.size()>0,"modeled skinned mesh and private rough materials: "+type)
		var roles: Dictionary = rig.CLIPS[type]
		check(roles.values().all(func(clip): return rig.clips.has(clip)),"authored idle/move/attack/hit/death clips: "+type)
		enemy.velocity = Vector3.ZERO
		enemy.state = "patrol"
		await frames(25)
		check(rig.current_clip.ends_with(roles.idle),"idle pose selected: "+type)
		await capture(enemy,"idle")
		enemy.set_physics_process(true)
		var before := enemy.position.distance_to(p.position)
		await frames(25)
		check(enemy.state=="pursuit" and enemy.position.distance_to(p.position)<before-0.35,"real pursuit moves toward player: "+type)
		check(rig.current_clip.ends_with(roles.move),"movement selects rig animation: "+type)
		enemy.set_physics_process(false)
		enemy.position = world.point(-5,-52,0.02)
		p.position = world.point(-5,-50.4,0.02)
		p.velocity = Vector3.ZERO
		await frames(10)
		enemy.attack_index = 0
		enemy.begin_attack(false)
		enemy.state_clock = float(enemy.attack_data.startup)*0.5
		await frames(3)
		check(rig.current_clip.ends_with(roles.attack) and rig.animator.current_animation_position>0,"windup uses timed authored attack: "+type)
		await capture(enemy,"attack")
		enemy.set_physics_process(true)
		await frames(ceili(float(enemy.attack_data.startup)*30)+25)
		check(p.health<100,"real active strike damages player: "+type)
		enemy.set_physics_process(false)
		enemy.state = "patrol"
		enemy.take_damage(5,0)
		enemy.hit_pause = 0
		await frames(2)
		check(rig.current_clip.ends_with(roles.hit),"successful hit plays authored reaction: "+type)
		await capture(enemy,"hit")
		var enemy_id: String = enemy.persistent_id
		enemy.take_damage(enemy.health,0)
		await frames(10)
		check(enemy.dead and enemy.collision_layer==0 and rig.current_clip.ends_with(roles.death),"death clip disables collision immediately: "+type)
		await capture(enemy,"death")
		check(game.chapter.progress.boss_dead if type=="warden" else enemy_id in game.defeated_ids,"actual death grants persistent progression once: "+type)
		await frames(ceili(rig.animator.get_animation(rig.current_clip).length*60)+35)
		check(not is_instance_valid(enemy),"death animation finishes and cleans up: "+type)
	check(get_nodes_in_group("combat_sounds").size()<=16,"audio voices remain bounded")
	game.queue_free()
	await frames(3)
	print("ENEMY_RIG_RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
