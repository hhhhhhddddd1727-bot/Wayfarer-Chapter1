extends SceneTree

var game: Node3D
var p: CharacterBody3D
var bindings: Node
var enemy: CharacterBody3D
var enemies: Array[Node] = []
var checks := 0
var failures := 0
var folder := "user://test_runs/m4_%d" % Time.get_ticks_usec()

func _initialize() -> void:
	call_deferred("run")
func check(value: bool, message: String) -> void:
	checks += 1
	if value:
		print("PASS: "+message)
	else:
		failures += 1
		push_error("FAIL: "+message)
func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
func key_event(code: int, physical: bool = true) -> InputEventKey:
	var event := InputEventKey.new()
	if physical:
		event.physical_keycode = code
	else:
		event.keycode = code
	event.pressed = true
	return event
func mouse_event(button: int) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return event
func tap(event: InputEvent) -> void:
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event.pressed = false
	Input.parse_input_event(event)
	await frames(1)
func write(path: String, text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()
func neutral() -> void:
	p.actions.reset()
	p.health = 100
	p.stamina = 100
	p.invulnerability = 0
	p.dead = false
	p.controls_enabled = true
	p.actions.poise_damage = 0
	p.actions.poise_clock = 0
	p.actions.regen_clock = 0
	p.velocity = Vector3.ZERO
	p.targeting.clear()
	p.visual.rotation.y = 0
	bindings.release_actions()
func ticks(seconds: float) -> void:
	for i in int(ceilf(seconds*120)):
		p.actions.tick(1.0/120)
func text_of(node: Node) -> String:
	var result: String = node.text if node is Label else ""
	for child in node.get_children():
		result += text_of(child)
	return result
func count_buttons(node: Node, title: String) -> int:
	var result: int = 1 if node is Button and node.text==title else 0
	for child in node.get_children():
		result += count_buttons(child,title)
	return result

func run() -> void:
	bindings = root.get_node("ControlBindings")
	var original_path: String = bindings.config_path
	var original_map: Dictionary = bindings.bindings.duplicate(true)
	bindings.config_path = folder+"/keybindings.json"
	bindings.reset_defaults()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	p = game.player
	game.save_store.path = folder+"/journey.json"
	await frames(15)
	enemies = get_nodes_in_group("enemies")
	enemy = enemies[0]
	for foe in enemies:
		foe.set_physics_process(false)
		foe.position = foe.home
	# Real movement and camera physics before precise action-clock checks.
	p.position = game.get_node("Courtyard").point(0,-34,0.04)
	p.camera_pivot.rotation = Vector3(-0.2,0,0)
	p.snap_camera_to_player()
	await frames(12)
	check(p.is_on_floor(),"forest fixture grounded")
	p.camera_pivot.rotation.x = -0.8
	Input.action_press("move_forward")
	check(absf(p.movement_direction().length()-1)<0.001 and absf(p.movement_direction().y)<0.001,"camera pitch never reduces ground movement speed")
	p.camera_pivot.rotation.y = PI/2
	check(p.movement_direction().distance_to(Vector3.LEFT)<0.001,"movement follows camera yaw")
	await frames(20)
	check((-p.visual.global_basis.z).dot(Vector3.LEFT)>0.9,"unlocked character turns toward travel")
	bindings.release_actions()
	p.rotate_camera(Vector2(0,100000))
	check(absf(p.camera_pivot.rotation.x-deg_to_rad(p.config.minimum_pitch))<0.001,"camera lower pitch limit")
	p.rotate_camera(Vector2(0,-100000))
	check(absf(p.camera_pivot.rotation.x-deg_to_rad(p.config.maximum_pitch))<0.001,"camera upper pitch limit")
	check(p.spring_arm.shape is SphereShape3D and p.spring_arm.collision_mask==1,"camera uses wall and terrain sphere sweep")
	p.position = game.get_node("Courtyard").point(0,-34,0.04)
	p.velocity = Vector3.ZERO
	p.camera_pivot.rotation = Vector3(-0.2,0,0)
	p.snap_camera_to_player()
	await frames(8)
	p.set_physics_process(false)
	p.set_process(false)
	game.set_process(false)
	# The three-target fixture is deliberately local; new valley encounters keep
	# their real home positions and must not be pulled into this lock-on test.
	for i in 3:
		enemies[i].position = p.position+Vector3((i-1)*2,0,-4)
	await frames(3)
	check(p.targeting.candidates().size()==3,"multiple visible forest targets discovered")
	p.targeting.toggle()
	check(p.targeting.target==enemies[1],"lock-on prioritizes centered enemy")
	p.targeting.switch_target(1)
	check(p.targeting.target==enemies[2],"next target switches by screen position")
	p.targeting.switch_target(-1)
	check(p.targeting.target==enemies[1],"previous target switches back")
	p.targeting.toggle()
	check(p.targeting.target==null,"second lock toggle releases target")
	p.targeting.target = enemy
	Input.action_press("move_right")
	p.set_physics_process(true)
	p.set_process(true)
	await frames(8)
	var toward: Vector3 = enemy.position-p.position
	toward.y = 0
	check((-p.visual.global_basis.z).dot(toward.normalized())>0.95 and p.velocity.length()>0.5,"locked movement strafes while facing target")
	bindings.release_actions()
	p.set_physics_process(false)
	p.set_process(false)
	p.targeting.target = enemy
	enemy.dead = true
	p.targeting.tick(0.01)
	check(p.targeting.target==null,"dead target releases immediately")
	enemy.dead = false
	p.targeting.target = enemy
	var before := enemy.position
	enemy.position = p.position+Vector3(0,0,-25)
	p.targeting.tick(0.01)
	check(p.targeting.target==null,"out-of-range target releases")
	enemy.position = before
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12,6,0.3)
	shape.shape = box
	wall.add_child(shape)
	game.add_child(wall)
	wall.position = p.position+Vector3(0,1.5,-2)
	await frames(3)
	p.targeting.target = enemy
	check(not p.targeting.visible(enemy),"solid wall excludes target line of sight")
	p.targeting.tick(0.2)
	check(p.targeting.target==enemy,"brief target obstruction has grace period")
	p.targeting.tick(0.2)
	check(p.targeting.target==null,"sustained wall obstruction releases target")
	# Actual roll movement against a fixture wall: no tunnelling.
	neutral()
	p.camera_pivot.rotation.y = 0
	Input.action_press("move_forward")
	check(p.actions.request("dodge"),"directional grounded dodge starts")
	check(p.actions.dodge_direction.distance_to(Vector3.FORWARD)<0.001,"dodge follows movement direction")
	p.set_physics_process(true)
	p.set_process(true)
	await frames(36)
	check(p.position.z>wall.position.z+0.35,"roll cannot pass through solid wall")
	bindings.release_actions()
	p.set_physics_process(false)
	p.set_process(false)
	wall.free()
	await frames(2)
	neutral()
	check(p.actions.request("dodge") and p.actions.dodge_direction.dot(p.visual.global_basis.z)>0.99,"neutral dodge moves backward")
	check(is_equal_approx(p.stamina,78),"dodge consumes configured stamina once")
	check(not p.actions.invincible(),"roll startup is vulnerable")
	check(p.take_damage(5),"incoming damage lands during dodge startup")
	p.invulnerability = 0
	p.actions.elapsed = 0.10
	check(p.actions.invincible() and not p.take_damage(20),"middle of roll avoids incoming damage")
	p.actions.elapsed = p.combat_config.dodge_iframe_end
	check(not p.actions.invincible() and p.take_damage(5),"roll invulnerability ends at configured boundary")
	check(not p.actions.request("dodge"),"early roll input cannot start unlimited dodge spam")
	p.actions.elapsed = p.actions.duration-0.1
	p.actions.request("dodge")
	ticks(0.11)
	check(p.actions.state=="dodge" and p.actions.elapsed<0.05 and p.stamina==56,"late dodge input buffers one next roll")
	neutral()
	p.stamina = 10
	check(not p.actions.request("heavy") and p.actions.state=="move" and p.stamina==10,"insufficient stamina blocks heavy attack without spending")
	check(not p.actions.request("dodge"),"insufficient stamina blocks dodge")
	p.stamina = 50
	p.actions.regen_clock = 0.65
	ticks(0.30)
	check(p.stamina==50,"stamina regeneration waits after exertion")
	ticks(0.50)
	check(p.stamina>50 and p.stamina<56,"stamina regenerates at configured rate")
	ticks(5)
	check(p.stamina==100,"stamina regeneration clamps at maximum")
	neutral()
	for foe in enemies:
		foe.position = foe.home
	enemy.position = p.position+Vector3(0,0,-1.5)
	enemy.health = 500
	enemy.dead = false
	await frames(2)
	check(p.attack() and p.actions.combo==1 and p.actions.phase()=="startup","first light attack starts configured startup")
	check(p.stamina==85,"first light attack stamina cost")
	ticks(0.12)
	check(enemy.health==500,"light attack cannot deal startup damage")
	ticks(0.13)
	check(enemy.health==475,"light attack active window deals configured damage")
	ticks(0.12)
	check(enemy.health==475,"active window does not damage same enemy twice")
	check(p.actions.hit_ids.size()==1,"per-swing hit ledger stores one target")
	check(p.actions.phase()=="recovery","light attack recovery follows active phase")
	p.actions.elapsed = p.actions.duration-0.12
	check(not p.attack() and p.actions.queued=="light","late light input buffers rather than interrupting attack")
	ticks(0.15)
	check(p.actions.state=="attack" and p.actions.combo==2 and p.stamina==67,"second combo hit begins and spends its own cost")
	p.actions.elapsed = p.actions.duration-0.10
	p.attack()
	ticks(0.12)
	check(p.actions.combo==3 and p.stamina==45,"third distinct combo stage starts")
	p.actions.elapsed = p.actions.duration-0.10
	p.attack()
	ticks(0.12)
	check(p.actions.combo==1 and p.stamina==30,"combo wraps only after third attack recovery")
	neutral()
	p.attack()
	p.attack()
	check(p.actions.queued.is_empty(),"very early combo input is rejected")
	ticks(0.7)
	check(p.actions.state=="move","unbuffered attack ends in movement state")
	neutral()
	enemy.health = 500
	check(p.actions.request("heavy") and p.stamina==68,"separate heavy attack consumes greater stamina")
	ticks(0.35)
	check(enemy.health==500,"heavy attack has slower vulnerable startup")
	ticks(0.24)
	check(enemy.health==455 and enemy.state=="stagger","heavy attack deals greater damage and staggers ordinary enemy")
	check(p.actions.hitstop>0 and enemy.hit_pause>0,"successful heavy impact creates bounded local hitstop")
	var elapsed: float = p.actions.elapsed
	p.actions.tick(0.01)
	check(p.actions.elapsed==elapsed and Engine.time_scale==1,"hitstop freezes action clock without changing world time scale")
	p.actions.reset()
	p.actions.queued = "heavy"
	p.actions.stagger(40)
	check(p.actions.state=="stagger" and p.actions.queued.is_empty(),"heavy incoming poise interrupts action and clears buffer")
	ticks(0.5)
	check(p.actions.state=="move","player stagger recovery restores movement")
	neutral()
	p.actions.stagger(12)
	ticks(2.5)
	check(p.actions.poise_damage==0,"player poise recovers after delay")
	# Production enemy phases, distinct telegraphs and once-per-attack damage.
	neutral()
	enemy.health = 50
	enemy.position = p.position+Vector3(0,0,-1.3)
	enemy.home = enemy.position
	enemy.hit_pause = 0
	enemy.poise_damage = 0
	enemy.begin_attack(false)
	check(enemy.state=="windup" and enemy.telegraph.visible and enemy.health_label.text=="Quick strike","basic enemy attack has visible startup telegraph")
	check(p.health==100,"enemy windup does not deal damage")
	for i in 70:
		enemy._physics_process(1.0/120)
	check(p.health==88 and enemy.state in ["active","recover"],"basic enemy active window deals one configured hit")
	p.invulnerability = 0
	for i in 12:
		enemy._physics_process(1.0/120)
	check(p.health==88,"one enemy swing cannot hit again after invulnerability cleared")
	neutral()
	enemy.begin_attack(true)
	check(enemy.attack_kind=="heavy" and enemy.state_clock>0.8 and enemy.health_label.text=="HEAVY STRIKE","heavy enemy attack has longer distinct telegraph")
	for i in 110:
		enemy._physics_process(1.0/120)
	check(p.health==76 and p.actions.state=="stagger","enemy heavy strike damages and staggers player")
	neutral()
	enemy.begin_attack(false)
	for i in 45:
		enemy._physics_process(1.0/120)
	p.actions.request("dodge")
	p.actions.elapsed = 0.10
	for i in 15:
		enemy._physics_process(1.0/120)
	check(p.health==100,"correctly timed roll avoids real enemy attack")
	enemy.begin_attack(true)
	enemy.take_damage(1,65)
	check(enemy.state=="stagger" and enemy.strike_done and enemy.poise_damage==0,"poise break interrupts enemy telegraph")
	enemy.hit_pause = 0
	enemy.poise_damage = 20
	enemy.poise_clock = 0.05
	enemy.state = "return"
	enemy.attack_cooldown = 10
	for i in 120:
		enemy._physics_process(1.0/120)
	check(enemy.poise_damage==0,"enemy poise regenerates after delay")
	# Visual state outputs use actual action phases, not detached demo animations.
	neutral()
	p.set_process(true)
	p.attack()
	await frames(3)
	check(p.visual.action_pose=="light_1","first light action drives first attack pose")
	p.actions.combo = 2
	await frames(2)
	check(p.visual.action_pose=="light_2","second combo drives distinct second pose")
	p.actions.combo = 3
	await frames(2)
	check(p.visual.action_pose=="light_3","third combo drives overhead pose")
	p.actions.reset()
	p.actions.request("heavy")
	await frames(2)
	check(p.visual.action_pose=="heavy","heavy action drives heavy pose")
	p.actions.elapsed = float(p.actions.attack_data.startup)+0.05
	for i in 4:
		p.actions.elapsed += 0.016
		await frames(1)
	check(game.vfx.arc.visible and game.vfx.trail.visible and game.vfx.samples.size()>1,"slash arc and sampled weapon trail exist only in active window")
	p.actions.elapsed = float(p.actions.attack_data.startup)+float(p.actions.attack_data.active)+0.15
	await frames(12)
	check(not game.vfx.arc.visible and not game.vfx.trail.visible,"sword effects fade and clean up during recovery")
	neutral()
	p.actions.request("dodge")
	p.actions.elapsed = 0.18
	await frames(2)
	check(p.visual.action_pose=="dodge" and absf(p.visual.rig.rotation.x)>0.3,"actual roll rotates articulated character")
	neutral()
	p.take_damage(5)
	check(p.visual.hurt_clock>0,"damage starts hurt reaction")
	p.set_process(false)
	game.vfx.clear_effects()
	var original_quality: String = root.get_node("Preferences").values.quality
	root.get_node("Preferences").values.quality = "Balanced"
	var nodes_before: int = game.vfx.get_child_count()
	for i in 40:
		game.vfx.play("impact",p.position,true)
	check(game.vfx.live_count()==12 and game.vfx.get_child_count()==nodes_before,"particle burst spam stays within fixed twelve-slot pool")
	await frames(40)
	check(game.vfx.live_count()==0,"pooled impact effects expire")
	root.get_node("Preferences").values.quality = "Low"
	game.vfx.play("footstep",p.position)
	check(game.vfx.live_count()==0,"Low setting omits footstep particles")
	game.vfx.play("heal",p.position)
	check(game.vfx.slots[0].node.amount==4,"Low setting reduces retained particle burst count")
	game.vfx.clear_effects()
	root.get_node("Preferences").values.quality = original_quality
	# All remaps operate the same real player and pause menu, in isolated files.
	neutral()
	check(bindings.defaults.size()==17 and bindings.ordered_actions().size()==17,"all seventeen actual gameplay actions are customizable")
	var virtual := key_event(KEY_PAUSE)
	virtual.keycode = KEY_F
	check(bindings.encode(virtual).code==KEY_F and not bindings.encode(virtual).physical,"virtual keyboard's invalid Pause scan code uses logical letter")
	var layout := key_event(KEY_A)
	layout.keycode = KEY_Q
	check(bindings.encode(layout).code==KEY_A and bindings.encode(layout).physical,"real keyboard layout differences retain physical position")
	check(bindings.rebind("dodge",key_event(KEY_F)),"keyboard dodge remap is saved and applied")
	await tap(key_event(KEY_ALT))
	check(p.actions.state=="move","old Alt no longer starts dodge")
	await tap(key_event(KEY_F))
	check(p.actions.state=="dodge","new F immediately starts actual dodge")
	neutral()
	check(bindings.rebind("heavy_attack",mouse_event(MOUSE_BUTTON_MIDDLE)),"mouse button remap applies")
	await tap(mouse_event(MOUSE_BUTTON_RIGHT))
	check(p.actions.state=="move","old right mouse no longer attacks")
	await tap(mouse_event(MOUSE_BUTTON_MIDDLE))
	check(p.actions.kind=="heavy","new middle mouse starts actual heavy attack")
	neutral()
	var echo := key_event(KEY_F)
	echo.echo = true
	await tap(echo)
	check(p.actions.state=="move","keyboard repeat cannot spam one-shot actions")
	var prior: Dictionary = bindings.bindings.duplicate(true)
	check(not bindings.rebind("interact",key_event(KEY_F)) and bindings.bindings==prior,"conflicting rebind is rejected without silent sharing")
	game.set_paused(true)
	game.pause_menu.show_settings()
	game.pause_menu.buttons.Controls.pressed.emit()
	check(game.pause_menu.page=="controls" and game.pause_menu.controls_origin=="settings","Settings opens Controls while world remains paused")
	check(text_of(game.pause_menu).contains("Dodge roll  —  F"),"Controls help displays current custom binding")
	game.pause_menu.buttons.Keybindings.pressed.emit()
	check(count_buttons(game.pause_menu,"Rebind")==17,"scrollable keybinding menu contains every action row")
	game.pause_menu.begin_rebind("interact")
	await tap(key_event(KEY_F))
	check(game.pause_menu.page=="binding_conflict" and bindings.bindings==prior,"capture shows Replace or Cancel conflict dialog")
	game.pause_menu.buttons.Cancel.pressed.emit()
	check(bindings.bindings==prior and game.pause_menu.page=="keybindings","conflict Cancel preserves both mappings")
	game.pause_menu.begin_rebind("interact")
	await tap(key_event(KEY_F))
	game.pause_menu.buttons["Replace Binding"].pressed.emit()
	check(bindings.binding_text("interact")=="F" and bindings.bindings.dodge.is_empty(),"explicit Replace moves conflicting input and updates labels")
	check(get_nodes_in_group("villagers")[0].prompt().begins_with("F") and get_nodes_in_group("pickups")[0].prompt().begins_with("F") and get_nodes_in_group("checkpoints")[0].prompt().begins_with("F"),"NPC pickup and checkpoint prompts follow custom interaction binding")
	game.pause_menu.begin_rebind("dodge")
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(10,20)
	Input.parse_input_event(motion)
	await frames(1)
	check(bindings.capture_action=="dodge","mouse movement cannot become a binding")
	await tap(key_event(KEY_ESCAPE))
	check(bindings.capture_action.is_empty() and game.pause_menu.page=="keybindings" and paused,"Escape cancels capture without resuming world")
	game.pause_menu.begin_rebind("dodge")
	await tap(key_event(KEY_G))
	check(bindings.binding_text("dodge")=="G" and p.actions.state=="move","captured key updates immediately without executing dodge")
	check(bindings.rebind("pause",key_event(KEY_P)),"pause can be remapped with guaranteed Escape fallback")
	check(bindings.binding_text("pause").contains("P") and bindings.binding_text("pause").contains("Escape"),"current pause help includes permanent fallback")
	check(not bindings.rebind("attack",key_event(KEY_ESCAPE)),"Escape cannot be stolen by combat action")
	game.pause_menu.show_main()
	await tap(key_event(KEY_ESCAPE,false))
	check(not paused and (DisplayServer.get_name()=="headless" or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED),"logical Escape resumes game; native display recaptures mouse")
	await tap(key_event(KEY_P))
	check(paused and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"custom pause key still opens menu and releases mouse")
	game.pause_menu.show_keybindings()
	game.pause_menu.buttons["Reset to Defaults"].pressed.emit()
	check(game.pause_menu.page=="binding_reset" and bindings.binding_text("dodge")=="G","Reset requires confirmation before changing controls")
	game.pause_menu.handle_escape()
	check(bindings.binding_text("dodge")=="G" and game.pause_menu.page=="keybindings","Escape cancels default reset safely")
	game.pause_menu.buttons["Reset to Defaults"].pressed.emit()
	game.pause_menu.buttons.Confirm.pressed.emit()
	check(bindings.bindings==bindings.defaults and bindings.binding_text("dodge")=="Alt","confirmed Reset restores intended defaults")
	var modified := key_event(KEY_F)
	modified.ctrl_pressed = true
	game.pause_menu.begin_rebind("dodge")
	var control := key_event(KEY_CTRL)
	Input.parse_input_event(control)
	await frames(1)
	check(bindings.capture_action=="dodge","pressing modifier waits for chord or release")
	await tap(modified)
	control.pressed = false
	Input.parse_input_event(control)
	await frames(1)
	check(bindings.binding_text("dodge")=="Ctrl + F","actual paused capture records modified keyboard chord")
	var shift_combo := key_event(KEY_G)
	shift_combo.shift_pressed = true
	check(bindings.conflicts("dodge",shift_combo)==["sprint"],"standalone modifier conflict with a chord is detected")
	game.pause_menu.begin_rebind("heavy_attack")
	await tap(key_event(KEY_SHIFT))
	check(game.pause_menu.page=="binding_conflict","standalone modifier release uses normal conflict handling")
	game.pause_menu.buttons.Cancel.pressed.emit()
	game.set_paused(false)
	neutral()
	await tap(key_event(KEY_F))
	check(p.actions.state=="move","modifier binding requires its modifier")
	await tap(modified)
	check(p.actions.state=="dodge","Ctrl plus F activates real bound action")
	neutral()
	var fresh: Node = load("res://scripts/control_bindings.gd").new()
	fresh.config_path = bindings.config_path
	root.add_child(fresh)
	check(fresh.bindings==bindings.bindings and fresh.binding_text("dodge")=="Ctrl + F","fresh control manager reloads persisted mappings")
	fresh.free()
	write(bindings.config_path,"{broken")
	bindings.load_bindings()
	check(bindings.bindings==bindings.defaults,"corrupted controls fall back to usable defaults")
	write(bindings.config_path,JSON.stringify({"version":1,"actions":{"dodge":[{"type":"key","code":-1,"physical":true,"ctrl":false,"shift":false,"alt":false,"meta":false}]}}))
	bindings.load_bindings()
	check(bindings.bindings==bindings.defaults,"invalid keycodes safely restore defaults")
	write(bindings.config_path,JSON.stringify({"version":1,"actions":{"dodge":[bindings.encode(key_event(KEY_W))]}}))
	bindings.load_bindings()
	check(bindings.bindings==bindings.defaults,"conflicting persisted controls cannot disable gameplay")
	write(bindings.config_path,JSON.stringify({"version":1,"actions":{"dodge":[bindings.encode(key_event(KEY_F,false))]}}))
	bindings.load_bindings()
	check(bindings.bindings.dodge[0].physical==false and bindings.bindings.has("heavy_attack"),"logical keycode survives restart and missing actions migrate to defaults")
	await tap(key_event(KEY_F,false))
	check(p.actions.state=="dodge","persisted logical key actually operates dodge")
	bindings.reset_defaults()
	# Combat save data round-trips and old saves migrate without resetting quests.
	neutral()
	p.position = game.get_node("Courtyard").point(3,8,0.04)
	p.camera_pivot.rotation = Vector3(-0.2,0,0)
	for foe in enemies:
		foe.health = 50
		foe.position = foe.home
		foe.state = "patrol"
	enemy.poise_damage = 19
	enemy.poise_clock = 1.2
	enemy.attack_kind = "heavy"
	enemy.attack_forward = Vector3.RIGHT
	enemy.attack_index = 3
	p.stamina = 43
	p.actions.poise_damage = 12
	p.actions.poise_clock = 1.5
	p.actions.regen_clock = 0.4
	var state := AdventureSessionState.capture(game)
	check(AdventureSessionState.valid(state,game),"new combat save schema validates real scene snapshot")
	check(game.save_store.write(state),"version two combat save writes atomically")
	var loaded: Dictionary = game.save_store.read_latest()
	check(loaded.stamina==43 and loaded.enemies[enemy.persistent_id].forward==[1.0,0.0,0.0],"stamina and committed enemy facing survive disk round trip")
	AdventureSessionState.restore(game,loaded)
	check(p.stamina==43 and p.actions.poise_damage==12 and p.actions.regen_clock==0.4,"restore keeps stamina and regeneration/poise clocks")
	check(p.actions.state=="move" and p.actions.queued.is_empty() and p.targeting.target==null and game.vfx.live_count()==0,"load clears interrupted actions targeting buffers and VFX")
	var restored: Node = get_nodes_in_group("enemies")[0]
	check(restored.attack_kind=="heavy" and restored.attack_index==3 and restored.attack_forward==Vector3.RIGHT and restored.poise_damage==19,"enemy combat data restored")
	var old := state.duplicate(true)
	for field in ["stamina","poise","poise_clock","regen_delay"]:
		old.erase(field)
	for foe in old.enemies.values():
		for field in ["state","clock","cooldown","kind","index","poise","poise_clock","strike_done","forward"]:
			foe.erase(field)
	var payload := JSON.stringify(old)
	write(folder+"/v1.json",JSON.stringify({"version":1,"payload":payload,"checksum":payload.sha256_text()}))
	var migrated: Dictionary = game.save_store.decode(folder+"/v1.json")
	check(AdventureSessionState.valid(migrated,game) and migrated.stamina==100 and migrated.quests.active==state.quests.active and migrated.quests.objective==state.quests.objective and migrated.quests.completed==state.quests.completed and migrated.quests.events==state.quests.events and migrated.quests.rewards==state.quests.rewards,"Milestone 3 checksum save migrates with original progression intact")
	p.actions.reset()
	p.actions.request("heavy")
	check(not game.save_game(),"save cannot capture committed attack state")
	neutral()
	p.set_physics_process(true)
	p.set_process(true)
	game.set_process(true)
	await frames(5)
	check(game.stamina_bar.max_value==100 and game.stamina_bar.value>=99,"combat HUD displays actual stamina")
	game.set_paused(true)
	var at := p.position
	var stamina: float = p.stamina
	await frames(15)
	check(p.position==at and p.stamina==stamina,"pause freezes movement actions and stamina")
	game.set_paused(false)
	bindings.config_path = original_path
	bindings.bindings = original_map
	bindings.apply()
	bindings.capture_action = ""
	bindings.held_capture = {}
	game.free()
	await frames(2)
	print("MILESTONE4_RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
