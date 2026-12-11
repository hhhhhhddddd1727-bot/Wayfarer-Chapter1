extends SceneTree
# Controlled native/headless combat fixture. Real action clocks, damage and rigs.
var game: Node3D
var p: CharacterBody3D
var enemy: CharacterBody3D
var camera: Camera3D
var checks := 0
var failures := 0
var native := false
var timings: Array[float] = []
var original_bindings: Dictionary
var bindings: Node
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	checks += 1
	print("COMBAT_EFFECT: ",label," -> ",ok)
	if not ok:
		failures += 1
		push_error(label)
func frames(n: int):
	for i in n:
		var before := Time.get_ticks_usec()
		await physics_frame
		await process_frame
		await create_timer(0).timeout
		timings.append((Time.get_ticks_usec()-before)/1000.0)
func capture(label: String):
	if not native: return
	await create_timer(0,true).timeout
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://test-artifacts/combat-"+label+".png")
func reset(locked: bool):
	p.actions.reset()
	p.targeting.clear()
	p.health = 100
	p.dead = false
	p.stamina = 100
	p.velocity = Vector3.ZERO
	p.position = game.get_node("Courtyard").point(-5,-34,0.04)
	p.visual.rotation.y = 0
	enemy.position = p.position+Vector3(0,0,-1.65)
	enemy.health = 1000
	enemy.max_health = 1000
	enemy.state = "patrol"
	enemy.hit_pause = 0
	enemy.poise_damage = 0
	game.vfx.clear_effects()
	if locked: p.targeting.target = enemy
	camera.global_position = p.position+Vector3(3.8,2.5,3.2)
	camera.look_at(p.position+Vector3(0,0.8,-0.6))
	await frames(10)
func run():
	native = DisplayServer.get_name()!="headless"
	bindings = root.get_node("ControlBindings")
	original_bindings = bindings.bindings.duplicate(true)
	bindings.bindings = bindings.defaults.duplicate(true)
	bindings.apply()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.save_store.path = "user://test_runs/combat_effects/journey.json"
	p = game.player
	await frames(20)
	for foe in get_nodes_in_group("enemies"):
		foe.set_physics_process(false)
		if foe.persistent_id=="bramble_0": enemy = foe
	if not enemy:
		for foe in get_nodes_in_group("enemies"):
			if foe.enemy_type=="brambleling": enemy = foe; break
	camera = Camera3D.new()
	game.add_child(camera)
	camera.current = native
	camera.fov = 48
	check(p.visual.sword.get_parent() is BoneAttachment3D,"visible sword follows actual hand bone")
	var colors: Array[Color] = []
	for locked in [false,true]:
		for index in 4:
			await reset(locked)
			var label := ("locked-" if locked else "free-")+("heavy" if index==3 else "light%d"%(index+1))
			check(p.actions.begin("heavy" if index==3 else "light",1 if index==3 else index+1),label+" starts")
			var startup: float = p.actions.attack_data.startup
			while p.actions.elapsed<startup*0.65: await frames(1)
			check(enemy.health==1000,label+" windup cannot damage")
			if index==3:
				check(game.vfx.arc.visible and not game.vfx.trail.visible,label+" blade energy appears in windup")
				await capture(label+"-windup")
			while enemy.health==1000 and p.actions.state=="attack": await frames(1)
			check(enemy.health==955 if index==3 else enemy.health==970 if index==2 else enemy.health==975,label+" configured damage lands")
			check(p.actions.phase()=="active" and p.actions.hitstop>0,label+" damage and local hitstop align with active swing")
			await frames(1)
			check(game.vfx.samples.size()>1 and game.vfx.arc.visible and game.vfx.trail.visible,label+" moving blade creates ribbon and bright edge")
			if game.vfx.samples.size()>0:
				check(game.vfx.to_global(game.vfx.samples[-1]).distance_to(p.visual.blade_points()[1])<0.025,label+" trail endpoint stays on visible blade")
			check(enemy.rig.flash_clock>0 and game.vfx.live_count()>0,label+" hit flash and sparks visible")
			if index==3: check(game.vfx.wave_time>0 and enemy.state=="stagger",label+" heavy shockwave and poise break")
			if not locked and index<3: colors.append(game.vfx.tint)
			await capture(label)
			while p.actions.phase()=="active" and p.actions.elapsed<startup+float(p.actions.attack_data.active)*0.8:
				await frames(1)
			await capture(label+"-swing")
			var health_after: int = enemy.health
			await frames(70)
			check(enemy.health==health_after,label+" one damage application per swing")
			check(game.vfx.samples.is_empty() and not game.vfx.arc.visible and not game.vfx.shockwave.visible and game.vfx.live_count()==0,label+" transient effects clean up")
	check(colors.size()==3 and colors[0]!=colors[1] and colors[1]!=colors[2],"all three light combos have distinct color and authored swing direction")
	check(game.vfx.get_child_count()==15 and game.vfx.slots.size()==12,"bounded fixed effect pool")
	check(Engine.time_scale==1,"hitstop never freezes the whole world")
	if native:
		timings.sort()
		print("COMBAT_EFFECT_RENDER: ",RenderingServer.get_current_rendering_method()," frame_wait_median_ms=",timings[timings.size()/2]," p95_ms=",timings[int(timings.size()*0.95)]," draw_calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	bindings.bindings = original_bindings
	bindings.apply()
	game.free()
	await frames(3)
	print("COMBAT_EFFECT_RESULT: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
