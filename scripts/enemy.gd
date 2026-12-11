extends CharacterBody3D

const Geo = preload("res://scripts/visuals/geo.gd")
@export var enemy_type: String = "brambleling"
@export var max_health: int = 50
@export var persistent_id: String = ""
var health: int = 50
var dead: bool = false
var home: Vector3
var player: CharacterBody3D
var state: String = "patrol"
var state_clock: float = 0.0
var attack_cooldown: float = 0.0
var patrol_phase: float = 0.0
var visual: Node3D
var health_label: Label3D
var telegraph: MeshInstance3D
var attack_forward := Vector3.FORWARD
@export var combat_config: EnemyCombatConfig = EnemyCombatConfig.new()
var attack_kind := "basic"
var attack_index := 0
var attack_data: Dictionary
var strike_done := false
var poise_damage := 0.0
var poise_clock := 0.0
var hit_pause := 0.0
var lost_sight := 0.0
var route_clock := 0.0
var route_points := PackedVector3Array()
var target_marker: Label3D
var rig: MonsterRig
const NAMES := {"brambleling":"Brambleling","corrupted":"Hollow Roadguard","sentinel":"Stone Sentinel","warden":"The Last Bellkeeper"}

func _ready() -> void:
	combat_config = combat_config.duplicate(true) as EnemyCombatConfig
	attack_data = combat_config.basic
	health = max_health
	home = global_position
	add_to_group("enemies")
	player = get_tree().get_first_node_in_group("player")
	visual = Node3D.new()
	add_child(visual)
	rig = MonsterRig.new()
	rig.actor = self
	visual.add_child(rig)
	if enemy_type in ["corrupted","sentinel","warden"]:
		var collider := $CollisionShape3D
		var capsule := collider.shape.duplicate() as CapsuleShape3D
		capsule.height = 3.0 if enemy_type=="warden" else 2.0
		capsule.radius = 0.85 if enemy_type=="warden" else 0.65 if enemy_type=="sentinel" else 0.48
		collider.shape = capsule
		collider.position.y = capsule.height/2
	if enemy_type=="corrupted":
		combat_config.basic = {"startup":0.55,"active":0.16,"recovery":1.3,"damage":16,"poise":18.0,"range":2.2}
		combat_config.heavy = {"startup":0.95,"active":0.18,"recovery":1.85,"damage":25,"poise":42.0,"range":2.5}
	elif enemy_type=="sentinel":
		combat_config.poise_max = 80
		combat_config.basic = {"startup":1.1,"active":0.18,"recovery":1.9,"damage":22,"poise":30.0,"range":2.5}
		combat_config.heavy = {"startup":1.45,"active":0.22,"recovery":2.25,"damage":30,"poise":55.0,"range":2.9}
	attack_data = combat_config.basic
	health_label = Label3D.new()
	health_label.font = preload("res://assets/fonts/interface_font.tres")
	health_label.position.y = 1.8
	health_label.font_size = 26
	health_label.pixel_size = 0.008
	health_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	health_label.modulate = Color("f1d496")
	add_child(health_label)
	telegraph = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.72
	ring.outer_radius = 0.82
	ring.rings = 16
	ring.ring_segments = 8
	telegraph.mesh = ring
	telegraph.material_override = Geo.mat(Color("eeb16b"),0.4)
	telegraph.position.y = 0.05
	add_child(telegraph)
	telegraph.hide()
	target_marker = Label3D.new()
	target_marker.text = "◇"
	target_marker.position.y = 1.0
	target_marker.font_size = 52
	target_marker.pixel_size = 0.01
	target_marker.modulate = Color("f4dc94")
	target_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(target_marker)
	target_marker.hide()
	update_label()

func enemy_voice_pitch(_kind: String) -> float:
	return {"brambleling":1.3,"corrupted":0.9,"sentinel":0.66,"warden":0.58}[enemy_type]

func update_label() -> void:
	health_label.text = tr("HEAVY STRIKE" if attack_kind=="heavy" else "Quick strike")
	health_label.visible = state=="windup" and not dead
	health_label.modulate = Color("ef9471") if attack_kind=="heavy" else Color("f1d496")
	telegraph.visible = state in ["windup","active"] and not dead
	telegraph.material_override = Geo.mat(Color("e98f65") if attack_kind=="heavy" else Color("eeb16b"),0.4)
	if is_instance_valid(player) and player.targeting!=null:
		target_marker.visible = player.targeting.target==self and not dead

func line_of_sight() -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.85,player.global_position+Vector3.UP,1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func clear_strike() -> bool:
	var direction := player.global_position-global_position
	direction.y = 0
	return (direction.length()<0.1 or direction.normalized().dot(attack_forward)>0.2) and line_of_sight()

func blocked_motion(motion: Vector3) -> bool:
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform,motion,hit): return false
	# A horizontal probe touches uphill terrain. Let move_and_slide climb legal
	# slopes; treating every floor contact as a wall freezes pursuit on hills.
	for i in hit.get_collision_count():
		if hit.get_normal(i).y<cos(floor_max_angle): return true
	return false

func begin_attack(heavy: bool = false) -> void:
	attack_kind = "heavy" if heavy else "basic"
	attack_data = combat_config.heavy if heavy else combat_config.basic
	state = "windup"
	state_clock = float(attack_data.startup)
	attack_forward = player.global_position-global_position
	attack_forward.y = 0
	attack_forward = attack_forward.normalized()
	strike_done = false
	update_label()
	CombatAudio.play(self,"enemy_heavy" if heavy else "enemy_ready")

