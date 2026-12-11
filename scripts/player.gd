extends CharacterBody3D

@export var config: MovementConfig = preload("res://data/default_movement.tres")
@export var combat_config: CombatConfig = CombatConfig.new()
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var visual: Node3D = $Visual
signal health_changed(current: int, maximum: int)
signal stamina_changed(current: float, maximum: float)
signal combat_feedback(kind: String, at: Vector3, strong: bool)
signal died
var spawn_position: Vector3
var controls_enabled := true
var camera_follow_position: Vector3
var camera_distance := 5.4
var camera_probe_frame := -1
var camera_shake := 0.0
var shake_clock := 0.0
var max_health := 100
var health := 100
var stamina := 100.0
var weapon_multiplier := 1.0
var weapon_poise_bonus := 0.0
var attack_cooldown := 0.0
var attack_windup := 0.0
var invulnerability := 0.0
var dead := false
var attack_serial := 0
var resolved_serial := 0
var actions: ActionCombat
var targeting: CombatTargeting
var landing_time := 0.0
var step_clock := 0.0
var animation_floor_grace := 0.0

func _exit_tree() -> void:
	if actions!=null:
		actions.actor = null
	if targeting!=null:
		targeting.clear()
		targeting.actor = null
	actions = null
	targeting = null

func _ready() -> void:
	spawn_position = global_position
	add_to_group("player")
	config = config.duplicate() as MovementConfig
	combat_config = combat_config.duplicate(true) as CombatConfig
	actions = ActionCombat.new(self,combat_config)
	targeting = CombatTargeting.new(self)
	camera_distance = config.follow_distance
	spring_arm.spring_length = camera_distance
	spring_arm.add_excluded_object(get_rid())
	snap_camera_to_player()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func snap_camera_to_player() -> void:
	# Its previous hit length is stale until the next physics sweep, especially
	# on first arrival (the initial value is zero) or after loading a position.
	camera_probe_frame = Engine.get_physics_frames()
	camera_follow_position = global_position+Vector3(0,1.55,0)
	camera_pivot.global_position = camera_follow_position
	camera_distance = config.follow_distance
	spring_arm.spring_length = camera_distance

func _process(delta: float) -> void:
	var desired := global_position+Vector3(0,1.55,0)
	var follow := 1.0-exp(-config.camera_follow_speed*delta)
	camera_follow_position.x = lerpf(camera_follow_position.x,desired.x,follow)
	camera_follow_position.z = lerpf(camera_follow_position.z,desired.z,follow)
	camera_follow_position.y = lerpf(camera_follow_position.y,desired.y,1.0-exp(-14*delta))
	camera_pivot.global_position = camera_follow_position
	if is_instance_valid(targeting.target):
		var to_target: Vector3 = targeting.target.global_position-global_position
		camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y,atan2(-to_target.x,-to_target.z),1-exp(-config.lock_camera_speed*delta))
		var pitch := clampf(atan2(to_target.y-0.45,maxf(1,to_target.length())),-0.5,0.08)
		camera_pivot.rotation.x = lerpf(camera_pivot.rotation.x,pitch,1-exp(-config.lock_camera_speed*delta))
	if Engine.get_physics_frames()>camera_probe_frame:
		var hit := spring_arm.get_hit_length()
		if hit<spring_arm.spring_length-0.03:
			camera_distance = maxf(0.3,hit+0.015)
		else:
			camera_distance = move_toward(camera_distance,config.follow_distance,config.camera_return_speed*delta)
	spring_arm.spring_length = minf(camera_distance,config.follow_distance)
	shake_clock += delta
	camera_shake = move_toward(camera_shake,0,delta*0.6)
	var camera: Camera3D = spring_arm.get_node("Camera3D")
	camera.h_offset = sin(shake_clock*73)*camera_shake
	camera.v_offset = cos(shake_clock*57)*camera_shake*0.6
	# Visual-only hysteresis prevents a one-frame loss of contact on steps from
	# flickering into a falling pose. A real upward jump never uses the grace.
	var visually_grounded := is_on_floor() or (animation_floor_grace>0 and absf(velocity.y)<1.5)
	visual.set_motion(Vector2(velocity.x,velocity.z).length(),visually_grounded)
	visual.set_roll_direction(visual.global_basis.inverse()*actions.dodge_direction,combat_config.dodge_startup,combat_config.dodge_recovery)
	if visual.has_method("set_action"):
		visual.set_action(actions.state,actions.kind,actions.elapsed,actions.duration,actions.phase(),actions.combo,velocity.y,landing_time,float(actions.attack_data.get("startup",0.18)),float(actions.attack_data.get("active",0.12)))
	if visual.has_method("set_strafe"):
		visual.set_strafe(visual.global_basis.inverse()*Vector3(velocity.x,0,velocity.z),is_instance_valid(targeting.target))

