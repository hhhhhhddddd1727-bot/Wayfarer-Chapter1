extends "res://scripts/visuals/adventurer.gd"

# Shared licensed humanoid rig; physics remains owned by the existing controller.
var animator: AnimationPlayer
var skeleton: Skeleton3D
var clip := ""
var weapon_materials: Array[StandardMaterial3D] = []
var model: Node3D
var animation_content: Dictionary
var cloak_material: ShaderMaterial
var gait_speeds: Dictionary

func _ready() -> void:
	for child in get_children(): child.queue_free()
	rig = Node3D.new()
	add_child(rig)
	model = preload("res://scripts/visuals/human_rig.gd").build("traveler",with_sword)
	var character_content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/human_characters.json"))
	animation_content = character_content.gameplay_clips
	gait_speeds = character_content.gait_speeds if with_sword else character_content.cinematic_gait_speeds
	if with_sword:
		gait_speeds = gait_speeds.duplicate()
		for name in ["Walking_A","Running_A"]: gait_speeds[name] = animation_content[name].gait_speed
	rig.add_child(model)
	model.scale = Vector3.ONE*1.05
	model.rotation.y = PI
	animator = model.find_child("AnimationPlayer",true,false)
	skeleton = model.find_child("Skeleton3D",true,false)
	cloak_material = preload("res://scripts/visuals/travel_cloak.gd").build(skeleton)
	var pendant_mount := BoneAttachment3D.new()
	pendant_mount.name = "HeartfirePendant"
	pendant_mount.bone_name = "spine_03"
	skeleton.add_child(pendant_mount)
	preload("res://scripts/visuals/heartfire.gd").flame(pendant_mount,Vector3(0,.13,.15),0.065)
	for node in model.find_children("*","MeshInstance3D",true,false):
		if node.name in ["Knife","Knife_Offhand","1H_Crossbow","2H_Crossbow","Throwable"]: node.hide()
	# A real hand-bone attachment keeps the blade and its trail on the animated rig.
	# The old skinned Knife node had a static node transform even while vertices moved.
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_r"
	skeleton.add_child(hand)
	sword = preload("res://scripts/visuals/traveler_blade.gd").new()
	hand.add_child(sword)
	sword.position = Vector3(0,.065,.015)
	sword.rotation.x = PI*.5
	sword.scale = Vector3.ONE*(1.0/1.05)
	sword.visible = with_sword
	for mesh in sword.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface).duplicate() as StandardMaterial3D
			material.roughness = 0.65
			mesh.set_surface_override_material(surface,material)
			weapon_materials.append(material)
	animator.play("Idle")
	clip = "Idle"
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func blade_points() -> PackedVector3Array:
	return PackedVector3Array([sword.to_global(Vector3(0,0.22,0)),sword.to_global(Vector3(0,1.168,0))])

func _process(delta: float) -> void:
	clock += delta
	cloak_material.set_shader_parameter("travel_clock",clock)
	cloak_material.set_shader_parameter("motion",clampf(target_speed/7.4,0,1))
	for material in weapon_materials:
		material.emission_enabled = action_state=="attack" and action_kind=="heavy" and action_phase in ["startup","active"]
		material.emission = Color("ffd28a")
		material.emission_energy_multiplier = 0.7+0.8*clampf(action_elapsed/maxf(startup,0.01),0,1)
	hurt_clock = maxf(0,hurt_clock-delta)
	animation_state = "attack" if action_state=="attack" else "jump" if not grounded else "run" if target_speed>6 else "walk" if target_speed>0.3 else "idle"
	action_pose = "light_%d" % combo_index if action_state=="attack" and action_kind=="light" else "heavy" if action_state=="attack" else action_state if action_state!="move" else "landing" if landing>0 else "fall" if not grounded and vertical_speed<0 else "jump" if not grounded else "sprint" if target_speed>8 else animation_state
	var desired := "Idle"
	var rate := 1.0
	if action_state=="dead": desired = "Death_A"
	elif action_state=="attack":
		desired = "1H_Melee_Attack_Heavy" if action_kind=="heavy" else "1H_Melee_Attack_Chop" if combo_index==3 else "1H_Melee_Attack_Slice_Horizontal" if combo_index==2 else "1H_Melee_Attack_Slice_Diagonal"
		rate = animator.get_animation(desired).length/maxf(0.01,action_duration)
	elif action_state=="heal": desired = "Use_Item"
	elif action_state=="stagger" or hurt_clock>0: desired = "Hit_A"
	elif action_state=="dodge": desired = "Jump_Idle"
	elif not grounded: desired = "Jump_Start" if vertical_speed>2 else "Jump_Idle"
	elif landing>0: desired = "Jump_Land"
	elif target_speed>0.3:
		desired = "Running_A" if target_speed>6 else "Walking_A"
		if locked:
			if strafe.z>absf(strafe.x) and strafe.z>0.1: desired = "Walking_Backwards"
			elif absf(strafe.x)>absf(strafe.z): desired = "Running_Strafe_Right" if strafe.x>0 else "Running_Strafe_Left"
		rate = clampf(target_speed/float(gait_speeds.get(desired,2.8)),0.35,2.4)
	if desired!=clip:
		animator.play(desired,0.10)
		clip = desired
	animator.speed_scale = rate
	# The two source rigs animate different subsets of bones. Return untracked
	# bones to the shared rig's rest pose before sampling, avoiding a stale twist
	# from directional locomotion leaking into the next sword or consume clip.
	skeleton.reset_bone_poses()
	if action_state=="attack":
		animator.advance(delta)
		animator.seek(attack_clip_time(desired),true)
	else:
		animator.advance(delta)
	if action_state=="attack": attack_contact_pose()
	if with_sword and action_state!="heal": close_weapon_hand()
	if action_state=="dodge":
		var turn := smoothstep(0,1,clampf((action_elapsed-roll_start)/maxf(0.01,roll_end-roll_start),0,1))*TAU
		var roll := Basis(roll_axis,turn)
		rig.basis = roll
		var pivot := Vector3(0,0.9,0)
		rig.position = pivot-roll*pivot-Vector3.UP*0.18
	else:
		rig.quaternion = rig.quaternion.slerp(Quaternion.IDENTITY,1-exp(-24*delta))
		rig.position = rig.position.lerp(Vector3.ZERO,1-exp(-24*delta))