func _physics_process(delta: float) -> void:
	if dead or not is_instance_valid(player):
		return
	patrol_phase += delta
	poise_clock = maxf(0,poise_clock-delta)
	if poise_clock<=0:
		poise_damage = move_toward(poise_damage,0,40*delta)
	if hit_pause>0:
		hit_pause = maxf(0,hit_pause-delta)
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		return
	attack_cooldown = maxf(0,attack_cooldown-delta)
	var offset := player.global_position-global_position
	var distance := offset.length()
	var sight := line_of_sight()
	lost_sight = 0.0 if sight else lost_sight+delta
	if (player.dead or player.global_position.z>-24 or lost_sight>4.0) and state in ["pursuit","windup","active","recover"]:
		state = "return"
	if state=="return" and global_position.distance_to(home)<0.4:
		state = "patrol"
	if state=="return" and distance<9 and sight and player.global_position.z < -24 and global_position.distance_to(home)<13:
		state = "pursuit"
	var target := home+Vector3(sin(patrol_phase*0.5)*2.8,0,cos(patrol_phase*0.5)*2.8)
	var speed := 1.2
	if state=="stagger":
		state_clock -= delta
		speed = 0
		if state_clock<=0:
			state = "recover"
			attack_cooldown = 0.75
	elif state=="windup":
		target = global_position+attack_forward
		state_clock -= delta
		speed = 0
		var progress := 1-state_clock/float(attack_data.startup)
		telegraph.scale = Vector3.ONE*(1+sin(progress*PI)*0.18)
		if state_clock<=0:
			CombatAudio.play(self,"enemy_swing")
			state = "active"
			state_clock = float(attack_data.active)
	elif state=="active":
		speed = 0
		state_clock -= delta
		if not strike_done and distance<float(attack_data.range) and not player.dead and player.global_position.z < -24 and clear_strike():
			strike_done = true
			player.take_damage(int(attack_data.damage),float(attack_data.poise))
		if state_clock<=0:
			state = "recover"
			attack_cooldown = float(attack_data.recovery)
	elif state=="recover" and attack_cooldown>0.60:
		speed = 0
	elif player.dead or global_position.distance_to(home)>13 or state=="return":
		state = "return"
		target = home
		speed = 2.2
	elif distance<(2.6 if enemy_type=="warden" else 2.15 if enemy_type=="sentinel" else 1.85 if enemy_type=="corrupted" else 1.65) and attack_cooldown<=0 and player.global_position.z < -24 and sight:
		begin_attack(attack_index%2==1)
		attack_index += 1
		speed = 0
	elif distance<9.0 and player.global_position.z < -24 and lost_sight<4.0:
		if state!="pursuit": CombatAudio.play(self,"enemy_alert")
		state = "pursuit"
		target = player.global_position
		speed = (1.85 if enemy_type=="sentinel" else 3.1 if enemy_type=="corrupted" else 2.8) if distance>2.0 else 1.4
	else:
		state = "patrol"
	# Path queries are bounded to twice per second; local avoidance handles moving actors.
	route_clock -= delta
	if speed>0 and state in ["pursuit","return"]:
		var navigation: Node3D = get_tree().get_first_node_in_group("forest_navigation")
		if navigation!=null and route_clock<=0:
			route_clock = 0.5
			route_points = navigation.route(global_position,target)
		if not sight or blocked_motion((target-global_position).normalized()*0.9):
			while route_points.size()>0 and Vector2(route_points[0].x-global_position.x,route_points[0].z-global_position.z).length()<0.8:
				route_points.remove_at(0)
			if route_points.size()>0: target = route_points[0]
	var direction := target-global_position
	direction.y = 0
	if direction.length()>0.12:
		direction = direction.normalized()
		visual.rotation.y = lerp_angle(visual.rotation.y,atan2(-direction.x,-direction.z),1-exp(-10*delta))
	else:
		direction = Vector3.ZERO
	if speed>0 and blocked_motion(direction*speed*delta):
		# Capsule collision remains authoritative alongside the AStar3D route.
		var left := direction.rotated(Vector3.UP,0.9)
		var right := direction.rotated(Vector3.UP,-0.9)
		direction = left if not blocked_motion(left*speed*delta) else right if not blocked_motion(right*speed*delta) else Vector3.ZERO
	velocity.x = direction.x*speed
	velocity.z = direction.z*speed
	velocity.y = velocity.y-22*delta if not is_on_floor() else 0.0
	move_and_slide()
	update_label()

func take_damage(amount: int, poise: float = 0.0) -> void:
	if dead or amount<=0:
		return
	health = maxi(0,health-amount)
	rig.play_hit()
	CombatAudio.play(self,"hit")
	poise_damage += poise
	poise_clock = combat_config.poise_delay
	hit_pause = 0.05 if poise>40 else 0.025
	if health>0 and poise_damage>=combat_config.poise_max:
		state = "stagger"
		state_clock = combat_config.stagger_duration
		poise_damage = 0
		strike_done = true
		CombatAudio.play(self,"stagger")
		get_tree().call_group("game_session","combat_effect","stagger",global_position+Vector3.UP,true)
	update_label()
	if health==0:
		dead = true
		remove_from_group("enemies")
		collision_layer = 0
		collision_mask = 0
		health_label.hide()
		telegraph.hide()
		target_marker.hide()
		CombatAudio.play(self,"death")
		get_tree().call_group("game_session","combat_effect","death",global_position+Vector3.UP,true)
		get_tree().call_group("game_session","enemy_defeated",enemy_type,global_position,persistent_id)
		var tween := create_tween()
		tween.tween_interval(rig.play_death())
		tween.tween_property(visual,"scale",Vector3.ONE*0.01,0.3)
		tween.tween_callback(queue_free)