func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or dead or get_tree().paused or (event is InputEventKey and event.echo):
		return
	if event.is_action_pressed("attack"):
		attack()
	elif event.is_action_pressed("heavy_attack"):
		actions.request("heavy")
	elif event.is_action_pressed("dodge"):
		actions.request("dodge")
	elif event.is_action_pressed("lock_on"):
		targeting.toggle()
	elif event.is_action_pressed("switch_target_next"):
		targeting.switch_target(1)
	elif event.is_action_pressed("switch_target_previous"):
		targeting.switch_target(-1)
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		rotate_camera(event.relative)

func rotate_camera(relative: Vector2) -> void:
	camera_pivot.rotation.y -= relative.x*config.mouse_sensitivity
	camera_pivot.rotation.x = clampf(camera_pivot.rotation.x-relative.y*config.mouse_sensitivity,deg_to_rad(config.minimum_pitch),deg_to_rad(config.maximum_pitch))

func movement_direction() -> Vector3:
	var input_vector := Input.get_vector("move_left","move_right","move_forward","move_back")
	return Basis(Vector3.UP,camera_pivot.rotation.y)*Vector3(input_vector.x,0,input_vector.y)

func _physics_process(delta: float) -> void:
	invulnerability = maxf(0,invulnerability-delta)
	landing_time = maxf(0,landing_time-delta)
	animation_floor_grace = 0.08 if is_on_floor() else maxf(0,animation_floor_grace-delta)
	targeting.tick(delta)
	actions.tick(delta)
	if not controls_enabled or dead:
		return
	var direction := movement_direction()
	var speed := config.walk_speed
	if actions.state=="move" and Input.is_action_pressed("sprint") and direction.length_squared()>0.01 and stamina>=1:
		speed = config.sprint_speed
		actions.spend(combat_config.sprint_drain*delta)
	var rate := config.acceleration if direction.length_squared()>0.01 else config.braking
	if actions.state=="dodge":
		var fade := 1.0 if actions.elapsed<combat_config.dodge_recovery else 0.25
		velocity.x = actions.dodge_direction.x*combat_config.dodge_speed*fade
		velocity.z = actions.dodge_direction.z*combat_config.dodge_speed*fade
	elif actions.state=="attack":
		var commit := -visual.global_basis.z*(1.1 if actions.phase()=="startup" else 0.25)
		velocity.x = commit.x
		velocity.z = commit.z
	elif actions.state in ["stagger","heal"] or actions.hitstop>0:
		velocity.x = move_toward(velocity.x,0,60*delta)
		velocity.z = move_toward(velocity.z,0,60*delta)
	else:
		velocity.x = move_toward(velocity.x,direction.x*speed,rate*delta)
		velocity.z = move_toward(velocity.z,direction.z*speed,rate*delta)
	if not is_on_floor():
		velocity.y = maxf(velocity.y-config.gravity*delta,-config.terminal_velocity)
	elif actions.state=="move" and Input.is_action_just_pressed("jump"):
		velocity.y = config.jump_velocity
		combat_feedback.emit("jump",global_position,false)
	else:
		velocity.y = 0
	if actions.state=="move":
		var facing := direction
		if is_instance_valid(targeting.target):
			facing = targeting.target.global_position-global_position
		if facing.length_squared()>0.001:
			visual.rotation.y = lerp_angle(visual.rotation.y,atan2(-facing.x,-facing.z),1.0-exp(-config.turn_speed*delta))
	if is_on_floor() and velocity.y<=0 and actions.state=="move":
		try_step(delta)
	var grounded := is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	if not grounded and is_on_floor() and fall_speed < -2:
		landing_time = 0.16
		combat_feedback.emit("landing",global_position,fall_speed < -8)
	if is_on_floor() and actions.state=="move" and Vector2(velocity.x,velocity.z).length()>1:
		step_clock -= delta
		if step_clock<=0:
			step_clock = visual.footstep_interval() if visual.has_method("footstep_interval") else 0.30 if speed>6 else 0.43
			combat_feedback.emit("footstep",global_position,false)
	if global_position.y<config.fall_reset_height:
		reset_to_spawn()

