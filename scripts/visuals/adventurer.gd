extends Node3D

const Geo = preload("res://scripts/visuals/geo.gd")
@export var tunic_color: Color = Color("418b81")
@export var scarf_color: Color = Color("d68d58")
@export var hair_color: Color = Color("6e4439")
@export var with_sword: bool = true
var rig: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var head: Node3D
var sword: Node3D
var clock: float = 0.0
var animation_state: String = "idle"
var target_speed: float = 0.0
var grounded: bool = true
var attack_time: float = 0.0
var movement_blend: float = 0.0

func joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func _ready() -> void:
	for child in get_children():
		child.queue_free()
	rig = joint(self,Vector3.ZERO)
	var skin := Color("edc296")
	var boots := Color("584d45")
	Geo.cylinder(rig,Vector3(0,1.10,0),0.29,0.6,tunic_color,0.8,7)
	Geo.cylinder(rig,Vector3(0,0.88,0),0.32,0.20,tunic_color.darkened(0.12),0.92,7)
	Geo.cylinder(rig,Vector3(0,0.99,0),0.3,0.075,Color("684a36"),0.95,8)
	Geo.box(rig,Vector3(0,0.99,-0.27),Vector3(0.13,0.12,0.05),Color("dbbc6d"))
	Geo.cylinder(rig,Vector3(0,1.48,0),0.27,0.16,scarf_color,0.92,8)
	var tail := Geo.box(rig,Vector3(-0.19,1.28,0.25),Vector3(0.16,0.43,0.06),scarf_color)
	tail.rotation.z = -0.18
	head = joint(rig,Vector3(0,1.67,0))
	Geo.faceted(head,Vector3.ZERO,Vector3(0.30,0.32,0.27),skin,1)
	Geo.faceted(head,Vector3(0,0.16,0.045),Vector3(0.32,0.21,0.26),hair_color,2)
	for x in [-0.13,0.13]:
		Geo.box(head,Vector3(x,0.015,-0.254),Vector3(0.055,0.095,0.02),Color("364d52"))
		Geo.faceted(head,Vector3(x*2,0,0),Vector3(0.07,0.11,0.085),skin)
	Geo.faceted(head,Vector3(0,-0.03,-0.27),Vector3(0.05,0.065,0.06),skin.lightened(0.05))
	Geo.cylinder(head,Vector3(0,0.24,0),0.42,0.07,tunic_color.darkened(0.15),1,9)
	var hat := Geo.cylinder(head,Vector3(0,0.40,0.02),0.30,0.33,tunic_color,0.30,7)
	hat.rotation.z = 0.12
	Geo.beam(head,Vector3(0.2,0.34,0),Vector3(0.38,0.64,0.08),0.045,Color("e1bd72"))
	left_leg = joint(rig,Vector3(-0.16,0.78,0))
	right_leg = joint(rig,Vector3(0.16,0.78,0))
	for leg in [left_leg,right_leg]:
		Geo.cylinder(leg,Vector3(0,-0.21,0),0.105,0.42,Color("475d63"),0.9,6)
		Geo.cylinder(leg,Vector3(0,-0.49,0),0.115,0.25,boots,1.0,6)
		Geo.box(leg,Vector3(0,-0.64,-0.07),Vector3(0.23,0.18,0.38),boots)
	left_arm = joint(rig,Vector3(-0.33,1.39,0))
	right_arm = joint(rig,Vector3(0.33,1.39,0))
	for arm in [left_arm,right_arm]:
		Geo.cylinder(arm,Vector3(0,-0.18,0),0.12,0.34,tunic_color,1.1,6)
		Geo.cylinder(arm,Vector3(0,-0.43,0),0.085,0.20,skin,1.0,6)
		Geo.faceted(arm,Vector3(0,-0.56,0),Vector3(0.11,0.13,0.10),Color("725043"))
	Geo.box(rig,Vector3(0,1.20,0.29),Vector3(0.44,0.44,0.22),Color("976847"))
	Geo.box(rig,Vector3(0,1.29,0.42),Vector3(0.47,0.16,0.07),Color("bd915d"))
	Geo.cylinder(rig,Vector3(0,1.51,0.30),0.12,0.47,Color("d8c19a"),1,8).rotation.z = PI/2
	Geo.box(rig,Vector3(0.08,1.17,0.43),Vector3(0.055,0.48,0.025),Color("5b4840"))
	sword = joint(right_arm,Vector3(0,-0.53,-0.10))
	Geo.cylinder(sword,Vector3(0,-0.05,0),0.045,0.22,Color("725a43"))
	Geo.box(sword,Vector3(0,0.05,0),Vector3(0.3,0.06,0.10),Color("d8b273"))
	Geo.box(sword,Vector3(0,0.42,0),Vector3(0.12,0.72,0.035),Color("cedbd5"))
	sword.rotation.x = -1.25
	sword.visible = with_sword

var action_state := "move"
var action_kind := ""
var action_elapsed := 0.0
var action_duration := 0.0
var action_phase := "move"
var combo_index := 0
var action_pose := "idle"
var vertical_speed := 0.0
var landing := 0.0
var startup := 0.18
var active := 0.12
var strafe := Vector3.ZERO
var locked := false
var gait := 0.0
var hurt_clock := 0.0
var death_clock := 0.0
var roll_axis := Vector3.RIGHT
var roll_start := 0.055
var roll_end := 0.38

func set_roll_direction(direction: Vector3, start: float, end: float) -> void:
	roll_axis = Vector3.UP.cross(direction).normalized() if direction.length_squared()>0.01 else Vector3.LEFT
	roll_start = start
	roll_end = end

