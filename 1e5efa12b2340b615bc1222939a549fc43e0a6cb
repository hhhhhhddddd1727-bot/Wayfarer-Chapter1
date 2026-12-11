extends "res://scripts/visuals/adventurer.gd"

# KayKit's CC0 rig and clips; physics remains owned by the existing controller.
var animator: AnimationPlayer
var skeleton: Skeleton3D
var clip := ""
var weapon_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
	for child in get_children(): child.queue_free()
	rig = Node3D.new()
	add_child(rig)
	var model: Node3D = preload("res://assets/kaykit/Rogue.glb").instantiate()
	rig.add_child(model)
	model.scale = Vector3.ONE*0.82
	model.rotation.y = PI
	animator = model.find_child("AnimationPlayer",true,false)
	skeleton = model.find_child("Skeleton3D",true,false)
	var pendant_mount := BoneAttachment3D.new()
	pendant_mount.name = "HeartfirePendant"
	pendant_mount.bone_name = "chest"
	skeleton.add_child(pendant_mount)
	preload("res://scripts/visuals/heartfire.gd").flame(pendant_mount,Vector3(0,-0.03,0.39),0.11)
	for node in model.find_children("*","MeshInstance3D",true,false):
		if node.name in ["Knife","Knife_Offhand","1H_Crossbow","2H_Crossbow","Throwable"]: node.hide()
	# A real hand-bone attachment keeps the blade and its trail on the animated rig.
	# The old skinned Knife node had a static node transform even while vertices moved.
	var hand := BoneAttachment3D.new()
	hand.bone_name = "handslot.r"
	skeleton.add_child(hand)
	sword = preload("res://assets/monsters/Skeleton_Blade.gltf").instantiate()
	hand.add_child(sword)
	sword.visible = with_sword
	for mesh in sword.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface).duplicate() as StandardMaterial3D
			material.roughness = 0.65
			mesh.set_surface_override_material(surface,material)
			weapon_materials.append(material)
	# Strip displacement from the root bone only. Hips retain authored weight shifts.
	# Duplicate imported libraries so no shared resource is changed at runtime.
	for library_name in animator.get_animation_library_list():
		var library := animator.get_animation_library(library_name).duplicate(true) as AnimationLibrary
		animator.remove_animation_library(library_name)
		animator.add_animation_library(library_name,library)
		for animation_name in library.get_animation_list():
			var animation := library.get_animation(animation_name)
			for track in range(animation.get_track_count()-1,-1,-1):
				if str(animation.track_get_path(track)).ends_with(":root"):
					animation.remove_track(track)
			animation.loop_mode = Animation.LOOP_LINEAR if animation_name in ["Idle","Walking_A","Walking_Backwards","Running_A","Running_Strafe_Left","Running_Strafe_Right","Jump_Idle"] else Animation.LOOP_NONE
	animator.play("Idle")
	clip = "Idle"
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func blade_points() -> PackedVector3Array:
	return PackedVector3Array([sword.to_global(Vector3(0,0.22,0)),sword.to_global(Vector3(0,1.168,0))])

func _process(delta: float) -> void:
	clock += delta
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
		desired = "1H_Melee_Attack_Chop" if action_kind=="heavy" or combo_index==3 else "1H_Melee_Attack_Slice_Horizontal" if combo_index==2 else "1H_Melee_Attack_Slice_Diagonal"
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
		rate = clampf(target_speed/(7.4 if desired.begins_with("Running") else 4.5),0.35,1.6)
	if desired!=clip:
		animator.play(desired,0.10)
		clip = desired
	animator.speed_scale = rate
	if action_state=="attack":
		animator.advance(delta)
		animator.seek(attack_clip_time(desired),true)
	else:
		animator.advance(delta)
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
	var contact_start := (0.50 if animation_name.ends_with("Chop") else 0.20 if animation_name.ends_with("Horizontal") else 0.30)*length
	var contact_end := (0.66 if animation_name.ends_with("Chop") else 0.40 if animation_name.ends_with("Horizontal") else 0.52)*length
	if action_elapsed<startup:
		return lerpf(0,contact_start,clampf(action_elapsed/maxf(startup,0.01),0,1))
	if action_elapsed<startup+active:
		return lerpf(contact_start,contact_end,clampf((action_elapsed-startup)/maxf(active,0.01),0,1))
	return lerpf(contact_end,length,clampf((action_elapsed-startup-active)/maxf(action_duration-startup-active,0.01),0,1))