func attack() -> bool:
	return actions.request("light")

func resolve_melee_hit() -> void:
	if dead or actions.state!="attack" or actions.phase()!="active":
		return
	resolved_serial = attack_serial
	var data: Dictionary = actions.attack_data
	var forward := -visual.global_basis.z
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.dead or enemy.get_instance_id() in actions.hit_ids:
			continue
		var offset: Vector3 = enemy.global_position-global_position
		if offset.length()>float(data.reach) or absf(offset.y)>1.3:
			continue
		offset.y = 0
		if offset.length()>0.1 and offset.normalized().dot(forward)<float(data.arc):
			continue
		var query := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP,enemy.global_position+Vector3.UP,1)
		query.exclude = [get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			actions.hit_ids.append(enemy.get_instance_id())
			enemy.take_damage(roundi(float(data.damage)*weapon_multiplier),float(data.poise)+weapon_poise_bonus)
			actions.hitstop = 0.055 if actions.kind=="heavy" else 0.025
			combat_feedback.emit("impact",enemy.global_position+Vector3.UP,actions.kind=="heavy")

func take_damage(amount: int, poise: float = 12.0) -> bool:
	if amount<=0 or dead or invulnerability>0 or actions.invincible():
		return false
	if actions.state=="heal": actions.reset()
	health = maxi(0,health-amount)
	invulnerability = 0.65
	health_changed.emit(health,max_health)
	combat_feedback.emit("hurt",global_position,false)
	visual.play_hurt()
	if health==0:
		dead = true
		actions.reset("dead")
		targeting.clear()
		controls_enabled = false
		velocity = Vector3.ZERO
		visual.play_death()
		died.emit()
	else:
		actions.stagger(poise)
	return true

func heal(amount: int) -> bool:
	if dead or health>=max_health or amount<=0:
		return false
	health = mini(max_health,health+amount)
	health_changed.emit(health,max_health)
	combat_feedback.emit("heal",global_position,false)
	return true

func respawn() -> void:
	visual.revive()
	dead = false
	health = max_health
	stamina = combat_config.max_stamina
	actions.reset()
	targeting.clear()
	actions.poise_damage = 0
	actions.regen_clock = 0
	invulnerability = 1.5
	controls_enabled = true
	reset_to_spawn()
	health_changed.emit(health,max_health)
	stamina_changed.emit(stamina,combat_config.max_stamina)

func try_step(delta: float) -> void:
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	if motion.length_squared() < 0.00001 or config.step_height <= 0.0:
		return
	# Probe beyond the capsule's rounded contact edge even when a wall has
	# reduced last frame's velocity. The actual horizontal move stays unchanged.
	motion = motion.normalized() * maxf(motion.length(), 0.12)
	var obstacle := KinematicCollision3D.new()
	if not test_move(global_transform, motion, obstacle):
		return
	var raised := global_transform
	var lift := Vector3.UP * config.step_height
	if test_move(raised, lift):
		return
	raised.origin += lift
	if test_move(raised, motion):
		return
	raised.origin += motion
	var landing := KinematicCollision3D.new()
	if not test_move(raised, -lift, landing) or landing.get_normal().y < cos(floor_max_angle):
		return
	var rise := config.step_height + landing.get_travel().y
	if rise > 0.01:
		global_position.y += rise

func reset_to_spawn() -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	snap_camera_to_player()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and controls_enabled:
		get_tree().call_group("game_session", "set_paused", true)
