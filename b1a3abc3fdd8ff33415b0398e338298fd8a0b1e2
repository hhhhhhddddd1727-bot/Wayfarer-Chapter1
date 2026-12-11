extends RefCounted

# Licensed normal-proportion meshes, one outfit skeleton and attached head/hair.
# Imported resources stay immutable. Both gameplay and films can use this rig.
const BONES = {"head":"Head","chest":"spine_03","hips":"pelvis","handslot.l":"hand_l","handslot.r":"hand_r","wrist.l":"hand_l","wrist.r":"hand_r","upperarm.l":"upperarm_l","upperarm.r":"upperarm_r","lowerarm.l":"lowerarm_l","lowerarm.r":"lowerarm_r"}

static func bone(alias: String) -> String:
 return BONES.get(alias,alias)

static func build(role: String) -> Node3D:
 var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/human_characters.json"))
 var spec: Dictionary = definition.roles.get(role,definition.roles.citizen)
 var model: Node3D = load("res://assets/humans/outfits/%s.gltf" % spec.outfit).instantiate()
 var skeleton: Skeleton3D = model.find_child("Skeleton3D",true,false)
 var head := BoneAttachment3D.new()
 head.bone_name = "Head"
 skeleton.add_child(head)
 for piece in [spec.head,spec.hair]+(["Hair_Beard"] if spec.get("beard",false) else []):
  var part: Node3D = load("res://assets/humans/heads/%s.gltf" % piece).instantiate()
  head.add_child(part)
  if role=="child": part.scale = Vector3(1.12,1.1,1.12)
  if str(piece).begins_with("Hair"):
   for mesh in part.find_children("*","MeshInstance3D",true,false):
    for surface in mesh.mesh.get_surface_count():
     var material := mesh.get_active_material(surface).duplicate() as StandardMaterial3D
     material.albedo_color = Color(spec.hair_color)
     mesh.set_surface_override_material(surface,material)
 # Private materials include attached faces; no shared imported atlas is edited.
 for mesh in model.find_children("*","MeshInstance3D",true,false):
  for surface in mesh.mesh.get_surface_count():
   var material := mesh.get_active_material(surface).duplicate() as StandardMaterial3D
   material.roughness = maxf(material.roughness,.55)
   if str(mesh.name).contains("Body") or str(mesh.name).contains("Legs"):
    material.albedo_color = Color(spec.cloth)
    if role in ["queen","king","scholar"]:
     var fabric := ShaderMaterial.new()
     fabric.shader = preload("res://scripts/cinematic/human_fabric.gdshader")
     fabric.set_shader_parameter("fabric_texture",material.albedo_texture)
     fabric.set_shader_parameter("cloth_color",Color(spec.cloth))
     mesh.set_surface_override_material(surface,fabric)
     continue
   mesh.set_surface_override_material(surface,material)
 var source: Node3D = preload("res://assets/humans/Animations.glb").instantiate()
 var original: AnimationPlayer = source.find_child("AnimationPlayer",true,false)
 var source_skeleton: Skeleton3D = source.find_child("Skeleton3D",true,false)
 var pelvis_offset := skeleton.get_bone_rest(skeleton.find_bone("pelvis")).origin-source_skeleton.get_bone_rest(source_skeleton.find_bone("pelvis")).origin
 var animator := AnimationPlayer.new()
 animator.name = "AnimationPlayer"
 model.add_child(animator)
 animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var library := AnimationLibrary.new()
 for alias in definition.cinematic_clips:
  var clip := original.get_animation(definition.cinematic_clips[alias]).duplicate(true) as Animation
  for track in range(clip.get_track_count()-1,-1,-1):
   var path := str(clip.track_get_path(track))
   if path.ends_with(":root"): clip.remove_track(track)
   elif path.ends_with(":pelvis") and clip.track_get_type(track)==Animation.TYPE_POSITION_3D:
    for key in clip.track_get_key_count(track):
     clip.track_set_key_value(track,key,clip.track_get_key_value(track,key)+pelvis_offset)
  clip.loop_mode = Animation.LOOP_LINEAR if alias in ["Idle","Walking_A","Running_A","Sit_Chair_Idle","Spellcasting","Block"] else Animation.LOOP_NONE
  library.add_animation(alias,clip)
 animator.add_animation_library("",library)
 source.free()
 return model