func footstep_interval() -> float:
	if clip.begins_with("Running") or clip.begins_with("Walking"):
		return animator.get_animation(clip).length/(2*maxf(0.1,animator.speed_scale))
	return 0.43

func attack_clip_time(animation_name: String) -> float:
	var length := animator.get_animation(animation_name).length
	# Authored contact section, mapped to gameplay's active damage window.
	var contact: Array = animation_content[animation_name].contact
	var contact_start: float = contact[0]
	var contact_end: float = contact[1]
	if action_elapsed<startup:
		return lerpf(0,contact_start,clampf(action_elapsed/maxf(startup,0.01),0,1))
	if action_elapsed<startup+active:
		return lerpf(contact_start,contact_end,clampf((action_elapsed-startup)/maxf(active,0.01),0,1))
	return lerpf(contact_end,length,clampf((action_elapsed-startup-active)/maxf(action_duration-startup-active,0.01),0,1))

func bone_index(alias: String) -> int:
	return skeleton.find_bone(preload("res://scripts/visuals/human_rig.gd").bone(alias))

func attack_contact_pose() -> void:
	var spec: Dictionary = animation_content[clip].weapon_pose
	var wind := clampf(action_elapsed/maxf(startup,.001),0,1)
	var strike := clampf((action_elapsed-startup)/maxf(active,.001),0,1)
	var recover := clampf((action_elapsed-startup-active)/maxf(action_duration-startup-active,.001),0,1)
	var weight := smoothstep(0,1,wind)*(1-smoothstep(.15,1,recover))
	var twist := lerpf(float(spec.twist[0]),float(spec.twist[1]),smoothstep(0,1,strike))*weight
	# Keep a readable upper-body turn while retaining authored leg/weight motion.
	for label in ["pelvis","spine_01","spine_02","spine_03","neck_01","Head"]:
		var index := skeleton.find_bone(label)
		var rotation := skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
		if label=="spine_03": rotation *= Quaternion(Vector3.UP,twist)
		skeleton.set_bone_pose_rotation(index,skeleton.get_bone_pose_rotation(index).slerp(rotation,weight))
	skeleton.force_update_all_bone_transforms()
	var grip := vector(spec.wind_grip).lerp(vector(spec.start_grip),smoothstep(0,1,wind))
	grip = grip.lerp(vector(spec.end_grip),smoothstep(0,1,strike))
	var aim := vector(spec.wind_aim).lerp(vector(spec.start_aim),smoothstep(0,1,wind)).lerp(vector(spec.end_aim),smoothstep(0,1,strike)).normalized()
	var target := skeleton.to_local(to_global(grip))
	preload("res://scripts/visuals/bone_pose.gd").reach(skeleton,bone_index("upperarm.r"),bone_index("lowerarm.r"),bone_index("wrist.r"),target,weight)
	var forward := (skeleton.global_basis.inverse()*global_basis*aim).normalized()
	var fingers := (skeleton.global_basis.inverse()*global_basis.x).normalized()
	var side := fingers.cross(forward).normalized()
	var wanted := Basis(side,forward.cross(side).normalized(),forward).get_rotation_quaternion()
	var wrist := bone_index("wrist.r")
	var parent := skeleton.get_bone_parent(wrist)
	var local := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion().inverse()*wanted
	skeleton.set_bone_pose_rotation(wrist,skeleton.get_bone_pose_rotation(wrist).slerp(local,weight))
	skeleton.force_update_all_bone_transforms()

func close_weapon_hand() -> void:
	for finger in ["index","middle","ring","pinky"]:
		for segment in [1,2,3]:
			var index := skeleton.find_bone("%s_0%d_r" % [finger,segment])
			var rotation := skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
			skeleton.set_bone_pose_rotation(index,rotation*Quaternion(Vector3.FORWARD,.25 if segment==1 else 1.05))

func vector(values: Array) -> Vector3:
	return Vector3(values[0],values[1],values[2])
