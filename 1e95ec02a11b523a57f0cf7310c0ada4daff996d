extends Node3D

const Geo = preload("res://scripts/visuals/geo.gd")
var role := "citizen"
var model: Node3D
var animator: AnimationPlayer
var skeleton: Skeleton3D
var attachments: Dictionary = {}
var current_clip := ""

func _ready() -> void:
 model = preload("res://assets/kaykit/Rogue.glb").instantiate()
 add_child(model)
 model.scale = Vector3.ONE*1.15
 model.rotation.y = PI
 animator = model.find_child("AnimationPlayer",true,false)
 skeleton = model.find_child("Skeleton3D",true,false)
 animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for library_name in animator.get_animation_library_list():
  var library := animator.get_animation_library(library_name).duplicate(true) as AnimationLibrary
  animator.remove_animation_library(library_name)
  animator.add_animation_library(library_name,library)
  for name in library.get_animation_list():
   var clip := library.get_animation(name)
   for track in range(clip.get_track_count()-1,-1,-1):
    if str(clip.track_get_path(track)).ends_with(":root"): clip.remove_track(track)
   clip.loop_mode = Animation.LOOP_LINEAR if name in ["Idle","Walking_A","Spellcasting","Sit_Chair_Idle"] else Animation.LOOP_NONE
 for mesh in model.find_children("*","MeshInstance3D",true,false):
  if mesh.name in ["Knife","Knife_Offhand","1H_Crossbow","2H_Crossbow","Throwable"]: mesh.hide()
  if role=="queen" and mesh.name=="Rogue_Cape": mesh.hide()
  for i in mesh.mesh.get_surface_count():
   var mat := mesh.get_active_material(i).duplicate() as StandardMaterial3D
   mat.roughness = 0.75
   if mesh.name in ["Rogue_Body","Rogue_ArmLeft","Rogue_ArmRight","Rogue_Cape"] and role in ["queen","king","scholar"]:
    var costume := ShaderMaterial.new()
    costume.shader = preload("res://scripts/cinematic/royal_cloth.gdshader")
    costume.set_shader_parameter("costume_texture",mat.albedo_texture)
    costume.set_shader_parameter("cloth_color",Color("e5dfcb") if role=="queen" else Color("526686") if role=="scholar" else Color("3f526b"))
    mesh.set_surface_override_material(i,costume)
    continue
   mat.albedo_color = Color("fff0d2") if role=="queen" else Color("94a3cd") if role=="scholar" else Color("dcc9b1") if role=="king" else Color.WHITE
   mesh.set_surface_override_material(i,mat)
 if role in ["queen","king"]:
  var head := mount("head")
  var crown := Node3D.new()
  head.add_child(crown)
  crown.position.y = 0.94
  Geo.cylinder(crown,Vector3.ZERO,0.55,0.10,Color("e9bd68"),1,16)
  for i in 7:
   var angle := TAU*i/7
   Geo.cylinder(crown,Vector3(cos(angle)*0.52,0.1,sin(angle)*0.52),0.04,0.25,Color("f5d696"),0,4)
   Geo.faceted(crown,Vector3(cos(angle)*0.56,0.01,sin(angle)*0.56),Vector3(0.035,0.065,0.03),Color("74ccc5"))
 if role=="queen":
  # Authored fluted gown, fitted to the existing stylized figure. Hands/head
  # remain on the imported rig; pose and train movement are animated in 3D.
  var hips := mount("hips")
  Geo.cylinder(hips,Vector3(0,-0.12,0),0.43,0.68,Color("c4d4e8"),0.5,24)
  for i in 12:
   var angle := TAU*i/12
   Geo.beam(hips,Vector3(cos(angle)*0.22,0.20,sin(angle)*0.22),Vector3(cos(angle)*0.41,-0.45,sin(angle)*0.41),0.013,Color("e1bb72"))
 if role=="scholar":
  var hand := mount("handslot.l")
  Geo.box(hand,Vector3.ZERO,Vector3(0.3,0.06,0.4),Color("352c51"))
  Geo.box(hand,Vector3(0,0.04,0),Vector3(0.26,0.025,0.36),Color("ecdcab"))
 if role=="child": scale = Vector3.ONE*0.6
 pose("Idle",0)

func mount(bone: String) -> BoneAttachment3D:
 if attachments.has(bone): return attachments[bone]
 var attachment := BoneAttachment3D.new()
 attachment.bone_name = bone
 skeleton.add_child(attachment)
 attachments[bone] = attachment
 return attachment

func pose(clip: String,time: float,gesture: float = 0.0) -> void:
 if current_clip!=clip:
  animator.play(clip)
  current_clip = clip
 var animation := animator.get_animation(clip)
 animator.seek(fmod(time,animation.length) if animation.loop_mode else minf(time,animation.length-0.001),true)
 animator.advance(0)
 if gesture!=0:
  var head := skeleton.find_bone("head")
  skeleton.set_bone_pose_rotation(head,skeleton.get_bone_pose_rotation(head)*Quaternion(Vector3.RIGHT,gesture*0.22))

func embrace(other: Node3D,progress: float) -> void:
 # Aim the imported arm chain toward the child's near shoulder, in skeleton
 # space, rather than applying guessed rotations that raised fists to the face.
 var target := skeleton.to_local(other.global_position+Vector3(-.32,.72,.10))
 var shoulder := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm.l")).origin
 var direction := (target-shoulder).normalized()
 var upper := skeleton.find_bone("upperarm.l")
 var parent := skeleton.get_bone_parent(upper)
 var parent_rotation := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
 var rest := skeleton.get_bone_rest(upper).basis.get_rotation_quaternion()
 var aim := Quaternion(Vector3.RIGHT,direction)
 var pose_rotation := rest.inverse()*parent_rotation.inverse()*aim
 skeleton.set_bone_pose_rotation(upper,skeleton.get_bone_pose_rotation(upper).slerp(pose_rotation,progress))
 var forearm := skeleton.find_bone("lowerarm.l")
 skeleton.set_bone_pose_rotation(forearm,Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,-.25),progress))
