extends Node3D
class_name MonsterRig

# Imported CC0 meshes, skeletons and authored clips. Physics stays on enemy.gd.
const MODELS := {
	"brambleling": preload("res://assets/monsters/mushnub.glb"),
	"corrupted": preload("res://assets/monsters/orc.glb"),
	"sentinel": preload("res://assets/monsters/stone-warrior.glb"),
	"warden": preload("res://assets/monsters/mushroom-king.glb")}
const SIZES := {"brambleling":0.395,"corrupted":0.59,"sentinel":1.0,"warden":0.86}
const CLIPS := {
	"brambleling":{"idle":"Idle","move":"Walk","attack":"Bite_Front","heavy":"Bite_Front","hit":"HitRecieve","death":"Death"},
	"corrupted":{"idle":"Idle","move":"Run","attack":"Weapon","heavy":"Punch","hit":"HitReact","death":"Death"},
	"sentinel":{"idle":"Idle_Combat","move":"Walking_A","attack":"1H_Melee_Attack_Slice_Horizontal","heavy":"1H_Melee_Attack_Chop","hit":"Hit_A","death":"Death_A"},
	"warden":{"idle":"Idle","move":"Walk","attack":"Weapon","heavy":"Punch","hit":"HitReact","death":"Death"}}
var actor: CharacterBody3D
var model: Node3D
var animator: AnimationPlayer
var skeleton: Skeleton3D
var clips: Dictionary = {}
var current_clip := ""
var hit_clock := 0.0
var death_elapsed := 0.0
var materials: Array[StandardMaterial3D] = []
var flash_clock := 0.0

func _ready() -> void:
	model = MODELS[actor.enemy_type].instantiate()
	add_child(model)
	model.scale = Vector3.ONE*float(SIZES[actor.enemy_type])
	# Source characters face +Z. Enemy steering uses Godot's -Z forward.
	model.rotation.y = PI
	model.position.y = 0.02
	animator = model.find_child("AnimationPlayer",true,false)
	skeleton = model.find_child("Skeleton3D",true,false)
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for library_name in animator.get_animation_library_list():
		var library := animator.get_animation_library(library_name).duplicate(true) as AnimationLibrary
		animator.remove_animation_library(library_name)
		animator.add_animation_library(library_name,library)
		for name in library.get_animation_list():
			var short_name: String = str(name).get_slice("|",1) if "|" in str(name) else str(name)
			clips[short_name] = (str(library_name)+"/" if not str(library_name).is_empty() else "")+name
			var animation := library.get_animation(name)
			animation.loop_mode = Animation.LOOP_LINEAR if short_name in ["Idle","Idle_Combat","Walk","Run","Walking_A"] else Animation.LOOP_NONE
			# Keep authored vertical breathing/weight, remove horizontal root motion.
			for track in animation.get_track_count():
				var path := str(animation.track_get_path(track))
				if animation.track_get_type(track)==Animation.TYPE_POSITION_3D and (path.ends_with(":Root") or path.ends_with(":root") or path.ends_with(":Body")):
					var origin: Vector3 = animation.track_get_key_value(track,0)
					for key in animation.track_get_key_count(track):
						var value: Vector3 = animation.track_get_key_value(track,key)
						value.x = origin.x
						value.z = origin.z
						animation.track_set_key_value(track,key,value)
	if actor.enemy_type=="sentinel":
		for equipment in [["handslot.r","res://assets/monsters/Skeleton_Axe.gltf"],["handslot.l","res://assets/monsters/Skeleton_Shield_Large_A.gltf"]]:
			var attachment := BoneAttachment3D.new()
			skeleton.add_child(attachment)
			attachment.bone_name = equipment[0]
			attachment.add_child(load(equipment[1]).instantiate())
	elif actor.enemy_type=="warden":
		# The possessed woodland keeper carries the original windward bell badge.
		var attachment := BoneAttachment3D.new()
		skeleton.add_child(attachment)
		attachment.bone_name = "Torso"
		var badge := Node3D.new()
		attachment.add_child(badge)
		badge.transform = skeleton.get_bone_global_pose(skeleton.find_bone("Torso")).affine_inverse()*Transform3D(Basis.IDENTITY,Vector3(0,1.1,0.68))
		var geo = preload("res://scripts/visuals/geo.gd")
		geo.cylinder(badge,Vector3.ZERO,0.28,0.38,Color("cead69"),0.65,12)
		geo.cylinder(badge,Vector3(0,-0.20,0),0.30,0.04,Color("ead491"),1,12)
		geo.faceted(badge,Vector3(0,-0.29,0),Vector3.ONE*0.075,Color("82e3cb"))
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var source: Material = mesh.get_active_material(surface)
			if not source is StandardMaterial3D: continue
			var material := source.duplicate() as StandardMaterial3D
			material.roughness = 0.86
			if actor.enemy_type=="corrupted": material.albedo_color = Color("b1c5c0")
			if actor.enemy_type=="warden": material.albedo_color = Color("b8d8c9")
			if actor.enemy_type=="sentinel":
				material.albedo_texture = null
				material.albedo_color = Color("758e8c") if "Helmet" in mesh.name or "Body" in mesh.name or "Shield" in mesh.name else Color("a4b5ab")
				if "Eyes" in mesh.name:
					material.albedo_color = Color("76dacb")
					material.emission_enabled = true
					material.emission = Color("76dacb")
			mesh.set_surface_override_material(surface,material)
			material.set_meta("rest_emission",material.emission_enabled)
			material.set_meta("rest_color",material.emission)
			materials.append(material)
	choose("idle",0)