func set_motion(speed: float, on_ground: bool) -> void:
	target_speed = speed
	grounded = on_ground
func set_strafe(local_velocity: Vector3, is_locked: bool) -> void:
	strafe = local_velocity
	locked = is_locked
func set_action(state: String, kind: String, elapsed: float, duration: float, phase: String, combo: int, vertical: float, landed: float, attack_startup: float = 0.18, attack_active: float = 0.12) -> void:
	action_state = state
	action_kind = kind
	action_elapsed = elapsed
	action_duration = duration
	action_phase = phase
	combo_index = combo
	vertical_speed = vertical
	landing = landed
	startup = attack_startup
	active = attack_active
func play_attack() -> void:
	attack_time = 0.45
func play_hurt() -> void:
	hurt_clock = 0.22
func play_death() -> void:
	action_state = "dead"
	death_clock = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
func revive() -> void:
	action_state = "move"
	hurt_clock = 0
	death_clock = 0
	process_mode = Node.PROCESS_MODE_INHERIT

func _process(delta: float) -> void:
	clock += delta
	hurt_clock = maxf(0,hurt_clock-delta)
	movement_blend = move_toward(movement_blend,minf(target_speed/5.0,1.5),delta*9)
	gait += target_speed/lerpf(0.9,1.9,clampf(target_speed/8.5,0,1))*PI*delta
	animation_state = "attack" if action_state=="attack" else "jump" if not grounded else "run" if target_speed>6 else "walk" if target_speed>0.3 else "idle"
	action_pose = "light_%d" % combo_index if action_state=="attack" and action_kind=="light" else "heavy" if action_state=="attack" else action_state if action_state!="move" else "landing" if landing>0 else "fall" if not grounded and vertical_speed<0 else "jump" if not grounded else "sprint" if target_speed>8 else animation_state
	var swing := sin(gait)*0.62*minf(movement_blend,1)
	if locked and strafe.z>0.1:
		swing = -swing
	var legs := Vector2(swing,-swing)
	var arms := Vector2(-swing*0.7,swing*0.7)
	var twist := 0.0
	var lean := 0.0
	var side_lean := 0.0
	var right_z := -0.10
	var left_z := 0.10
	var bob := sin(clock*2)*0.012 if target_speed<0.3 else absf(sin(gait))*0.035
	if not grounded:
		legs = Vector2(-0.65,0.45) if vertical_speed>=0 else Vector2(0.35,-0.45)
		arms = Vector2(-0.4,-0.4) if vertical_speed>=0 else Vector2(0.15,0.15)
		left_z = 0.35
		right_z = -0.35
	if landing>0:
		bob = -sin(landing/0.16*PI)*0.15
	if locked and action_state=="move":
		side_lean = clampf(-strafe.x*0.015,-0.10,0.10)
	if action_state=="attack":
		var wind := clampf(action_elapsed/maxf(0.01,startup),0,1)
		var strike := smoothstep(0,1,clampf((action_elapsed-startup)/maxf(0.01,active),0,1))
		var recover := clampf((action_elapsed-startup-active)/maxf(0.01,action_duration-startup-active),0,1)
		arms.y = lerpf(lerpf(-0.25,-2.25,wind),0.80,strike)*(1-recover)
		arms.x = -0.4*(1-recover)
		legs = Vector2(-0.15,0.20)*(1-recover)
		if action_kind=="heavy" or combo_index==3:
			arms.y = lerpf(lerpf(-0.25,-2.75,wind),1.10,strike)*(1-recover)
			arms.x = lerpf(-1.8,0.65,strike)*(1-recover)
			lean = (strike*0.30-wind*0.08)*(1-recover)
		else:
			var side := -1.0 if combo_index==2 else 1.0
			twist = side*lerpf(-0.42,0.65,strike)*(1-recover)*wind
			right_z = side*lerpf(-0.7,0.45,strike)*(1-recover)
	if action_state=="heal":
		arms.x = -2.3
		lean = -0.08
	if action_state=="dodge":
		var turn := smoothstep(0,1,clampf((action_elapsed-roll_start)/maxf(0.01,roll_end-roll_start),0,1))*TAU
		var roll := Basis(roll_axis,turn)
		rig.basis = roll
		var pivot := Vector3(0,0.92,0)
		rig.position = pivot-roll*pivot-Vector3.UP*0.18
		legs = Vector2(-0.85,-0.85)
		arms = Vector2(1.1,1.1)
	else:
		if action_state=="stagger" or hurt_clock>0:
			lean = -0.25
			side_lean += sin(clock*32)*hurt_clock*0.5
			arms = Vector2(-0.6,-0.7)
		if action_state=="dead":
			death_clock += delta
			side_lean = smoothstep(0,0.6,death_clock)*1.35
			bob = -0.25
			arms = Vector2(0.4,0.8)
		var pose := Quaternion.from_euler(Vector3(lean,twist,side_lean))
		rig.quaternion = rig.quaternion.slerp(pose,1-exp(-24*delta))
		rig.position = Vector3(0,bob,0)
	var blend := 1-exp(-28*delta)
	left_leg.rotation.x = lerpf(left_leg.rotation.x,legs.x,blend)
	right_leg.rotation.x = lerpf(right_leg.rotation.x,legs.y,blend)
	left_arm.rotation.x = lerpf(left_arm.rotation.x,arms.x,blend)
	right_arm.rotation.x = lerpf(right_arm.rotation.x,arms.y,blend)
	left_arm.rotation.z = lerpf(left_arm.rotation.z,left_z,blend)
	right_arm.rotation.z = lerpf(right_arm.rotation.z,right_z,blend)
	head.rotation.z = sin(clock*1.5)*0.018