func choose(role: String,blend: float = 0.09) -> void:
	var desired: String = clips[CLIPS[actor.enemy_type][role]]
	if desired==current_clip: return
	current_clip = desired
	animator.play(desired,blend)
	animator.advance(0)

func play_hit() -> void:
	hit_clock = 0.24
	flash_clock = 0.12

func play_death() -> float:
	choose("death",0.06)
	death_elapsed = 0
	return animator.get_animation(current_clip).length

func _process(delta: float) -> void:
	flash_clock = maxf(0,flash_clock-delta)
	for material in materials:
		material.emission_enabled = flash_clock>0 or material.get_meta("rest_emission",false)
		material.emission = Color("ffdca4") if flash_clock>0 else material.get_meta("rest_color",Color.BLACK)
		material.emission_energy_multiplier = 0.35 if flash_clock>0 else 0.9
	if actor.dead:
		death_elapsed += delta
		animator.advance(delta)
		return
	if actor.hit_pause>0: return
	hit_clock = maxf(0,hit_clock-delta)
	if actor.state in ["windup","active","recover"] and actor.attack_cooldown>0.60 or actor.state in ["windup","active"]:
		var role := "heavy" if actor.attack_kind=="heavy" else "attack"
		choose(role,0.06)
		var data: Dictionary = actor.attack_data
		var contact := 0.44 if actor.enemy_type in ["corrupted","warden"] else 0.48
		var progress := 0.0
		if actor.state=="windup": progress = lerpf(0,contact-0.04,clampf(1-actor.state_clock/float(data.startup),0,1))
		elif actor.state=="active": progress = lerpf(contact-0.04,contact+0.10,clampf(1-actor.state_clock/float(data.active),0,1))
		else: progress = lerpf(contact+0.10,1,clampf(1-actor.attack_cooldown/float(data.recovery),0,1))
		animator.seek(progress*animator.get_animation(current_clip).length,true)
	elif actor.state=="stagger" or hit_clock>0:
		choose("hit",0.04)
		animator.advance(delta)
	else:
		var speed := Vector2(actor.velocity.x,actor.velocity.z).length()
		choose("move" if speed>0.2 else "idle")
		animator.advance(delta*clampf(speed/2.4,0.6,1.35) if speed>0.2 else delta)
